{{ config(materialized='table') }}

select
    order_date,
    count(*) as order_count,
    count(distinct customer_id) as unique_customers,
    sum(quantity) as units_sold,
    sum(line_total)::numeric(16, 2) as total_revenue,
    avg(line_total)::numeric(16, 2) as average_order_value,
    max(dbt_loaded_at) as last_refreshed_at
from {{ ref('stg_sales') }}
group by order_date
