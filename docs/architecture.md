# Architecture Decision Record – RAID Log Data Platform

**Project:** DEFRA DA4D Portfolio RAID Log Platform  
**Date:** March 2025  
**Status:** Proposed

---

## Context

DEFRA's executive board requires portfolio-level risk-management dashboards fed by RAID log data from all projects across the organisation. The current state is a collection of individual project spreadsheets with no standard schema, no cross-project aggregation, and no audit trail.

The data must support two distinct use cases:

1. **Data collection** – project teams (potentially 50+ projects) recording and updating RAID items daily, concurrently
2. **Portfolio analytics** – programme directors and the executive board querying aggregated risk trends, open dependency counts, and RAG status distributions across financial quarters

---

## Decision

Implement a **two-layer data architecture** with an ELT pipeline bridging them:

```
Project Teams
    │  (Power Apps / REST API)
    ▼
┌─────────────────────────────────────┐
│  LAYER 1: OLTP (Azure SQL Database) │  ← Collection
│  Normalised 3NF schema              │
│  RAID_ITEM, RAID_UPDATE, etc.       │
└──────────────┬──────────────────────┘
               │  Azure Data Factory (daily ELT)
               ▼
┌────────────────────────────────────────────────────┐
│  LAYER 2: Lakehouse (Microsoft Fabric / Delta Lake) │  ← Analysis
│  Bronze → Silver → Gold medallion architecture      │
│  Star schema: FACT_RAID_SNAPSHOT + dimensions       │
└──────────────┬─────────────────────────────────────┘
               │  Power BI DirectLake
               ▼
          Executive Dashboards
```

---

## Rationale

### Why not a single model for both?

A normalised OLTP schema requires many runtime joins for analytical queries and performs poorly at portfolio scale (50+ projects × hundreds of RAID items × months of history). A columnar OLAP schema is inefficient for transactional writes and cannot enforce OLTP-grade referential integrity.

The two-layer approach is the industry standard (used in DEFRA's existing Azure estate) and is explicitly recommended for government project delivery reporting where real-time operational data must coexist with historical trend analysis.

### Why Azure SQL Database for OLTP?

- DEFRA is an Azure tenant; Azure SQL Database (PostgreSQL-compatible) is already within the approved service catalogue
- Supports Azure AD authentication and row-level security aligned to DEFRA's existing identity management
- Point-in-time restore and geo-redundancy satisfy NHS-equivalent data resilience standards
- Column encryption for personal data (staff names, emails) satisfies UK GDPR requirements

### Why Microsoft Fabric Warehouse for OLAP?

- Direct integration with Power BI via DirectLake mode – sub-second dashboard queries without data movement
- Delta Lake format provides ACID transactions, time-travel, and schema enforcement on the analytical layer
- Fabric's unified platform (pipelines, warehouse, semantic model) reduces operational overhead vs. separate Synapse + Power BI
- Already part of DEFRA's Microsoft 365 Enterprise Agreement

### Why the RAAIDD extension?

Standard RAID logs frequently lose decisions and assumptions to informal communications. The RAAIDD extension (tracking Actions and Decisions explicitly) addresses the common failure mode where governance decisions are undocumented and assumptions remain unvalidated until they cause issues. This is directly supported by the Teal Book's requirement to document risk causes, and the guidance that significant assumptions should be treated as risks (Chapter 20.6.3.4).

---

## Consequences

| Benefit | Trade-off |
|---------|-----------|
| Clean separation of concerns – each layer optimised for its workload | Additional complexity: two schemas to maintain |
| Full audit trail via RAID_UPDATE event log | ELT pipeline adds daily latency (near real-time analytics would require CDC/streaming) |
| SCD Type 2 on DIM_PROJECT enables historical trend analysis | Slightly larger storage footprint in the analytical layer |
| Power Apps front-end requires no bespoke development | Power Apps licensing cost per user (covered under M365 E3) |

---

## Alternatives Considered

| Option | Rejected because |
|--------|-----------------|
| Single PostgreSQL schema for both use cases | Cannot serve both high-concurrency writes and full-table analytical scans efficiently |
| SharePoint lists as data store | No referential integrity, poor aggregation performance, no audit trail |
| Commercial RAID tool (e.g. Risk Hive, Cora Systems) | No access to raw data model; cannot integrate with DEFRA's Azure analytical estate |
| Azure Synapse Analytics (instead of Fabric) | Fabric is the strategic successor; Synapse is in maintenance mode as of 2024 |
