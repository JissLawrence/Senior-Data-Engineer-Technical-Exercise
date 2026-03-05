-- ============================================================
-- File: 07_raid_specialisations.sql
--
-- Type-specific extension tables for RAID items.
-- Only the relevant child table is populated for each raid_type.
-- ============================================================


-- ── RISK DETAIL (raid_type = 'R') ──────────────────────────────────────────
-- Fields aligned to the Teal Book Ch.20.6.2.5 risk register requirements:
-- unique ID, raised date, identifier, cause/event/impact, category, owner,
-- velocity, likelihood, impact, current rating, target rating, response, residual.

CREATE TYPE risk_response_enum AS ENUM (
    'Avoid',      -- Remove or prevent the risk (threat)
    'Treat',      -- Reduce probability and/or impact (threat)
    'Transfer',   -- Relocate impact to another party (threat)
    'Accept',     -- Tolerate the impact if it materialises (threat)
    'Share',      -- Transfer part of the impact (threat or opportunity)
    'Exploit',    -- Ensure the opportunity definitely happens
    'Enhance',    -- Increase probability/impact of opportunity
    'Reject'      -- Accept opportunity with no further action
);
-- Response categories per Teal Book Table 20.1

CREATE TABLE risk_detail (
    risk_detail_id          UUID                PRIMARY KEY DEFAULT gen_random_uuid(),
    raid_id                 UUID                NOT NULL UNIQUE REFERENCES raid_item(raid_id),
    cause                   TEXT,               -- The source/driver of the risk (Teal Book Ch.20.4)
    category                VARCHAR(100),       -- e.g. People, Security, Financial, Technical
    likelihood_score        SMALLINT            CHECK (likelihood_score BETWEEN 1 AND 5),
    impact_score            SMALLINT            CHECK (impact_score BETWEEN 1 AND 5),
    risk_score              SMALLINT            GENERATED ALWAYS AS (likelihood_score * impact_score) STORED,
    velocity                VARCHAR(20)         CHECK (velocity IN ('Immediate','Short','Medium','Long')),
    risk_response           risk_response_enum,
    mitigation_plan         TEXT,
    contingency_plan        TEXT,
    residual_likelihood     SMALLINT            CHECK (residual_likelihood BETWEEN 1 AND 5),
    residual_impact         SMALLINT            CHECK (residual_impact BETWEEN 1 AND 5),
    target_rating           SMALLINT            CHECK (target_rating BETWEEN 1 AND 25),
    target_closure_date     DATE,
    action_owner            UUID                REFERENCES staff_member(staff_id),
    created_at              TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ         NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  risk_detail IS 'Risk-specific attributes. risk_score computed from likelihood * impact. Response categories per Teal Book Table 20.1.';
COMMENT ON COLUMN risk_detail.velocity IS 'How quickly the risk would have an impact on objectives should it occur (Teal Book Ch.20.6.3.5).';
COMMENT ON COLUMN risk_detail.cause IS 'Events or situations that act as sources/drivers for the risk; can be internal or external (Teal Book Ch.20.4).';


-- ── ASSUMPTION DETAIL (raid_type = 'A') ────────────────────────────────────
-- Assumptions are expectations taken as true without full evidence.
-- Significant assumptions should be treated as risks (Teal Book Ch.20.6.3.4).
-- RAAIDD guidance: track both the assumption and the impact if proven false.

CREATE TABLE assumption_detail (
    assumption_detail_id    UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    raid_id                 UUID            NOT NULL UNIQUE REFERENCES raid_item(raid_id),
    assumption_statement    TEXT            NOT NULL,   -- What has been assumed
    impact_if_false         TEXT            NOT NULL,   -- Impact on project if assumption is wrong
    validation_date         DATE,
    validated_by            UUID            REFERENCES staff_member(staff_id),
    validation_outcome      VARCHAR(50)     CHECK (validation_outcome IN ('Confirmed','Refuted','Partially Confirmed','Pending')),
    created_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE assumption_detail IS 'Assumption-specific attributes. Assumptions enable progress without full information but must be validated before their assumed state becomes actuality (RAAIDD guidance).';


-- ── DEPENDENCY LINK (raid_type = 'D') ──────────────────────────────────────
-- Dependencies are relationships between activities within and external
-- to a project. Mapping inbound/outbound dependencies helps identify the
-- critical path and reduces delivery risk (RAAIDD guidance).

CREATE TABLE dependency_link (
    link_id                 UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    raid_id                 UUID            NOT NULL REFERENCES raid_item(raid_id),
    -- Self-referencing dependency: a RAID dependency can point to another project's RAID item
    dependent_on_project_id UUID            REFERENCES project(project_id),
    dependent_on_raid_id    UUID            REFERENCES raid_item(raid_id),  -- optional: specific item
    direction               VARCHAR(10)     NOT NULL CHECK (direction IN ('Inbound','Outbound')),
    dependency_type         VARCHAR(50),    -- e.g. Data, Resource, Technology, Decision
    owning_team             VARCHAR(100),
    agreed_delivery_date    DATE,
    confirmed               BOOLEAN         NOT NULL DEFAULT FALSE,
    notes                   TEXT,
    created_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE dependency_link IS 'Inbound and outbound dependencies per RAAIDD best practice. Helps avoid "I am waiting for..." conversations (RAAIDD guidance).';
COMMENT ON COLUMN dependency_link.direction IS 'Inbound = something this project depends on receiving. Outbound = something this project must deliver for others.';
