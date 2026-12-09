-- =====================================================================================
-- Questions de recherche (docs/questions-recherche.md) : vues du schéma bi.
-- Chaque vue est mesurée sur l'entrepôt ; aucune hypothèse d'efficacité.
-- Exécuté après recommandations.sql par pipeline/pipeline_medaillon.py.
-- =====================================================================================

-- QR1. Les feux deviennent-ils plus souvent grands dans certains départements (ex. Landes) ?
-- La BDIFF ne donne pas la durée du feu : la vitesse de propagation n'est pas mesurable.
-- On mesure la taille finale : part des feux qui dépassent 10 ha, surface médiane.
CREATE OR REPLACE VIEW bi.qr_taille_departement AS
SELECT f.code_dep, f.departement,
       count(*) AS nb_feux,
       round(100.0 * avg((f.surface_parcourue_ha >= 10)::int), 1) AS part_feux_10ha_pct,
       round(100.0 * avg((f.surface_parcourue_ha >= 10)::int) FILTER (WHERE f.annee <> 2022), 1) AS part_feux_10ha_sans_2022_pct,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY f.surface_parcourue_ha))::numeric, 2) AS surface_mediane_ha,
       round(sum(f.surface_parcourue_ha)::numeric, 0) AS surface_totale_ha
FROM bi.feu f
WHERE f.est_nouvelle_aquitaine
GROUP BY f.code_dep, f.departement;

-- QR1 (pourquoi). Part des feux qui dépassent 10 ha selon la météo du jour du départ (12 départements).
CREATE OR REPLACE VIEW bi.qr_taille_meteo AS
WITH f AS (
  SELECT i.surface_parcourue_ha AS ha, m.rafale_max_kmh, m.hr_min_pct, m.jours_sans_pluie
  FROM gold.fait_incendie i
  JOIN gold.dim_departement d ON d.code_dep = i.code_dep AND d.est_nouvelle_aquitaine
  JOIN gold.ml_departement_jour m ON m.code_dep = i.code_dep AND m.date_id = i.date_id),
c AS (
  SELECT 'Rafales de vent' AS variable, 1 AS ordre_variable,
         CASE WHEN rafale_max_kmh < 30 THEN 1 WHEN rafale_max_kmh < 45 THEN 2 WHEN rafale_max_kmh < 60 THEN 3 ELSE 4 END AS ordre,
         ha FROM f WHERE rafale_max_kmh IS NOT NULL
  UNION ALL
  SELECT 'Humidité de l''air (minimum du jour)', 2,
         CASE WHEN hr_min_pct >= 55 THEN 1 WHEN hr_min_pct >= 40 THEN 2 WHEN hr_min_pct >= 30 THEN 3 ELSE 4 END, ha
  FROM f WHERE hr_min_pct IS NOT NULL
  UNION ALL
  SELECT 'Jours sans pluie', 3,
         CASE WHEN jours_sans_pluie = 0 THEN 1 WHEN jours_sans_pluie < 5 THEN 2 WHEN jours_sans_pluie < 15 THEN 3 ELSE 4 END, ha
  FROM f WHERE jours_sans_pluie IS NOT NULL)
SELECT variable, ordre_variable, ordre,
       CASE variable
         WHEN 'Rafales de vent' THEN (ARRAY['Moins de 30 km/h','30 à 45 km/h','45 à 60 km/h','60 km/h ou plus'])[ordre]
         WHEN 'Jours sans pluie' THEN (ARRAY['Il a plu ce jour','1 à 4 jours','5 à 14 jours','15 jours ou plus'])[ordre]
         ELSE (ARRAY['55 % ou plus','40 à 55 %','30 à 40 %','Moins de 30 %'])[ordre] END AS classe,
       count(*) AS nb_feux,
       round(100.0 * avg((ha >= 10)::int), 1) AS part_feux_10ha_pct
FROM c GROUP BY variable, ordre_variable, ordre;

-- QR2. Les feux d'origine humaine peuvent-ils être évités ? Causes en Gironde, par période de 5 ans.
CREATE OR REPLACE VIEW bi.qr_causes_periode AS
SELECT (f.annee - 2006) / 5 AS ordre,
       min(f.annee) || '-' || max(f.annee) AS periode,
       count(*) AS nb_feux,
       round(100.0 * avg((f.famille_cause <> 'Inconnue')::int), 1) AS cause_connue_pct,
       round(100.0 * count(*) FILTER (WHERE f.cause IN ('Accidentelle', 'Involontaire (particulier)', 'Involontaire (travaux)'))
             / nullif(count(*) FILTER (WHERE f.famille_cause <> 'Inconnue'), 0), 1) AS accident_imprudence_pct_connues,
       round(100.0 * count(*) FILTER (WHERE f.cause = 'Malveillance')
             / nullif(count(*) FILTER (WHERE f.famille_cause <> 'Inconnue'), 0), 1) AS malveillance_pct_connues,
       round(100.0 * count(*) FILTER (WHERE f.cause = 'Naturelle')
             / nullif(count(*) FILTER (WHERE f.famille_cause <> 'Inconnue'), 0), 1) AS naturelle_pct_connues
FROM bi.feu f WHERE f.code_dep = '33'
GROUP BY (f.annee - 2006) / 5;

-- QR3. Distance entre chaque commune de Gironde et la caserne de pompiers la plus proche (BD TOPO IGN),
-- à vol d'oiseau depuis le centre de la commune (même formule que le rattachement FIRMS).
CREATE OR REPLACE VIEW bi.qr_commune_caserne AS
SELECT c.code_insee AS code_insee_actuel, c.nom AS commune, c.surface_ha, p.distance_km, p.type_centre
FROM gold.dim_commune c
CROSS JOIN LATERAL (
  SELECT round((111.2 * sqrt((k.lat - c.lat) ^ 2 + ((k.lon - c.lon) * cos(radians(c.lat))) ^ 2))::numeric, 1) AS distance_km,
         k.type_centre
  FROM gold.dim_caserne k WHERE k.en_service
  ORDER BY (k.lat - c.lat) ^ 2 + ((k.lon - c.lon) * cos(radians(c.lat))) ^ 2 LIMIT 1) p
WHERE c.est_courante AND c.code_dep = '33' AND c.lat IS NOT NULL;

-- QR3. Taille des feux selon la distance de leur commune à la caserne la plus proche (Gironde).
CREATE OR REPLACE VIEW bi.qr_distance_caserne AS
SELECT CASE WHEN q.distance_km < 3 THEN 1 WHEN q.distance_km < 6 THEN 2 WHEN q.distance_km < 9 THEN 3 ELSE 4 END AS ordre,
       (ARRAY['Moins de 3 km','3 à 6 km','6 à 9 km','9 km ou plus'])
         [CASE WHEN q.distance_km < 3 THEN 1 WHEN q.distance_km < 6 THEN 2 WHEN q.distance_km < 9 THEN 3 ELSE 4 END] AS distance_caserne,
       count(DISTINCT q.code_insee_actuel) AS nb_communes,
       count(f.incendie_id) AS nb_feux,
       round(100.0 * avg((f.surface_parcourue_ha >= 1)::int), 1) AS part_feux_1ha_pct,
       round(100.0 * avg((f.surface_parcourue_ha >= 10)::int), 1) AS part_feux_10ha_pct,
       round(100.0 * avg((f.surface_parcourue_ha >= 10)::int) FILTER (WHERE f.annee <> 2022), 1) AS part_feux_10ha_sans_2022_pct
FROM bi.qr_commune_caserne q
JOIN bi.feu f ON f.code_insee_actuel = q.code_insee_actuel
GROUP BY 1, 2;

-- QR4. Le nombre de jours très secs augmente-t-il ? (Gironde, par année)
CREATE OR REPLACE VIEW bi.qr_jours_secs_annee AS
SELECT extract(year FROM date)::int AS annee,
       count(*) FILTER (WHERE hr_min_pct < 35) AS jours_tres_secs,
       sum(nb_feux) AS nb_feux
FROM gold.ml_departement_jour WHERE code_dep = '33'
GROUP BY 1;

-- QR / objectif O5. Zone prioritaire élargie : communes classées par feux par km² sur les 10 années avant 2022
-- (2012-2021), ajoutées jusqu'à 35 % de la surface de la Gironde ; part des feux de 2022 et après qu'elle capte.
CREATE OR REPLACE VIEW bi.qr_zone_elargie AS
WITH communes AS (
  SELECT code_insee AS code_insee_actuel, nom, surface_ha FROM gold.dim_commune
  WHERE est_courante AND code_dep = '33' AND surface_ha > 0),
d AS (
  SELECT m.*, (SELECT count(*) FROM bi.feu f WHERE f.code_insee_actuel = m.code_insee_actuel AND f.annee BETWEEN 2012 AND 2021)
              / m.surface_ha AS densite
  FROM communes m),
c AS (
  SELECT d.*, sum(surface_ha) OVER (ORDER BY densite DESC, code_insee_actuel) - surface_ha AS surface_avant
  FROM d)
SELECT code_insee_actuel, nom, surface_ha,
       surface_avant < 0.35 * (SELECT sum(surface_ha) FROM communes) AS en_zone_elargie
FROM c;
