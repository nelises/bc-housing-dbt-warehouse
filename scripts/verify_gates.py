"""Prove the data-quality gates work by breaking the data on purpose.

A green build only shows that good data passes. This script plants one known
fault at a time in an isolated schema and checks that `dbt build` goes red, then
checks that the SCD Type 2 snapshot really records a changed bed count.

Each scenario has its own schemas, so scenarios run in parallel and never touch
your `analytics` or `snapshots` schemas. They are dropped at the end.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path

import psycopg2

ROOT = Path(__file__).resolve().parent.parent
DBT = shutil.which("dbt", path=f"{Path(sys.executable).parent}{os.pathsep}{os.environ['PATH']}")
LAYERS = ("raw", "staging", "intermediate", "marts", "snap")


@dataclass(frozen=True)
class Fault:
    name: str
    sql: str
    expected_test: str  # The build must fail because of THIS check, not by accident.


FAULTS = [
    Fault(
        "missing_rent_row",
        "delete from {raw}.raw_cmhc_rental_vacancy where rental_id = 'RN-2025-CHW'",
        "not_null_int_regional_housing_pressure_avg_1br_rent_cad",
    ),
    Fault(
        "missing_shelter_row",
        "delete from {raw}.raw_shelter_capacity where shelter_record_id = 'SH-2025-CHW'",
        "not_null_int_regional_housing_pressure_permanent_shelter_beds",
    ),
    Fault(
        "duplicate_shelter_row",
        "insert into {raw}.raw_shelter_capacity select 'SH-DUP', municipality_id, report_year,"
        " permanent_shelter_beds, winter_extreme_weather_beds, updated_at"
        " from {raw}.raw_shelter_capacity where shelter_record_id = 'SH-2025-CHW'",
        "unique_grain_stg_shelter_capacity",
    ),
    Fault(
        "negative_count",
        "update {raw}.raw_bc_homeless_counts set unsheltered_count = -5"
        " where count_id = 'HC-2025-CHW'",
        "assert_no_negative_bed_counts",
    ),
    Fault(
        "period_in_wrong_year",
        "update {raw}.raw_bc_homeless_counts set period_end = '2026-01-05'"
        " where count_id = 'HC-2025-CHW'",
        "assert_valid_reporting_period_boundaries",
    ),
    Fault(
        "unknown_municipality",
        "update {raw}.raw_bc_homeless_counts set municipality_id = 'BC-XXX'"
        " where count_id = 'HC-2025-CHW'",
        "relationships_stg_homeless_counts",
    ),
]


def execute(sql: str) -> list[tuple]:
    conn = psycopg2.connect(
        host=os.getenv("DBT_PG_HOST", "127.0.0.1"),
        port=os.getenv("DBT_PG_PORT", "5434"),
        user=os.getenv("DBT_PG_USER", "dbt_user"),
        password=os.getenv("DBT_PG_PASSWORD", "dbt_dev_only"),
        dbname=os.getenv("DBT_PG_DBNAME", "bc_housing_dw"),
    )
    try:
        with conn, conn.cursor() as cur:
            cur.execute(sql)
            return cur.fetchall() if cur.description else []
    finally:
        conn.close()


def dbt(schema: str, workdir: str, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [
            DBT, "--no-use-colors", *args,
            "--vars", f"{{snapshot_schema: {schema}_snap}}",
            "--target-path", f"{workdir}/target", "--log-path", f"{workdir}/logs",
        ],
        cwd=ROOT,
        env={**os.environ, "DBT_PG_SCHEMA": schema, "DBT_PROFILES_DIR": str(ROOT)},
        capture_output=True,
        text=True,
    )


def drop(schema: str) -> None:
    for layer in LAYERS:
        execute(f"drop schema if exists {schema}_{layer} cascade")


def check_fault(fault: Fault) -> tuple[str, bool, str]:
    schema = f"gate_{fault.name}"
    drop(schema)
    try:
        with tempfile.TemporaryDirectory() as tmp:
            seeded = dbt(schema, tmp, "seed")
            if seeded.returncode:
                return fault.name, False, f"seed failed:\n{seeded.stdout[-800:]}"
            execute(fault.sql.format(raw=f"{schema}_raw"))
            # Exclude seeds, or dbt would reload the clean CSVs over the fault.
            result = dbt(schema, tmp, "build", "--exclude", "resource_type:seed")
        failed = [ln for ln in result.stdout.splitlines() if " FAIL " in ln or " ERROR " in ln]
        caught = result.returncode != 0 and any(fault.expected_test in ln for ln in failed)
        detail = f"caught by {fault.expected_test}" if caught else f"NOT CAUGHT. Failures: {failed}"
        return fault.name, caught, detail
    finally:
        drop(schema)


def check_snapshot() -> tuple[str, bool, str]:
    """Correct a bed count WITHOUT bumping updated_at; expect a new version."""
    name, schema = "scd2_records_correction", "gate_scd2"
    drop(schema)
    try:
        with tempfile.TemporaryDirectory() as tmp:
            first = dbt(schema, tmp, "build")
            execute(
                f"update {schema}_raw.raw_shelter_capacity set permanent_shelter_beds = 999"
                " where shelter_record_id = 'SH-2025-CHW'"
            )
            second = dbt(schema, tmp, "snapshot")
        if first.returncode or second.returncode:
            return name, False, (first.stdout + second.stdout)[-800:]
        rows = execute(
            f"select permanent_shelter_beds, dbt_valid_to is null from {schema}_snap"
            ".snap_shelter_capacity where shelter_record_id = 'SH-2025-CHW' order by dbt_valid_from"
        )
        return name, rows == [(240, False), (999, True)], f"versions (beds, is_current): {rows}"
    finally:
        drop(schema)


def main() -> int:
    if DBT is None:
        sys.exit("dbt not found; run `make install` first")
    with ThreadPoolExecutor(max_workers=4) as pool:
        jobs = [pool.submit(check_fault, f) for f in FAULTS] + [pool.submit(check_snapshot)]
        results = [job.result() for job in jobs]
    for name, ok, detail in results:
        print(f"{'PASS' if ok else 'FAIL'}  {name:<26} {detail}")
    return 0 if all(ok for _, ok, _ in results) else 1


if __name__ == "__main__":
    sys.exit(main())
