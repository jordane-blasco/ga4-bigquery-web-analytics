-- =============================================================================
-- S1 mini-test: GA4 queries in BigQuery, redone without AI
-- Table : bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*
-- Period: 1 to 7 December 2020
-- Date  : 12 December 2026
-- =============================================================================


-- -----------------------------------------------------------------------------
-- Query 0: preview of the data model over the period
-- Warning: SELECT * reads every column. Prefer the table's Preview tab (free).
-- -----------------------------------------------------------------------------
SELECT *
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201207';


-- -----------------------------------------------------------------------------
-- Query 1: number of events per event_name
-- Target: 10 min | Time: 1 min 30 | Scanned: 5.53 MB
-- -----------------------------------------------------------------------------
SELECT
  event_name,
  COUNT(*) AS nb_event
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201207'
GROUP BY event_name
ORDER BY nb_event DESC;


-- -----------------------------------------------------------------------------
-- Query 2: users, sessions and sessions per user, per day
-- Session = user_pseudo_id + ga_session_id. Sessions without ga_session_id
-- are excluded: CONCAT returns NULL and COUNT(DISTINCT) ignores NULLs.
-- Target: 20 min | Time: 14 min max | Scanned: 98.79 MB
-- -----------------------------------------------------------------------------
WITH cte AS (
  SELECT
    event_date,
    COUNT(DISTINCT user_pseudo_id) AS nb_utilisateurs_distincts,
    COUNT(DISTINCT CONCAT(
      user_pseudo_id, '.',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)
    )) AS nb_sessions_distinctes
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201207'
  GROUP BY event_date
)

SELECT
  event_date,
  nb_utilisateurs_distincts,
  nb_sessions_distinctes,
  ROUND(SAFE_DIVIDE(nb_sessions_distinctes, nb_utilisateurs_distincts), 2) AS ratio
FROM cte
ORDER BY event_date;


-- -----------------------------------------------------------------------------
-- Query 3: session-based funnel, per day
-- - total number of sessions;
-- - sessions with at least one view_item, add_to_cart, begin_checkout, purchase
--   (four separate counts, steps not time-ordered);
-- - step-to-step rates and overall purchase / view_item rate, in %.
-- Target: 35 min | Time: 30 min, fixes included | Scanned: 104.33 MB
-- -----------------------------------------------------------------------------
WITH cte AS (
  SELECT
    event_date,
    event_name,
    CONCAT(
      user_pseudo_id, '.',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)
    ) AS ga_session_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201207'
  GROUP BY event_date, event_name, ga_session_id
),

rate_cte AS (
  SELECT
    event_date,
    COUNT(DISTINCT ga_session_id) AS nb_sessions_distinctes,
    COUNT(DISTINCT IF(event_name = 'view_item', ga_session_id, NULL)) AS nb_sess_view_item,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', ga_session_id, NULL)) AS nb_sess_add_to_cart,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', ga_session_id, NULL)) AS nb_sess_begin_checkout,
    COUNT(DISTINCT IF(event_name = 'purchase', ga_session_id, NULL)) AS nb_sess_purchase
  FROM cte
  GROUP BY event_date
)

SELECT
  event_date,
  nb_sessions_distinctes,
  nb_sess_view_item,
  ROUND(SAFE_DIVIDE(nb_sess_view_item, nb_sessions_distinctes) * 100, 2) AS tx_passage_view_item,
  nb_sess_add_to_cart,
  ROUND(SAFE_DIVIDE(nb_sess_add_to_cart, nb_sess_view_item) * 100, 2) AS tx_passage_add_to_cart,
  nb_sess_begin_checkout,
  ROUND(SAFE_DIVIDE(nb_sess_begin_checkout, nb_sess_add_to_cart) * 100, 2) AS tx_passage_begin_checkout,
  nb_sess_purchase,
  ROUND(SAFE_DIVIDE(nb_sess_purchase, nb_sess_begin_checkout) * 100, 2) AS tx_passage_purchase,
  ROUND(SAFE_DIVIDE(nb_sess_purchase, nb_sess_view_item) * 100, 2) AS tx_global_view_item_purchase,
  ROUND(SAFE_DIVIDE(nb_sess_purchase, nb_sessions_distinctes) * 100, 2) AS tx_conversion_sessions
FROM rate_cte
ORDER BY event_date;


-- -----------------------------------------------------------------------------
-- Query 4 (check): distinct sessions over the whole week
-- Result: 31,973, versus 32,049 when summing the daily counts.
-- Gap of 76 = sessions crossing midnight, counted once per day.
-- Distinct sessions are not additive across days.
-- -----------------------------------------------------------------------------
WITH cte AS (
  SELECT
    CONCAT(
      user_pseudo_id, '.',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)
    ) AS ga_session_id,
    event_date
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201207'
)

SELECT
  COUNT(DISTINCT ga_session_id) AS nb_sessions
FROM cte;
