-- ============================================================
-- File: 08_raid_update.sql
--
-- Immutable event log of every status change to every RAID item.
-- Supports Teal Book Ch.23 (Traceability) and the risk register
-- requirement to retain closed risks with the record of when,
-- why and by whom they were closed (Teal Book Ch.20.6.3.8).
--
-- Also captures escalation events when a risk exceeds project
-- tolerance and is raised to programme or portfolio level.
-- ============================================================

CREATE TABLE raid_update (
    update_id               UUID                PRIMARY KEY DEFAULT gen_random_uuid(),
    raid_id                 UUID                NOT NULL REFERENCES raid_item(raid_id),
    updated_by              UUID                REFERENCES staff_member(staff_id),
    update_timestamp        TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    previous_status         raid_status_enum,
    new_status              raid_status_enum    NOT NULL,
    previous_priority       priority_enum,
    new_priority            priority_enum,
    notes                   TEXT,
    is_escalation_event     BOOLEAN             NOT NULL DEFAULT FALSE,
    escalated_to_level      VARCHAR(50)         CHECK (escalated_to_level IN ('Project','Programme','Portfolio')),
    -- Retain full context for lessons-learned reviews (Teal Book Ch.38)
    created_at              TIMESTAMPTZ         NOT NULL DEFAULT NOW()
);

-- Append-only: no updates or deletes permitted on audit log
-- Enforced via application layer / Row Security Policy

COMMENT ON TABLE  raid_update IS 'Immutable audit trail of all status and priority changes. Closed risks retained with closure context for traceability (Teal Book Ch.23) and lessons-learned reviews (Teal Book Ch.38).';
COMMENT ON COLUMN raid_update.is_escalation_event IS 'TRUE when risk tolerance has been exceeded and the risk is escalated to a more senior manager (Teal Book Ch.20.6.3.7).';
