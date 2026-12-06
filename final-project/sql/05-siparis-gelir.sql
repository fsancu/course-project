with ev as (
  select
    concat(
      user_pseudo_id, '-',
      cast((select value.int_value
            from unnest(event_params)
            where key = 'ga_session_id') as string)
    ) as session_id,
    event_name,
    ecommerce.transaction_id as transaction_id,
    ecommerce.purchase_revenue_in_usd as revenue
  from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  where _table_suffix between '20201101' and '20210131'
),
unique_orders as (
  select
    session_id,
    transaction_id,
    max(revenue) as revenue
  from ev
  where event_name = 'purchase'
  group by session_id, transaction_id
),
orders_sess as (
  select
    session_id,
    count(*) as orders,
    sum(revenue) as revenue
  from unique_orders
  group by session_id
),
sess as (
  select
    s.session_id,
    coalesce(o.orders, 0) as orders,
    coalesce(o.revenue, 0) as revenue
  from (select distinct session_id from ev) as s
  left join orders_sess as o
    on s.session_id = o.session_id
)
select *
from sess;
