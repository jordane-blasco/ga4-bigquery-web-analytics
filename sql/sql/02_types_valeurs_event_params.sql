-- Exo 2 : types_valeurs_event_params

SELECT
  event_name
  ,ep.key as key_value
  ,COUNT(ep.key) as nb_keys
  ,COUNTIF(ep.value.string_value IS NOT NULL) as nb_string
  ,COUNTIF(ep.value.int_value IS NOT NULL) as nb_int
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
, UNNEST(event_params) as ep
WHERE 1 = 1
AND _TABLE_SUFFIX BETWEEN '20210125' AND '20210131'
AND ep.key IN('source','medium','campaign','session_engaged','page_location')
GROUP BY event_name, ep.key
ORDER BY nb_keys DESC;


-- Exo 3 : utilisateurs_sessions_par_jour

SELECT
 event_date
,COUNT(DISTINCT user_pseudo_id) as nb_utilisateurs
,COUNT(DISTINCT CONCAT(user_pseudo_id,'.',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE KEY = 'ga_session_id') AS STRING))) as nb_sessions_total
,ROUND(SAFE_DIVIDE(COUNT(DISTINCT CONCAT(user_pseudo_id,'.',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE KEY = 'ga_session_id') AS STRING))),COUNT(DISTINCT user_pseudo_id)),2) as ratio_session
,COUNTIF((SELECT value.int_value FROM UNNEST(event_params) WHERE KEY = 'ga_session_id') IS NULL) as null_session
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20210125' AND '20210131'
GROUP BY event_date
ORDER BY event_date;