-- ============================================================
-- File: 02_dim_project.sql
--
-- Project dimension with SCD Type 2 to capture historical
-- changes to RAG status, stage, ownership, and programme
-- membership. This is essential for trend analysis showing
-- how a project's risk profile evolved over time.
-- ============================================================

CREATE TABLE dim_project (
    project_key             BIGINT          GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id              UUID            NOT NULL,   -- natural key from OLTP
    project_name            VARCHAR(200),
    programme_name          VARCHAR(200),
    portfolio_name          VARCHAR(200),
    directorate             VARCHAR(100),
    project_manager         VARCHAR(100),
    senior_responsible_owner VARCHAR(100),
    stage                   VARCHAR(50),
    rag_status              VARCHAR(10),
    status                  VARCHAR(50),
    -- SCD Type 2 columns
    effective_from          DATE            NOT NULL,
    effective_to            DATE,           -- NULL = current record
    is_current              BOOLEAN         NOT NULL DEFAULT TRUE,
    created_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_dproj_id_current ON dim_project(project_id, is_current);

COMMENT ON TABLE dim_project IS 'SCD Type 2 project dimension. A new row is inserted whenever RAG status, stage or ownership changes, preserving full analytical history.';
