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
     where key = 'source') as source,
     (select value.string_value from unnest(event_params)
     where key = 'medium') as medium,
    (SELECT value.string_value from unnest(event_params)
     where key = 'campaign') as campaign
  from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  where _TABLE_SUFFIX between '20201101' and '20210131'
),
sess as (
  select
    session_id,
    array_agg(
      if(source is not null and source != 'shop.googlemerchandisestore.com',
         struct(source, medium, campaign), null)
      ignore nulls
      order by event_timestamp
      limit 1
    )[safe_offset(0)] as src
  from ev
  group by session_id
)
select
  session_id,
  coalesce(src.source, '(not available)') as source,
  coalesce(src.medium, '(not available)') as medium,
  coalesce(src.campaign, '(not available)') as campaign
from sess;
