# run_pipeline.py - the whole project in one command, timed step by step
#   1. run_all.py               ETL: raw files -> staging -> NDS -> SCD2 -> DDS -> DQ -> dbt tests
#   2. mining/h1_signal.ipynb   H1: FP-Growth + PRR/ROR signal detection
#   3. mining/h2_serious.ipynb  H2: XGBoost seriousness classifier + SHAP
#   4. export_figures.py        charts of both notebooks -> mining/output/figures/*.png
# The notebooks run headless; their outputs are saved in the notebooks and in mining/output/.
# Usage:  python run_pipeline.py              everything
#         python run_pipeline.py --skip-etl   only the notebooks (warehouse already built)
import argparse
import subprocess
import sys
import time

import config

NOTEBOOKS = ["h1_signal.ipynb", "h2_serious.ipynb"]


def run_step(name, command, cwd, timings):
    print(f"\n========== {name} ==========", flush=True)
    t0 = time.time()
    result = subprocess.run(command, cwd=cwd)
    timings.append((name, round(time.time() - t0, 1)))
    print(f"---------- {name}: {timings[-1][1]} s (exit {result.returncode})", flush=True)
    return result.returncode == 0


def main():
    parser = argparse.ArgumentParser(description="Run the FAERS ETL and both mining notebooks.")
    parser.add_argument("--skip-etl", action="store_true", help="skip run_all.py (warehouse already built)")
    args = parser.parse_args()

    timings, ok = [], True
    if not args.skip_etl:
        ok = run_step("etl (run_all.py)", [sys.executable, "run_all.py"], config.PROJECT_DIR, timings)

    # the notebooks save their results here; a fresh copy of the project may not have the folder yet
    (config.PROJECT_DIR / "mining" / "output").mkdir(parents=True, exist_ok=True)
    for nb in NOTEBOOKS:
        if not ok:
            break
        # --inplace keeps the outputs in the notebook; timeout=-1 = no time limit for long cells
        ok = run_step(nb, [sys.executable, "-m", "jupyter", "nbconvert", "--to", "notebook", "--execute", "--inplace",
                           "--ExecutePreprocessor.timeout=-1", nb],
                      config.PROJECT_DIR / "mining", timings)

    # save the charts of the executed notebooks as PNG files in mining/output/figures/
    if ok:
        ok = run_step("export figures", [sys.executable, "export_figures.py"], config.PROJECT_DIR, timings)

    print("\n--- Time per step ---")
    for step, sec in timings:
        print(f"  {step:<24}{sec:>9.1f} s")
    print(f"  {'TOTAL':<24}{sum(s for _, s in timings):>9.1f} s")
    if not ok:
        sys.exit("A step failed - see the output above.")
    print("\nPipeline finished. Results: mining/output/ (CSV, model, figures/) and the executed notebooks in mining/.")


if __name__ == "__main__":
    main()
