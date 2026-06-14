select * from analytics_staging.stg_sales order by order_id;
select * from analytics_marts.sales_summary order by order_date;

select
    count(*) as staged_orders,
    sum(line_total) as staged_revenue
from analytics_staging.stg_sales;
