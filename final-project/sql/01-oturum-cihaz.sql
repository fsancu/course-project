with events as (
  select
    concat(
      user_pseudo_id, '-',
      cast((select value.int_value
            from unnest(event_params)
            where key = 'ga_session_id') as string)
    ) as session_id,
    event_timestamp,
    device.category as device_category,
    device.language as device_language,
    device.operating_system as operating_system
  from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  where _table_suffix between '20201101' and '20210131'
)
select
  session_id,
  timestamp_micros(min(event_timestamp)) as session_start_time,
  date(timestamp_micros(min(event_timestamp))) as session_date,
  any_value(device_category) as device_category,
  any_value(device_language) as device_language,
  any_value(operating_system) as operating_system
from events
group by session_id;

-- kontrol

select
  count(distinct concat(
    user_pseudo_id, '-',
    cast((select value.int_value
          from unnest(event_params)
          where key = 'ga_session_id') as string)
  )) as beklenen_oturum
from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
where _TABLE_SUFFIX between '20201101' and '20210131';
