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
    device.operating_system as operating_system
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
final_tbl as (
  select
    session_id,
    timestamp_micros(start_ts) as session_start_time,
    date(timestamp_micros(start_ts)) as session_date,
    coalesce(nullif(src.source, '(data deleted)'), '(not available)') as source,
    coalesce(nullif(src.medium, '(data deleted)'), '(not available)') as medium,
    coalesce(nullif(src.campaign, '(data deleted)'), '(not available)') as campaign,
    if(landing_url is null, '(not available)',
       coalesce(regexp_extract(landing_url, r'https?://[^/]+(/[^?#]*)'), '/')
    ) as landing_page,
    device_category,
    coalesce(device_language, '(not available)') as device_language,
    operating_system,
    view_item,
    add_to_cart,
    begin_checkout,
    add_shipping_info,
    add_payment_info,
    purchase
  from sess
)
select
  f.session_id,
  f.session_date,
  f.session_start_time,
  f.source,
  f.medium,
  f.campaign,
  f.landing_page,
  f.device_category,
  f.device_language,
  f.operating_system,
  st.step_no,
  st.step_name,
  st.reached
from final_tbl as f
cross join unnest([
  struct(1 as step_no, '1. Oturum başlangıcı' as step_name, 1 as reached),
  struct(2, '2. Ürün inceleme', f.view_item),
  struct(3, '3. Sepete ekleme', f.add_to_cart),
  struct(4, '4. Sipariş başlatma', f.begin_checkout),
  struct(5, '5. Gönderi bilgisi', f.add_shipping_info),
  struct(6, '6. Ödeme bilgisi', f.add_payment_info),
  struct(7, '7. Satın alma', f.purchase)
]) as st;
