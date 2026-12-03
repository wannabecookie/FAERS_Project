# config.py - one place for all settings
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent
RAW_DIR = PROJECT_DIR / "data" / "raw"          # put the downloaded FAERS + Drugs@FDA files here
DB_PATH = PROJECT_DIR / "faers.duckdb"          # the single DuckDB file
DBT_DIR = PROJECT_DIR / "dbt"

YEARS = [2024, 2025]                            # years to load
QUARTERS = [1, 2, 3, 4]
FACT_CHUNKS = 1                                 # 1 = build the fact table in one go; 4 = in four parts
