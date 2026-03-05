-- ============================================================
-- File: 06_raid_item.sql
--
-- Central RAID item table using a type-discriminator pattern.
-- Common attributes (title, owner, status, priority, dates)
-- are held here. Type-specific attributes live in child tables
-- (07_raid_specialisations.sql).
--
-- Types follow the RAAIDD extension of RAID:
--   R = Risk        (Teal Book Ch.20)
--   A = Assumption  (treated as risk if significant – Teal Book Ch.20.6.3.4)
--   I = Issue       (a risk that has materialised – Teal Book Ch.21)
--   D = Dependency  (inbound/outbound project dependencies – RAAIDD guidance)
-- ============================================================

CREATE TYPE raid_type_enum AS ENUM ('R', 'A', 'I', 'D');

CREATE TYPE raid_status_enum AS ENUM (
    'Open',
    'In Progress',
    'Escalated',
    'Mitigated',
    'Closed',
    'Transferred'
);

CREATE TYPE priority_enum AS ENUM ('Critical', 'High', 'Medium', 'Low');

CREATE TABLE raid_item (
    raid_id         UUID                PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id      UUID                NOT NULL REFERENCES project(project_id),
    wp_id           UUID                REFERENCES work_package(wp_id),  -- optional work-package level
    raid_type       raid_type_enum      NOT NULL,
    title           VARCHAR(300)        NOT NULL,
    description     TEXT,               -- structured: "There is a risk that <threat>, caused by <event>, resulting in <impact>"
    raised_date     DATE                NOT NULL DEFAULT CURRENT_DATE,
    raised_by       UUID                REFERENCES staff_member(staff_id),
    owner_id        UUID                REFERENCES staff_member(staff_id),
    status          raid_status_enum    NOT NULL DEFAULT 'Open',
    priority        priority_enum,
    is_escalated    BOOLEAN             NOT NULL DEFAULT FALSE,  -- triggers escalation reporting
    closure_date    DATE,
    closure_reason  TEXT,
    created_at      TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ         NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_closure CHECK (
        (status = 'Closed' AND closure_date IS NOT NULL)
        OR status != 'Closed'
    )
);

COMMENT ON TABLE  raid_item IS 'Central RAID item table. Each item is owned by one project. Type-specific attributes in child specialisation tables.';
COMMENT ON COLUMN raid_item.description IS 'Risk descriptions should follow the three-part structure: cause, event, impact (Teal Book Ch.20.6.3.4).';
COMMENT ON COLUMN raid_item.owner_id IS 'Named individual responsible for planning, implementing and monitoring the response. Must be someone with appropriate authority or expertise (Teal Book Ch.20.6.3.4).';
COMMENT ON COLUMN raid_item.is_escalated IS 'Set TRUE when the risk exceeds the project tolerance and has been escalated to programme or portfolio level (Teal Book Ch.20.6.3.7).';
