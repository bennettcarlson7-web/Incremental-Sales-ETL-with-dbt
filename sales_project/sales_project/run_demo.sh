#!/usr/bin/env bash
set -euo pipefail

echo "Starting PostgreSQL..."
docker compose up -d postgres

echo "Running initial dbt build..."
docker compose run --rm dbt build --profiles-dir .

echo "Adding two new source rows..."
docker compose exec -T postgres psql \
  -U sales_user -d sales_warehouse \
  < sql/02_add_incremental_rows.sql

echo "Running dbt again to demonstrate the incremental load..."
docker compose run --rm dbt run --select stg_sales+ --profiles-dir .
docker compose run --rm dbt test --profiles-dir .

echo "Final warehouse output:"
docker compose exec -T postgres psql \
  -U sales_user -d sales_warehouse \
  -c "select * from analytics_marts.sales_summary order by order_date;"
