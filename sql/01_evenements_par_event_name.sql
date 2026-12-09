
-- Exo 1 : Nombre d'événements par event_name, sur la dernière semaine du dataset (du 25 au 31 janvier 2021).

SELECT
event_name,
COUNT(*) as nb_evenement
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20210125' AND '20210131'
GROUP BY event_name
ORDER BY nb_evenement DESC;
