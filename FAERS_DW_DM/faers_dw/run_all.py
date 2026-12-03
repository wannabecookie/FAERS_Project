# run_all.py - runs the whole pipeline and times every step
#   1. load_staging.py      raw files -> staging
#   2. dbt run  nds         clean + drug-name matching
#   3. dbt snapshot         SCD2 history of the drug-name mapping
#   4. dbt run  dds         dimensions, then the fact table (in chunks)
#   5. dbt run  dq          quality metrics
#   6. dbt test
# Usage:  python run_all.py
import subprocess
import sys
import time
from datetime import datetime, timedelta, timezone

import duckdb

import config

# run dbt through the same Python that runs this script (no need for dbt.exe to be on PATH)
DBT = [sys.executable, "-m", "dbt.cli.main"]


def dbt_steps(run_ts):
    v = f"{{run_ts: '{run_ts}'}}"
    steps = [
        ("dbt_nds", ["run", "--select", "nds", "--vars", v]),
        ("dbt_snapshot", ["snapshot", "--vars", v]),
        ("dbt_dds", ["run", "--select", "dds", "--exclude", "fact_adverse_event", "--vars", v]),
    ]
    for k in range(config.FACT_CHUNKS):          # chunk 0 recreates the fact, the others append
        cv = f"{{run_ts: '{run_ts}', fact_chunk: {k}, fact_chunks: {config.FACT_CHUNKS}}}"
        args = ["run", "--select", "fact_adverse_event", "--vars", cv]
        if k == 0:
            args.append("--full-refresh")
        steps.append((f"dbt_fact_{k + 1}of{config.FACT_CHUNKS}", args))
    steps += [("dbt_dq", ["run", "--select", "dq", "--vars", v]), ("dbt_test", ["test"])]
    return steps


def run_step(name, command, cwd, timings):
    print(f"\n========== {name} ==========", flush=True)
    t0 = time.time()
    result = subprocess.run(command, cwd=cwd)
    timings.append((name, round(time.time() - t0, 1)))
    print(f"---------- {name}: {timings[-1][1]} s (exit {result.returncode})", flush=True)
    return result.returncode == 0


def main():
    timings, tests_ok = [], True
    run_ts = (datetime.now(timezone.utc) + timedelta(hours=7)).strftime("%Y-%m-%d %H:%M:%S")  # Thai time
    print(f"Years: {config.YEARS}   run_ts: {run_ts}")

    ok = run_step("load_staging", [sys.executable, "load_staging.py"], config.PROJECT_DIR, timings)
    for name, args in dbt_steps(run_ts):
        if not ok:
            break
        step_ok = run_step(name, [*DBT, *args, "--profiles-dir", "."], config.DBT_DIR, timings)
        if name == "dbt_test":
            tests_ok = step_ok            # a failed test does not stop the run
        else:
            ok = step_ok

    con = duckdb.connect(str(config.DB_PATH))
    con.execute("create schema if not exists dq")
    con.execute("create or replace table dq.etl_run_log (step varchar, seconds double)")
    con.executemany("insert into dq.etl_run_log values (?, ?)", timings)
    if not ok:
        sys.exit("A step failed - see the output above.")

    csv = (config.PROJECT_DIR / "dq_metrics.csv").as_posix()
    con.execute(f"copy (select * from dq.dq_metrics order by step, table_name, metric, column_name) "
                f"to '{csv}' (header, delimiter ',')")
    print("\n--- Rows per table ---")
    con.sql("select step, table_name, cast(value as bigint) as rows from dq.dq_metrics "
            "where metric='row_count' order by 1, 2").show(max_rows=50)
    print("--- Time per step ---")
    for s, sec in timings:
        print(f"  {s:<16}{sec:>8.1f} s")
    print(f"  {'TOTAL':<16}{sum(x for _, x in timings):>8.1f} s")
    print("\nAll dbt tests passed." if tests_ok else "\nSOME dbt TESTS FAILED.")
    con.close()


if __name__ == "__main__":
    main()
