# GA4 on BigQuery: web analytics queries

Commented SQL queries for exploring the raw Google Analytics 4 export in BigQuery, using a public e-commerce dataset. This repository is aimed at web analysts moving from the GA4 interface to the raw export.

## Why

- BigQuery gives access to raw, event-level data that can be queried with free-form SQL: custom sessions, funnels and segments that the GA4 interface reports do not allow.
- This data can feed visualization tools such as Power BI and be joined with other sources.
- Limitation: the export only contains the raw data collected on the client side, without the modeling GA4 applies in its interface (for example for missing data due to consent). Figures in BigQuery and in the interface can therefore differ.

## Data

- **Dataset:** `bigquery-public-data.ga4_obfuscated_sample_ecommerce`
- **Source:** the obfuscated GA4 export of the Google Merchandise Store (Google's online shop), published by Google in BigQuery's public datasets.
- **Period:** 1 November 2020 to 31 January 2021
- **Structure:** one table per day (`events_YYYYMMDD`), one row per event. Parameters are stored in arrays (`event_params`, `user_properties`, `items`) that must be flattened with `UNNEST`.
- **Limitations:** placeholder values (`<Other>`, `NULL`, empty string) and reduced internal consistency due to obfuscation. Only three months of data.

## How to run

1. Have a Google Cloud project with the BigQuery API enabled. BigQuery sandbox mode or the free tier is enough for this dataset.
2. Open the BigQuery console, create a new query, and paste the content of a file from the `sql/` folder into the editor.
3. Before running a query, read the bytes estimate shown in the editor. `LIMIT` does not reduce the amount of data scanned. To limit cost: filter tables with `_TABLE_SUFFIX`, select only the columns you need, or use a table's Preview tab, which is free.

## Queries

| File | What it does | Data scanned |
|---|---|---|
| `sql/01_evenements_par_event_name.sql` | Counts events by type (`event_name`) over the last week of the dataset, 25 to 31 January 2021. | 3.33 MB |
| `sql/02_types_valeurs_event_params.sql` | Measures, for five key parameters, which events carry them and in which value column (`string_value` or `int_value`) they are stored. | 87.34 MB |
| `sql/04_utilisateurs_sessions_par_jour.sql` | Computes users and sessions per day (session = `user_pseudo_id` + `ga_session_id`) and checks that the sessions-per-user ratio is plausible. | 56.86 MB |
| `sql/05_nb_sessions_funnel.sql` | Counts sessions reaching each funnel step per day (`view_item`, `add_to_cart`, `begin_checkout`, `purchase`) and computes step-to-step and overall conversion rates. Steps are not time-ordered. | 60.16 MB |

## Practice

`practice/` contains timed exercises redone without AI, used to validate each week.