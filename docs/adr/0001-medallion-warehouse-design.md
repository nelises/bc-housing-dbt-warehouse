# ADR-0001: Layered Medallion Warehouse Design & Data Quality Contracts

* **Status:** Accepted, amended by [ADR-0002](0002-fail-loudly-and-test-the-tests.md)
* **Date:** 2026-12-21
* **Owner:** Nicole Shantz

## Context

Regional housing and public-health reporting in British Columbia spans fragmented municipal counts, seasonal shelter-capacity inventories, and rental market surveys. Analysts frequently duplicate ad-hoc SQL joins in BI tools, causing inconsistent denominator definitions (e.g., permanent beds vs. seasonal extreme-weather beds) and silent cross-period data bleed.

## Decision

1. **Three-Layer `dbt` Architecture on PostgreSQL 16:**
   * **`staging` (views):** Enforces strict type casting, trimming, and deterministic `ROW_NUMBER()` deduplication per `(municipality_id, report_year)`.
   * **`intermediate` (views):** Centralizes joins and SQL window functions (`LAG()`, rolling 3-period averages, per-10k population rates) using reusable DRY macros (`safe_divide`, `pct_change`).
   * **`marts` (materialized tables):** Exposes governed, BI-ready tables (`mart_health_authority_housing_kpis`, `mart_fraser_valley_shelter_gap`) designed for Power BI / self-serve analytics.
2. **SCD Type 2 Historical Tracking (`snapshots/snap_shelter_capacity.sql`):**
   * Captures point-in-time changes in permanent and extreme-weather shelter bed counts so retrospective policy audits remain reproducible.
3. **Automated Data-Quality Gate in CI:**
   * Every pull request runs `dbt build` against an ephemeral `postgres:16-alpine` container, enforcing referential integrity (`relationships`), valid BC Health Authority enumerations (`accepted_values`), and singular SQL boundary tests (`assert_valid_reporting_period_boundaries`, `assert_no_negative_bed_counts`, `assert_sheltered_not_exceeding_seasonal_capacity`).

## Consequences

* **Positive:** Single source of truth for KPI definitions, zero division-by-zero failures, automated regression protection on every SQL change, and auto-generated lineage documentation via `dbt docs`.
* **Trade-offs:** Seed CSVs currently contain curated illustrative BC Housing/CMHC benchmark datasets for reproducible offline CI; production ingestion would swap `ref('raw_*')` for `source()` tables loaded from official BC Open Data / CMHC APIs.
