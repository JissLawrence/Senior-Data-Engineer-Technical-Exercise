-- ============================================================
-- File: 02_programme.sql
--
-- A programme is a unique, temporary, flexible organisation
-- created to co-ordinate, direct and oversee the implementation
-- of a set of projects and other related work to deliver outcomes
-- related to a set of strategic objectives. Programmes always
-- form part of a portfolio (Teal Book Ch.3.2.3).
-- ============================================================

CREATE TABLE programme (
    programme_id        UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    portfolio_id        UUID            NOT NULL REFERENCES portfolio(portfolio_id),
    name                VARCHAR(200)    NOT NULL,
    description         TEXT,
    programme_manager   VARCHAR(100),
    tranche_number      INT,            -- Programmes structured around tranches (Teal Book Ch.3.2.3)
    start_date          DATE,
    end_date            DATE,
    status              VARCHAR(50)     NOT NULL DEFAULT 'Active'
                        CHECK (status IN ('Active','Closed','On Hold','Planning')),
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  programme IS 'A programme always forms part of a portfolio and delivers outcomes across multiple projects (Teal Book Ch.3.2.3).';
COMMENT ON COLUMN programme.tranche_number IS 'Programmes are structured in tranches, each around distinct step-changes in solution and benefits (Teal Book Ch.3.2.3).';
