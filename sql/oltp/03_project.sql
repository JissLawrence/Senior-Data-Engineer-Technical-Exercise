-- ============================================================
-- File: 03_project.sql
--
-- A project is a unique, temporary management environment,
-- undertaken in stages, created to deliver one or more business
-- products or outcomes. A project should always form part of a
-- programme or be standalone in a portfolio (Teal Book Ch.3.2.3).
-- ============================================================

CREATE TABLE project (
    project_id                  UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    programme_id                UUID            REFERENCES programme(programme_id),  -- NULL if standalone in portfolio
    portfolio_id                UUID            NOT NULL REFERENCES portfolio(portfolio_id),
    name                        VARCHAR(200)    NOT NULL,
    description                 TEXT,
    project_manager             VARCHAR(100),
    senior_responsible_owner    VARCHAR(100),   -- SRO owns the business case, is primary risk taker
    stage                       VARCHAR(50),    -- Projects undertaken in stages (Teal Book Ch.3.2.3)
    budget                      DECIMAL(15,2),
    start_date                  DATE,
    end_date                    DATE,
    rag_status                  VARCHAR(10)     CHECK (rag_status IN ('Red','Amber','Green','Amber/Green','Amber/Red')),
    status                      VARCHAR(50)     NOT NULL DEFAULT 'Active'
                                CHECK (status IN ('Active','Closed','On Hold','Planning','Delivered')),
    created_at                  TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at                  TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

-- A project not part of a programme must still be in a portfolio
ALTER TABLE project ADD CONSTRAINT chk_project_hierarchy
    CHECK (programme_id IS NOT NULL OR portfolio_id IS NOT NULL);

COMMENT ON TABLE  project IS 'A project is standalone in a portfolio or part of a programme. Always has a portfolio association (Teal Book Ch.3.2.3).';
COMMENT ON COLUMN project.stage IS 'Projects proceed through stages preceded by gate decisions to authorise the next stage (Teal Book Ch.3.2.3).';
COMMENT ON COLUMN project.senior_responsible_owner IS 'Accountable for meeting objectives, delivering outcomes and realising benefits. Primary risk taker (Teal Book Ch.3.2.3).';
