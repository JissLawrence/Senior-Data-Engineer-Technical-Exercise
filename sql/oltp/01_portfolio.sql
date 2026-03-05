-- ============================================================
-- OLTP Schema: Task 1 – RAID Log Data Platform
-- File: 01_portfolio.sql
--
-- Top of the government project delivery hierarchy.
-- A portfolio comprises part or all of an organisation's
-- investment required to achieve its objectives, managed
-- on a continuous basis (Teal Book Ch.3.2.2).
-- ============================================================

CREATE TABLE portfolio (
    portfolio_id                UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    name                        VARCHAR(200)    NOT NULL,
    description                 TEXT,
    senior_responsible_owner    VARCHAR(100),   -- SRO accountable for direction & governance
    directorate                 VARCHAR(100),
    start_date                  DATE,
    status                      VARCHAR(50)     NOT NULL DEFAULT 'Active'
                                CHECK (status IN ('Active','Closed','On Hold')),
    created_at                  TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at                  TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  portfolio IS 'Top-level portfolio entity. One portfolio may contain many programmes and projects (Teal Book Ch.3.2.2).';
COMMENT ON COLUMN portfolio.senior_responsible_owner IS 'Accountable for direction, governance and the portfolio vision and strategy (Teal Book Ch.3.2.2).';
