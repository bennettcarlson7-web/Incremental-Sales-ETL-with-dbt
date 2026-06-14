-- Compare the mart total with the staging total. Any returned row fails the test.
with staging_total as (
    select sum(line_total)::numeric(16, 2) as amount
    from {{ ref('stg_sales') }}
),
summary_total as (
    select sum(total_revenue)::numeric(16, 2) as amount
    from {{ ref('sales_summary') }}
)
select
    staging_total.amount as staging_amount,
    summary_total.amount as summary_amount
from staging_total
cross join summary_total
where staging_total.amount <> summary_total.amount
