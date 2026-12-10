-- =====================================================================================
-- Recommandations au SDIS 33 : vues du schéma bi lues par les pages 7 et 8 du rapport.
-- Chaque recommandation s'appuie sur un chiffre calculé ici (Gironde, période BDIFF).
-- Exécuté après kpi_powerbi.sql par pipeline/pipeline_medaillon.py.
-- =====================================================================================

-- Communes du littoral girondin (océan et Bassin d'Arcachon) : approximation de la pression touristique
-- tant que la capacité d'hébergement INSEE n'est pas chargée.
CREATE OR REPLACE VIEW bi.reco_commune AS
SELECT c.code_insee_actuel, c.commune, c.surface_ha, c.population,
       round((c.population / (c.surface_ha / 100.0))::numeric, 1) AS habitants_km2,
       CASE WHEN c.population / (c.surface_ha / 100.0) < 25  THEN 1
            WHEN c.population / (c.surface_ha / 100.0) < 100 THEN 2
            WHEN c.population / (c.surface_ha / 100.0) < 500 THEN 3
            ELSE 4 END AS classe_densite,
       c.code_insee_actuel IN ('33005','33009','33011','33019','33051','33097','33193','33199','33203','33214',
                               '33229','33236','33300','33333','33514','33527','33529','33540','33544') AS littoral
FROM bi.commune c
WHERE c.code_dep = '33' AND c.surface_ha > 0;

-- Feux par heure d'alerte, créneau conseillé 14 h - 18 h
CREATE OR REPLACE VIEW bi.reco_heure AS
SELECT f.heure,
       lpad(f.heure::text, 2, '0') || ' h' AS heure_libelle,
       CASE WHEN f.heure BETWEEN 14 AND 17 THEN 'Créneau à surveiller (14 h - 18 h)' ELSE 'Autres heures' END AS creneau,
       count(*) AS nb_feux
FROM bi.feu f
WHERE f.code_dep = '33' AND f.heure IS NOT NULL
GROUP BY f.heure;

-- Feux par mois, période sans danger publié mise en évidence (mars-avril)
CREATE OR REPLACE VIEW bi.reco_mois AS
SELECT f.mois,
       (ARRAY['Janv.','Févr.','Mars','Avril','Mai','Juin','Juil.','Août','Sept.','Oct.','Nov.','Déc.'])[f.mois] AS mois_libelle,
       CASE WHEN f.mois IN (3, 4) THEN 'Printemps : aucun danger annoncé'
            WHEN f.mois BETWEEN 6 AND 9 THEN 'Été : danger annoncé chaque jour'
            ELSE 'Reste de l''année' END AS periode,
       count(*) AS nb_feux
FROM bi.feu f
WHERE f.code_dep = '33'
GROUP BY f.mois;

-- Débroussaillement : feux selon la densité d'habitants (forêt proche des maisons ou isolée)
CREATE OR REPLACE VIEW bi.reco_interface AS
WITH f AS (SELECT code_insee_actuel, count(*) AS n, sum(surface_parcourue_ha) AS s FROM bi.feu WHERE code_dep = '33' GROUP BY 1)
SELECT c.classe_densite,
       (ARRAY['Très peu habitées (moins de 25 hab./km²)', 'Rurales (25 à 100 hab./km²)',
              'Périurbaines (100 à 500 hab./km²)', 'Urbaines (plus de 500 hab./km²)'])[c.classe_densite] AS type_commune,
       count(*) AS nb_communes,
       sum(coalesce(f.n, 0)) AS nb_feux,
       round(sum(coalesce(f.n, 0)) * 1000.0 / sum(c.surface_ha)::numeric, 2) AS feux_pour_10_km2,
       round((sum(coalesce(f.s, 0)) / nullif(sum(f.n), 0))::numeric, 1) AS ha_brules_par_feu,
       round(100.0 * sum(coalesce(f.n, 0)) / (SELECT count(*) FROM bi.feu WHERE code_dep = '33'), 1) AS part_des_feux_pct
FROM bi.reco_commune c LEFT JOIN f USING (code_insee_actuel)
GROUP BY c.classe_densite;

-- Tourisme : littoral face au reste de la Gironde, l'été et le reste de l'année
CREATE OR REPLACE VIEW bi.reco_littoral AS
WITH p AS (SELECT annee_fin - annee_debut + 1 AS nb_annees FROM (SELECT min(annee) AS annee_debut, max(annee) AS annee_fin FROM bi.feu) x),
s AS (SELECT littoral, sum(surface_ha) AS surface_ha, count(*) AS nb_communes FROM bi.reco_commune GROUP BY littoral),
f AS (SELECT c.littoral, f.mois IN (7, 8) AS ete, count(*) AS n
      FROM bi.feu f JOIN bi.reco_commune c USING (code_insee_actuel) WHERE f.code_dep = '33' GROUP BY 1, 2)
SELECT CASE WHEN f.littoral THEN 'Communes du littoral (19)' ELSE 'Reste de la Gironde' END AS groupe,
       CASE WHEN f.ete THEN 'Juillet-août' ELSE 'Reste de l''année' END AS saison,
       CASE WHEN f.ete THEN 1 ELSE 2 END AS ordre_saison,
       f.n AS nb_feux,
       round(f.n * 10000.0 / s.surface_ha::numeric / p.nb_annees / CASE WHEN f.ete THEN 2 ELSE 10 END, 2) AS feux_par_mois_100_km2
FROM f JOIN s USING (littoral) CROSS JOIN p;

-- Coûts : reboisement des surfaces brûlées chaque année (2 000 à 4 000 € par hectare, DGPE citée par le rapport
-- du Sénat n° 856, 2022), comparé aux dépenses du SDIS 33 (comptes OFGL)
CREATE OR REPLACE VIEW bi.reco_cout_annee AS
WITH b AS (SELECT annee, sum(surface_parcourue_ha) AS ha FROM bi.feu WHERE code_dep = '33' GROUP BY annee),
d AS (SELECT annee, sum(montant_eur) AS eur FROM bi.sdis_finances WHERE code_dep = '33' AND agregat = 'Dépenses totales' GROUP BY annee)
SELECT b.annee, round(b.ha::numeric, 0) AS hectares_brules,
       round(b.ha::numeric * 2000 / 1e6, 1) AS reboisement_bas_meur,
       round(b.ha::numeric * 4000 / 1e6, 1) AS reboisement_haut_meur,
       round(d.eur / 1e6, 1) AS depenses_sdis_meur
FROM b LEFT JOIN d USING (annee);

-- Coûts publiés : chaque chiffre relu dans sa source (document et page)
CREATE OR REPLACE VIEW bi.reco_cout_reference AS
SELECT * FROM (VALUES
  (1, 'Éviter un feu : 1 € de prévention', 29::numeric, '€ de lutte évités (au plus)', 'Mission parlementaire sur les feux de forêt, rapport du 26/09/2026 (publié par la Banque des Territoires), p. 13'),
  (2, 'Replanter un hectare de forêt brûlée (bas)', 2000, '€ par hectare', 'Sénat, rapport n° 856 « Feux de forêt et de végétation », 2022 (chiffre DGPE)'),
  (3, 'Replanter un hectare de forêt brûlée (haut)', 4000, '€ par hectare', 'Sénat, rapport n° 856, 2022 (chiffre DGPE)'),
  (4, 'Argent public pour replanter Landiras et La Teste (2022)', 50000000, '€ (estimation du Sénat : 20 800 ha, part de l''État de 60 à 80 %)', 'Sénat, rapport n° 856, 2022, partie reconstitution forestière'),
  (5, 'Crédit d''impôt débroussaillement (proposition)', 5000, '€ par foyer au plus (50 % des dépenses)', 'Mission parlementaire sur les feux de forêt, rapport du 26/09/2026, p. 18'),
  (6, 'Débroussaillements obligatoires réalisés en France (2025)', 30, '%', 'Mission parlementaire sur les feux de forêt, rapport du 26/09/2026, p. 15 (chiffre du ministère de l''Environnement)')
) v(ordre, poste, valeur, unite, source);

-- Tableau des recommandations : un chiffre calculé par action
CREATE OR REPLACE VIEW bi.reco_action AS
WITH g AS (SELECT * FROM bi.feu WHERE code_dep = '33'),
n AS (SELECT count(*)::numeric AS total FROM g),
j AS (  -- jours publiés 2024-2025 en Gironde où l'annonce à 2 jours était plus basse que celle de la veille
    SELECT j1.date_id FROM gold.fait_prevision_danger j1
    JOIN gold.fait_prevision_danger j2 ON j2.date_id = j1.date_id AND j2.code_dep = j1.code_dep AND j2.echeance_j = 2
    WHERE j1.echeance_j = 1 AND j1.code_dep = '33' AND j2.niveau < j1.niveau),
fp AS (SELECT f.incendie_id, f.date_id FROM gold.fait_incendie f
       JOIN gold.fait_prevision_danger p ON p.date_id = f.date_id AND p.code_dep = f.code_dep AND p.echeance_j = 1
       WHERE f.code_dep = '33'),
b AS (SELECT sum(departs_couverts) AS couverts, sum(departs_fenetre) AS total,
             sum(jours_declenches) AS jours FROM bi.kpi_options WHERE option = 'B'),
a AS (SELECT sum(jours_declenches) AS jours FROM bi.kpi_options WHERE option = 'A')
SELECT x.*,
       CASE x.ordre WHEN 1 THEN 'O1' WHEN 2 THEN 'O1' WHEN 3 THEN 'O3' WHEN 4 THEN 'O1' WHEN 5 THEN 'O4'
                    WHEN 6 THEN 'O4' WHEN 7 THEN 'O2' WHEN 8 THEN 'O1' WHEN 9 THEN 'O2' WHEN 10 THEN 'O5' END AS objectif
FROM (
  SELECT 1 AS ordre, 'Se fier au danger annoncé la veille, pas l''avant-veille' AS action,
         'Feux tombés un jour où l''annonce à 2 jours était trop basse (étés 2024-2025)' AS ce_que_montrent_les_donnees,
         round(100.0 * (SELECT count(*) FROM fp WHERE date_id IN (SELECT date_id FROM j)) / (SELECT count(*) FROM fp), 1) AS part_des_feux_pct,
         'Aucun' AS cout, 1 AS cout_ordre, 'Tout de suite' AS quand, 3 AS page
  UNION ALL
  SELECT 2, 'Surveiller surtout de 14 h à 18 h', 'Feux signalés entre 14 h et 18 h',
         round(100.0 * (SELECT count(*) FROM g WHERE heure BETWEEN 14 AND 17) / (SELECT total FROM n), 1), 'Faible', 2, 'Tout de suite', 11
  UNION ALL
  SELECT 3, 'Trouver la cause de chaque feu', 'Feux dont la cause est inconnue',
         round(100.0 * (SELECT count(*) FROM g WHERE famille_cause = 'Inconnue') / (SELECT total FROM n), 1), 'Faible', 2, 'Tout de suite', 6
  UNION ALL
  SELECT 4, 'Créer une vigilance de printemps (mars-avril)', 'Feux partis en mars-avril, quand aucun danger n''est annoncé',
         round(100.0 * (SELECT count(*) FROM g WHERE mois IN (3, 4)) / (SELECT total FROM n), 1), 'Faible', 2, 'Été 2027', 11
  UNION ALL
  SELECT 5, 'Contrôler le débroussaillement près des maisons', 'Feux dans les communes périurbaines et urbaines (plus de 100 hab./km²)',
         (SELECT sum(part_des_feux_pct) FROM bi.reco_interface WHERE classe_densite >= 3), 'Faible', 2, 'Été 2027', 13
  UNION ALL
  SELECT 6, 'Prévenir sur le littoral (campings, plages, Bassin)', 'Feux dans les 19 communes du littoral (18 % du territoire)',
         round(100.0 * (SELECT count(*) FROM g JOIN bi.reco_commune c USING (code_insee_actuel) WHERE c.littoral) / (SELECT total FROM n), 1), 'Faible', 2, 'Été 2027', 13
  UNION ALL
  SELECT 7, 'Garder guetteurs et caméras', 'Feux de moins d''1 ha, presque jamais vus par satellite',
         round(100.0 * (SELECT count(*) FROM g WHERE surface_parcourue_ha < 1) / (SELECT total FROM n), 1), 'Moyen', 3, 'Été 2027', 4
  UNION ALL
  SELECT 8, 'Renforcer les jours très secs (air sous 35 % d''humidité)',
         'Feux de juin à septembre tombés un jour très sec (' || (SELECT round(count(*) FILTER (WHERE hr_min_pct < 35)::numeric / count(DISTINCT extract(year FROM date)), 0) FROM gold.ml_departement_jour WHERE code_dep = '33') || ' jours par an en moyenne)',
         (SELECT round(100.0 * sum(nb_feux) FILTER (WHERE hr_min_pct < 35) / sum(nb_feux), 1)
          FROM gold.ml_departement_jour WHERE code_dep = '33' AND mois BETWEEN 6 AND 9), 'Non publié', 4, 'Été 2027', 7
  UNION ALL
  SELECT 9, 'Pré-positionner un engin les jours très secs dans les 22 communes à 9 km ou plus d''une caserne',
         'Feux partis dans ces 22 communes (25,5 % y dépassent 1 ha, contre 15,0 % à moins de 3 km d''une caserne)',
         round(100.0 * (SELECT count(*) FROM g JOIN bi.qr_commune_caserne q USING (code_insee_actuel) WHERE q.distance_km >= 9)
               / (SELECT total FROM n), 1), 'Non publié', 4, 'Été 2027', 9
  UNION ALL
  SELECT 10, 'Élargir la zone prioritaire à 119 communes (35 % du territoire)',
         'Feux de 2022-2025 partis dans ces 119 communes (31 % dans la zone actuelle de 62 communes)',
         (SELECT round(100.0 * avg(coalesce(z.en_zone_elargie, false)::int), 1)
          FROM bi.feu f LEFT JOIN bi.qr_zone_elargie z USING (code_insee_actuel)
          WHERE f.code_dep = '33' AND f.annee >= 2022), 'Aucun', 1, 'Été 2027', 2
) x;

-- =====================================================================================
-- Constats chiffrés de l'audit du 8/12 (pages 9 et 10 du rapport) : comparaisons,
-- risque selon la météo, scénarios « et si on agit ? ». Gironde, période BDIFF.
-- Les comparaisons sont des liens observés, pas des causes prouvées.
-- =====================================================================================

-- Jours très secs : humidité minimale de l'air sous 35 % (connue la veille). Règle choisie le 9/12 (notebook, piste 3.5)
CREATE OR REPLACE VIEW bi.reco_jour_risque AS
WITH d AS (SELECT *, (hr_min_pct < 35) AS risque
           FROM gold.ml_departement_jour WHERE code_dep = '33'),
t AS (SELECT count(*)::numeric AS jours, sum(nb_feux)::numeric AS feux, sum(surface_brulee_ha)::numeric AS ha,
             count(DISTINCT extract(year FROM date))::numeric AS annees FROM d)
SELECT CASE WHEN d.risque THEN 'Jours très secs' ELSE 'Autres jours' END AS type_jour,
       CASE WHEN d.risque THEN 1 ELSE 2 END AS ordre,
       round(count(*) / t.annees, 0) AS jours_par_an,
       round(100.0 * count(*) / t.jours, 1) AS part_des_jours_pct,
       round(100.0 * sum(d.nb_feux) / t.feux, 1) AS part_des_feux_pct,
       round(100.0 * sum(d.surface_brulee_ha)::numeric / t.ha, 1) AS part_des_hectares_pct,
       round(100.0 * avg(d.feu), 1) AS jours_avec_feu_pct
FROM d CROSS JOIN t
GROUP BY d.risque, t.jours, t.feux, t.ha, t.annees;

-- Risque de feu selon trois mesures météo simples (part des jours avec au moins un feu)
CREATE OR REPLACE VIEW bi.reco_risque_meteo AS
WITH d AS (SELECT * FROM gold.ml_departement_jour WHERE code_dep = '33'),
c AS (
  SELECT 'Jours sans pluie' AS variable, 1 AS ordre_variable,
         CASE WHEN jours_sans_pluie = 0 THEN 1 WHEN jours_sans_pluie < 5 THEN 2 WHEN jours_sans_pluie < 10 THEN 3
              WHEN jours_sans_pluie < 15 THEN 4 ELSE 5 END AS ordre,
         feu, nb_feux FROM d WHERE jours_sans_pluie IS NOT NULL
  UNION ALL
  SELECT 'Humidité de l''air (minimum du jour)', 2,
         CASE WHEN hr_min_pct >= 70 THEN 1 WHEN hr_min_pct >= 55 THEN 2 WHEN hr_min_pct >= 40 THEN 3
              WHEN hr_min_pct >= 30 THEN 4 ELSE 5 END, feu, nb_feux FROM d WHERE hr_min_pct IS NOT NULL
  UNION ALL
  SELECT 'Température maximale', 3,
         CASE WHEN tmax_c < 15 THEN 1 WHEN tmax_c < 20 THEN 2 WHEN tmax_c < 25 THEN 3
              WHEN tmax_c < 30 THEN 4 ELSE 5 END, feu, nb_feux FROM d WHERE tmax_c IS NOT NULL)
SELECT variable, ordre_variable, ordre,
       CASE variable
         WHEN 'Jours sans pluie' THEN (ARRAY['Il a plu ce jour','1 à 4 jours','5 à 9 jours','10 à 14 jours','15 jours ou plus'])[ordre]
         WHEN 'Température maximale' THEN (ARRAY['Moins de 15 °C','15 à 20 °C','20 à 25 °C','25 à 30 °C','30 °C ou plus'])[ordre]
         ELSE (ARRAY['70 % ou plus','55 à 70 %','40 à 55 %','30 à 40 %','Moins de 30 %'])[ordre] END AS classe,
       count(*) AS nb_jours,
       round(100.0 * avg(feu), 1) AS jours_avec_feu_pct,
       round(avg(nb_feux)::numeric, 2) AS feux_par_jour
FROM c GROUP BY variable, ordre_variable, ordre;

-- Si chaque feu avait été arrêté avant N hectares : part de la surface brûlée évitée
CREATE OR REPLACE VIEW bi.reco_plafond AS
WITH f AS (SELECT surface_parcourue_ha AS ha FROM bi.feu WHERE code_dep = '33')
SELECT p.ordre, p.libelle,
       round(100.0 * (1 - sum(least(f.ha, p.plafond)) / sum(f.ha))::numeric, 1) AS surface_evitee_pct,
       round(100.0 * count(*) FILTER (WHERE f.ha > p.plafond) / count(*), 1) AS feux_concernes_pct
FROM (VALUES (1, 'Arrêté avant 10 ha', 10.0), (2, 'Arrêté avant 100 ha', 100.0), (3, 'Arrêté avant 1 000 ha', 1000.0)) p(ordre, libelle, plafond)
CROSS JOIN f GROUP BY p.ordre, p.libelle;

-- Toutes les comparaisons « A face à B » de l'audit, avec le statut du chiffre
CREATE OR REPLACE VIEW bi.reco_comparaison AS
WITH g AS (SELECT * FROM bi.feu WHERE code_dep = '33'),
j AS (SELECT * FROM bi.reco_jour_risque),
r AS (SELECT * FROM bi.reco_risque_meteo),
k AS (SELECT count(*)::numeric AS connues FROM g WHERE famille_cause <> 'Inconnue'),
a AS (SELECT min(annee) AS a0, max(annee) AS a1 FROM g),
lit AS (SELECT * FROM bi.reco_littoral),
den AS (SELECT * FROM bi.reco_interface),
mdf AS (SELECT niveau_mdf_j1 AS n, round(100.0 * avg(feu), 1) AS p
        FROM gold.ml_departement_jour WHERE code_dep = '33' AND niveau_mdf_j1 IS NOT NULL GROUP BY 1)
SELECT ordre, comparaison, mesure, valeur_a, valeur_b, unite, replace(a_retenir, '.', ',') AS a_retenir, statut FROM (
  SELECT 1 AS ordre, 'Jours très secs (air sous 35 % d''humidité) face aux autres jours' AS comparaison,
         'Jours avec au moins un feu' AS mesure,
         (SELECT jours_avec_feu_pct FROM j WHERE ordre = 1) AS valeur_a,
         (SELECT jours_avec_feu_pct FROM j WHERE ordre = 2) AS valeur_b, '%' AS unite,
         'Ces ' || (SELECT jours_par_an FROM j WHERE ordre = 1) || ' jours par an font ' || (SELECT part_des_feux_pct FROM j WHERE ordre = 1)
           || ' % des feux et ' || (SELECT part_des_hectares_pct FROM j WHERE ordre = 1) || ' % des hectares brûlés' AS a_retenir,
         'Mesuré' AS statut
  UNION ALL
  SELECT 2, '15 jours ou plus sans pluie face à un jour de pluie', 'Jours avec au moins un feu',
         (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 1 AND ordre = 5),
         (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 1 AND ordre = 1), '%',
         'Risque multiplié par ' || round((SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 1 AND ordre = 5)
                                         / (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 1 AND ordre = 1), 1), 'Mesuré'
  UNION ALL
  SELECT 3, 'Air très sec (moins de 30 % d''humidité) face à air humide (70 % ou plus)', 'Jours avec au moins un feu',
         (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 2 AND ordre = 5),
         (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 2 AND ordre = 1), '%',
         'Quand l''air est très sec, il y a un feu presque tous les jours', 'Mesuré'
  UNION ALL
  SELECT 4, '30 °C ou plus face à 15-20 °C', 'Jours avec au moins un feu',
         (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 3 AND ordre = 5),
         (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 3 AND ordre = 2), '%',
         'Risque multiplié par ' || round((SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 3 AND ordre = 5)
                                         / (SELECT jours_avec_feu_pct FROM r WHERE ordre_variable = 3 AND ordre = 2), 1), 'Mesuré'
  UNION ALL
  SELECT 5, 'Danger annoncé « modéré » face à « faible » (étés 2024-2025)', 'Jours avec au moins un feu',
         (SELECT p FROM mdf WHERE n = 2), (SELECT p FROM mdf WHERE n = 1), '%',
         'Risque multiplié par ' || round((SELECT p FROM mdf WHERE n = 2) / (SELECT p FROM mdf WHERE n = 1), 1), 'Mesuré'
  UNION ALL
  SELECT 6, 'Feux criminels face aux feux accidentels', 'Hectares brûlés par feu',
         (SELECT round(avg(surface_parcourue_ha)::numeric, 1) FROM g WHERE cause = 'Malveillance'),
         (SELECT round(avg(surface_parcourue_ha)::numeric, 1) FROM g WHERE cause = 'Accidentelle'), 'ha',
         round(100.0 * (SELECT count(*) FROM g WHERE cause = 'Malveillance') / (SELECT count(*) FROM g), 0)
           || ' % des feux, mais ' || round(100.0 * (SELECT sum(surface_parcourue_ha) FROM g WHERE cause = 'Malveillance')::numeric
           / (SELECT sum(surface_parcourue_ha) FROM g)::numeric, 0) || ' % des hectares brûlés', 'Mesuré'
  UNION ALL
  SELECT 7, 'Feux de 1 000 ha ou plus face à tous les autres', 'Part des hectares brûlés',
         (SELECT round(100.0 * sum(surface_parcourue_ha) FILTER (WHERE surface_parcourue_ha >= 1000)::numeric / sum(surface_parcourue_ha)::numeric, 1) FROM g),
         (SELECT round(100.0 * sum(surface_parcourue_ha) FILTER (WHERE surface_parcourue_ha < 1000)::numeric / sum(surface_parcourue_ha)::numeric, 1) FROM g), '%',
         (SELECT count(*) FROM g WHERE surface_parcourue_ha >= 1000) || ' feux seulement sur ' || (SELECT count(*) FROM g), 'Mesuré'
  UNION ALL
  SELECT 8, 'Communes où la forêt touche les maisons (plus de 100 hab./km²) face aux communes très peu habitées', 'Feux pour 10 km² en 20 ans',
         (SELECT feux_pour_10_km2 FROM den WHERE classe_densite = 3), (SELECT feux_pour_10_km2 FROM den WHERE classe_densite = 1), '',
         '+' || round(100.0 * ((SELECT feux_pour_10_km2 FROM den WHERE classe_densite = 3) / (SELECT feux_pour_10_km2 FROM den WHERE classe_densite = 1) - 1), 0)
           || ' % de feux à surface égale (approche du débroussaillement)', 'Mesuré (approximation)'
  UNION ALL
  SELECT 9, 'Littoral touristique face au reste de la Gironde, en juillet-août', 'Feux par mois pour 100 km²',
         (SELECT feux_par_mois_100_km2 FROM lit WHERE ordre_saison = 1 AND groupe LIKE 'Communes%'),
         (SELECT feux_par_mois_100_km2 FROM lit WHERE ordre_saison = 1 AND groupe NOT LIKE 'Communes%'), '',
         'Écart presque identique le reste de l''année : pas d''effet propre des vacanciers visible', 'Mesuré (approximation)'
  UNION ALL
  SELECT 10, 'Feux par an : 10 dernières années face aux 10 précédentes', 'Feux par an',
         (SELECT round(count(*) / 10.0, 0) FROM g, a WHERE annee > a1 - 10),
         (SELECT round(count(*) / 10.0, 0) FROM g, a WHERE annee <= a1 - 10 AND annee > a1 - 20), '',
         'Moins de feux, mais pas moins d''hectares brûlés (2022 : ' || (SELECT round(sum(surface_parcourue_ha)::numeric, 0) FROM g WHERE annee = 2022) || ' ha)', 'Mesuré'
  UNION ALL
  SELECT 11, 'Imprudences de particuliers (dont mégots, barbecues) parmi les causes connues', 'Part des feux de cause connue',
         (SELECT round(100.0 * count(*) / k.connues, 1) FROM g, k WHERE cause = 'Involontaire (particulier)' GROUP BY k.connues), NULL, '%',
         'Le mégot pèse au plus ce chiffre (la base des feux ne le distingue pas) ; '
           || (SELECT round(100.0 * count(*) / (SELECT count(*) FROM g), 0) FROM g WHERE famille_cause = 'Inconnue') || ' % des feux sans cause connue', 'Mesuré (borne haute)'
  UNION ALL
  SELECT 12, 'Feux évitables : accident, imprudence, travaux, parmi les causes connues', 'Part des feux de cause connue',
         (SELECT round(100.0 * count(*) / k.connues, 1) FROM g, k
          WHERE cause IN ('Accidentelle', 'Involontaire (particulier)', 'Involontaire (travaux)') GROUP BY k.connues), NULL, '%',
         'La moitié des feux de cause connue vient d''un accident, d''une imprudence ou de travaux', 'Mesuré'
  UNION ALL
  SELECT 13, 'Maisons détruites sur un terrain pas ou mal débroussaillé', 'Part des maisons détruites', 90, NULL, '%',
         'Le débroussaillement protège les maisons ; son effet sur le nombre de feux n''est pas mesuré', 'Source externe : dossier de presse feux de forêt 2026, ministères de l''Intérieur et de la Transition écologique, p. 12'
  UNION ALL
  SELECT 14, 'Débroussaillements obligatoires réellement faits en France (2025)', 'Part réalisée', 30, NULL, '%',
         '7 sur 10 ne sont pas faits', 'Source externe : mission parlementaire sur les feux de forêt, rapport du 26/09/2026, p. 15 (chiffre du ministère de l''Environnement)'
  UNION ALL
  SELECT 15, 'Feux d''origine humaine en France', 'Part des feux', 90, NULL, '%',
         'La moitié vient d''une simple imprudence', 'Source externe : dossier de presse feux de forêt 2026, ministères de l''Intérieur et de la Transition écologique, p. 4'
) x;

-- Ce que vise chaque action : part des feux et des hectares concernés (mesuré, aucune efficacité supposée)
CREATE OR REPLACE VIEW bi.reco_cible AS
WITH g AS (SELECT * FROM bi.feu WHERE code_dep = '33'),
t AS (SELECT count(*)::numeric AS feux, sum(surface_parcourue_ha)::numeric AS ha,
             (max(annee) - min(annee) + 1)::numeric AS annees FROM g),
pr AS (SELECT sum(nb_feux)::numeric AS feux, sum(surface_brulee_ha)::numeric AS ha FROM gold.ml_departement_jour
       WHERE code_dep = '33' AND mois IN (3, 4) AND jours_sans_pluie >= 10),
pl AS (SELECT sum(greatest(surface_parcourue_ha - 100, 0))::numeric AS ha, count(*) FILTER (WHERE surface_parcourue_ha > 100) AS feux FROM g),
c AS (SELECT
        count(*) FILTER (WHERE cause IN ('Accidentelle', 'Involontaire (particulier)', 'Involontaire (travaux)'))::numeric AS feux_ev,
        sum(surface_parcourue_ha) FILTER (WHERE cause IN ('Accidentelle', 'Involontaire (particulier)', 'Involontaire (travaux)'))::numeric AS ha_ev,
        count(*) FILTER (WHERE cause = 'Malveillance')::numeric AS feux_mal,
        sum(surface_parcourue_ha) FILTER (WHERE cause = 'Malveillance')::numeric AS ha_mal,
        count(*) FILTER (WHERE famille_cause = 'Inconnue')::numeric AS feux_inc,
        sum(surface_parcourue_ha) FILTER (WHERE famille_cause = 'Inconnue')::numeric AS ha_inc FROM g),
b AS (
  SELECT 1 AS ordre, 'Renforcer les jours très secs (' || (SELECT jours_par_an FROM bi.reco_jour_risque WHERE ordre = 1) || ' jours par an)' AS action,
         'Feux et hectares brûlés ces jours-là' AS cible,
         (SELECT part_des_feux_pct FROM bi.reco_jour_risque WHERE ordre = 1) AS feux_pct,
         (SELECT part_des_hectares_pct FROM bi.reco_jour_risque WHERE ordre = 1) AS ha_pct
  UNION ALL
  SELECT 2, 'Arrêter chaque feu avant 100 ha', 'Hectares brûlés au-delà des 100 premiers hectares de chaque feu',
         round(100.0 * (SELECT feux FROM pl) / (SELECT feux FROM t), 1), round(100.0 * (SELECT ha FROM pl) / (SELECT ha FROM t), 1)
  UNION ALL
  SELECT 3, 'Poursuivre la malveillance', 'Feux criminels',
         round(100.0 * (SELECT feux_mal FROM c) / (SELECT feux FROM t), 1), round(100.0 * (SELECT ha_mal FROM c) / (SELECT ha FROM t), 1)
  UNION ALL
  SELECT 4, 'Prévenir accidents, imprudences et travaux (dont mégots)', 'Feux de cause accidentelle, imprudence ou travaux',
         round(100.0 * (SELECT feux_ev FROM c) / (SELECT feux FROM t), 1), round(100.0 * (SELECT ha_ev FROM c) / (SELECT ha FROM t), 1)
  UNION ALL
  SELECT 5, 'Trouver la cause de chaque feu', 'Feux dont la cause est inconnue',
         round(100.0 * (SELECT feux_inc FROM c) / (SELECT feux FROM t), 1), round(100.0 * (SELECT ha_inc FROM c) / (SELECT ha FROM t), 1)
  UNION ALL
  SELECT 6, 'Vigilance de printemps (après 10 jours sans pluie en mars-avril)', 'Feux et hectares brûlés ces jours-là',
         round(100.0 * (SELECT feux FROM pr) / (SELECT feux FROM t), 1), round(100.0 * (SELECT ha FROM pr) / (SELECT ha FROM t), 1))
SELECT b.ordre, b.action, b.cible, b.feux_pct AS part_des_feux_pct, b.ha_pct AS part_des_hectares_pct,
       round(t.feux / t.annees * b.feux_pct / 100, 0) AS feux_par_an,
       round(t.ha / t.annees * b.ha_pct / 100, 0) AS hectares_par_an
FROM b CROSS JOIN t;
