# DEFRA DA4D – RAID Log Data Platform & CMIP6 Climate Data Access

**Technical Exercise Submission – Senior Data Engineer (Ref: 441532)**  
Department for Environment, Food & Rural Affairs | Data and Analysis for Delivery Division

---

## Overview

This repository contains the complete technical exercise submission:

| Task | Description |
|------|-------------|
| **Task 1** | RAID Log Data Platform – data model design (OLTP + OLAP), SQL schemas, ERD, and technology rationale |
| **Task 2** | CMIP6 Consecutive Dry Days – Python script to access the World Bank CCKP S3 bucket and extract CDD time-series |

The design is grounded in:
- [Government Project Delivery Teal Book – Chapter 3 (Portfolios, Programmes & Projects)](https://projectdelivery.gov.uk/teal-book/home/part-a-project-delivery-in-government/chapter-3-portfolios-programmes-and-projects/)
- [Government Project Delivery Teal Book – Chapter 20 (Risk Management)](https://projectdelivery.gov.uk/teal-book/home/part-e-planning-and-control/chapter-20-risk-management/)
- [RAAIDD Log best practice (Resulting Ltd)](https://www.resulting.co.uk/raid-vs-raaidd-log/)

---

## Repository Structure

```
defra-raid-cmip6/
├── sql/
│   ├── oltp/                    # Operational (transactional) schema – for data collection
│   │   ├── 01_portfolio.sql
│   │   ├── 02_programme.sql
│   │   ├── 03_project.sql
│   │   ├── 04_staff_member.sql
│   │   ├── 05_work_package.sql
│   │   ├── 06_raid_item.sql
│   │   ├── 07_raid_specialisations.sql
│   │   ├── 08_raid_update.sql
│   │   └── 09_indexes_and_constraints.sql
│   └── olap/                    # Analytical (star schema) – for Power BI dashboards
│       ├── 01_dim_date.sql
│       ├── 02_dim_project.sql
│       ├── 03_dim_owner.sql
│       └── 04_fact_raid_snapshot.sql
├── scripts/
│   └── cmip6_cdd_timeseries.py  # Task 2 – CMIP6 CDD extraction script
├── notebooks/
│   └── cdd_analysis_starter.ipynb  # Starter notebook for the data scientist
├── docs/
│   ├── architecture.md          # Full architecture decision record
│   └── data_dictionary.md       # Field-level data dictionary
├── tests/
│   └── test_cmip6_script.py     # Unit tests for Task 2 script
├── requirements.txt
└── README.md
```

---

## Task 1 – RAID Log Data Model

### Design Philosophy

The data model separates two concerns that are frequently conflated in practice:

**Operational layer (OLTP):** A normalised (3NF) PostgreSQL-compatible relational schema for concurrent data entry by project teams. Prioritises write integrity, audit trail, and referential consistency across the government project delivery hierarchy (Portfolio → Programme → Project → Work Package).

**Analytical layer (OLAP):** A star-schema dimensional model in Microsoft Fabric Warehouse (Delta Lake) for portfolio-level dashboards. Prioritises read performance, trend analysis, and SCD Type 2 history on project dimensions.

### RAID Item Types

| Type | Description | Key Extension Table |
|------|-------------|---------------------|
| **R – Risk** | Uncertain events that may threaten or benefit objectives (Teal Book Ch.20) | `risk_detail` – likelihood, impact, velocity, response category |
| **A – Assumption** | Expectations taken as true without full evidence; treated as risks if significant | `assumption_detail` – statement, impact-if-false, validation outcome |
| **I – Issue** | Risks that have materialised and require active management (Teal Book Ch.21) | *(base RAID_ITEM attributes sufficient)* |
| **D – Dependency** | Relationships between activities within and external to the project | `dependency_link` – inbound/outbound, owning team, delivery date |

### Technology Stack

| Layer | Technology |
|-------|-----------|
| Operational DB | Azure SQL Database (PostgreSQL-compatible) |
| Data Entry UI | Microsoft Power Apps canvas app |
| API | Azure API Management + Python FastAPI |
| Bulk Import | Azure Data Factory |
| Analytical Store | Microsoft Fabric Warehouse (Delta Lake) |
| Reporting | Power BI DirectLake semantic model |
| Governance | Azure Purview + Azure Policy |

---

## Task 2 – CMIP6 Consecutive Dry Days

### Quick Start

```bash
pip install -r requirements.txt
python scripts/cmip6_cdd_timeseries.py
```

The script will:
1. Connect anonymously to `s3://wbg-cckp` (public bucket, no credentials needed)
2. List available CMIP6 model/scenario directories under `cmip6-x0.25/cdd/`
3. Load the CDD timeseries for the configured scenario (default: `ssp245`, ensemble mean)
4. Print dataset metadata, compute a global-mean time-series, export to CSV, and save a plot

### Configuration

Edit the constants at the top of `scripts/cmip6_cdd_timeseries.py`:

```python
SCENARIO = "ssp245"       # ssp126 / ssp245 / ssp370 / ssp585
MODEL    = "ensemble-all" # or specific GCM, e.g. "access-cm2-r1i1p1f1"
VARIABLE = "cdd"          # cdd / pr / tas / rx1day / etc.
```

### Regional Subsetting (UK)

```python
ds_uk = ds.sel(lat=slice(49, 61), lon=slice(-8, 2))
```

---

## Requirements

See [`requirements.txt`](requirements.txt) for the full dependency list.

**Python 3.9+** required.

---

## References

- Government Project Delivery Function, *The Teal Book*, Chapter 3: Portfolios, Programmes and Projects
- Government Project Delivery Function, *The Teal Book*, Chapter 20: Risk Management
- HM Government, *Government Functional Standard GovS 002: Project Delivery*
- HM Treasury, *The Orange Book: Management of Risk – Principles and Concepts*
- Resulting Ltd, *RAID vs RAAIDD Log: Why assumptions and dependencies matter*
- World Bank CCKP, CMIP6 Climate Data on AWS: `s3://wbg-cckp`
