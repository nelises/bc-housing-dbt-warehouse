# ADR-0002: Fail Loudly, and Test the Tests

* **Status:** Accepted
* **Date:** 2026-12-25
* **Owner:** Nicole Shantz

## Context

All 46 checks passed in v1.0. Deleting one rent row then removed Chilliwack's 473 people from the 2025 results, and all 46 still passed. Separately, a corrected bed count was never recorded by the snapshot. Passing tests had shown only that good data passes.

## Decision

1. **Left-join everything to the count**, and put `not_null` tests on the joined columns.
2. **Reconcile totals.** People in staging must equal people in the mart, which catches rows lost and rows duplicated.
3. **Snapshot with `strategy='check'`** on the bed columns.
4. **Plant faults in CI.** `scripts/verify_gates.py` breaks the data six ways, requires the *expected* test to fail each time, and confirms that the snapshot records a correction.
5. **Enforce contracts on marts only.** Dashboards read those; inner layers stay free to change.

## Alternatives considered

* **Inner joins plus a row-count test.** Rejected: it says something is missing, not what.
* **`strategy='timestamp'`.** Cheaper on large tables, but it trusts the publisher to update a date. This table has 24 rows.
* **`dbt_utils` and `dbt_expectations`.** Useful packages, but the project needed one small test, so it has no package dependencies.
* **Invent yearly populations** for true annual rates. Rejected: made-up inputs would look like precision. The column is named for its fixed 2025 base instead.

## Consequences

* A missing source row now stops the build. That is intended, though real releases may need an agreed grace period.
* CI takes about 20 seconds longer.
* Several mart columns were renamed. See the changelog.
