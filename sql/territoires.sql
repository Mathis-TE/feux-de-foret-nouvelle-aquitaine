-- =====================================================================================
-- Comparaison des territoires (page « Comparer les territoires » du rapport Power BI).
-- La Gironde face aux 11 autres départements de Nouvelle-Aquitaine et aux départements les plus touchés de France.
-- Période : années de la BDIFF (gold.periode, 2006-2025). Sources : BDIFF (feux), geo.api.gouv.fr (surface et
-- population des communes), Open-Meteo ERA5 (humidité de l'air), OFGL (comptes des SDIS).
-- =====================================================================================

-- 1. Les 12 départements de Nouvelle-Aquitaine, plus une ligne pour la région entière.
CREATE OR REPLACE VIEW bi.territoire_departement AS
WITH p AS (SELECT annee_debut_bdiff AS a0, annee_fin_bdiff AS a1, annee_fin_bdiff - annee_debut_bdiff + 1 AS n FROM gold.periode),
dep AS (SELECT code_dep, nom FROM gold.dim_departement WHERE est_nouvelle_aquitaine),
geo AS (SELECT code_dep, sum(surface_ha) AS surface_ha, sum(population) AS population FROM bi.commune
        WHERE code_dep IN (SELECT code_dep FROM dep) GROUP BY code_dep),
feu AS (SELECT f.code_dep, count(*) AS feux, sum(f.surface_parcourue_ha) AS ha,
               count(*) FILTER (WHERE f.surface_parcourue_ha >= 1) AS feux_1ha,
               sum(f.surface_parcourue_ha) FILTER (WHERE f.annee = 2022) AS ha_2022,
               count(*) FILTER (WHERE f.famille_cause <> 'Inconnue') AS cause_connue
        FROM bi.feu f, p WHERE f.code_dep IN (SELECT code_dep FROM dep) AND f.annee BETWEEN p.a0 AND p.a1 GROUP BY f.code_dep),
sec AS (SELECT m.code_dep, count(*) FILTER (WHERE m.hr_min_pct < 35) AS jours_secs,
               sum(m.nb_feux) FILTER (WHERE m.hr_min_pct < 35) AS feux_jours_secs, sum(m.nb_feux) AS feux_meteo,
               sum(m.surface_brulee_ha) FILTER (WHERE m.hr_min_pct < 35) AS ha_jours_secs, sum(m.surface_brulee_ha) AS ha_meteo
        FROM gold.ml_departement_jour m, p WHERE extract(year FROM m.date) BETWEEN p.a0 AND p.a1 GROUP BY m.code_dep),
sdis AS (SELECT code_dep, montant_eur_par_hab FROM bi.sdis_finances
         WHERE agregat = 'Dépenses totales' AND annee = (SELECT max(annee) FROM bi.sdis_finances)),
lig AS (
  SELECT d.code_dep, d.nom AS departement, (d.code_dep = '33') AS est_gironde,
         g.surface_ha, g.population, f.feux, f.ha, f.feux_1ha, f.ha_2022, f.cause_connue,
         s.jours_secs, s.feux_jours_secs, s.feux_meteo, s.ha_jours_secs, s.ha_meteo, sd.montant_eur_par_hab
  FROM dep d JOIN geo g USING (code_dep) JOIN feu f USING (code_dep) LEFT JOIN sec s USING (code_dep) LEFT JOIN sdis sd USING (code_dep)
  UNION ALL
  SELECT '75R', 'Nouvelle-Aquitaine (12 départements)', false,
         sum(g.surface_ha), sum(g.population), sum(f.feux), sum(f.ha), sum(f.feux_1ha), sum(f.ha_2022), sum(f.cause_connue),
         avg(s.jours_secs), sum(s.feux_jours_secs), sum(s.feux_meteo), sum(s.ha_jours_secs), sum(s.ha_meteo), NULL
  FROM dep d JOIN geo g USING (code_dep) JOIN feu f USING (code_dep) LEFT JOIN sec s USING (code_dep))
SELECT l.code_dep, l.departement, l.est_gironde,
       CASE WHEN l.code_dep = '33' THEN 'Gironde' WHEN l.code_dep = '75R' THEN 'Région entière' ELSE 'Autre département' END AS groupe,
       round((l.surface_ha / 100)::numeric) AS surface_km2,
       round((l.feux::numeric / p.n), 1) AS feux_par_an,
       round((l.ha / p.n)::numeric) AS hectares_par_an,
       round((l.feux::numeric / p.n) / (l.surface_ha::numeric / 10000), 2) AS feux_par_an_pour_100_km2,
       round((l.ha / p.n)::numeric / (l.surface_ha::numeric / 10000), 1) AS hectares_par_an_pour_100_km2,
       round(100.0 * l.feux_1ha / l.feux, 1) AS feux_1ha_ou_plus_pct,
       round((100.0 * coalesce(l.ha_2022, 0) / nullif(l.ha, 0))::numeric, 1) AS hectares_de_2022_pct,
       round(100.0 * l.cause_connue / l.feux, 1) AS cause_connue_pct,
       round((l.jours_secs / p.n)::numeric, 1) AS jours_tres_secs_par_an,
       round((100.0 * l.feux_jours_secs / nullif(l.feux_meteo, 0))::numeric, 1) AS feux_jours_tres_secs_pct,
       round((100.0 * l.ha_jours_secs / nullif(l.ha_meteo, 0))::numeric, 1) AS hectares_jours_tres_secs_pct,
       round(l.montant_eur_par_hab::numeric) AS depenses_sdis_eur_par_hab,
       p.a0 || '-' || p.a1 AS periode
FROM lig l, p;

-- 2. Les départements de France métropolitaine classés par hectares brûlés (BDIFF). Les codes « 97 » sont exclus :
--    les départements d'outre-mer y sont confondus (anomalie connue, docs/genealogie-donnees.md, section 11).
CREATE OR REPLACE VIEW bi.territoire_france AS
WITH p AS (SELECT annee_debut_bdiff AS a0, annee_fin_bdiff AS a1, annee_fin_bdiff - annee_debut_bdiff + 1 AS n FROM gold.periode),
d AS (SELECT f.code_dep, max(f.departement) AS departement, bool_or(coalesce(f.est_nouvelle_aquitaine, false)) AS na,
             count(*) AS feux, sum(f.surface_parcourue_ha) AS ha,
             sum(f.surface_parcourue_ha) FILTER (WHERE f.annee = 2022) AS ha_2022
      FROM bi.feu f, p WHERE f.annee BETWEEN p.a0 AND p.a1 AND f.code_dep <> '97' GROUP BY f.code_dep)
SELECT rank() OVER (ORDER BY d.ha DESC)::int AS rang, d.code_dep, d.departement,
       CASE WHEN d.code_dep = '33' THEN 'Gironde' WHEN d.na THEN 'Nouvelle-Aquitaine' ELSE 'Autre région' END AS groupe,
       round(d.feux::numeric / p.n, 1) AS feux_par_an, round((d.ha / p.n)::numeric) AS hectares_par_an,
       round((100.0 * d.ha / sum(d.ha) OVER ())::numeric, 1) AS part_des_hectares_france_pct,
       round(((d.ha - coalesce(d.ha_2022, 0)) / (p.n - 1))::numeric) AS hectares_par_an_sans_2022,
       rank() OVER (ORDER BY d.ha - coalesce(d.ha_2022, 0) DESC)::int AS rang_sans_2022,
       round((100.0 * coalesce(d.ha_2022, 0) / nullif(d.ha, 0))::numeric, 1) AS hectares_de_2022_pct,
       p.a0 || '-' || p.a1 AS periode
FROM d, p;

-- 3. Hectares brûlés et feux par année : Gironde, Landes, autres départements de Nouvelle-Aquitaine.
CREATE OR REPLACE VIEW bi.territoire_annee AS
WITH p AS (SELECT annee_debut_bdiff AS a0, annee_fin_bdiff AS a1 FROM gold.periode)
SELECT f.annee::int AS annee,
       CASE f.code_dep WHEN '33' THEN 'Gironde' WHEN '40' THEN 'Landes' ELSE 'Autres départements de la région' END AS territoire,
       count(*) AS feux, round(sum(f.surface_parcourue_ha)::numeric) AS hectares
FROM bi.feu f, p
WHERE f.est_nouvelle_aquitaine AND f.annee BETWEEN p.a0 AND p.a1
GROUP BY 1, 2;
