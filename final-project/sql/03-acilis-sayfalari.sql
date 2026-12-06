with ev as (
  select
    concat(
      user_pseudo_id, '-',
      cast((select value.int_value
            from unnest(event_params)
            where key = 'ga_session_id') as string)
    ) as session_id,
    event_timestamp,
    (select value.string_value from unnest(event_params)
     where key = 'page_location') as page_location
  from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  where _TABLE_SUFFIX between '20201101' and '20210131'
),
sess as (
  select
    session_id,
    array_agg(page_location ignore nulls
              order by event_timestamp
              limit 1)[safe_offset(0)] as landing_url
  from ev
  group by session_id
)
select
  session_id,
  if(landing_url is null, '(not available)',
     coalesce(regexp_extract(landing_url, r'https?://[^/]+(/[^?#]*)'), '/')
  ) as landing_page
from sess;
