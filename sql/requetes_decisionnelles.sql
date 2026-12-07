-- =====================================================================
-- Les trois requêtes décisionnelles de l'étoile (livrable du 9/12).
-- Exécutées par pipeline/requetes.py, résultats dans docs/resultats-requetes.md.
-- Chaque bloc commence par une ligne « -- @ CODE | titre ».
-- =====================================================================

-- @ R1 | D1 — Où concentrer les moyens : communes de Gironde par départs de feu sur les 10 dernières années de la BDIFF, territoire actuel
-- Requête à date : chaque feu est rattaché à la commune en vigueur le jour de l'alerte (dim_commune SCD2),
-- puis regroupé sur la commune d'aujourd'hui (code_insee_actuel) pour être cartographié.
WITH feux AS (
    SELECT c.code_insee_actuel, f.surface_parcourue_ha
    FROM gold.fait_incendie f
    JOIN gold.dim_commune c USING (commune_sk)
    JOIN gold.dim_date d USING (date_id)
    CROSS JOIN gold.periode pe
    WHERE f.code_dep = '33' AND d.annee BETWEEN pe.annee_fin_bdiff - 9 AND pe.annee_fin_bdiff
),
par_commune AS (
    SELECT code_insee_actuel, count(*) AS departs, round(sum(surface_parcourue_ha)::numeric, 1) AS surface_ha
    FROM feux GROUP BY code_insee_actuel
)
SELECT row_number() OVER (ORDER BY p.departs DESC, p.surface_ha DESC) AS rang,
       a.nom AS commune, p.code_insee_actuel AS code_insee, p.departs, p.surface_ha,
       round((1000 * p.departs / a.surface_ha)::numeric, 2) AS departs_pour_1000_ha,
       round(100.0 * sum(p.departs) OVER (ORDER BY p.departs DESC, p.surface_ha DESC)
             / sum(p.departs) OVER (), 1) AS part_cumulee_pct
FROM par_commune p
JOIN gold.dim_commune a ON a.code_insee = p.code_insee_actuel AND a.est_courante
ORDER BY rang
LIMIT 20;

-- @ R2 | D2 — Quel seuil de déclenchement : couverture des départs et coût en jours, Gironde, saisons comparables (gold.periode)
-- Pour chaque seuil possible (niveau annoncé la veille >= seuil), jours de dispositif et départs couverts.
WITH jour AS (
    SELECT d.date, p.niveau, count(f.incendie_id) AS nb_feux
    FROM gold.fait_prevision_danger p
    JOIN gold.dim_date d USING (date_id)
    LEFT JOIN gold.fait_incendie f ON f.code_dep = p.code_dep AND f.date_id = p.date_id
    CROSS JOIN gold.periode pe
    WHERE p.code_dep = '33' AND p.echeance_j = 1
      AND d.annee BETWEEN pe.annee_debut_comparable AND pe.annee_fin_comparable
    GROUP BY d.date, p.niveau
),
saison AS (
    SELECT count(*) AS feux_saison FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
    CROSS JOIN gold.periode pe
    WHERE f.code_dep = '33' AND d.annee BETWEEN pe.annee_debut_comparable AND pe.annee_fin_comparable
)
SELECT s.seuil, n.libelle AS a_partir_de,
       count(*) FILTER (WHERE j.niveau >= s.seuil) AS jours_dispositif,
       count(*) AS jours_saison,
       coalesce(sum(j.nb_feux) FILTER (WHERE j.niveau >= s.seuil), 0) AS departs_couverts,
       sum(j.nb_feux) AS departs_en_saison,
       round(100.0 * coalesce(sum(j.nb_feux) FILTER (WHERE j.niveau >= s.seuil), 0) / sum(j.nb_feux), 1)
           AS part_departs_saison_couverts_pct,
       round(100.0 * coalesce(sum(j.nb_feux) FILTER (WHERE j.niveau >= s.seuil), 0) / max(sa.feux_saison), 1)
           AS part_departs_annee_couverts_pct,
       round(coalesce(sum(j.nb_feux) FILTER (WHERE j.niveau >= s.seuil), 0)::numeric
             / nullif(count(*) FILTER (WHERE j.niveau >= s.seuil), 0), 2) AS departs_par_jour_dispositif,
       count(*) FILTER (WHERE j.niveau >= s.seuil AND j.nb_feux = 0) AS jours_dispositif_sans_feu
FROM (VALUES (2), (3), (4)) AS s(seuil)
JOIN gold.dim_niveau_danger n ON n.niveau = s.seuil
CROSS JOIN jour j CROSS JOIN saison sa
GROUP BY s.seuil, n.libelle
ORDER BY s.seuil;

-- @ R3 | D2 et contexte — Un même niveau annoncé donne-t-il autant de feux en Gironde, dans la région et en France ? (saisons comparables)
WITH jour AS (
    SELECT p.code_dep, p.niveau, d.date, count(f.incendie_id) AS nb_feux
    FROM gold.fait_prevision_danger p
    JOIN gold.dim_date d USING (date_id)
    LEFT JOIN gold.fait_incendie f ON f.code_dep = p.code_dep AND f.date_id = p.date_id
    CROSS JOIN gold.periode pe
    WHERE p.echeance_j = 1 AND d.annee BETWEEN pe.annee_debut_comparable AND pe.annee_fin_comparable
    GROUP BY p.code_dep, p.niveau, d.date
),
zones AS (
    SELECT j.*, 'Gironde' AS zone FROM jour j WHERE code_dep = '33'
    UNION ALL
    SELECT j.*, 'Nouvelle-Aquitaine hors Gironde' FROM jour j JOIN gold.dim_departement dp USING (code_dep)
    WHERE dp.est_nouvelle_aquitaine AND code_dep <> '33'
    UNION ALL
    SELECT j.*, 'France (hors NA)' FROM jour j JOIN gold.dim_departement dp USING (code_dep)
    WHERE NOT dp.est_nouvelle_aquitaine
)
SELECT zone, n.libelle AS niveau_annonce_veille, count(*) AS jours_departement,
       sum(nb_feux) AS departs,
       round(100.0 * count(*) FILTER (WHERE nb_feux > 0) / count(*), 1) AS jours_avec_feu_pct,
       round(sum(nb_feux)::numeric / count(*), 3) AS departs_par_jour
FROM zones z JOIN gold.dim_niveau_danger n ON n.niveau = z.niveau
GROUP BY zone, z.niveau, n.libelle
ORDER BY zone, z.niveau;
