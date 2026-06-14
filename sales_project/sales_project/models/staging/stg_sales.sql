{{
    config(
        materialized='incremental',
        unique_key='order_id',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns'
    )
}}

with source_sales as (
    select
        order_id,
        order_date,
        customer_id,
        product_id,
        quantity,
        price,
        created_at
    from {{ source('raw', 'sales_raw') }}

    {% if is_incremental() %}
      -- Use >= rather than > so records sharing the latest timestamp are
      -- reconsidered. The merge unique_key keeps this rerun idempotent.
      where created_at >= (
          select coalesce(max(created_at), timestamp '1900-01-01')
          from {{ this }}
      )
    {% endif %}
),

cleaned as (
    select
        order_id,
        order_date,
        customer_id,
        product_id,
        quantity,
        price::numeric(12, 2) as unit_price,
        (quantity * price)::numeric(14, 2) as line_total,
        created_at,
        current_timestamp as dbt_loaded_at
    from source_sales
    where order_id is not null
      and order_date is not null
      and customer_id is not null
      and product_id is not null
      and quantity > 0
      and price >= 0
)

select * from cleaned
