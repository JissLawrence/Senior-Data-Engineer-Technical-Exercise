-- ============================================================
-- File: 03_dim_owner.sql
-- ============================================================

CREATE TABLE dim_owner (
    owner_key       BIGINT          GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    staff_id        UUID            NOT NULL,
    full_name       VARCHAR(150),
    team            VARCHAR(100),
    directorate     VARCHAR(100),
    grade           VARCHAR(50),
    is_current      BOOLEAN         NOT NULL DEFAULT TRUE,
    effective_from  DATE            NOT NULL,
    effective_to    DATE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

-- ============================================================
-- File: 04_fact_raid_snapshot.sql
--
-- Central fact table. One row per RAID item per reporting period
-- (monthly or quarterly snapshot loaded by ADF pipeline).
-- Enables trend analysis: e.g. how many open risks existed per
-- portfolio per financial quarter; average risk score over time.
--
-- This is fundamentally different from the OLTP model which
-- holds the current state of each item. Here we hold history.
-- ============================================================

CREATE TABLE fact_raid_snapshot (
    snapshot_key        BIGINT          GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    -- Foreign keys to dimensions
    project_key         BIGINT          NOT NULL REFERENCES dim_project(project_key),
    date_key            INT             NOT NULL REFERENCES dim_date(date_key),
    owner_key           BIGINT          REFERENCES dim_owner(owner_key),
    -- Degenerate dimensions (no separate table needed)
    raid_id             UUID            NOT NULL,   -- retained for lineage back to OLTP
    raid_type           CHAR(1)         NOT NULL CHECK (raid_type IN ('R','A','I','D')),
    status              VARCHAR(50),
    priority            VARCHAR(20),
    -- Measures
    risk_score          SMALLINT,       -- likelihood * impact at snapshot time
    days_open           INT,            -- age of item at snapshot date
    is_escalated        BOOLEAN,
    is_overdue          BOOLEAN,        -- closure_date exceeded at snapshot date
    -- Snapshot metadata
    snapshot_date       DATE            NOT NULL,
    snapshot_period     VARCHAR(10),    -- e.g. '2024-Q4' or '2025-01'
    loaded_at           TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_fact_project_date ON fact_raid_snapshot(project_key, date_key);
CREATE INDEX idx_fact_type_status  ON fact_raid_snapshot(raid_type, status);
CREATE INDEX idx_fact_escalated    ON fact_raid_snapshot(is_escalated) WHERE is_escalated = TRUE;

COMMENT ON TABLE fact_raid_snapshot IS 'Monthly/quarterly snapshot fact table. One row per RAID item per period. Enables trend analysis and portfolio-level aggregation across financial quarters.';
COMMENT ON COLUMN fact_raid_snapshot.days_open IS 'Computed at load time: snapshot_date - raised_date. Useful for SLA/overdue tracking.';
