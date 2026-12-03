# Reproducible environment for the FAERS data warehouse + data mining project
#   docker compose build              build the image (Python 3.13 + pinned packages)
#   docker compose run --rm pipeline  run the whole project (ETL + H1 + H2)
FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# libgomp1 = OpenMP runtime that XGBoost needs
RUN apt-get update \
 && apt-get install -y --no-install-recommends libgomp1 \
 && rm -rf /var/lib/apt/lists/*

# packages first, so code changes do not reinstall them
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt \
 && python -m ipykernel install --name faers --display-name "Python (faers)"

COPY . .

# the ETL results are written to /data/warehouse (docker-compose maps it to ./warehouse on the host);
# the code keeps using faers.duckdb and dq_metrics.csv in the project folder, which point there
RUN mkdir -p /data/warehouse mining/output \
 && ln -sf /data/warehouse/faers.duckdb /app/faers.duckdb \
 && ln -sf /data/warehouse/dq_metrics.csv /app/dq_metrics.csv

CMD ["python", "run_pipeline.py"]
