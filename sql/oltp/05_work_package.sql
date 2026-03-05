-- ============================================================
-- File: 05_work_package.sql
--
-- Projects and other related work comprise work packages –
-- a set of information and planned activities relevant to one
-- or more deliverables, outputs or outcomes. A work package
-- cannot be shared between projects (Teal Book Ch.3.2.5).
-- ============================================================

CREATE TABLE work_package (
    wp_id           UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id      UUID            NOT NULL REFERENCES project(project_id),
    name            VARCHAR(200)    NOT NULL,
    description     TEXT,
    wp_manager      UUID            REFERENCES staff_member(staff_id),
    start_date      DATE,
    end_date        DATE,
    status          VARCHAR(50)     NOT NULL DEFAULT 'Active'
                    CHECK (status IN ('Active','Closed','On Hold','Planning')),
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE work_package IS 'Work packages are traceable to the project they belong to. Cannot be shared between projects (Teal Book Ch.3.2.5).';
