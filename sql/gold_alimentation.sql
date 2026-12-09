-- =====================================================================
-- Alimentation de la couche GOLD à partir de SILVER (PostgreSQL)
-- =====================================================================

-- ------------------------------- periode -----------------------------
-- Bornes calculées à partir des données (aucune année écrite en dur) : quand une source
-- reçoit une nouvelle année, le calendrier, la table ML et les vues Power BI suivent.
--   calendrier       : du 1er janvier de la première date au 31 décembre de la dernière, toutes sources ;
--   BDIFF            : premières et dernières années de feux (années civiles complètes supposées) ;
--   ML               : jours couverts à la fois par la BDIFF et par la météo Open-Meteo ;
--   saisons comparables : années où existent à la fois la Météo des forêts (J+1) et la BDIFF.
CREATE TABLE gold.periode AS
WITH b AS (
    SELECT (SELECT min(date_alerte)::date FROM silver.incendie) AS bdiff_min,
           (SELECT max(date_alerte)::date FROM silver.incendie) AS bdiff_max,
           (SELECT min(date) FROM silver.meteo_jour) AS meteo_min,
           (SELECT max(date) FROM silver.meteo_jour) AS meteo_max,
           (SELECT min(date_cible) FROM silver.danger_mdf WHERE echeance_j = 1) AS mdf_min,
           (SELECT max(date_cible) FROM silver.danger_mdf WHERE echeance_j = 1) AS mdf_max,
           (SELECT min(least(date_cible, date_emission)) FROM silver.danger_mdf) AS mdf_toutes_min,
           (SELECT max(greatest(date_cible, date_emission)) FROM silver.danger_mdf) AS mdf_toutes_max,
           (SELECT min(date) FROM silver.detection) AS firms_min,
           (SELECT max(date) FROM silver.detection) AS firms_max
)
SELECT date_trunc('year', least(bdiff_min, meteo_min, mdf_toutes_min, firms_min))::date AS date_debut_calendrier,
       (date_trunc('year', greatest(bdiff_max, meteo_max, mdf_toutes_max, firms_max)) + INTERVAL '1 year - 1 day')::date
           AS date_fin_calendrier,
       extract(year FROM bdiff_min)::int AS annee_debut_bdiff,
       extract(year FROM bdiff_max)::int AS annee_fin_bdiff,
       greatest(date_trunc('year', bdiff_min)::date, meteo_min) AS date_debut_ml,
       least((date_trunc('year', bdiff_max) + INTERVAL '1 year - 1 day')::date, meteo_max) AS date_fin_ml,
       greatest(extract(year FROM mdf_min), extract(year FROM bdiff_min))::int AS annee_debut_comparable,
       least(extract(year FROM mdf_max), extract(year FROM bdiff_max))::int AS annee_fin_comparable
FROM b;

-- ------------------------------- dim_date ----------------------------
INSERT INTO gold.dim_date
SELECT to_char(d, 'YYYYMMDD')::int, d, extract(year FROM d), extract(month FROM d), extract(day FROM d),
       extract(isodow FROM d), extract(doy FROM d), extract(isodow FROM d) >= 6,
       extract(month FROM d) BETWEEN 6 AND 9
FROM gold.periode p,
     generate_series(p.date_debut_calendrier, p.date_fin_calendrier, INTERVAL '1 day') AS g(t),
     LATERAL (SELECT t::date AS d) x;

-- --------------------------- dim_departement -------------------------
-- Libellé : Météo des forêts, à défaut comptes des SDIS, à défaut interventions.
INSERT INTO gold.dim_departement
WITH codes AS (
    SELECT code_dep FROM silver.incendie UNION SELECT code_dep FROM silver.danger_mdf
    UNION SELECT code_dep FROM silver.sdis_activite UNION SELECT code_dep FROM silver.sdis_finances
),
noms AS (
    SELECT code_dep, max(nom_dep) AS nom, 1 AS prio FROM silver.danger_mdf GROUP BY code_dep
    UNION ALL SELECT code_dep, max(nom_dep), 2 FROM silver.sdis_finances GROUP BY code_dep
    UNION ALL SELECT code_dep, max(nom_dep), 3 FROM silver.sdis_activite GROUP BY code_dep
)
SELECT c.code_dep,
       (SELECT n.nom FROM noms n WHERE n.code_dep = c.code_dep AND n.nom IS NOT NULL ORDER BY prio LIMIT 1),
       c.code_dep IN ('16','17','19','23','24','33','40','47','64','79','86','87')
FROM codes c;

-- ----------------------------- dim_commune (SCD2) -----------------------------
-- 1) versions historisées de Nouvelle-Aquitaine (COG INSEE) ;
-- 2) communes hors région citées par la BDIFF : une version unique, sans historique (hors périmètre de décision).
INSERT INTO gold.dim_commune
SELECT row_number() OVER (ORDER BY v.code_insee, v.date_debut)::int,
       v.code_insee, v.nom, v.code_dep, v.date_debut, v.date_fin, v.est_courante, v.code_insee_actuel, v.origine,
       c.lat, c.lon, c.surface_ha, c.population
FROM (
    SELECT code_insee, nom, code_dep, date_debut, date_fin, est_courante, code_insee_actuel, 'COG' AS origine
    FROM silver.commune_version
    UNION ALL
    (SELECT DISTINCT ON (i.code_insee) i.code_insee, COALESCE(i.nom_commune, 'Commune ' || i.code_insee), i.code_dep, DATE '1943-01-01', NULL::date,
           TRUE, i.code_insee, 'BDIFF'
    FROM silver.incendie i
    WHERE NOT EXISTS (SELECT 1 FROM silver.commune_version v WHERE v.code_insee = i.code_insee)
    ORDER BY i.code_insee, i.date_alerte DESC)
) v
LEFT JOIN silver.commune c ON c.code_insee = v.code_insee AND v.est_courante;

-- ------------------------------ dim_caserne ------------------------------
INSERT INTO gold.dim_caserne
SELECT caserne_id, code_insee, code_dep, type_centre, en_service, lon, lat
FROM silver.caserne
WHERE code_dep IN (SELECT code_dep FROM gold.dim_departement);

-- ------------------------------ dim_cause ------------------------------
INSERT INTO gold.dim_cause
SELECT row_number() OVER (ORDER BY cause), cause,
       CASE WHEN cause = 'Naturelle' THEN 'Naturelle' WHEN cause = 'Inconnue' THEN 'Inconnue' ELSE 'Humaine' END
FROM (SELECT DISTINCT cause FROM silver.incendie) c;

-- -------------------------- dim_agregat_financier --------------------------
-- Seuls les agrégats qui servent la question « moyens du SDIS » sont gardés (minimisation).
INSERT INTO gold.dim_agregat_financier
SELECT row_number() OVER (ORDER BY libelle), libelle, famille
FROM (VALUES ('Dépenses totales', 'Dépenses'), ('Dépenses de fonctionnement', 'Dépenses'),
             ('Dépenses d''investissement', 'Dépenses'), ('Frais de personnel', 'Personnel'),
             ('Dépenses d''équipement - véhicules', 'Équipement'),
             ('Dépenses d''équipement - matériel', 'Équipement'),
             ('Participations des départements', 'Recettes'),
             ('Participations des communes', 'Recettes'),
             ('Recettes totales', 'Recettes')) AS a(libelle, famille);

-- ----------------------------- fait_incendie -----------------------------
-- Rattachement à la version de la commune en vigueur à la date d'alerte.
-- Repli (rare) : si aucune version ne couvre la date, version la plus proche du même code,
-- et le feu est inscrit dans gold.rejet_rattachement_commune.
CREATE TABLE gold.rejet_rattachement_commune AS
SELECT i.incendie_id, i.code_insee, i.nom_commune, i.date_alerte
FROM silver.incendie i
WHERE NOT EXISTS (SELECT 1 FROM gold.dim_commune c
                  WHERE c.code_insee = i.code_insee
                    AND i.date_alerte BETWEEN c.date_debut AND COALESCE(c.date_fin, DATE '9999-12-31'));

INSERT INTO gold.fait_incendie
SELECT i.incendie_id, to_char(i.date_alerte, 'YYYYMMDD')::int, i.alerte_ts::time,
       v.commune_sk, i.code_dep, ca.cause_id,
       i.surface_parcourue_ha, i.surface_foret_ha, i.precision_surfaces, i.donnee_partielle
FROM silver.incendie i
JOIN gold.dim_cause ca ON ca.libelle = i.cause
CROSS JOIN LATERAL (
    SELECT c.commune_sk FROM gold.dim_commune c
    WHERE c.code_insee = i.code_insee
    ORDER BY (i.date_alerte BETWEEN c.date_debut AND COALESCE(c.date_fin, DATE '9999-12-31')) DESC,
             abs(i.date_alerte - c.date_debut)
    LIMIT 1
) v;

-- -------------------------- fait_prevision_danger --------------------------
INSERT INTO gold.fait_prevision_danger
SELECT to_char(date_cible, 'YYYYMMDD')::int, code_dep, echeance_j, to_char(date_emission, 'YYYYMMDD')::int, niveau
FROM silver.danger_mdf;

-- ----------------------------- fait_meteo_jour -----------------------------
INSERT INTO gold.fait_meteo_jour
SELECT to_char(date, 'YYYYMMDD')::int, code_dep, tmax_c, tmoy_c, pluie_mm, vent_max_kmh, rafale_max_kmh,
       hr_min_pct, etp_mm, humidite_sol_m3m3
FROM silver.meteo_jour;

-- ------------------------- fait_detection_satellite -------------------------
-- Rapprochement FIRMS -> BDIFF : même commune d'aujourd'hui (code_insee_actuel),
-- alerte entre la veille et le lendemain de la détection ; on retient le plus grand feu.
INSERT INTO gold.fait_detection_satellite
SELECT d.detection_id, to_char(d.date, 'YYYYMMDD')::int, d.heure_utc, cv.commune_sk, d.lat, d.lon,
       d.capteur, d.confiance, d.frp_mw, d.jour_nuit, d.type_point,
       (SELECT f.incendie_id
          FROM gold.fait_incendie f JOIN gold.dim_commune fc USING (commune_sk) JOIN gold.dim_date dd USING (date_id)
         WHERE fc.code_insee_actuel = cv.code_insee_actuel
           AND dd.date BETWEEN d.date - 1 AND d.date + 1
         ORDER BY f.surface_parcourue_ha DESC LIMIT 1)
FROM silver.detection d
LEFT JOIN gold.dim_commune cv ON cv.code_insee = d.code_insee AND cv.est_courante;

-- ---------------------------- fait_activite_sdis ----------------------------
INSERT INTO gold.fait_activite_sdis
SELECT annee, service, code_dep, nb_feux_vegetation, nb_incendies, nb_interventions
FROM silver.sdis_activite
WHERE code_dep IN (SELECT code_dep FROM gold.dim_departement);

-- ---------------------------- fait_finances_sdis ----------------------------
INSERT INTO gold.fait_finances_sdis
SELECT f.annee, f.code_dep, a.agregat_id, sum(f.montant_eur), sum(f.montant_eur_par_hab)
FROM silver.sdis_finances f JOIN gold.dim_agregat_financier a ON a.libelle = f.agregat
GROUP BY f.annee, f.code_dep, a.agregat_id;

-- ------------------------ Table de features ML ------------------------
-- Une ligne = un département de Nouvelle-Aquitaine x un jour (gold.periode : jours couverts par la BDIFF
-- et la météo, 2006-2025 aujourd'hui), jours sans feu compris.
-- Mêmes variables que le tableau `modele` du notebook.
CREATE TABLE gold.ml_departement_jour AS
WITH feux AS (
    SELECT code_dep, date_id, count(*) AS nb_feux, sum(surface_parcourue_ha) AS surface_ha
    FROM gold.fait_incendie GROUP BY code_dep, date_id
),
grille AS (
    SELECT d.*, dep.code_dep
    FROM gold.dim_date d
    CROSS JOIN (SELECT code_dep FROM gold.dim_departement WHERE est_nouvelle_aquitaine) dep
    CROSS JOIN gold.periode p
    WHERE d.date BETWEEN p.date_debut_ml AND p.date_fin_ml
),
base AS (
    SELECT g.date_id, g.code_dep, m.tmax_c, m.tmoy_c, m.pluie_mm, m.vent_max_kmh, m.rafale_max_kmh,
           m.hr_min_pct, m.etp_mm, m.humidite_sol_m3m3,
           g.date, g.mois, g.jour_annee, g.jour_semaine - 1 AS jour_semaine,   -- 0 = lundi (pandas)
           g.est_saison_feux,
           COALESCE(f.nb_feux, 0) AS nb_feux, COALESCE(f.surface_ha, 0) AS surface_brulee_ha,
           p.niveau AS niveau_mdf_j1
    FROM grille g
    LEFT JOIN gold.fait_meteo_jour m ON m.code_dep = g.code_dep AND m.date_id = g.date_id
    LEFT JOIN feux f ON f.code_dep = g.code_dep AND f.date_id = g.date_id
    LEFT JOIN gold.fait_prevision_danger p ON p.code_dep = g.code_dep AND p.date_id = g.date_id AND p.echeance_j = 1
),
cumuls AS (
    SELECT *,
           (nb_feux > 0)::int AS feu,
           sum(pluie_mm) OVER w7  AS pluie_7j_mm,
           sum(pluie_mm) OVER w30 AS pluie_30j_mm,
           avg(tmax_c)   OVER w7  AS tmax_moy_7j_c,
           sum(etp_mm)   OVER w30 AS etp_30j_mm,
           sum((pluie_mm >= 1)::int) OVER (PARTITION BY code_dep ORDER BY date ROWS UNBOUNDED PRECEDING) AS periode_,
           lead((nb_feux > 0)::int) OVER (PARTITION BY code_dep ORDER BY date) AS feu_lendemain
    FROM base
    WINDOW w7  AS (PARTITION BY code_dep ORDER BY date ROWS 6 PRECEDING),
           w30 AS (PARTITION BY code_dep ORDER BY date ROWS 29 PRECEDING)
)
SELECT date_id, code_dep, tmax_c, tmoy_c, pluie_mm, vent_max_kmh, rafale_max_kmh, hr_min_pct, etp_mm,
       humidite_sol_m3m3, date, mois, jour_annee, jour_semaine, est_saison_feux, nb_feux, surface_brulee_ha,
       niveau_mdf_j1, feu, pluie_7j_mm, pluie_30j_mm, tmax_moy_7j_c, etp_30j_mm, feu_lendemain,
       pluie_30j_mm - etp_30j_mm AS bilan_hydrique_30j_mm,
       CASE WHEN pluie_mm IS NOT NULL
            THEN row_number() OVER (PARTITION BY code_dep, periode_ ORDER BY date) - 1 END AS jours_sans_pluie
FROM cumuls;
ALTER TABLE gold.ml_departement_jour ADD PRIMARY KEY (date_id, code_dep);
ALTER TABLE gold.ml_departement_jour
    ADD FOREIGN KEY (date_id) REFERENCES gold.dim_date (date_id),
    ADD FOREIGN KEY (code_dep) REFERENCES gold.dim_departement (code_dep);

-- Pyrénées-Atlantiques : pas de données BDIFF en 2010-2011 -> cible inconnue, pas 0
UPDATE gold.ml_departement_jour SET nb_feux = NULL, surface_brulee_ha = NULL, feu = NULL
WHERE code_dep = '64' AND extract(year FROM date) IN (2010, 2011);
UPDATE gold.ml_departement_jour SET feu_lendemain = NULL
WHERE code_dep = '64' AND date BETWEEN DATE '2009-12-31' AND DATE '2011-12-30';
