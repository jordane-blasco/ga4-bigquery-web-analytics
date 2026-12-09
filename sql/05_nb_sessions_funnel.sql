-- EXO 5 : Nombre de sessions ayant au moins un view_item, un add_to_cart, un begin_checkout et un purchase


WITH cte_basis as (
SELECT
event_date,
CONCAT(user_pseudo_id, '.', SAFE_CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE KEY = 'ga_session_id') AS STRING)) as sessions_id,
event_name
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20210125' AND '20210131'
), 
cte_funnel as(
SELECT
  event_date
  ,COUNT(DISTINCT sessions_id) as nb_sessions
  ,COUNT(DISTINCT IF(event_name = 'view_item', sessions_id,NULL)) as sessions_with_view_item
  ,COUNT(DISTINCT IF(event_name = 'add_to_cart', sessions_id,NULL)) as sessions_with_add_to_cart
  ,COUNT(DISTINCT IF(event_name = 'begin_checkout', sessions_id, NULL)) as sessions_with_begin_checkout
  ,COUNT(DISTINCT IF(event_name = 'purchase',sessions_id,NULL)) as sessions_with_purchase
  FROM cte_basis
GROUP BY event_date
)
SELECT
  event_date
  ,nb_sessions
  ,sessions_with_view_item
  ,ROUND(SAFE_DIVIDE(sessions_with_add_to_cart, sessions_with_view_item)*100,2) as add_to_cart_rate
  ,sessions_with_add_to_cart
  ,ROUND(SAFE_DIVIDE(sessions_with_begin_checkout,sessions_with_add_to_cart)*100,2) as checkout_rate
  ,sessions_with_begin_checkout
  ,ROUND(SAFE_DIVIDE(sessions_with_purchase,sessions_with_begin_checkout)*100,2) as purchase_rate
  ,sessions_with_purchase
  ,ROUND(SAFE_DIVIDE(sessions_with_purchase,sessions_with_view_item)*100,2) as conversion_rate
FROM cte_funnel
ORDER BY event_date;