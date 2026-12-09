-- EXO 4 : utilisateurs et sessions par jour (refactorisation d'Exo 3)
-- Période : 2021 01 25 - 2021 01 31 | Taille de la requête 56.86mo

WITH evenements_avec_session as (
  SELECT
    event_date
    ,user_pseudo_id as utilisateurs
    ,CONCAT(user_pseudo_id,'.',CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE KEY = 'ga_session_id')AS STRING)) as session_id 
    -- session id = user_pseudo_id + ga_session_id (qui est l'horodatage de début de session. Seule la concaténation est unique)
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210125' AND '20210131'
)
SELECT
  event_date
  ,COUNT(DISTINCT utilisateurs) as nb_utilisateurs
  ,COUNT(DISTINCT session_id) as nb_sessions -- une session couvre plusieurs lignes (un événement par ligne) qui partagent le même session_id d'où le DISTINCT
  ,COUNTIF(session_id IS NULL) as nb_events_sans_sessions -- Mesure le nombre d'event qui ont une valeur de session id NULLE
  ,ROUND(SAFE_DIVIDE(COUNT(DISTINCT session_id),COUNT(DISTINCT utilisateurs)),2) as ratio_sessions -- On vérifie que le ratio a du sens pour le nb de sessions par visiteur.
FROM evenements_avec_session
GROUP BY event_date
ORDER BY event_date;