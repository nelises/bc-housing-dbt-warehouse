# Changelog

## 1.1.0 (2026-12-25)

| Change | Why |
| :--- | :--- |
| Inner joins became left joins with `not_null` tests | One missing rent row silently removed a city |
| Totals reconciled between staging and marts | Catches both lost and duplicated rows |
| Snapshot uses `check`, not `timestamp` | Corrections without a new `updated_at` were missed |
| Deficit is null when capacity is unknown | Postgres `greatest(null, 0)` is 0, which reads as "no shortage" |
| Added the `UNKNOWN` tier, which fails the build | Missing inputs fell through to the lowest tier |
| Added annualized growth | Gaps between counts are 3 years, then 2 |
| Regional growth is null when the set of cities changes size | It would measure coverage, not homelessness |
| Regional rents weighted by population | Langley counted as much as Surrey, which has four times the people |
| `unhoused_per_10k_pop` is now `unhoused_per_10k_2025_pop` | It divided 2020 counts by 2025 population without saying so |
| Tier cut-offs moved to project variables | They are policy choices and should be easy to find and review |
| Macro arguments are parenthesized | `safe_divide('a + b', 'c')` computed `a + b/c` |
| Contracts on marts; unit tests; one-row-per-city-per-year tests | The README claimed contracts, but none existed |
| Planted-fault checks in CI | Shows that the tests can fail |
| Shelter-capacity check is now a warning | Real counts can include people in hospital or detox |
| `make install` uses `requirements.txt` | It installed unpinned versions, unlike CI |
| `make build` no longer runs `deps \|\| true` | It hid errors, and there are no packages |
| Removed `order by` from marts | Tables do not keep an order |

**Breaking:** in the Health Authority mart, `avg_1br_rent_cad`, `avg_vacancy_rate_pct`, `tracked_population`, `regional_unhoused_per_10k` and `regional_unhoused_pct_change` were renamed or replaced.
