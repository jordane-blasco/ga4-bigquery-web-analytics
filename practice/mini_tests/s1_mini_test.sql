-- =============================================================================
-- Mini-test S1 : requêtes GA4 dans BigQuery, refaites sans IA
-- Table   : bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*
-- Période : du 1er au 7 décembre 2020
-- Date    : 12 décembre 2026
-- =============================================================================


-- -----------------------------------------------------------------------------
-- Requête 0 : aperçu du modèle de données sur la période
-- Attention : SELECT * lit toutes les colonnes. Préférer l'aperçu de la table.
-- -----------------------------------------------------------------------------
SELECT *
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201207';


-- -----------------------------------------------------------------------------
-- Requête 1 : nombre d'événements par event_name
-- Cible : 10 min | Temps : 1 min 30 | Volume : 5,53 Mo
-- -----------------------------------------------------------------------------
SELECT
  event_name,
  COUNT(*) AS nb_event
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201207'
GROUP BY event_name
ORDER BY nb_event DESC;


-- -----------------------------------------------------------------------------
-- Requête 2 : utilisateurs, sessions et ratio sessions par utilisateur, par jour
-- Session = user_pseudo_id + ga_session_id. Les sessions sans ga_session_id
-- sont exclues : CONCAT renvoie NULL et COUNT(DISTINCT) ignore les NULL.
-- Cible : 20 min | Temps : 14 min max | Volume : 98,79 Mo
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
-- Requête 3 : entonnoir en sessions, par jour
-- - nombre total de sessions ;
-- - sessions avec au moins un view_item, add_to_cart, begin_checkout, purchase
--   (quatre comptages séparés, sans ordre dans le temps) ;
-- - taux entre étapes et taux global purchase / view_item, en %.
-- Cible : 35 min | Temps : 30 min, corrections comprises | Volume : 104,33 Mo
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
-- Requête 4 (contrôle) : sessions distinctes sur toute la semaine
-- Résultat : 31 973, contre 32 049 en additionnant les jours.
-- Écart de 76 = sessions à cheval sur minuit, comptées une fois par jour.
-- Les sessions distinctes ne s'additionnent pas d'un jour à l'autre.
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
