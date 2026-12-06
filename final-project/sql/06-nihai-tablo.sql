with ev as (
  select
    concat(
      user_pseudo_id, '-',
      cast((select value.int_value
            from unnest(event_params)
            where key = 'ga_session_id') as string)
    ) as session_id,
    event_timestamp,
    event_name,
    (select value.string_value from unnest(event_params)
     where key = 'source') as source,
    (select value.string_value from unnest(event_params)
     where key = 'medium') as medium,
    (select value.string_value from unnest(event_params)
     where key = 'campaign') as campaign,
    (select value.string_value from unnest(event_params)
     where key = 'page_location') as page_location,
    device.category as device_category,
    device.language as device_language,
    device.operating_system as operating_system,
    ecommerce.transaction_id as transaction_id,
    ecommerce.purchase_revenue_in_usd as revenue
  from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  where _table_suffix between '20201101' and '20210131'
),
sess as (
  select
    session_id,
    min(event_timestamp) as start_ts,
    array_agg(
      if(source is not null and source != 'shop.googlemerchandisestore.com',
         struct(source, medium, campaign), null)
      ignore nulls
      order by event_timestamp
      limit 1
    )[safe_offset(0)] as src,
    array_agg(page_location ignore nulls
              order by event_timestamp
              limit 1)[safe_offset(0)] as landing_url,
    any_value(device_category) as device_category,
    any_value(device_language) as device_language,
    any_value(operating_system) as operating_system,
    max(if(event_name = 'view_item', 1, 0)) as view_item,
    max(if(event_name = 'add_to_cart', 1, 0)) as add_to_cart,
    max(if(event_name = 'begin_checkout', 1, 0)) as begin_checkout,
    max(if(event_name = 'add_shipping_info', 1, 0)) as add_shipping_info,
    max(if(event_name = 'add_payment_info', 1, 0)) as add_payment_info,
    max(if(event_name = 'purchase', 1, 0)) as purchase
  from ev
  group by session_id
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
final_tbl as (
  select
    s.session_id,
    timestamp_micros(s.start_ts) as session_start_time,
    date(timestamp_micros(s.start_ts)) as session_date,
    coalesce(nullif(s.src.source, '(data deleted)'), '(not available)') as source,
    coalesce(nullif(s.src.medium, '(data deleted)'), '(not available)') as medium,
    coalesce(nullif(s.src.campaign, '(data deleted)'), '(not available)') as campaign,
    if(s.landing_url is null, '(not available)',
       coalesce(regexp_extract(s.landing_url, r'https?://[^/]+(/[^?#]*)'), '/')
    ) as landing_page,
    s.device_category,
    coalesce(s.device_language, '(not available)') as device_language,
    s.operating_system,
    1 as session_start,
    s.view_item,
    s.add_to_cart,
    s.begin_checkout,
    s.add_shipping_info,
    s.add_payment_info,
    s.purchase,
    coalesce(o.orders, 0) as orders,
    coalesce(o.revenue, 0) as revenue
  from sess as s
  left join orders_sess as o
    on s.session_id = o.session_id
)
select *
from final_tbl;
