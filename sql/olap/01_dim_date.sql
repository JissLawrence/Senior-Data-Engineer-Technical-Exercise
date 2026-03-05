-- ============================================================
-- OLAP Star Schema: Gold Layer
-- File: 01_dim_date.sql
--
-- Date dimension with UK government financial year calendar.
-- ============================================================

CREATE TABLE dim_date (
    date_key                    INT             PRIMARY KEY,  -- YYYYMMDD integer key
    full_date                   DATE            NOT NULL UNIQUE,
    day_of_week                 SMALLINT,       -- 1=Monday … 7=Sunday
    day_name                    VARCHAR(10),
    day_of_month                SMALLINT,
    day_of_year                 SMALLINT,
    week_number                 SMALLINT,
    month_number                SMALLINT,
    month_name                  VARCHAR(20),
    quarter                     SMALLINT,       -- Calendar quarter
    calendar_year               SMALLINT,
    -- UK Government financial year (April–March)
    financial_year              VARCHAR(10),    -- e.g. '2024/25'
    financial_quarter           SMALLINT,       -- FY Q1 = Apr–Jun
    financial_month             SMALLINT,       -- 1=April … 12=March
    is_govt_quarter_end         BOOLEAN         DEFAULT FALSE,  -- 30 Jun, 30 Sep, 31 Dec, 31 Mar
    is_spending_review_year     BOOLEAN         DEFAULT FALSE,
    is_weekday                  BOOLEAN,
    is_bank_holiday             BOOLEAN         DEFAULT FALSE
);

COMMENT ON TABLE dim_date IS 'Date dimension with UK government financial year (April–March) calendar. Populate via a calendar generation script for the required range.';
