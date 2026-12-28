# BC Housing & Shelter Pressure Warehouse

A dbt + PostgreSQL 16 warehouse that joins homelessness counts, shelter beds and rents for eight BC municipalities, and reports where shelter pressure is highest. It has a dedicated table for the Fraser Valley.

Its focus is trust: **the tests are themselves tested** by breaking the data on purpose and checking that the build fails.

> **The data is illustrative.** Seed values are plausible placeholders, not official figures. Do not quote them as facts about any city.

## Lineage

```mermaid
flowchart LR
    S1["raw_bc_municipalities"] --> STG1["stg_bc_municipalities"]
    S2["raw_bc_homeless_counts"] --> STG2["stg_homeless_counts"]
    S3["raw_shelter_capacity"] --> STG3["stg_shelter_capacity"]
    S4["raw_cmhc_rental_vacancy"] --> STG4["stg_rental_vacancy"]

    STG3 --> SNAP["snap_shelter_capacity (SCD Type 2)"]

    STG1 --> INT["int_regional_housing_pressure (one row per city per count year)"]
    STG2 --> INT
    STG3 --> INT
    STG4 --> INT

    INT --> M1["mart_health_authority_housing_kpis"]
    INT --> M2["mart_fraser_valley_shelter_gap"]
```

## What it does well

- **No silent data loss.** The count is the base table and other sources are left-joined, so a missing row fails the build instead of dropping a city.
- **Fair comparisons over time.** Counts are 2 to 3 years apart, so growth is also given per year. Surrey's 64.6% rise from 2020 to 2023 is 18.1% a year.
- **History that catches corrections.** The SCD Type 2 snapshot compares the bed numbers themselves, not a timestamp someone may forget to update.
- **Contracts.** The build fails if a mart's columns or types change without its schema file changing.
- **Three kinds of checks:** 39 data tests, 4 unit tests of the SQL logic, and 7 planted-fault checks.

## Run it

```bash
make install        # dbt and the Postgres adapter
make up             # Postgres on port 5434
make build          # load, transform, test
make verify-gates   # plant 7 faults in throwaway schemas; each must be caught
make docs           # browsable lineage and column docs
```

## Known limitations

- Placeholder data. Loading official releases is the next step.
- Four of the five Health Authorities are represented by one city, so those rows are not authority-wide totals. Check `municipalities_tracked`.
- Rates per 10,000 use the 2025 population for every year, and the column name says so.
- Regional rents are weighted by population because rental-unit counts are not loaded.
- Pressure-tier cut-offs are my own, set in `dbt_project.yml`. They are not a published standard.

## Roadmap

- [x] **v1.1** Fault-tested quality gates, contracts, unit tests, annualized trends
- [ ] **v1.2** Official count and CMHC rental data, with a repeatable download script
- [ ] **v2.0** Scheduled refresh and anomaly alerts

## Design records

- [ADR-0001: Layered warehouse design](docs/adr/0001-medallion-warehouse-design.md)
- [ADR-0002: Fail loudly, and test the tests](docs/adr/0002-fail-loudly-and-test-the-tests.md)
- [Changelog](CHANGELOG.md)
