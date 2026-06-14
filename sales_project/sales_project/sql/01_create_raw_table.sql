create schema if not exists raw;

create table if not exists raw.sales_raw (
    order_id serial primary key,
    order_date date,
    customer_id int,
    product_id int,
    quantity int,
    price numeric(12, 2),
    created_at timestamp default now()
);

truncate table raw.sales_raw restart identity;

insert into raw.sales_raw
    (order_date, customer_id, product_id, quantity, price)
values
    ('2026-05-01', 101, 1, 2, 10.50),
    ('2026-05-01', 102, 2, 1, 25.00),
    ('2026-05-02', 103, 1, 3, 10.50);
