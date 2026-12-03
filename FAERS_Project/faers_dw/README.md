# FAERS Data Warehouse & Data Mining

A data warehouse and two data-mining studies on the FDA Adverse Event Reporting System (FAERS), 2024Q1–2025Q4.

| Part | What it does | Code |
|---|---|---|
| ETL + data warehouse | raw files → staging → normalised store (NDS) → SCD Type 2 drug mapping → star schema (DDS) → data-quality metrics + dbt tests | `load_staging.py`, `dbt/`, `run_all.py` |
| H1 (association mining) | drug–reaction safety signals with FP-Growth + PRR/ROR | `mining/h1_signal.ipynb` |
| H2 (classification) | predicts whether a report is serious (XGBoost + SHAP) | `mining/h2_serious.ipynb` |

Everything runs with **one command**: `run_pipeline.py` (ETL → H1 → H2).

---

## 1. Data

The raw data (≈ 2.4 GB unzipped) is not stored in this repository. Download it from Google Drive:

**[FAERS_DATA_LINK](https://drive.google.com/file/d/115-ke0YzQMD8HckqunghPmjkft2eHiEv/view?usp=share_link)** (file: `faers_data.zip`)

Unzip `faers_data.zip` in the project folder so that the files end up in `data/raw/`. Sub-folders are fine, because the loader searches all of `data/raw/` (file names are case-insensitive). Google Drive may warn that it cannot scan a large file for viruses; choose "Download anyway". Check that these files are there (unzipped `.txt` files):

```
data/raw/.../DEMO24Q1.txt ... DEMO25Q4.txt     (8 files)
data/raw/.../DRUG24Q1.txt ... DRUG25Q4.txt     (8 files)
data/raw/.../REAC24Q1.txt ... REAC25Q4.txt     (8 files)
data/raw/.../OUTC24Q1.txt ... OUTC25Q4.txt     (8 files)
data/raw/.../Products.txt                      (Drugs@FDA)
```

Where the data comes from (only needed if you want to refresh or replace it):

1. **FAERS quarterly data, ASCII format**, 2024Q1 to 2025Q4 (8 zip files):
   <https://fis.fda.gov/extensions/FPD-QDE-FAERS/FPD-QDE-FAERS.html>
2. **Drugs@FDA data files** (one zip): <https://www.fda.gov/drugs/drug-approvals-and-databases/drugsfda-data-files>

To use other years, change `YEARS` in `config.py` **and** `years` in `dbt/dbt_project.yml`.

---

## 2. Option A: Docker (recommended)

**Requirements:** Docker Desktop (or Docker Engine + Compose v2). Give Docker **at least 12 GB of memory**, because H2 holds 2.8 million reports in memory.
On Windows with the WSL 2 backend, set the memory in `%UserProfile%\.wslconfig`:

```
[wsl2]
memory=12GB
```

Then restart Docker Desktop.

```bash
# 1) build the image once (Python 3.13 + the pinned packages from requirements.txt)
docker compose build

# 2) run the whole project: ETL + H1 + H2
docker compose run --rm pipeline

# other useful commands
docker compose run --rm pipeline python run_all.py              # ETL only
docker compose run --rm pipeline python run_pipeline.py --skip-etl   # notebooks only
docker compose up jupyter       # JupyterLab at http://localhost:8888 (token: faers)
```

What the containers see:

| Host | Container | Use |
|---|---|---|
| `./data/raw` | `/app/data/raw` (read-only) | raw input files |
| `./mining` | `/app/mining` | notebooks and their results (written back to the host) |
| `./warehouse` | `/data/warehouse` | ETL results: the DuckDB warehouse `faers.duckdb` + `dq_metrics.csv` |

The folders `warehouse/` and `mining/output/` do not exist in a fresh copy: the pipeline creates them and fills them with the results.
Delete them to start from scratch.

---

## 3. Option B: local Python environment

```bash
# conda
conda env create -f environment.yml
conda activate faers

# or venv
python -m venv .venv
.venv\Scripts\activate            # Windows   (macOS/Linux: source .venv/bin/activate)
pip install -r requirements.txt

# register the notebook kernel used by the notebooks
python -m ipykernel install --user --name faers --display-name "Python (faers)"

# run everything
python run_pipeline.py
```

The warehouse is written to `faers.duckdb` and the data-quality metrics to `dq_metrics.csv`, both in the project folder.

---

## 4. What the pipeline does

`run_pipeline.py` runs these steps in order, stops at the first failure and prints the time of each step:

| Step | Command it runs | Result |
|---|---|---|
| 1. ETL | `python run_all.py` | `load_staging.py` → `dbt run nds` → `dbt snapshot` → `dbt run dds` (fact in chunks) → `dbt run dq` → `dbt test`; timings in `dq.etl_run_log`, metrics in `dq_metrics.csv` |
| 2. H1 | `jupyter nbconvert --execute --inplace h1_signal.ipynb` | `mining/output/h1_*.csv` |
| 3. H2 | `jupyter nbconvert --execute --inplace h2_serious.ipynb` | `mining/output/h2_*.csv`, `h2_xgb_model.json` |
| 4. Figures | `python export_figures.py` | every chart of both notebooks as PNG in `mining/output/figures/` (e.g. `h2_04_b1-1-loss-curve.png`) |

After running a notebook by hand in Jupyter, save it and run `python export_figures.py` to refresh the PNG files.

Expected outputs and run times on a 16-core laptop (16 GB RAM):

| Step | Time | Main outputs |
|---|---|---|
| ETL | ≈ 1.5 min | 2,831,773 reports; 9,027,241 fact rows; dbt test results printed at the end |
| H1 | ≈ 15 min | 146,290 signals, 11,878 clinical rules (`h1_clinical_rules.csv`) |
| H2 | ≈ 30 min or more (longer when memory is short) | 5-fold CV ROC-AUC ≈ 0.941 (`h2_model_comparison.csv`), 37 triage rules |

**Quick test run:** set `SAMPLE_FRAC = 0.05` in Step 0 of `h2_serious.ipynb` to run H2 on 5% of the reports in a few minutes.

Results are reproducible: every random step uses seed `42`, and package versions are pinned in `requirements.txt`.

---

## 5. Project layout

```
config.py              settings (years, paths, number of fact chunks)
load_staging.py        raw files -> staging schema
run_all.py             ETL: staging + dbt models, snapshot, data quality, tests
run_pipeline.py        whole project: ETL + H1 + H2 + figure export
export_figures.py      charts of the executed notebooks -> mining/output/figures/*.png
dbt/                   dbt project (models nds/, dds/, dq/; snapshots/; macros/; tests/)
mining/                h1_signal.ipynb, h2_serious.ipynb, output/ (CSV, model, figures/)
report/                project report (Word)
Dockerfile, docker-compose.yml, requirements.txt, environment.yml
```

## 6. Troubleshooting

| Problem | Fix |
|---|---|
| `No DEMO files found in .../data/raw` | the FAERS files are missing from `data/raw/` or are still zipped (they must be unzipped `.txt` files) |
| H2 is killed or very slow | give Docker / the machine more memory (≥ 12 GB), or use `SAMPLE_FRAC` |
| `No such kernel named faers` (local run) | run the `ipykernel install` command from Option B |
| the database is locked | close notebooks or other programs that have `faers.duckdb` open |
