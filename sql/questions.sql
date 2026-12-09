-- =====================================================================
-- Une requête par question atomique (rapport sur les données, section 2.3), hors machine learning.
-- Exécutées par pipeline/requetes.py, résultats dans docs/resultats-requetes.md.
-- Chaque bloc commence par une ligne « -- @ CODE | question ».
-- Gironde = '33'. Feux = fiches BDIFF (gold.fait_incendie), 2006-2025.
-- =====================================================================

-- @ LOC-1 | Combien de départs de feu chaque commune de Gironde a-t-elle connus, par année ? (20 communes les plus touchées, territoire actuel)
WITH f AS (
    SELECT c.code_insee_actuel, d.annee
    FROM gold.fait_incendie f JOIN gold.dim_commune c USING (commune_sk) JOIN gold.dim_date d USING (date_id)
    WHERE f.code_dep = '33'
)
SELECT a.nom AS commune, count(*) AS total_2006_2025,
       count(*) FILTER (WHERE annee BETWEEN 2006 AND 2010) AS "2006-10",
       count(*) FILTER (WHERE annee BETWEEN 2011 AND 2015) AS "2011-15",
       count(*) FILTER (WHERE annee BETWEEN 2016 AND 2020) AS "2016-20",
       count(*) FILTER (WHERE annee BETWEEN 2021 AND 2025) AS "2021-25",
       count(*) FILTER (WHERE annee = 2025) AS "2025"
FROM f JOIN gold.dim_commune a ON a.code_insee = f.code_insee_actuel AND a.est_courante
GROUP BY a.nom ORDER BY total_2006_2025 DESC LIMIT 20;

-- @ LOC-2 | Quelle surface a été parcourue dans chaque commune de Gironde, par année ? (15 premières communes)
WITH f AS (
    SELECT c.code_insee_actuel, d.annee, f.surface_parcourue_ha AS s
    FROM gold.fait_incendie f JOIN gold.dim_commune c USING (commune_sk) JOIN gold.dim_date d USING (date_id)
    WHERE f.code_dep = '33'
),
an AS (SELECT code_insee_actuel, annee, sum(s) AS s FROM f GROUP BY 1, 2)
SELECT a.nom AS commune, round(sum(s)::numeric, 1) AS surface_ha_2006_2025,
       (array_agg(annee ORDER BY s DESC))[1] AS pire_annee,
       round(max(s)::numeric, 1) AS surface_pire_annee_ha,
       round(100 * max(s) / sum(s))::int AS part_pire_annee_pct
FROM an JOIN gold.dim_commune a ON a.code_insee = an.code_insee_actuel AND a.est_courante
GROUP BY a.nom ORDER BY sum(s) DESC LIMIT 15;

-- @ LOC-3 | Quelle part des départs se concentre dans les communes les plus touchées ? (Gironde)
WITH c AS (
    SELECT cc.code_insee_actuel, count(*) AS n
    FROM gold.fait_incendie f JOIN gold.dim_commune cc USING (commune_sk)
    WHERE f.code_dep = '33' GROUP BY 1
),
r AS (SELECT n, sum(n) OVER (ORDER BY n DESC ROWS UNBOUNDED PRECEDING) AS cum, sum(n) OVER () AS tot,
             row_number() OVER (ORDER BY n DESC) AS rang FROM c)
SELECT (SELECT count(*) FROM gold.dim_commune WHERE est_courante AND code_dep = '33') AS communes_gironde,
       (SELECT count(*) FROM c) AS communes_touchees_au_moins_une_fois,
       min(rang) FILTER (WHERE cum >= 0.5 * tot) AS communes_pour_50pct_des_departs,
       min(rang) FILTER (WHERE cum >= 0.8 * tot) AS communes_pour_80pct_des_departs,
       round(100.0 * max(cum) FILTER (WHERE rang = 10) / max(tot), 1) AS part_10_premieres_pct
FROM r;

-- @ LOC-4 | Combien de départs par commune, rapportés à la surface de la commune ? (Gironde, communes avec au moins 10 départs)
WITH c AS (
    SELECT cc.code_insee_actuel, count(*) AS n
    FROM gold.fait_incendie f JOIN gold.dim_commune cc USING (commune_sk)
    WHERE f.code_dep = '33' GROUP BY 1 HAVING count(*) >= 10
)
SELECT a.nom AS commune, c.n AS departs, round(a.surface_ha::numeric) AS surface_commune_ha,
       round((1000 * c.n / a.surface_ha)::numeric, 2) AS departs_pour_1000_ha
FROM c JOIN gold.dim_commune a ON a.code_insee = c.code_insee_actuel AND a.est_courante
ORDER BY departs_pour_1000_ha DESC LIMIT 15;

-- @ TEMP-1 | Combien de départs par mois de l'année ? (Gironde et Nouvelle-Aquitaine)
SELECT d.mois,
       count(*) FILTER (WHERE f.code_dep = '33') AS departs_gironde,
       round(100.0 * count(*) FILTER (WHERE f.code_dep = '33') / sum(count(*) FILTER (WHERE f.code_dep = '33')) OVER (), 1) AS part_gironde_pct,
       count(*) AS departs_nouvelle_aquitaine,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_na_pct
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
WHERE dp.est_nouvelle_aquitaine
GROUP BY d.mois ORDER BY d.mois;

-- @ TEMP-2 | À quelle heure les départs sont-ils alertés ? (Gironde, heure locale de première alerte)
SELECT extract(hour FROM heure_alerte)::int AS heure, count(*) AS departs,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_pct
FROM gold.fait_incendie WHERE code_dep = '33'
GROUP BY 1 ORDER BY 1;

-- @ TEMP-3 | Le nombre de départs varie-t-il selon le jour de la semaine ? (Gironde)
SELECT d.jour_semaine AS jour_iso, (ARRAY['lundi','mardi','mercredi','jeudi','vendredi','samedi','dimanche'])[d.jour_semaine] AS jour, count(*) AS departs,
       round(count(*)::numeric / (SELECT count(*) FROM gold.dim_date x
                                   WHERE x.jour_semaine = d.jour_semaine AND x.annee BETWEEN 2006 AND 2025), 3)
           AS departs_par_jour_moyen
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
WHERE f.code_dep = '33' GROUP BY d.jour_semaine ORDER BY d.jour_semaine;

-- @ TEMP-4 | Comment le nombre annuel de départs évolue-t-il depuis 2006 ? (Gironde, région, France)
SELECT d.annee,
       count(*) FILTER (WHERE f.code_dep = '33') AS departs_gironde,
       round(sum(f.surface_parcourue_ha) FILTER (WHERE f.code_dep = '33')::numeric, 1) AS surface_gironde_ha,
       count(*) FILTER (WHERE dp.est_nouvelle_aquitaine) AS departs_na,
       count(*) AS departs_france
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
GROUP BY d.annee ORDER BY d.annee;

-- @ MET-1 | Quelle pluie est tombée sur les 7 et 30 jours précédents, les jours avec ou sans départ ? (Nouvelle-Aquitaine, juin-septembre)
SELECT CASE feu WHEN 1 THEN 'jour avec départ' ELSE 'jour sans départ' END AS jour,
       count(*) AS jours_departement,
       round(avg(pluie_7j_mm)::numeric, 1) AS pluie_7j_moy_mm,
       round(avg(pluie_30j_mm)::numeric, 1) AS pluie_30j_moy_mm,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY pluie_30j_mm))::numeric, 1) AS pluie_30j_mediane_mm
FROM gold.ml_departement_jour
WHERE est_saison_feux AND feu IS NOT NULL AND pluie_mm IS NOT NULL
GROUP BY feu ORDER BY feu DESC;

-- @ MET-2 | Depuis combien de jours n'avait-il pas plu (>= 1 mm) ? Part des jours avec départ selon la sécheresse (Nouvelle-Aquitaine, toute l'année)
SELECT CASE WHEN jours_sans_pluie = 0 THEN '0 (jour de pluie)' WHEN jours_sans_pluie <= 3 THEN '1-3'
            WHEN jours_sans_pluie <= 7 THEN '4-7' WHEN jours_sans_pluie <= 14 THEN '8-14'
            WHEN jours_sans_pluie <= 30 THEN '15-30' ELSE '> 30' END AS jours_sans_pluie,
       count(*) AS jours_departement, sum(nb_feux) AS departs,
       round(100.0 * avg(feu), 1) AS jours_avec_depart_pct
FROM gold.ml_departement_jour
WHERE feu IS NOT NULL AND jours_sans_pluie IS NOT NULL
GROUP BY 1 ORDER BY min(jours_sans_pluie);

-- @ MET-3 | Quelles température maximale, vent maximal et humidité minimale les jours avec départ ? (Nouvelle-Aquitaine, juin-septembre)
SELECT CASE feu WHEN 1 THEN 'jour avec départ' ELSE 'jour sans départ' END AS jour,
       round(avg(tmax_c)::numeric, 1) AS tmax_moy_c, round(avg(vent_max_kmh)::numeric, 1) AS vent_max_moy_kmh,
       round(avg(rafale_max_kmh)::numeric, 1) AS rafales_moy_kmh, round(avg(hr_min_pct)::numeric, 1) AS humidite_min_moy_pct
FROM gold.ml_departement_jour
WHERE est_saison_feux AND feu IS NOT NULL AND tmax_c IS NOT NULL
GROUP BY feu ORDER BY feu DESC;

-- @ MET-4 | Quel bilan hydrique (pluie - ETP sur 30 jours) et quelle humidité du sol ? Part des jours avec départ par quintile de bilan (Nouvelle-Aquitaine, juin-septembre)
WITH q AS (
    SELECT *, ntile(5) OVER (ORDER BY bilan_hydrique_30j_mm) AS quintile
    FROM gold.ml_departement_jour
    WHERE est_saison_feux AND feu IS NOT NULL AND bilan_hydrique_30j_mm IS NOT NULL
)
SELECT quintile AS quintile_bilan_1_le_plus_sec,
       round(min(bilan_hydrique_30j_mm)::numeric) || ' à ' || round(max(bilan_hydrique_30j_mm)::numeric) AS bilan_30j_mm,
       round(avg(humidite_sol_m3m3)::numeric, 3) AS humidite_sol_moy_m3m3,
       count(*) AS jours_departement, round(100.0 * avg(feu), 1) AS jours_avec_depart_pct
FROM q GROUP BY quintile ORDER BY quintile;

-- @ IND-1 | Quel niveau la Météo des forêts a-t-elle annoncé la veille (J+1) ? Jours couverts par saison et département (Nouvelle-Aquitaine)
SELECT dp.nom AS departement, d.annee AS saison, count(*) AS jours_publies, min(d.date) AS premier_jour, max(d.date) AS dernier_jour,
       count(*) FILTER (WHERE p.niveau = 1) AS faible, count(*) FILTER (WHERE p.niveau = 2) AS modere,
       count(*) FILTER (WHERE p.niveau = 3) AS eleve, count(*) FILTER (WHERE p.niveau = 4) AS tres_eleve
FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
WHERE p.echeance_j = 1 AND dp.est_nouvelle_aquitaine
GROUP BY dp.nom, d.annee ORDER BY dp.nom, d.annee;

-- @ IND-2 | Pour chaque niveau annoncé, quelle part des jours a connu au moins un départ ? (Gironde, saisons 2024-2025)
WITH j AS (
    SELECT p.niveau, d.date, count(f.incendie_id) AS n
    FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id)
    LEFT JOIN gold.fait_incendie f ON f.code_dep = p.code_dep AND f.date_id = p.date_id
    WHERE p.code_dep = '33' AND p.echeance_j = 1 AND d.annee BETWEEN 2024 AND 2025
    GROUP BY p.niveau, d.date
)
SELECT n.libelle AS niveau_annonce, count(*) AS jours, count(*) FILTER (WHERE j.n > 0) AS jours_avec_depart,
       round(100.0 * count(*) FILTER (WHERE j.n > 0) / count(*), 1) AS jours_avec_depart_pct, sum(j.n) AS departs
FROM j JOIN gold.dim_niveau_danger n USING (niveau) GROUP BY j.niveau, n.libelle ORDER BY j.niveau;

-- @ IND-3 | Combien de départs sont survenus des jours annoncés « faible » ou « modéré » ? (Gironde, saisons 2024-2025)
SELECT n.libelle AS niveau_annonce_veille, count(*) AS departs,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_des_departs_en_saison_pct,
       round(sum(f.surface_parcourue_ha)::numeric, 1) AS surface_ha
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
JOIN gold.fait_prevision_danger p ON p.code_dep = f.code_dep AND p.date_id = f.date_id AND p.echeance_j = 1
JOIN gold.dim_niveau_danger n ON n.niveau = p.niveau
WHERE f.code_dep = '33' AND d.annee BETWEEN 2024 AND 2025
GROUP BY p.niveau, n.libelle ORDER BY p.niveau;

-- @ IND-4 | Combien de jours par saison chaque niveau a-t-il été annoncé ? (Gironde, J+1)
SELECT d.annee AS saison, count(*) AS jours_publies,
       count(*) FILTER (WHERE p.niveau = 1) AS faible, count(*) FILTER (WHERE p.niveau = 2) AS modere,
       count(*) FILTER (WHERE p.niveau = 3) AS eleve, count(*) FILTER (WHERE p.niveau = 4) AS tres_eleve
FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id)
WHERE p.code_dep = '33' AND p.echeance_j = 1
GROUP BY d.annee ORDER BY d.annee;

-- @ IND-5 | Le niveau J+2 diffère-t-il du niveau J+1 annoncé pour le même jour ? (Nouvelle-Aquitaine, 2024-2026)
SELECT count(*) AS paires_departement_jour,
       round(100.0 * count(*) FILTER (WHERE j2.niveau = j1.niveau) / count(*), 1) AS identique_pct,
       round(100.0 * count(*) FILTER (WHERE j2.niveau < j1.niveau) / count(*), 1) AS j2_sous_estime_pct,
       round(100.0 * count(*) FILTER (WHERE j2.niveau > j1.niveau) / count(*), 1) AS j2_surestime_pct,
       count(*) FILTER (WHERE j1.niveau >= 3 AND j2.niveau < 3) AS eleve_en_j1_mais_pas_en_j2
FROM gold.fait_prevision_danger j1
JOIN gold.fait_prevision_danger j2 ON j2.date_id = j1.date_id AND j2.code_dep = j1.code_dep AND j2.echeance_j = 2
JOIN gold.dim_departement dp ON dp.code_dep = j1.code_dep
WHERE j1.echeance_j = 1 AND dp.est_nouvelle_aquitaine;

-- @ IND-6 | Combien de départs surviennent hors de la période de publication de l'indice ? (Gironde, 2024-2025)
SELECT d.annee, count(*) AS departs,
       count(*) FILTER (WHERE p.date_id IS NULL) AS departs_hors_publication,
       round(100.0 * count(*) FILTER (WHERE p.date_id IS NULL) / count(*), 1) AS part_hors_publication_pct,
       round(sum(f.surface_parcourue_ha) FILTER (WHERE p.date_id IS NULL)::numeric, 1) AS surface_hors_publication_ha
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
LEFT JOIN gold.fait_prevision_danger p ON p.code_dep = f.code_dep AND p.date_id = f.date_id AND p.echeance_j = 1
WHERE f.code_dep = '33' AND d.annee BETWEEN 2024 AND 2025
GROUP BY d.annee ORDER BY d.annee;

-- @ TER-1 | Pour chaque département de la région, quelle part des jours a connu un départ, par niveau annoncé ? (2024-2025)
WITH j AS (
    SELECT p.code_dep, p.niveau, d.date, count(f.incendie_id) AS n
    FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id)
    LEFT JOIN gold.fait_incendie f ON f.code_dep = p.code_dep AND f.date_id = p.date_id
    WHERE p.echeance_j = 1 AND d.annee BETWEEN 2024 AND 2025
    GROUP BY p.code_dep, p.niveau, d.date
)
SELECT dp.nom AS departement,
       round(100.0 * avg((n > 0)::int) FILTER (WHERE niveau = 1), 1) AS faible_pct,
       round(100.0 * avg((n > 0)::int) FILTER (WHERE niveau = 2), 1) AS modere_pct,
       round(100.0 * avg((n > 0)::int) FILTER (WHERE niveau = 3), 1) AS eleve_pct,
       count(*) FILTER (WHERE niveau = 3) AS jours_eleve,
       sum(n) AS departs_en_saison
FROM j JOIN gold.dim_departement dp USING (code_dep)
WHERE dp.est_nouvelle_aquitaine
GROUP BY dp.nom ORDER BY departs_en_saison DESC;

-- @ TER-2 | Combien de départs et quelle surface par département français ? (2006-2025, 15 premiers et rang de la Gironde)
WITH t AS (
    SELECT f.code_dep, count(*) AS departs, sum(f.surface_parcourue_ha) AS surface_ha
    FROM gold.fait_incendie f GROUP BY f.code_dep
),
r AS (
    SELECT t.*, rank() OVER (ORDER BY departs DESC) AS rang_departs, rank() OVER (ORDER BY surface_ha DESC) AS rang_surface
    FROM t
)
SELECT r.rang_surface, r.rang_departs, dp.nom AS departement, r.departs, round(r.surface_ha::numeric) AS surface_ha,
       round((r.surface_ha / r.departs)::numeric, 2) AS surface_moyenne_par_feu_ha
FROM r JOIN gold.dim_departement dp USING (code_dep)
WHERE r.rang_surface <= 15 OR r.code_dep = '33'
ORDER BY r.rang_surface;

-- @ TER-3 | Combien de jours de niveau « élevé » ou plus par département français et par saison ? (20 premiers sur 2024-2026)
SELECT dp.nom AS departement,
       count(*) FILTER (WHERE d.annee = 2024) AS saison_2024,
       count(*) FILTER (WHERE d.annee = 2025) AS saison_2025,
       count(*) FILTER (WHERE d.annee = 2026) AS saison_2026,
       count(*) AS total, count(*) FILTER (WHERE p.niveau = 4) AS dont_tres_eleve
FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
WHERE p.echeance_j = 1 AND p.niveau >= 3
GROUP BY dp.nom, p.code_dep
ORDER BY (p.code_dep = '33') DESC, total DESC LIMIT 21;

-- @ AMP-1 | Quelle part de la surface brûlée vient des feux de plus de 100 ha ? (Gironde)
SELECT CASE WHEN surface_parcourue_ha < 1 THEN '< 1 ha' WHEN surface_parcourue_ha < 10 THEN '1-10 ha'
            WHEN surface_parcourue_ha < 100 THEN '10-100 ha' WHEN surface_parcourue_ha < 1000 THEN '100-1 000 ha'
            ELSE '>= 1 000 ha' END AS taille,
       count(*) AS feux, round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_feux_pct,
       round(sum(surface_parcourue_ha)::numeric) AS surface_ha,
       round((100 * sum(surface_parcourue_ha) / sum(sum(surface_parcourue_ha)) OVER ())::numeric, 1) AS part_surface_pct
FROM gold.fait_incendie WHERE code_dep = '33'
GROUP BY 1 ORDER BY min(surface_parcourue_ha);

-- @ AMP-2 | Quelles conditions météo et quel niveau annoncé les jours de départ des grands feux (>= 100 ha) ? (Gironde)
SELECT d.date, c.nom AS commune, round(f.surface_parcourue_ha::numeric) AS surface_ha,
       m.tmax_c, m.hr_min_pct, m.vent_max_kmh, round(m.pluie_30j_mm::numeric, 1) AS pluie_30j_mm,
       m.jours_sans_pluie, n.libelle AS niveau_annonce_veille
FROM gold.fait_incendie f
JOIN gold.dim_date d USING (date_id) JOIN gold.dim_commune c USING (commune_sk)
LEFT JOIN gold.ml_departement_jour m ON m.code_dep = f.code_dep AND m.date_id = f.date_id
LEFT JOIN gold.fait_prevision_danger p ON p.code_dep = f.code_dep AND p.date_id = f.date_id AND p.echeance_j = 1
LEFT JOIN gold.dim_niveau_danger n ON n.niveau = p.niveau
WHERE f.code_dep = '33' AND f.surface_parcourue_ha >= 100
ORDER BY d.date;

-- @ CAU-1 | Quelle est la répartition des causes en Gironde, et quelle part est inconnue ?
SELECT ca.libelle AS cause, ca.famille, count(*) AS feux,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_tous_feux_pct,
       CASE WHEN ca.libelle = 'Inconnue' THEN NULL
            ELSE round(100.0 * count(*) / sum(count(*)) FILTER (WHERE ca.libelle <> 'Inconnue') OVER (), 1) END
            AS part_causes_connues_pct,
       round(sum(f.surface_parcourue_ha)::numeric) AS surface_ha
FROM gold.fait_incendie f JOIN gold.dim_cause ca USING (cause_id)
WHERE f.code_dep = '33' GROUP BY ca.libelle, ca.famille ORDER BY feux DESC;

-- @ DET-1 | Quelle part des feux a été détectée par satellite, selon leur surface ? (Nouvelle-Aquitaine, période FIRMS chargée, VIIRS)
WITH f AS (
    SELECT f.incendie_id, f.surface_parcourue_ha AS s,
           EXISTS (SELECT 1 FROM gold.fait_detection_satellite x WHERE x.incendie_id = f.incendie_id) AS detecte
    FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
    WHERE dp.est_nouvelle_aquitaine
      AND f.date_id BETWEEN (SELECT min(date_id) FROM gold.fait_detection_satellite)
                        AND (SELECT max(date_id) FROM gold.fait_detection_satellite)
)
SELECT CASE WHEN s < 1 THEN '< 1 ha' WHEN s < 10 THEN '1-10 ha' WHEN s < 100 THEN '10-100 ha' ELSE '>= 100 ha' END AS taille,
       count(*) AS feux, count(*) FILTER (WHERE detecte) AS detectes,
       round(100.0 * count(*) FILTER (WHERE detecte) / count(*), 1) AS detectes_pct
FROM f GROUP BY 1 ORDER BY min(s);

-- @ DET-2 | Quel délai sépare la première détection satellite de l'alerte ? (feux rapprochés, Nouvelle-Aquitaine, période FIRMS chargée)
WITH p AS (
    SELECT x.incendie_id,
           min(((dd.date + x.heure_utc) AT TIME ZONE 'UTC') AT TIME ZONE 'Europe/Paris') AS premiere_detection_locale
    FROM gold.fait_detection_satellite x JOIN gold.dim_date dd USING (date_id)
    WHERE x.incendie_id IS NOT NULL GROUP BY x.incendie_id
),
r AS (
    SELECT p.incendie_id, f.surface_parcourue_ha AS s,
           extract(epoch FROM p.premiere_detection_locale - (d.date + f.heure_alerte)) / 3600 AS delai_h
    FROM p JOIN gold.fait_incendie f USING (incendie_id) JOIN gold.dim_date d ON d.date_id = f.date_id
    WHERE f.heure_alerte IS NOT NULL
)
SELECT CASE WHEN s < 10 THEN '< 10 ha' WHEN s < 100 THEN '10-100 ha' ELSE '>= 100 ha' END AS taille,
       count(*) AS feux_rapproches,
       count(*) FILTER (WHERE delai_h < 0) AS detectes_avant_alerte,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY delai_h))::numeric, 1) AS delai_median_h
FROM r GROUP BY 1 ORDER BY min(s);

-- @ DET-3 | Combien de détections satellite ne correspondent à aucun feu enregistré ? (Nouvelle-Aquitaine, période FIRMS chargée)
SELECT CASE type_point WHEN 0 THEN 'végétation présumée' WHEN 2 THEN 'autre source fixe (industrie)'
                       WHEN 3 THEN 'en mer' ELSE 'autre' END AS type_detection,
       count(*) AS detections, count(incendie_id) AS rapprochees_bdiff,
       round(100.0 * (count(*) - count(incendie_id)) / count(*), 1) AS sans_feu_bdiff_pct
FROM gold.fait_detection_satellite WHERE commune_sk IS NOT NULL
GROUP BY type_point ORDER BY detections DESC;

-- @ SDIS-1 | Quelle part de l'activité des pompiers de Gironde représentent les feux de végétation ? (interventions DGSCGC 2008-2024)
SELECT a.annee, a.nb_interventions, a.nb_incendies, a.nb_feux_vegetation,
       round(100.0 * a.nb_feux_vegetation / a.nb_interventions, 2) AS feux_vegetation_pct_interventions,
       (SELECT count(*) FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
         WHERE f.code_dep = '33' AND d.annee = a.annee) AS feux_de_foret_bdiff
FROM gold.fait_activite_sdis a WHERE a.code_dep = '33' AND a.service = '33'
ORDER BY a.annee;

-- @ SDIS-2 | Comment évoluent les dépenses du SDIS de Gironde, par habitant, face aux autres SDIS de la région ? (OFGL 2012-2025)
WITH dep AS (
    SELECT f.annee, f.code_dep, f.montant_eur, f.montant_eur_par_hab
    FROM gold.fait_finances_sdis f JOIN gold.dim_agregat_financier a USING (agregat_id)
    WHERE a.libelle = 'Dépenses totales'
)
SELECT annee,
       round(max(montant_eur) FILTER (WHERE code_dep = '33') / 1e6, 1) AS depenses_sdis33_meur,
       round(max(montant_eur_par_hab) FILTER (WHERE code_dep = '33')::numeric, 1) AS sdis33_eur_par_hab,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY montant_eur_par_hab)
              FILTER (WHERE code_dep IN ('16','17','19','23','24','40','47','64','79','86','87')))::numeric, 1)
           AS mediane_autres_sdis_na_eur_par_hab
FROM dep GROUP BY annee ORDER BY annee;
