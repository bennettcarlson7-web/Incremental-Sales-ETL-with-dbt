-- This test returns rows only when the calculated line total is incorrect.
select *
from {{ ref('stg_sales') }}
where line_total <> round(quantity * unit_price, 2)
