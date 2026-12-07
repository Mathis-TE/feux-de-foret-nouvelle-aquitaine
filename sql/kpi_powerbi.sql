-- =====================================================================
-- Schéma bi : vues prêtes pour Power BI (une vue = une table du rapport).
-- Recréé à chaque exécution du pipeline, après la couche gold.
-- Les KPI suivent l'atelier KPI (docs/kpi/GXX_Atelier1_KPI_v2.pdf) :
--   KPI de décision C  : couverture des départs par le dispositif renforcé
--   P1                 : part des départs dans la zone prioritaire
--   P2 / P3            : couverture temporelle du seuil dans / hors zone
--   compagnons         : jours-dispositif consommés, jours déclenchés sans départ
-- Niveau utilisé : niveau Météo des forêts annoncé la veille (échéance J+1).
-- =====================================================================
DROP SCHEMA IF EXISTS bi CASCADE;
CREATE SCHEMA bi;

-- ---------------------------------------------------------------------
-- Zone prioritaire de Gironde : communes (territoire actuel) classées par
-- densité de départs 2006-2020, ajoutées jusqu'à couvrir 20 % de la surface.
-- Définie AVANT la période évaluée (2021 et après) pour ne pas s'auto-valider. Ces bornes sont un
-- choix de méthode (atelier KPI), volontairement fixes : la zone ne bouge pas quand une année s'ajoute.
-- ---------------------------------------------------------------------
CREATE VIEW bi.zone_prioritaire AS
WITH communes AS (
    SELECT code_insee AS code_insee_actuel, nom, surface_ha
    FROM gold.dim_commune WHERE est_courante AND code_dep = '33' AND surface_ha > 0
),
departs AS (
    SELECT c.code_insee_actuel, count(*) AS departs_2006_2020
    FROM gold.fait_incendie f
    JOIN gold.dim_commune c USING (commune_sk)
    JOIN gold.dim_date d USING (date_id)
    WHERE f.code_dep = '33' AND d.annee BETWEEN 2006 AND 2020
    GROUP BY c.code_insee_actuel
),
classe AS (
    SELECT m.*, coalesce(p.departs_2006_2020, 0) AS departs_2006_2020,
           1000.0 * coalesce(p.departs_2006_2020, 0) / m.surface_ha AS densite_pour_1000_ha,
           sum(m.surface_ha) OVER (ORDER BY coalesce(p.departs_2006_2020, 0) / m.surface_ha DESC, m.code_insee_actuel)
               - m.surface_ha AS surface_cumulee_avant
    FROM communes m LEFT JOIN departs p USING (code_insee_actuel)
)
SELECT code_insee_actuel, nom, surface_ha, departs_2006_2020,
       round(densite_pour_1000_ha::numeric, 3) AS densite_pour_1000_ha,
       surface_cumulee_avant < 0.20 * (SELECT sum(surface_ha) FROM communes) AS en_zone
FROM classe;

-- ---------------------------------------------------------------------
-- Communes (territoire actuel) : pour la carte D1 et les classements.
-- ---------------------------------------------------------------------
CREATE VIEW bi.commune AS
SELECT c.code_insee AS code_insee_actuel, c.nom AS commune, c.code_dep, dp.nom AS departement,
       c.lat, c.lon, c.surface_ha, c.population,
       coalesce(z.en_zone, false) AS zone_prioritaire
FROM gold.dim_commune c
JOIN gold.dim_departement dp USING (code_dep)
LEFT JOIN bi.zone_prioritaire z ON z.code_insee_actuel = c.code_insee
WHERE c.est_courante AND c.origine = 'COG';

-- ---------------------------------------------------------------------
-- Un feu = une ligne, avec tout ce qu'il faut pour filtrer dans Power BI.
-- ---------------------------------------------------------------------
CREATE VIEW bi.feu AS
SELECT f.incendie_id, d.date, d.annee, d.mois, d.jour_semaine, extract(hour FROM f.heure_alerte)::int AS heure,
       d.est_saison_feux,
       f.code_dep, dp.nom AS departement, dp.est_nouvelle_aquitaine,
       v.code_insee AS code_insee_a_date, v.nom AS commune_a_date,
       v.code_insee_actuel, a.nom AS commune_actuelle,
       coalesce(z.en_zone, false) AS zone_prioritaire,
       ca.libelle AS cause, ca.famille AS famille_cause,
       f.surface_parcourue_ha, f.surface_foret_ha,
       CASE WHEN f.surface_parcourue_ha < 1 THEN '1. < 1 ha'
            WHEN f.surface_parcourue_ha < 10 THEN '2. 1-10 ha'
            WHEN f.surface_parcourue_ha < 100 THEN '3. 10-100 ha'
            WHEN f.surface_parcourue_ha < 1000 THEN '4. 100-1 000 ha'
            ELSE '5. >= 1 000 ha' END AS classe_taille,
       p.niveau AS niveau_annonce_veille, n.libelle AS niveau_libelle,
       p.niveau IS NOT NULL AS dans_fenetre_publication
FROM gold.fait_incendie f
JOIN gold.dim_date d USING (date_id)
JOIN gold.dim_departement dp USING (code_dep)
JOIN gold.dim_commune v USING (commune_sk)
LEFT JOIN gold.dim_commune a ON a.code_insee = v.code_insee_actuel AND a.est_courante
LEFT JOIN bi.zone_prioritaire z ON z.code_insee_actuel = v.code_insee_actuel
JOIN gold.dim_cause ca USING (cause_id)
LEFT JOIN gold.fait_prevision_danger p ON p.code_dep = f.code_dep AND p.date_id = f.date_id AND p.echeance_j = 1
LEFT JOIN gold.dim_niveau_danger n ON n.niveau = p.niveau;

-- ---------------------------------------------------------------------
-- Un département × un jour (Nouvelle-Aquitaine, période de gold.ml_departement_jour) : météo, feux, niveau.
-- ---------------------------------------------------------------------
CREATE VIEW bi.jour_departement AS
SELECT m.date, extract(year FROM m.date)::int AS annee, m.mois, m.code_dep, dp.nom AS departement,
       m.nb_feux, m.surface_brulee_ha, m.feu, m.niveau_mdf_j1 AS niveau_annonce_veille,
       n.libelle AS niveau_libelle,
       m.tmax_c, m.pluie_mm, m.vent_max_kmh, m.hr_min_pct, m.humidite_sol_m3m3,
       m.pluie_7j_mm, m.pluie_30j_mm, m.bilan_hydrique_30j_mm, m.jours_sans_pluie,
       CASE WHEN m.jours_sans_pluie IS NULL THEN NULL
            WHEN m.jours_sans_pluie = 0 THEN '0'
            WHEN m.jours_sans_pluie <= 3 THEN '1-3'
            WHEN m.jours_sans_pluie <= 7 THEN '4-7'
            WHEN m.jours_sans_pluie <= 14 THEN '8-14'
            WHEN m.jours_sans_pluie <= 30 THEN '15-30'
            ELSE '> 30' END AS classe_jours_sans_pluie
FROM gold.ml_departement_jour m
JOIN gold.dim_departement dp USING (code_dep)
LEFT JOIN gold.dim_niveau_danger n ON n.niveau = m.niveau_mdf_j1;

-- ---------------------------------------------------------------------
-- KPI des seuils uniques (options A = « élevé » partout, B = « modéré » partout),
-- par département de la région et par saison comparable (Météo des forêts et BDIFF disponibles :
-- gold.periode, 2024-2025 aujourd'hui).
-- ---------------------------------------------------------------------
CREATE VIEW bi.kpi_seuil AS
WITH jour AS (
    SELECT p.code_dep, d.annee AS saison, p.niveau, count(f.incendie_id) AS nb_feux
    FROM gold.fait_prevision_danger p
    JOIN gold.dim_date d USING (date_id)
    JOIN gold.dim_departement dp USING (code_dep)
    LEFT JOIN gold.fait_incendie f ON f.code_dep = p.code_dep AND f.date_id = p.date_id
    CROSS JOIN gold.periode pe
    WHERE p.echeance_j = 1 AND dp.est_nouvelle_aquitaine
      AND d.annee BETWEEN pe.annee_debut_comparable AND pe.annee_fin_comparable
    GROUP BY p.code_dep, d.annee, d.date, p.niveau
)
SELECT j.code_dep, dp.nom AS departement, j.saison, s.seuil, n.libelle AS seuil_libelle,
       count(*) AS jours_publies,
       count(*) FILTER (WHERE j.niveau >= s.seuil) AS jours_dispositif,
       count(*) FILTER (WHERE j.niveau >= s.seuil AND j.nb_feux = 0) AS jours_dispositif_sans_depart,
       sum(j.nb_feux) AS departs_fenetre,
       coalesce(sum(j.nb_feux) FILTER (WHERE j.niveau >= s.seuil), 0) AS departs_couverts
FROM jour j
CROSS JOIN (VALUES (2), (3), (4)) AS s(seuil)
JOIN gold.dim_niveau_danger n ON n.niveau = s.seuil
JOIN gold.dim_departement dp USING (code_dep)
GROUP BY j.code_dep, dp.nom, j.saison, s.seuil, n.libelle;

-- ---------------------------------------------------------------------
-- KPI des trois options, Gironde, saisons comparables (gold.periode, 2024-2025 aujourd'hui ; Météo des forêts réelle).
-- A : niveau >= 3 partout ; B : niveau >= 2 partout ; C : >= 2 en zone prioritaire, >= 3 ailleurs.
-- jours_dispositif_equivalents = part de surface couverte × jours (approximation de l'atelier KPI).
-- ---------------------------------------------------------------------
CREATE VIEW bi.kpi_options AS
WITH jour AS (
    SELECT p.date_id, d.annee AS saison, p.niveau
    FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id) CROSS JOIN gold.periode pe
    WHERE p.code_dep = '33' AND p.echeance_j = 1
      AND d.annee BETWEEN pe.annee_debut_comparable AND pe.annee_fin_comparable
),
feu AS (
    SELECT f.date_id, coalesce(z.en_zone, false) AS en_zone
    FROM gold.fait_incendie f
    JOIN gold.dim_commune v USING (commune_sk)
    LEFT JOIN bi.zone_prioritaire z ON z.code_insee_actuel = v.code_insee_actuel
    WHERE f.code_dep = '33'
),
part_zone AS (
    SELECT sum(surface_ha) FILTER (WHERE en_zone) / sum(surface_ha) AS part_surface FROM bi.zone_prioritaire
),
option AS (
    SELECT * FROM (VALUES ('A', 'A. Renfort seulement si danger « élevé » ou plus', 3, 3),
                          ('B', 'B. Renfort dès le danger « modéré »', 2, 2),
                          ('C', 'C. Dès « modéré » en communes prioritaires, dès « élevé » ailleurs', 2, 3)) AS o(code, libelle, seuil_zone, seuil_hors_zone)
),
jour_option AS (
    SELECT o.code, j.saison, j.date_id, j.niveau >= o.seuil_zone AS declenche_zone,
           j.niveau >= o.seuil_hors_zone AS declenche_hors_zone,
           (SELECT count(*) FROM feu WHERE feu.date_id = j.date_id AND feu.en_zone) AS departs_zone,
           (SELECT count(*) FROM feu WHERE feu.date_id = j.date_id AND NOT feu.en_zone) AS departs_hors_zone
    FROM option o CROSS JOIN jour j
)
SELECT o.code AS option, o.libelle, jo.saison,
       sum(jo.departs_zone + jo.departs_hors_zone) AS departs_fenetre,
       sum(jo.departs_zone) AS departs_zone,
       sum(CASE WHEN jo.declenche_zone THEN jo.departs_zone ELSE 0 END)
         + sum(CASE WHEN jo.declenche_hors_zone THEN jo.departs_hors_zone ELSE 0 END) AS departs_couverts,
       sum(CASE WHEN jo.declenche_zone THEN jo.departs_zone ELSE 0 END) AS departs_couverts_zone,
       sum(CASE WHEN jo.declenche_hors_zone THEN jo.departs_hors_zone ELSE 0 END) AS departs_couverts_hors_zone,
       round((max(pz.part_surface) * count(*) FILTER (WHERE jo.declenche_zone)
              + (1 - max(pz.part_surface)) * count(*) FILTER (WHERE jo.declenche_hors_zone))::numeric, 1)
           AS jours_dispositif_equivalents,
       count(*) FILTER (WHERE (jo.declenche_zone OR jo.declenche_hors_zone)
                          AND (CASE WHEN jo.declenche_zone THEN jo.departs_zone ELSE 0 END)
                            + (CASE WHEN jo.declenche_hors_zone THEN jo.departs_hors_zone ELSE 0 END) = 0)
           AS jours_declenches_sans_depart,
       count(*) FILTER (WHERE jo.declenche_zone OR jo.declenche_hors_zone) AS jours_declenches,
       count(*) FILTER (WHERE jo.declenche_zone) AS jours_renfort_zone,
       count(*) FILTER (WHERE jo.declenche_hors_zone) AS jours_renfort_hors_zone,
       round(max(pz.part_surface)::numeric, 3) AS part_surface_zone
FROM jour_option jo
JOIN option o ON o.code = jo.code
CROSS JOIN part_zone pz
GROUP BY o.code, o.libelle, jo.saison;

-- ---------------------------------------------------------------------
-- Activité et budget des SDIS (annuel).
-- ---------------------------------------------------------------------
CREATE VIEW bi.sdis_activite AS
SELECT a.annee, a.code_dep, dp.nom AS departement, dp.est_nouvelle_aquitaine, a.service,
       a.nb_interventions, a.nb_incendies, a.nb_feux_vegetation
FROM gold.fait_activite_sdis a JOIN gold.dim_departement dp USING (code_dep);

CREATE VIEW bi.sdis_finances AS
SELECT f.annee, f.code_dep, dp.nom AS departement, dp.est_nouvelle_aquitaine,
       ag.libelle AS agregat, ag.famille, f.montant_eur, f.montant_eur_par_hab
FROM gold.fait_finances_sdis f
JOIN gold.dim_departement dp USING (code_dep)
JOIN gold.dim_agregat_financier ag USING (agregat_id);

-- Détections satellite (FIRMS) rattachées à une commune de la région
CREATE VIEW bi.detection AS
SELECT s.detection_id, d.date, d.annee, s.heure_utc, s.lat, s.lon, s.capteur, s.confiance, s.frp_mw,
       s.jour_nuit, s.type_point, c.code_dep, c.code_insee_actuel, s.incendie_id IS NOT NULL AS rapprochee_bdiff
FROM gold.fait_detection_satellite s
JOIN gold.dim_date d USING (date_id)
LEFT JOIN gold.dim_commune c USING (commune_sk);

-- =====================================================================
-- Page « Météo et feux » : liens entre la météo et les jours de feu.
-- Ce sont des corrélations (les deux varient ensemble), pas des causes.
-- Périmètre : 12 départements de Nouvelle-Aquitaine × jours de gold.ml_departement_jour (2006-2025 aujourd'hui).
-- =====================================================================

-- Taux de jours avec au moins un feu, par dixième (décile) de chaque variable météo.
-- Décile 1 = jours les moins favorables au feu, décile 10 = les plus favorables
-- (plus chauds, plus secs, plus venteux).
CREATE VIEW bi.meteo_decile AS
WITH v AS (
    SELECT 1 AS ordre, 'Humidité du sol' AS variable, -humidite_sol_m3m3 AS x, feu FROM gold.ml_departement_jour
    UNION ALL SELECT 2, 'Humidité de l''air', -hr_min_pct, feu FROM gold.ml_departement_jour
    UNION ALL SELECT 3, 'Température', tmax_c, feu FROM gold.ml_departement_jour
    UNION ALL SELECT 4, 'Vent', vent_max_kmh, feu FROM gold.ml_departement_jour
),
d AS (
    SELECT ordre, variable, feu, ntile(10) OVER (PARTITION BY variable ORDER BY x) AS decile
    FROM v WHERE x IS NOT NULL
)
SELECT ordre, variable, decile, count(*) AS nb_jours, sum(feu) AS nb_jours_feu,
       sum(feu)::double precision / count(*) AS taux_jours_feu
FROM d GROUP BY ordre, variable, decile;

-- Force du lien (corrélation de Pearson) entre chaque variable météo et le fait qu'un feu parte ce jour-là.
CREATE VIEW bi.meteo_correlation AS
WITH c AS (
    SELECT 'Humidité de l''air' AS variable, corr(feu, hr_min_pct) AS r FROM gold.ml_departement_jour
    UNION ALL SELECT 'Humidité du sol', corr(feu, humidite_sol_m3m3) FROM gold.ml_departement_jour
    UNION ALL SELECT 'Évaporation', corr(feu, etp_mm) FROM gold.ml_departement_jour
    UNION ALL SELECT 'Température', corr(feu, tmax_c) FROM gold.ml_departement_jour
    UNION ALL SELECT 'Pluie des 30 derniers jours', corr(feu, pluie_30j_mm) FROM gold.ml_departement_jour
    UNION ALL SELECT 'Jours sans pluie', corr(feu, jours_sans_pluie) FROM gold.ml_departement_jour
    UNION ALL SELECT 'Pluie du jour', corr(feu, pluie_mm) FROM gold.ml_departement_jour
    UNION ALL SELECT 'Vent', corr(feu, vent_max_kmh) FROM gold.ml_departement_jour
)
SELECT variable, r AS correlation, abs(r) AS force_du_lien,
       CASE WHEN r > 0 THEN 'Plus il y en a, plus il y a de feux' ELSE 'Moins il y en a, plus il y a de feux' END AS sens
FROM c;

-- Jours « chauds et secs » : plus de 23 °C et moins de 45 % d'humidité de l'air au plus sec de la journée.
CREATE VIEW bi.meteo_regime AS
WITH j AS (
    SELECT CASE WHEN tmax_c >= 23 AND hr_min_pct <= 45 THEN 'Jours chauds et secs' ELSE 'Autres jours' END AS type_jour,
           nb_feux
    FROM gold.ml_departement_jour
    WHERE tmax_c IS NOT NULL AND hr_min_pct IS NOT NULL
),
t AS (
    SELECT type_jour, count(*) AS nb_jours, sum(nb_feux) AS nb_feux FROM j GROUP BY type_jour
)
SELECT type_jour, nb_jours, nb_feux,
       nb_jours::double precision / sum(nb_jours) OVER () AS part_jours,
       nb_feux::double precision / sum(nb_feux) OVER () AS part_feux
FROM t;

-- Concentration en Gironde (toutes les années de la BDIFF) : part de la surface et part des feux des communes prioritaires.
CREATE VIEW bi.concentration_zone AS
WITH s AS (
    SELECT CASE WHEN en_zone THEN 'Communes prioritaires' ELSE 'Autres communes' END AS groupe, sum(surface_ha) AS surface_ha
    FROM bi.zone_prioritaire GROUP BY 1
),
f AS (
    SELECT CASE WHEN zone_prioritaire THEN 'Communes prioritaires' ELSE 'Autres communes' END AS groupe, count(*) AS nb_feux
    FROM bi.feu WHERE code_dep = '33' AND code_insee_actuel IS NOT NULL GROUP BY 1
)
SELECT s.groupe, s.surface_ha, f.nb_feux,
       s.surface_ha / sum(s.surface_ha) OVER () AS part_surface,
       f.nb_feux::double precision / sum(f.nb_feux) OVER () AS part_feux
FROM s JOIN f USING (groupe);

-- Taille des feux selon la pluie des 7 jours précédents (Nouvelle-Aquitaine, période de la table ML).
-- Ce n'est pas une durée d'extinction (absente de la BDIFF) : on regarde si les feux deviennent grands.
CREATE VIEW bi.pluie_taille AS
WITH f AS (
    SELECT f.code_dep, f.surface_parcourue_ha AS s, m.pluie_7j_mm AS p7
    FROM bi.feu f
    JOIN gold.ml_departement_jour m ON m.code_dep = f.code_dep AND m.date = f.date
    WHERE f.est_nouvelle_aquitaine AND m.pluie_7j_mm IS NOT NULL
)
SELECT code_dep,
       CASE WHEN p7 < 1 THEN 1 WHEN p7 < 10 THEN 2 WHEN p7 < 30 THEN 3 ELSE 4 END AS ordre,
       CASE WHEN p7 < 1 THEN 'Semaine sèche (moins de 1 mm)' WHEN p7 < 10 THEN '1 à 10 mm'
            WHEN p7 < 30 THEN '10 à 30 mm' ELSE 'Semaine pluvieuse (30 mm et plus)' END AS pluie_7_jours,
       count(*) AS nb_feux,
       count(*) FILTER (WHERE s >= 1) AS nb_feux_1ha,
       count(*) FILTER (WHERE s >= 10) AS nb_feux_10ha,
       sum(s) AS surface_ha
FROM f GROUP BY 1, 2, 3;
