# GA4 sur BigQuery : requêtes d'analyse web analytics

Requêtes SQL commentées pour interroger l'export brut de Google Analytics 4 dans BigQuery, sur un jeu de données public d'e-commerce. Ce dépôt s'adresse aux analystes web qui passent de l'interface GA4 à l'export brut.

## Problème

- BigQuery donne accès aux données brutes, événement par événement, interrogeables en SQL libre : sessions, entonnoirs et segments sur mesure, ce que les rapports de l'interface GA4 ne permettent pas.
- Ces données peuvent alimenter des outils de visualisation comme Power BI et se croiser avec d'autres sources.
- Limite : l'export ne contient que les données brutes collectées côté client, sans la modélisation que GA4 applique dans son interface (par exemple pour les données manquantes liées au consentement). Les chiffres de BigQuery et ceux de l'interface peuvent donc différer.

## Données

- **Dataset :** `bigquery-public-data.ga4_obfuscated_sample_ecommerce`
- **Origine :** l'export GA4 obfusqué du Google Merchandise Store (la boutique en ligne de Google), publié par Google dans les jeux de données publics de BigQuery.
- **Période :** du 1er novembre 2020 au 31 janvier 2021
- **Structure :** une table par jour (`events_YYYYMMDD`), une ligne par événement. Les paramètres sont stockés dans des tableaux (`event_params`, `user_properties`, `items`) qu'il faut déplier avec `UNNEST`.
- **Limites :** valeurs génériques (`<Other>`, `NULL`, chaîne vide) et cohérence interne réduite à cause de l'obfuscation. Trois mois de données seulement.

## Comment exécuter

1. Disposer d'un projet Google Cloud avec l'API BigQuery activée. Le mode bac à sable ou le niveau gratuit suffisent pour ce dataset.
2. Ouvrir la console BigQuery, créer une nouvelle requête, puis coller dans l'éditeur le contenu d'un fichier du dossier `sql/`.
3. Avant de lancer la requête, lire l'estimation d'octets affichée dans l'éditeur. `LIMIT` ne réduit pas le volume scanné. Pour limiter le coût : filtrer les tables avec `_TABLE_SUFFIX`, sélectionner uniquement les colonnes utiles, ou consulter l'onglet Aperçu d'une table, gratuit.

## Requêtes

| Fichier | Ce qu'elle fait | Volume scanné |
|---|---|---|
| `sql/01_evenements_par_event_name.sql` | Compte les événements par type (`event_name`) sur la dernière semaine du dataset, du 25 au 31 janvier 2021. | 3,33 Mo |
| `sql/02_types_valeurs_event_params.sql` | Mesure, pour cinq paramètres clés, sur quels événements ils apparaissent et dans quelle colonne de valeur (`string_value` ou `int_value`) ils sont stockés. | 87,34 Mo |
| `sql/04_utilisateurs_sessions_par_jour.sql` | Calcule les utilisateurs et les sessions par jour (session = `user_pseudo_id` + `ga_session_id`) et contrôle la cohérence du ratio sessions par utilisateur. | 56,86 Mo |