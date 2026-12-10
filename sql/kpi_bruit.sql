-- =====================================================================================
-- Dossier KPI, partie D : séries annuelles des indicateurs I1 à I10 (Gironde) et leur bruit.
-- Lu par kpi/G4_KPI_fiches_indicateurs.md. Exécuté après recherche.sql par le pipeline.
-- Jour très sec : humidité minimale de l'air sous 35 % (connue la veille). Règle choisie le 9/12 (notebook, piste 3.5).
-- =====================================================================================

CREATE OR REPLACE VIEW bi.kpi_serie AS
WITH m AS (SELECT extract(year FROM date)::int AS annee, * FROM gold.ml_departement_jour WHERE code_dep = '33'),
mi AS (
  SELECT annee,
    100.0 * sum(nb_feux) FILTER (WHERE mois BETWEEN 6 AND 9 AND hr_min_pct < 35)
          / nullif(sum(nb_feux) FILTER (WHERE mois BETWEEN 6 AND 9), 0) AS i1_couverture_ete_pct,
    count(*) FILTER (WHERE hr_min_pct < 35) AS i2_jours_tres_secs,
    100.0 * count(*) FILTER (WHERE hr_min_pct < 35 AND coalesce(nb_feux, 0) = 0)
          / nullif(count(*) FILTER (WHERE hr_min_pct < 35), 0) AS i3_jours_sans_feu_pct,
    100.0 * sum(nb_feux) FILTER (WHERE mois IN (3, 4) AND hr_min_pct < 35)
          / nullif(sum(nb_feux) FILTER (WHERE mois IN (3, 4)), 0) AS i4_couverture_printemps_pct,
    sum(surface_brulee_ha) FILTER (WHERE hr_min_pct < 35)
          / nullif(count(*) FILTER (WHERE hr_min_pct < 35), 0) AS i10_ha_par_jour_tres_sec
  FROM m GROUP BY annee),
f AS (
  SELECT annee,
    100.0 * avg((surface_parcourue_ha >= 10)::int) AS i6_feux_10ha_pct,
    100.0 * avg((famille_cause <> 'Inconnue')::int) AS i7_cause_connue_pct,
    100.0 * avg(zone_prioritaire::int) AS i9_zone_prioritaire_pct
  FROM bi.feu WHERE code_dep = '33' GROUP BY annee),
e AS (
  SELECT f.annee, count(*) AS feux_communes_eloignees,
         100.0 * avg((f.surface_parcourue_ha >= 1)::int) AS i5_feux_1ha_eloignees_pct
  FROM bi.feu f JOIN bi.qr_commune_caserne q USING (code_insee_actuel)
  WHERE q.distance_km >= 9 GROUP BY f.annee),
d AS (
  SELECT f.annee,
    (count(*) FILTER (WHERE c.classe_densite = 3) / (SELECT sum(surface_ha) FROM bi.reco_commune WHERE classe_densite = 3))
    / nullif(count(*) FILTER (WHERE c.classe_densite = 2) / (SELECT sum(surface_ha) FROM bi.reco_commune WHERE classe_densite = 2), 0)
      AS i8_rapport_periurbain_rural
  FROM bi.feu f JOIN bi.reco_commune c USING (code_insee_actuel) WHERE f.code_dep = '33' GROUP BY f.annee)
SELECT mi.annee,
       round(i1_couverture_ete_pct, 1) AS i1_couverture_ete_pct,
       i2_jours_tres_secs,
       round(i3_jours_sans_feu_pct, 1) AS i3_jours_sans_feu_pct,
       round(i4_couverture_printemps_pct, 1) AS i4_couverture_printemps_pct,
       e.feux_communes_eloignees,
       round(e.i5_feux_1ha_eloignees_pct, 1) AS i5_feux_1ha_eloignees_pct,
       round(i6_feux_10ha_pct, 1) AS i6_feux_10ha_pct,
       round(i7_cause_connue_pct, 1) AS i7_cause_connue_pct,
       round(i8_rapport_periurbain_rural::numeric, 2) AS i8_rapport_periurbain_rural,
       round(i9_zone_prioritaire_pct, 1) AS i9_zone_prioritaire_pct,
       round(i10_ha_par_jour_tres_sec::numeric, 1) AS i10_ha_par_jour_tres_sec
FROM mi JOIN f USING (annee) LEFT JOIN e USING (annee) JOIN d USING (annee);

-- Bruit : moyenne, écart-type, bornes, tendance, plus forte variation annuelle, bornes des moyennes sur 3 ans.
CREATE OR REPLACE VIEW bi.kpi_bruit AS
WITH l AS (
  SELECT annee, k AS indicateur, v FROM bi.kpi_serie,
  LATERAL (VALUES ('I1', i1_couverture_ete_pct::float), ('I2', i2_jours_tres_secs::float), ('I3', i3_jours_sans_feu_pct::float),
                  ('I4', i4_couverture_printemps_pct::float), ('I5', i5_feux_1ha_eloignees_pct::float), ('I6', i6_feux_10ha_pct::float),
                  ('I7', i7_cause_connue_pct::float), ('I8', i8_rapport_periurbain_rural::float), ('I9', i9_zone_prioritaire_pct::float),
                  ('I10', i10_ha_par_jour_tres_sec::float)) x(k, v)),
g AS (
  SELECT indicateur, annee, v,
         v - lag(v) OVER (PARTITION BY indicateur ORDER BY annee) AS variation,
         avg(v) OVER (PARTITION BY indicateur ORDER BY annee ROWS 2 PRECEDING) AS moyenne_3_ans,
         count(v) OVER (PARTITION BY indicateur ORDER BY annee ROWS 2 PRECEDING) AS n3
  FROM l)
SELECT indicateur,
       round(avg(v)::numeric, 2) AS moyenne, round(stddev_samp(v)::numeric, 2) AS ecart_type,
       round(min(v)::numeric, 1) AS minimum, round(max(v)::numeric, 1) AS maximum,
       round(regr_slope(v, annee)::numeric, 2) AS pente_par_an, round(corr(v, annee)::numeric, 2) AS correlation_annee,
       round(max(abs(variation))::numeric, 1) AS plus_forte_variation_annuelle,
       round((min(moyenne_3_ans) FILTER (WHERE n3 = 3))::numeric, 1) AS min_moyenne_3_ans,
       round((max(moyenne_3_ans) FILTER (WHERE n3 = 3))::numeric, 1) AS max_moyenne_3_ans
FROM g GROUP BY indicateur;

-- I5 se lit sur cinq ans (environ 8 feux par an) : part des feux de 1 ha ou plus, feux regroupés sur les 5 années qui finissent en « annee ».
CREATE OR REPLACE VIEW bi.kpi_i5_cinq_ans AS
WITH a AS (
  SELECT f.annee, count(*) AS n, count(*) FILTER (WHERE f.surface_parcourue_ha >= 1) AS g
  FROM bi.feu f JOIN bi.qr_commune_caserne q USING (code_insee_actuel) WHERE q.distance_km >= 9 GROUP BY f.annee)
SELECT y AS annee_fin, sum(a.n) AS feux_5_ans, round(100.0 * sum(a.g) / sum(a.n), 1) AS i5_feux_1ha_eloignees_pct
FROM generate_series((SELECT min(annee) + 4 FROM a), (SELECT max(annee) FROM a)) y
JOIN a ON a.annee BETWEEN y - 4 AND y
GROUP BY y;

-- =====================================================================================
-- Objectifs SMART retenus (kpi/G4_KPI_objectifs_classement_ROI.md, B.3) : situation de référence mesurée et cible.
-- Page « Objectifs SMART » du rapport Power BI, placée avant les recommandations.
-- =====================================================================================
CREATE OR REPLACE VIEW bi.objectif AS
WITH ref AS (
  SELECT
    (SELECT round(100.0 * sum(departs_couverts) / sum(departs_fenetre), 1)
       FROM bi.kpi_options WHERE option = 'A') AS o1,
    (SELECT round(100.0 * sum(nb_feux) FILTER (WHERE hr_min_pct < 35) / sum(nb_feux), 1)
       FROM gold.ml_departement_jour WHERE code_dep = '33' AND mois BETWEEN 6 AND 9) AS o1_regle,
    (SELECT round(100.0 * avg(zone_prioritaire::int), 1) FROM bi.feu WHERE code_dep = '33' AND annee >= 2022) AS o5,
    (SELECT round(100.0 * avg(coalesce(z.en_zone_elargie, false)::int), 1) FROM bi.feu f
       LEFT JOIN bi.qr_zone_elargie z USING (code_insee_actuel) WHERE f.code_dep = '33' AND f.annee >= 2022) AS o5_cible,
    (SELECT round(100.0 * avg((famille_cause <> 'Inconnue')::int), 1) FROM bi.feu WHERE code_dep = '33' AND annee BETWEEN 2021 AND 2025) AS o3,
    (SELECT round((
       (count(*) FILTER (WHERE c.classe_densite = 3) / (SELECT sum(surface_ha) FROM bi.reco_commune WHERE classe_densite = 3))
     / (count(*) FILTER (WHERE c.classe_densite = 2) / (SELECT sum(surface_ha) FROM bi.reco_commune WHERE classe_densite = 2)))::numeric, 2)
       FROM bi.feu f JOIN bi.reco_commune c USING (code_insee_actuel) WHERE f.code_dep = '33' AND f.annee BETWEEN 2021 AND 2025) AS o4,
    (SELECT round(100.0 * avg((f.surface_parcourue_ha >= 1)::int), 1) FROM bi.feu f JOIN bi.qr_commune_caserne q USING (code_insee_actuel)
       WHERE q.distance_km >= 9 AND f.annee BETWEEN 2021 AND 2025) AS o2,
    (SELECT round(100.0 * avg((f.surface_parcourue_ha >= 1)::int), 1) FROM bi.feu f JOIN bi.qr_commune_caserne q USING (code_insee_actuel)
       WHERE q.distance_km < 9 AND f.annee BETWEEN 2021 AND 2025) AS o2_cible)
SELECT o.* FROM ref, LATERAL (VALUES
  (1, 'O1', 'Renforcer les jours très secs', 'Q1, Q6 : le danger connu la veille désigne-t-il les jours de feu ?',
   'Part des feux d''été partis un jour de renfort', 'Renfort au niveau « élevé » de la Météo des forêts, étés 2024-2025 (règle actuelle du SDIS non publiée)',
   ref.o1, 32.0, '%', 'Saisons 2027-2031 (bilan d''étape fin 2029)', 'Au moins 32 % des feux d''été sous renfort, avec au plus 26 jours de renfort par an (la règle « jours très secs » aurait couvert ' || replace(ref.o1_regle::text, '.', ',') || ' % des feux d''été de 2006-2025)',
   'BDIFF 2006-2025, Open-Meteo (ERA5), Météo des forêts (étés 2024-2025)'),
  (2, 'O5', 'Élargir la zone prioritaire', 'Q2 : les feux partent-ils toujours aux mêmes endroits ?',
   'Part des feux partis dans la zone prioritaire', 'Zone actuelle (62 communes), feux de 2022-2025',
   ref.o5, 47.0, '%', 'Saisons 2027-2031 (bilan d''étape fin 2029)', 'Au moins 47 % des feux dans une zone élargie à 35 % du territoire (' || ref.o5_cible || ' % sur 2022-2025)',
   'BDIFF 2006-2025, communes geo.api.gouv.fr et COG INSEE 2026'),
  (3, 'O3', 'Connaître la cause des feux', 'Q5 : les feux d''origine humaine peuvent-ils être évités ?',
   'Part des feux dont la cause est connue', 'Feux de 2021-2025',
   ref.o3, 65.0, '%', 'Chaque année de 2027 à 2031 (bilan d''étape fin 2029)', 'Cause connue pour au moins 65 % des feux (meilleure année observée : 2023)',
   'BDIFF 2006-2025'),
  (4, 'O4', 'Garder les feux près des maisons au niveau des campagnes', 'Q9 : y a-t-il plus de feux là où vivent les gens ?',
   'Feux par km² en périurbain ÷ feux par km² en rural', 'Feux de 2021-2025',
   ref.o4, 1.0, 'rapport', 'Saisons 2027-2031', 'Pas plus de feux par km² dans les communes périurbaines que dans les communes rurales',
   'BDIFF 2006-2025, population geo.api.gouv.fr'),
  (5, 'O2', 'Rapprocher les secours des communes éloignées', 'Q7 : la distance à la caserne change-t-elle la taille des feux ?',
   'Part des feux de 1 ha ou plus dans les 22 communes à 9 km ou plus d''une caserne', 'Feux de 2021-2025',
   ref.o2, ref.o2_cible, '%', 'Saisons 2027-2031', 'Revenir au niveau du reste de la Gironde',
   'BDIFF 2006-2025, casernes BD TOPO IGN (2026)')
) o(rang, code, objectif, question, indicateur, situation_reference, valeur_reference, cible, unite, echeance, formulation, sources);
