# BC Housing & Shelter Pressure Warehouse (`dbt` + PostgreSQL)

A production-structured **Analytics Engineering (`dbt-core` + `PostgreSQL 16`)** data warehouse modeling municipal homelessness counts, permanent vs. extreme-weather shelter bed deficits, and rental market pressure across **British Columbia's 5 Health Authorities**—with a dedicated operational mart for the **Fraser Valley (`Chilliwack, Abbotsford, Langley, Surrey`)**.

> **Data Notice:** Seed tables in `seeds/` use curated, illustrative BC Point-in-Time / CMHC benchmark figures for deterministic offline CI and portfolio demonstration. Swap `seeds/` with official BC Housing / CMHC CSV exports to run against live releases.

## Lineage DAG

```mermaid
flowchart LR
    S1["raw_bc_municipalities"] --> STG1["stg_bc_municipalities"]
    S2["raw_bc_homeless_counts"] --> STG2["stg_homeless_counts"]
    S3["raw_shelter_capacity"] --> STG3["stg_shelter_capacity"]
    S4["raw_cmhc_rental_vacancy"] --> STG4["stg_rental_vacancy"]

    STG3 --> SNAP["snap_shelter_capacity (SCD Type 2)"]

    STG1 --> INT["int_regional_housing_pressure (LAG, Rolling Avg, Ratios)"]
    STG2 --> INT
    STG3 --> INT
    STG4 --> INT

    INT --> M1["mart_health_authority_housing_kpis"]
    INT --> M2["mart_fraser_valley_shelter_gap"]
```

## Engineering Highlights
* **Layered Medallion Modeling:** Clean `raw` (seeds) → `staging` (deduplicated views) → `intermediate` (SQL window functions: `LAG()`, rolling 3-period averages, per-10k population rates) → `marts` (materialized BI tables).
* **SCD Type 2 Historical Snapshot:** `snapshots/snap_shelter_capacity.sql` tracks point-in-time shelter bed inventory updates.
* **Reusable DRY SQL Macros:** `safe_divide()` and `pct_change()` prevent division-by-zero bugs across marts.
* **Automated Data-Quality Contracts:** 20+ schema tests (`unique`, `not_null`, `accepted_values`, `relationships`) + 3 custom singular SQL tests enforcing non-negative bed counts, strict reporting-period boundaries (zero cross-period bleed), and capacity sanity bounds.
* **GitHub Actions CI:** Spins up an ephemeral `postgres:16-alpine` service container and executes `dbt build` + `dbt docs generate` on every push and pull request.

## Quickstart

```bash
# 1. Start local PostgreSQL 16 (port 5434)
make up

# 2. Create venv and install dbt-core + dbt-postgres
make install

# 3. Run seeds, models, snapshots, and all data-quality tests
make build

# 4. Generate interactive dbt lineage documentation
make docs
```

## Staged Release Roadmap (Unified Civic Analytics & AI Platform)

- [x] **v1.0 (Current):** Layered `dbt` + `PostgreSQL 16` medallion warehouse, SCD Type 2 snapshot, 34 data-quality tests, `ADR-0001`, and GitHub Actions CI.
- [ ] **v1.1 (Real BC Open Data):** Replace illustrative benchmark seeds with official **BC Housing Point-in-Time Homeless Count** + **CMHC Rental Market Survey** open datasets + automated reproducible fetch/normalization script.
- [ ] **v2.0 (Orchestration & Policy Simulator):** Add a **Prefect** refresh + statistical anomaly-detection DAG and a Python shelter-deficit forecasting + **Streamlit "What-If" Policy Simulator** (rent/supply scenario sliders per BC municipality & Health Authority).
- [ ] **v3.0 (Governed Text-to-SQL & Community Brief):** Add a read-only, SQL-guarded Text-to-SQL assistant over governed `dbt` marts + a non-technical community explainer for local Fraser Valley advocates and municipal planners.

## Architecture Decision Records
* [ADR-0001: Layered Medallion Warehouse Design & Data Quality Contracts](docs/adr/0001-medallion-warehouse-design.md)
