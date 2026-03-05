-- ============================================================
-- File: 04_staff_member.sql
-- ============================================================

CREATE TABLE staff_member (
    staff_id        UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name       VARCHAR(150)    NOT NULL,
    email           VARCHAR(200)    UNIQUE NOT NULL,
    team            VARCHAR(100),
    directorate     VARCHAR(100),
    grade           VARCHAR(50),
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE staff_member IS 'DEFRA staff who raise, own or update RAID items. Each risk needs a named owner who can manage it due to position or experience (Teal Book Ch.20.6.3.4).';
