# Incremental Sales ETL with dbt

This project loads raw PostgreSQL sales transactions into an incremental dbt staging model and rebuilds a daily aggregate mart.

## Architecture

```text
raw.sales_raw
      │
      ▼
analytics_staging.stg_sales  (incremental merge)
      │
      ▼
analytics_marts.sales_summary (daily aggregate table)
```

## Project layout

```text
sales_project/
├── dbt_project.yml
├── profiles.yml
├── docker-compose.yml
├── requirements.txt
├── run_demo.sh
├── macros/
├── models/
│   ├── sources.yml
│   ├── staging/
│   │   ├── stg_sales.sql
│   │   └── schema.yml
│   └── marts/
│       ├── sales_summary.sql
│       └── schema.yml
├── sql/
│   ├── 01_create_raw_table.sql
│   ├── 02_add_incremental_rows.sql
│   └── 03_validation_queries.sql
└── tests/
```

## Fastest run: Docker

Requirements: Docker Desktop with Docker Compose.

```bash
chmod +x run_demo.sh
./run_demo.sh
```

The script starts PostgreSQL, runs the initial dbt build, inserts two more transactions, reruns the incremental model, executes tests, and prints the final summary.

### Manual Docker commands

```bash
docker compose up -d postgres
docker compose run --rm dbt debug --profiles-dir .
docker compose run --rm dbt build --profiles-dir .
```

Add new source records and rerun:

```bash
docker compose exec -T postgres psql \
  -U sales_user -d sales_warehouse \
  < sql/02_add_incremental_rows.sql

docker compose run --rm dbt run --select stg_sales+ --profiles-dir .
docker compose run --rm dbt test --profiles-dir .
```

Generate and serve documentation and lineage:

```bash
docker compose run --rm --service-ports dbt docs generate --profiles-dir .
docker compose run --rm --service-ports --entrypoint dbt -p 8080:8080 dbt \
  docs serve --profiles-dir . --host 0.0.0.0 --port 8080
```

Then open `http://localhost:8080` and select the lineage icon.

## Local dbt setup without Docker

Create PostgreSQL database/user credentials matching `profiles.yml`, then run:

```bash
python -m venv .venv
source .venv/bin/activate       # Windows: .venv\Scripts\activate
pip install -r requirements.txt

psql -U sales_user -d sales_warehouse -f sql/01_create_raw_table.sql

dbt debug --profiles-dir .
dbt build --profiles-dir .
```

## Incremental behavior

`stg_sales` is configured with:

- `materialized='incremental'`
- `incremental_strategy='merge'`
- `unique_key='order_id'`
- a `created_at` watermark
- `on_schema_change='sync_all_columns'`

On the first run, all source rows are loaded. On later runs, dbt only selects records at or after the maximum loaded `created_at` value and merges them by `order_id`. This handles timestamp ties without creating duplicates.

To rebuild everything:

```bash
dbt run --full-refresh --profiles-dir .
```

## Expected aggregate results

After the initial three rows:

| order_date | order_count | unique_customers | units_sold | total_revenue |
|---|---:|---:|---:|---:|
| 2026-05-01 | 2 | 2 | 3 | 46.00 |
| 2026-05-02 | 1 | 1 | 3 | 31.50 |

After loading the two incremental rows:

| order_date | order_count | unique_customers | units_sold | total_revenue |
|---|---:|---:|---:|---:|
| 2026-05-01 | 2 | 2 | 3 | 46.00 |
| 2026-05-02 | 2 | 2 | 5 | 61.50 |
| 2026-05-03 | 1 | 1 | 1 | 25.00 |

## Tests

The project includes tests for:

- source and model primary-key uniqueness
- required fields
- positive quantities and counts
- non-negative prices and revenue
- line-total calculation correctness
- agreement between staging revenue and mart revenue

Run all models and tests with:

```bash
dbt build --profiles-dir .
```

## Stretch goals

Good next improvements are snapshots for mutable orders, source freshness checks, late-arriving-data windows, incremental daily partitions, product/customer dimensions, and CI with `dbt build --select state:modified+`.
