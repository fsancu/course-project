# Final Project: E-Commerce Funnel Analysis

## Project Overview

I analyzed Google Analytics 4 event data from an online store
(November 2020 - January 2021) to understand how users move through the
sales funnel, which traffic sources bring visitors, and where users drop off.

## Technologies Used

- **SQL**: data preparation, aggregation, and analysis
- **BigQuery**: large-scale queries on GA4 event data
- **Looker Studio**: interactive dashboard and reporting

## Project Components

1. **Session table**: built an analysis-ready table with one row per session
2. **Traffic sources**: extracted source, medium, and campaign from `event_params`
3. **Landing pages**: compared sessions and conversion rates by landing page
4. **Funnel analysis**: calculated conversion rates between funnel stages
5. **Orders and revenue**: calculated orders and revenue by day
6. **Dashboard**: presented the results in an interactive report

## Key Metrics

| Sessions | Orders | Revenue (USD) | Conversion Rate |
|---|---|---|---|
| 360,129 | 5,279 | 338,108 | 1.35% |

## Key Findings

- **Biggest funnel drop-off:** only 21.39% of sessions reached a product view
  and 4.22% reached add to cart, so most users leave before adding a product.
- **Checkout drop-off:** the conversion falls from 3.08% (shipping info) to
  1.89% (payment info), a loss of about 39% at that step.
- **Landing pages:** the home page brings the most sessions (161,657) and
  converts at 1.69%, while several Apparel category pages have high traffic
  but very low conversion (0.01% - 0.34%).
- **Traffic sources:** `google / organic` is the largest known source
  (95,849 sessions); a large share of sessions (153,223) has no available source data.
- **Devices:** conversion rates are similar across mobile (1.39%),
  desktop (1.32%), and tablet (1.3%).

## Dashboard

[Open the Looker Studio dashboard](https://datastudio.google.com/reporting/aa9be878-12dc-40cd-98c5-f50b548931ae)

Note: the dashboard labels are in Turkish. Revenue data is missing for
January 26-31, so the daily chart ends on January 25.

## SQL Queries

The queries are in the [sql](sql/README.md) folder.
