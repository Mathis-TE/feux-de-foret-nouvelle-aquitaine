# Résultats des requêtes de l'entrepôt

*Fichier généré par `pipeline/requetes.py` le 07/12/2026 à 09:25, à partir de l'entrepôt PostgreSQL. Ne pas modifier à la main : relancer le script.*

Les réponses rédigées sont dans [reponses-questions.md](reponses-questions.md).

## Requêtes décisionnelles

### R1 — D1 — Où concentrer les moyens : communes de Gironde par départs de feu 2016-2025, sur le territoire actuel

| rang | commune | code_insee | departs | surface_ha | departs_pour_1000_ha | part_cumulee_pct |
|---|---|---|---|---|---|---|
| 1 | Lacanau | 33214 | 38 | 9.9 | 1.74 | 2.8 |
| 2 | Salles | 33498 | 30 | 198.9 | 2.17 | 4.9 |
| 3 | Mios | 33284 | 30 | 71.1 | 2.18 | 7.1 |
| 4 | Val-de-Livenne | 33380 | 28 | 33.7 | 7.49 | 9.1 |
| 5 | Saint-Médard-en-Jalles | 33449 | 25 | 85.7 | 2.94 | 10.9 |
| 6 | La Teste-de-Buch | 33529 | 24 | 5718.9 | 1.34 | 12.7 |
| 7 | Saint-Christoly-de-Blaye | 33382 | 23 | 20.2 | 8.17 | 14.3 |
| 8 | Le Teich | 33527 | 22 | 53.1 | 2.54 | 15.9 |
| 9 | Saint-Aubin-de-Médoc | 33376 | 21 | 76.5 | 6.03 | 17.5 |
| 10 | Laruscade | 33233 | 20 | 78.3 | 4.30 | 18.9 |
| 11 | Lanton | 33229 | 20 | 32.3 | 1.45 | 20.4 |
| 12 | Blanquefort | 33056 | 20 | 22.8 | 5.87 | 21.8 |
| 13 | Saint-Jean-d'Illac | 33422 | 20 | 6.4 | 1.65 | 23.3 |
| 14 | Sainte-Hélène | 33417 | 19 | 10.0 | 1.47 | 24.6 |
| 15 | Cestas | 33122 | 19 | 9.8 | 1.91 | 26.0 |
| 16 | Gujan-Mestras | 33199 | 19 | 1.2 | 3.75 | 27.4 |
| 17 | Soulac-sur-Mer | 33514 | 18 | 23.6 | 4.43 | 28.7 |
| 18 | Lège-Cap-Ferret | 33236 | 18 | 2.3 | 1.88 | 30.0 |
| 19 | Captieux | 33095 | 17 | 28.4 | 1.42 | 31.2 |
| 20 | Carcans | 33097 | 17 | 8.0 | 0.84 | 32.5 |

<details><summary>Requête SQL</summary>

```sql
-- Requête à date : chaque feu est rattaché à la commune en vigueur le jour de l'alerte (dim_commune SCD2),
-- puis regroupé sur la commune d'aujourd'hui (code_insee_actuel) pour être cartographié.
WITH feux AS (
    SELECT c.code_insee_actuel, f.surface_parcourue_ha
    FROM gold.fait_incendie f
    JOIN gold.dim_commune c USING (commune_sk)
    JOIN gold.dim_date d USING (date_id)
    WHERE f.code_dep = '33' AND d.annee BETWEEN 2016 AND 2025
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
```
</details>

### R2 — D2 — Quel seuil de déclenchement : couverture des départs et coût en jours, Gironde, saisons 2024-2025

| seuil | a_partir_de | jours_dispositif | jours_saison | departs_couverts | departs_en_saison | part_departs_saison_couverts_pct | part_departs_annee_couverts_pct | departs_par_jour_dispositif | jours_dispositif_sans_feu |
|---|---|---|---|---|---|---|---|---|---|
| 2 | Modéré | 55 | 240 | 79 | 128 | 61.7 | 50.0 | 1.44 | 19 |
| 3 | Élevé | 5 | 240 | 8 | 128 | 6.3 | 5.1 | 1.60 | 1 |
| 4 | Très élevé | 0 | 240 | 0 | 128 | 0.0 | 0.0 |  | 0 |

<details><summary>Requête SQL</summary>

```sql
-- Pour chaque seuil possible (niveau annoncé la veille >= seuil), jours de dispositif et départs couverts.
WITH jour AS (
    SELECT d.date, p.niveau, count(f.incendie_id) AS nb_feux
    FROM gold.fait_prevision_danger p
    JOIN gold.dim_date d USING (date_id)
    LEFT JOIN gold.fait_incendie f ON f.code_dep = p.code_dep AND f.date_id = p.date_id
    WHERE p.code_dep = '33' AND p.echeance_j = 1 AND d.annee BETWEEN 2024 AND 2025
    GROUP BY d.date, p.niveau
),
saison AS (
    SELECT count(*) AS feux_saison FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
    WHERE f.code_dep = '33' AND d.annee BETWEEN 2024 AND 2025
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
```
</details>

### R3 — D2 et contexte — Un même niveau annoncé donne-t-il autant de feux en Gironde, dans la région et en France ? (2024-2025)

| zone | niveau_annonce_veille | jours_departement | departs | jours_avec_feu_pct | departs_par_jour |
|---|---|---|---|---|---|
| France (hors NA) | Faible | 16 473 | 524 | 2.6 | 0.032 |
| France (hors NA) | Modéré | 3043 | 1042 | 23.2 | 0.342 |
| France (hors NA) | Élevé | 614 | 519 | 48.2 | 0.845 |
| France (hors NA) | Très élevé | 30 | 68 | 70.0 | 2.267 |
| Gironde | Faible | 185 | 49 | 21.6 | 0.265 |
| Gironde | Modéré | 50 | 71 | 64.0 | 1.420 |
| Gironde | Élevé | 5 | 8 | 80.0 | 1.600 |
| Nouvelle-Aquitaine hors Gironde | Faible | 2161 | 125 | 4.7 | 0.058 |
| Nouvelle-Aquitaine hors Gironde | Modéré | 405 | 158 | 24.7 | 0.390 |
| Nouvelle-Aquitaine hors Gironde | Élevé | 74 | 48 | 40.5 | 0.649 |

<details><summary>Requête SQL</summary>

```sql
WITH jour AS (
    SELECT p.code_dep, p.niveau, d.date, count(f.incendie_id) AS nb_feux
    FROM gold.fait_prevision_danger p
    JOIN gold.dim_date d USING (date_id)
    LEFT JOIN gold.fait_incendie f ON f.code_dep = p.code_dep AND f.date_id = p.date_id
    WHERE p.echeance_j = 1 AND d.annee BETWEEN 2024 AND 2025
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
```
</details>

## Questions atomiques

### LOC-1 — Combien de départs de feu chaque commune de Gironde a-t-elle connus, par année ? (20 communes les plus touchées, territoire actuel)

| commune | total_2006_2025 | 2006-10 | 2011-15 | 2016-20 | 2021-25 | 2025 |
|---|---|---|---|---|---|---|
| La Teste-de-Buch | 93 | 47 | 22 | 15 | 9 | 1 |
| Cestas | 89 | 42 | 28 | 11 | 8 | 4 |
| Lacanau | 89 | 32 | 19 | 23 | 15 | 4 |
| Saint-Jean-d'Illac | 77 | 35 | 22 | 16 | 4 | 0 |
| Sainte-Hélène | 75 | 34 | 22 | 12 | 7 | 2 |
| Salles | 75 | 31 | 14 | 22 | 8 | 3 |
| Saint-Médard-en-Jalles | 69 | 30 | 14 | 19 | 6 | 1 |
| Mios | 66 | 27 | 9 | 19 | 11 | 3 |
| Lanton | 63 | 26 | 17 | 11 | 9 | 6 |
| Belin-Béliet | 59 | 38 | 13 | 4 | 4 | 0 |
| Vendays-Montalivet | 56 | 21 | 26 | 4 | 5 | 0 |
| Audenge | 55 | 24 | 20 | 9 | 2 | 1 |
| Captieux | 55 | 24 | 14 | 8 | 9 | 3 |
| Biganos | 54 | 33 | 6 | 10 | 5 | 1 |
| Le Teich | 50 | 19 | 9 | 15 | 7 | 0 |
| Hourtin | 49 | 20 | 13 | 6 | 10 | 3 |
| Laruscade | 49 | 10 | 19 | 15 | 5 | 2 |
| Lège-Cap-Ferret | 45 | 14 | 13 | 11 | 7 | 1 |
| Carcans | 44 | 15 | 12 | 12 | 5 | 2 |
| Gujan-Mestras | 42 | 13 | 10 | 17 | 2 | 1 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### LOC-2 — Quelle surface a été parcourue dans chaque commune de Gironde, par année ? (15 premières communes)

| commune | surface_ha_2006_2025 | pire_annee | surface_pire_annee_ha | part_pire_annee_pct |
|---|---|---|---|---|
| Landiras | 19300.2 | 2022 | 19294.7 | 100 |
| La Teste-de-Buch | 5765.2 | 2022 | 5709.4 | 99 |
| Saumos | 3266.6 | 2022 | 3248.0 | 99 |
| Cissac-Médoc | 1075.6 | 2017 | 1075.5 | 100 |
| Lacanau | 965.4 | 2012 | 638.4 | 66 |
| Saint-Jean-d'Illac | 698.7 | 2015 | 657.2 | 94 |
| Avensan | 312.7 | 2021 | 305.8 | 98 |
| Le Tuzan | 293.6 | 2020 | 290.7 | 99 |
| Saint-Médard-en-Jalles | 278.6 | 2011 | 156.3 | 56 |
| Salles | 214.6 | 2019 | 109.4 | 51 |
| Captieux | 185.7 | 2014 | 131.3 | 71 |
| Le Teich | 172.5 | 2010 | 114.8 | 67 |
| Lapouyade | 152.4 | 2020 | 111.0 | 73 |
| Arès | 136.4 | 2022 | 118.8 | 87 |
| Le Barp | 129.6 | 2015 | 74.8 | 58 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### LOC-3 — Quelle part des départs se concentre dans les communes les plus touchées ? (Gironde)

| communes_gironde | communes_touchees_au_moins_une_fois | communes_pour_50pct_des_departs | communes_pour_80pct_des_departs | part_10_premieres_pct |
|---|---|---|---|---|
| 534 | 364 | 35 | 99 | 21.2 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### LOC-4 — Combien de départs par commune, rapportés à la surface de la commune ? (Gironde, communes avec au moins 10 départs)

| commune | departs | surface_commune_ha | departs_pour_1000_ha |
|---|---|---|---|
| Pompéjac | 19 | 963 | 19.72 |
| Canéjan | 22 | 1207 | 18.23 |
| Martignas-sur-Jalle | 39 | 2646 | 14.74 |
| Arcachon | 11 | 773 | 14.24 |
| Le Pian-Médoc | 39 | 3017 | 12.93 |
| Saint-Sauveur | 27 | 2193 | 12.31 |
| Saint-Aubin-de-Médoc | 41 | 3482 | 11.78 |
| Saint-Christoly-de-Blaye | 33 | 2814 | 11.73 |
| Saint-Michel-de-Rieufret | 22 | 1896 | 11.60 |
| Le Haillan | 10 | 932 | 10.73 |
| Pessac | 41 | 3867 | 10.60 |
| Laruscade | 49 | 4656 | 10.52 |
| Biganos | 54 | 5162 | 10.46 |
| Arsac | 33 | 3244 | 10.17 |
| Marcheprime | 25 | 2467 | 10.13 |

<details><summary>Requête SQL</summary>

```sql
WITH c AS (
    SELECT cc.code_insee_actuel, count(*) AS n
    FROM gold.fait_incendie f JOIN gold.dim_commune cc USING (commune_sk)
    WHERE f.code_dep = '33' GROUP BY 1 HAVING count(*) >= 10
)
SELECT a.nom AS commune, c.n AS departs, round(a.surface_ha::numeric) AS surface_commune_ha,
       round((1000 * c.n / a.surface_ha)::numeric, 2) AS departs_pour_1000_ha
FROM c JOIN gold.dim_commune a ON a.code_insee = c.code_insee_actuel AND a.est_courante
ORDER BY departs_pour_1000_ha DESC LIMIT 15;
```
</details>

### TEMP-1 — Combien de départs par mois de l'année ? (Gironde et Nouvelle-Aquitaine)

| mois | departs_gironde | part_gironde_pct | departs_nouvelle_aquitaine | part_na_pct |
|---|---|---|---|---|
| 1 | 4 | 0.1 | 26 | 0.3 |
| 2 | 80 | 2.3 | 328 | 3.7 |
| 3 | 334 | 9.4 | 1069 | 11.9 |
| 4 | 385 | 10.8 | 1129 | 12.6 |
| 5 | 249 | 7.0 | 551 | 6.2 |
| 6 | 324 | 9.1 | 767 | 8.6 |
| 7 | 726 | 20.4 | 1733 | 19.4 |
| 8 | 745 | 21.0 | 1744 | 19.5 |
| 9 | 528 | 14.9 | 1178 | 13.2 |
| 10 | 141 | 4.0 | 330 | 3.7 |
| 11 | 33 | 0.9 | 74 | 0.8 |
| 12 | 6 | 0.2 | 18 | 0.2 |

<details><summary>Requête SQL</summary>

```sql
SELECT d.mois,
       count(*) FILTER (WHERE f.code_dep = '33') AS departs_gironde,
       round(100.0 * count(*) FILTER (WHERE f.code_dep = '33') / sum(count(*) FILTER (WHERE f.code_dep = '33')) OVER (), 1) AS part_gironde_pct,
       count(*) AS departs_nouvelle_aquitaine,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_na_pct
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
WHERE dp.est_nouvelle_aquitaine
GROUP BY d.mois ORDER BY d.mois;
```
</details>

### TEMP-2 — À quelle heure les départs sont-ils alertés ? (Gironde, heure locale de première alerte)

| heure | departs | part_pct |
|---|---|---|
| 0 | 73 | 2.1 |
| 1 | 51 | 1.4 |
| 2 | 52 | 1.5 |
| 3 | 47 | 1.3 |
| 4 | 35 | 1.0 |
| 5 | 32 | 0.9 |
| 6 | 58 | 1.6 |
| 7 | 54 | 1.5 |
| 8 | 65 | 1.8 |
| 9 | 75 | 2.1 |
| 10 | 93 | 2.6 |
| 11 | 106 | 3.0 |
| 12 | 161 | 4.5 |
| 13 | 221 | 6.2 |
| 14 | 337 | 9.5 |
| 15 | 387 | 10.9 |
| 16 | 398 | 11.2 |
| 17 | 366 | 10.3 |
| 18 | 263 | 7.4 |
| 19 | 184 | 5.2 |
| 20 | 163 | 4.6 |
| 21 | 124 | 3.5 |
| 22 | 104 | 2.9 |
| 23 | 106 | 3.0 |

<details><summary>Requête SQL</summary>

```sql
SELECT extract(hour FROM heure_alerte)::int AS heure, count(*) AS departs,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_pct
FROM gold.fait_incendie WHERE code_dep = '33'
GROUP BY 1 ORDER BY 1;
```
</details>

### TEMP-3 — Le nombre de départs varie-t-il selon le jour de la semaine ? (Gironde)

| jour_iso | jour | departs | departs_par_jour_moyen |
|---|---|---|---|
| 1 | lundi | 509 | 0.488 |
| 2 | mardi | 471 | 0.451 |
| 3 | mercredi | 535 | 0.512 |
| 4 | jeudi | 558 | 0.535 |
| 5 | vendredi | 494 | 0.474 |
| 6 | samedi | 487 | 0.467 |
| 7 | dimanche | 501 | 0.480 |

<details><summary>Requête SQL</summary>

```sql
SELECT d.jour_semaine AS jour_iso, (ARRAY['lundi','mardi','mercredi','jeudi','vendredi','samedi','dimanche'])[d.jour_semaine] AS jour, count(*) AS departs,
       round(count(*)::numeric / (SELECT count(*) FROM gold.dim_date x
                                   WHERE x.jour_semaine = d.jour_semaine AND x.annee BETWEEN 2006 AND 2025), 3)
           AS departs_par_jour_moyen
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
WHERE f.code_dep = '33' GROUP BY d.jour_semaine ORDER BY d.jour_semaine;
```
</details>

### TEMP-4 — Comment le nombre annuel de départs évolue-t-il depuis 2006 ? (Gironde, région, France)

| annee | departs_gironde | surface_gironde_ha | departs_na | departs_france |
|---|---|---|---|---|
| 2006 | 383 | 136.3 | 779 | 3238 |
| 2007 | 106 | 67.1 | 252 | 2691 |
| 2008 | 129 | 47.8 | 310 | 1824 |
| 2009 | 266 | 293.0 | 691 | 3030 |
| 2010 | 356 | 410.6 | 725 | 2463 |
| 2011 | 314 | 652.6 | 731 | 2781 |
| 2012 | 192 | 716.5 | 488 | 2804 |
| 2013 | 79 | 57.0 | 208 | 1630 |
| 2014 | 122 | 220.8 | 261 | 1947 |
| 2015 | 228 | 1060.7 | 499 | 2959 |
| 2016 | 200 | 201.8 | 472 | 2884 |
| 2017 | 181 | 1168.8 | 416 | 3304 |
| 2018 | 122 | 82.5 | 279 | 1928 |
| 2019 | 161 | 346.9 | 563 | 2972 |
| 2020 | 145 | 664.3 | 424 | 2971 |
| 2021 | 65 | 400.1 | 261 | 2362 |
| 2022 | 245 | 28727.8 | 653 | 4433 |
| 2023 | 103 | 57.4 | 353 | 2682 |
| 2024 | 29 | 13.4 | 98 | 1367 |
| 2025 | 129 | 130.3 | 484 | 2541 |

<details><summary>Requête SQL</summary>

```sql
SELECT d.annee,
       count(*) FILTER (WHERE f.code_dep = '33') AS departs_gironde,
       round(sum(f.surface_parcourue_ha) FILTER (WHERE f.code_dep = '33')::numeric, 1) AS surface_gironde_ha,
       count(*) FILTER (WHERE dp.est_nouvelle_aquitaine) AS departs_na,
       count(*) AS departs_france
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
GROUP BY d.annee ORDER BY d.annee;
```
</details>

### MET-1 — Quelle pluie est tombée sur les 7 et 30 jours précédents, les jours avec ou sans départ ? (Nouvelle-Aquitaine, juin-septembre)

| jour | jours_departement | pluie_7j_moy_mm | pluie_30j_moy_mm | pluie_30j_mediane_mm |
|---|---|---|---|---|
| jour avec départ | 3191 | 7.2 | 44.0 | 37.5 |
| jour sans départ | 25 845 | 15.6 | 67.1 | 60.4 |

<details><summary>Requête SQL</summary>

```sql
SELECT CASE feu WHEN 1 THEN 'jour avec départ' ELSE 'jour sans départ' END AS jour,
       count(*) AS jours_departement,
       round(avg(pluie_7j_mm)::numeric, 1) AS pluie_7j_moy_mm,
       round(avg(pluie_30j_mm)::numeric, 1) AS pluie_30j_moy_mm,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY pluie_30j_mm))::numeric, 1) AS pluie_30j_mediane_mm
FROM gold.ml_departement_jour
WHERE est_saison_feux AND feu IS NOT NULL AND pluie_mm IS NOT NULL
GROUP BY feu ORDER BY feu DESC;
```
</details>

### MET-2 — Depuis combien de jours n'avait-il pas plu (>= 1 mm) ? Part des jours avec départ selon la sécheresse (Nouvelle-Aquitaine, toute l'année)

| jours_sans_pluie | jours_departement | departs | jours_avec_depart_pct |
|---|---|---|---|
| 0 (jour de pluie) | 32 552 | 1566 | 2.8 |
| 1-3 | 28 226 | 2101 | 5.1 |
| 4-7 | 14 661 | 2235 | 9.7 |
| 8-14 | 8794 | 2067 | 14.1 |
| 15-30 | 2642 | 919 | 18.5 |
| > 30 | 55 | 59 | 34.5 |

<details><summary>Requête SQL</summary>

```sql
SELECT CASE WHEN jours_sans_pluie = 0 THEN '0 (jour de pluie)' WHEN jours_sans_pluie <= 3 THEN '1-3'
            WHEN jours_sans_pluie <= 7 THEN '4-7' WHEN jours_sans_pluie <= 14 THEN '8-14'
            WHEN jours_sans_pluie <= 30 THEN '15-30' ELSE '> 30' END AS jours_sans_pluie,
       count(*) AS jours_departement, sum(nb_feux) AS departs,
       round(100.0 * avg(feu), 1) AS jours_avec_depart_pct
FROM gold.ml_departement_jour
WHERE feu IS NOT NULL AND jours_sans_pluie IS NOT NULL
GROUP BY 1 ORDER BY min(jours_sans_pluie);
```
</details>

### MET-3 — Quelles température maximale, vent maximal et humidité minimale les jours avec départ ? (Nouvelle-Aquitaine, juin-septembre)

| jour | tmax_moy_c | vent_max_moy_kmh | rafales_moy_kmh | humidite_min_moy_pct |
|---|---|---|---|---|
| jour avec départ | 28.0 | 14.5 | 31.5 | 40.2 |
| jour sans départ | 23.9 | 14.8 | 32.9 | 50.3 |

<details><summary>Requête SQL</summary>

```sql
SELECT CASE feu WHEN 1 THEN 'jour avec départ' ELSE 'jour sans départ' END AS jour,
       round(avg(tmax_c)::numeric, 1) AS tmax_moy_c, round(avg(vent_max_kmh)::numeric, 1) AS vent_max_moy_kmh,
       round(avg(rafale_max_kmh)::numeric, 1) AS rafales_moy_kmh, round(avg(hr_min_pct)::numeric, 1) AS humidite_min_moy_pct
FROM gold.ml_departement_jour
WHERE est_saison_feux AND feu IS NOT NULL AND tmax_c IS NOT NULL
GROUP BY feu ORDER BY feu DESC;
```
</details>

### MET-4 — Quel bilan hydrique (pluie - ETP sur 30 jours) et quelle humidité du sol ? Part des jours avec départ par quintile de bilan (Nouvelle-Aquitaine, juin-septembre)

| quintile_bilan_1_le_plus_sec | bilan_30j_mm | humidite_sol_moy_m3m3 | jours_departement | jours_avec_depart_pct |
|---|---|---|---|---|
| 1 | -191 à -102 | 0.189 | 5808 | 22.9 |
| 2 | -102 à -75 | 0.235 | 5807 | 15.1 |
| 3 | -75 à -49 | 0.269 | 5807 | 8.7 |
| 4 | -49 à -15 | 0.307 | 5807 | 5.8 |
| 5 | -15 à 217 | 0.348 | 5807 | 2.4 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### IND-1 — Quel niveau la Météo des forêts a-t-elle annoncé la veille (J+1) ? Jours couverts par saison et département (Nouvelle-Aquitaine)

| departement | saison | jours_publies | premier_jour | dernier_jour | faible | modere | eleve | tres_eleve |
|---|---|---|---|---|---|---|---|---|
| Charente | 2024 | 120 | 2024-06-04 | 2024-10-01 | 106 | 14 | 0 | 0 |
| Charente | 2025 | 120 | 2025-06-04 | 2025-10-01 | 76 | 33 | 11 | 0 |
| Charente | 2026 | 131 | 2026-05-29 | 2026-10-06 | 51 | 57 | 23 | 0 |
| Charente-Maritime | 2024 | 120 | 2024-06-04 | 2024-10-01 | 105 | 15 | 0 | 0 |
| Charente-Maritime | 2025 | 120 | 2025-06-04 | 2025-10-01 | 71 | 41 | 8 | 0 |
| Charente-Maritime | 2026 | 131 | 2026-05-29 | 2026-10-06 | 42 | 64 | 25 | 0 |
| Corrèze | 2024 | 120 | 2024-06-04 | 2024-10-01 | 118 | 2 | 0 | 0 |
| Corrèze | 2025 | 120 | 2025-06-04 | 2025-10-01 | 95 | 23 | 2 | 0 |
| Corrèze | 2026 | 131 | 2026-05-29 | 2026-10-06 | 83 | 47 | 1 | 0 |
| Creuse | 2024 | 120 | 2024-06-04 | 2024-10-01 | 119 | 1 | 0 | 0 |
| Creuse | 2025 | 120 | 2025-06-04 | 2025-10-01 | 86 | 30 | 4 | 0 |
| Creuse | 2026 | 131 | 2026-05-29 | 2026-10-06 | 64 | 56 | 11 | 0 |
| Deux-Sèvres | 2024 | 120 | 2024-06-04 | 2024-10-01 | 99 | 21 | 0 | 0 |
| Deux-Sèvres | 2025 | 120 | 2025-06-04 | 2025-10-01 | 69 | 31 | 20 | 0 |
| Deux-Sèvres | 2026 | 131 | 2026-05-29 | 2026-10-06 | 42 | 50 | 36 | 3 |
| Dordogne | 2024 | 120 | 2024-06-04 | 2024-10-01 | 107 | 13 | 0 | 0 |
| Dordogne | 2025 | 120 | 2025-06-04 | 2025-10-01 | 79 | 35 | 6 | 0 |
| Dordogne | 2026 | 131 | 2026-05-29 | 2026-10-06 | 62 | 57 | 12 | 0 |
| Gironde | 2024 | 120 | 2024-06-04 | 2024-10-01 | 106 | 13 | 1 | 0 |
| Gironde | 2025 | 120 | 2025-06-04 | 2025-10-01 | 79 | 37 | 4 | 0 |
| Gironde | 2026 | 131 | 2026-05-29 | 2026-10-06 | 56 | 61 | 14 | 0 |
| Haute-Vienne | 2024 | 120 | 2024-06-04 | 2024-10-01 | 116 | 4 | 0 | 0 |
| Haute-Vienne | 2025 | 120 | 2025-06-04 | 2025-10-01 | 86 | 30 | 4 | 0 |
| Haute-Vienne | 2026 | 131 | 2026-05-29 | 2026-10-06 | 50 | 60 | 21 | 0 |
| Landes | 2024 | 120 | 2024-06-04 | 2024-10-01 | 119 | 1 | 0 | 0 |
| Landes | 2025 | 120 | 2025-06-04 | 2025-10-01 | 100 | 19 | 1 | 0 |
| Landes | 2026 | 131 | 2026-05-29 | 2026-10-06 | 73 | 53 | 5 | 0 |
| Lot-et-Garonne | 2024 | 120 | 2024-06-04 | 2024-10-01 | 110 | 10 | 0 | 0 |
| Lot-et-Garonne | 2025 | 120 | 2025-06-04 | 2025-10-01 | 86 | 29 | 5 | 0 |
| Lot-et-Garonne | 2026 | 131 | 2026-05-29 | 2026-10-06 | 64 | 54 | 13 | 0 |
| Pyrénées-Atlantiques | 2024 | 120 | 2024-06-04 | 2024-10-01 | 120 | 0 | 0 | 0 |
| Pyrénées-Atlantiques | 2025 | 120 | 2025-06-04 | 2025-10-01 | 113 | 7 | 0 | 0 |
| Pyrénées-Atlantiques | 2026 | 131 | 2026-05-29 | 2026-10-06 | 106 | 25 | 0 | 0 |
| Vienne | 2024 | 120 | 2024-06-04 | 2024-10-01 | 110 | 10 | 0 | 0 |
| Vienne | 2025 | 120 | 2025-06-04 | 2025-10-01 | 71 | 36 | 13 | 0 |
| Vienne | 2026 | 131 | 2026-05-29 | 2026-10-06 | 43 | 61 | 27 | 0 |

<details><summary>Requête SQL</summary>

```sql
SELECT dp.nom AS departement, d.annee AS saison, count(*) AS jours_publies, min(d.date) AS premier_jour, max(d.date) AS dernier_jour,
       count(*) FILTER (WHERE p.niveau = 1) AS faible, count(*) FILTER (WHERE p.niveau = 2) AS modere,
       count(*) FILTER (WHERE p.niveau = 3) AS eleve, count(*) FILTER (WHERE p.niveau = 4) AS tres_eleve
FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
WHERE p.echeance_j = 1 AND dp.est_nouvelle_aquitaine
GROUP BY dp.nom, d.annee ORDER BY dp.nom, d.annee;
```
</details>

### IND-2 — Pour chaque niveau annoncé, quelle part des jours a connu au moins un départ ? (Gironde, saisons 2024-2025)

| niveau_annonce | jours | jours_avec_depart | jours_avec_depart_pct | departs |
|---|---|---|---|---|
| Faible | 185 | 40 | 21.6 | 49 |
| Modéré | 50 | 32 | 64.0 | 71 |
| Élevé | 5 | 4 | 80.0 | 8 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### IND-3 — Combien de départs sont survenus des jours annoncés « faible » ou « modéré » ? (Gironde, saisons 2024-2025)

| niveau_annonce_veille | departs | part_des_departs_en_saison_pct | surface_ha |
|---|---|---|---|
| Faible | 49 | 38.3 | 17.5 |
| Modéré | 71 | 55.5 | 93.3 |
| Élevé | 8 | 6.3 | 20.3 |

<details><summary>Requête SQL</summary>

```sql
SELECT n.libelle AS niveau_annonce_veille, count(*) AS departs,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_des_departs_en_saison_pct,
       round(sum(f.surface_parcourue_ha)::numeric, 1) AS surface_ha
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
JOIN gold.fait_prevision_danger p ON p.code_dep = f.code_dep AND p.date_id = f.date_id AND p.echeance_j = 1
JOIN gold.dim_niveau_danger n ON n.niveau = p.niveau
WHERE f.code_dep = '33' AND d.annee BETWEEN 2024 AND 2025
GROUP BY p.niveau, n.libelle ORDER BY p.niveau;
```
</details>

### IND-4 — Combien de jours par saison chaque niveau a-t-il été annoncé ? (Gironde, J+1)

| saison | jours_publies | faible | modere | eleve | tres_eleve |
|---|---|---|---|---|---|
| 2024 | 120 | 106 | 13 | 1 | 0 |
| 2025 | 120 | 79 | 37 | 4 | 0 |
| 2026 | 131 | 56 | 61 | 14 | 0 |

<details><summary>Requête SQL</summary>

```sql
SELECT d.annee AS saison, count(*) AS jours_publies,
       count(*) FILTER (WHERE p.niveau = 1) AS faible, count(*) FILTER (WHERE p.niveau = 2) AS modere,
       count(*) FILTER (WHERE p.niveau = 3) AS eleve, count(*) FILTER (WHERE p.niveau = 4) AS tres_eleve
FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id)
WHERE p.code_dep = '33' AND p.echeance_j = 1
GROUP BY d.annee ORDER BY d.annee;
```
</details>

### IND-5 — Le niveau J+2 diffère-t-il du niveau J+1 annoncé pour le même jour ? (Nouvelle-Aquitaine, 2024-2026)

| paires_departement_jour | identique_pct | j2_sous_estime_pct | j2_surestime_pct | eleve_en_j1_mais_pas_en_j2 |
|---|---|---|---|---|
| 4416 | 93.6 | 5.5 | 0.8 | 94 |

<details><summary>Requête SQL</summary>

```sql
SELECT count(*) AS paires_departement_jour,
       round(100.0 * count(*) FILTER (WHERE j2.niveau = j1.niveau) / count(*), 1) AS identique_pct,
       round(100.0 * count(*) FILTER (WHERE j2.niveau < j1.niveau) / count(*), 1) AS j2_sous_estime_pct,
       round(100.0 * count(*) FILTER (WHERE j2.niveau > j1.niveau) / count(*), 1) AS j2_surestime_pct,
       count(*) FILTER (WHERE j1.niveau >= 3 AND j2.niveau < 3) AS eleve_en_j1_mais_pas_en_j2
FROM gold.fait_prevision_danger j1
JOIN gold.fait_prevision_danger j2 ON j2.date_id = j1.date_id AND j2.code_dep = j1.code_dep AND j2.echeance_j = 2
JOIN gold.dim_departement dp ON dp.code_dep = j1.code_dep
WHERE j1.echeance_j = 1 AND dp.est_nouvelle_aquitaine;
```
</details>

### IND-6 — Combien de départs surviennent hors de la période de publication de l'indice ? (Gironde, 2024-2025)

| annee | departs | departs_hors_publication | part_hors_publication_pct | surface_hors_publication_ha |
|---|---|---|---|---|
| 2024 | 29 | 4 | 13.8 | 1.5 |
| 2025 | 129 | 26 | 20.2 | 11.1 |

<details><summary>Requête SQL</summary>

```sql
SELECT d.annee, count(*) AS departs,
       count(*) FILTER (WHERE p.date_id IS NULL) AS departs_hors_publication,
       round(100.0 * count(*) FILTER (WHERE p.date_id IS NULL) / count(*), 1) AS part_hors_publication_pct,
       round(sum(f.surface_parcourue_ha) FILTER (WHERE p.date_id IS NULL)::numeric, 1) AS surface_hors_publication_ha
FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
LEFT JOIN gold.fait_prevision_danger p ON p.code_dep = f.code_dep AND p.date_id = f.date_id AND p.echeance_j = 1
WHERE f.code_dep = '33' AND d.annee BETWEEN 2024 AND 2025
GROUP BY d.annee ORDER BY d.annee;
```
</details>

### TER-1 — Pour chaque département de la région, quelle part des jours a connu un départ, par niveau annoncé ? (2024-2025)

| departement | faible_pct | modere_pct | eleve_pct | jours_eleve | departs_en_saison |
|---|---|---|---|---|---|
| Gironde | 21.6 | 64.0 | 80.0 | 5 | 128 |
| Landes | 19.6 | 70.0 | 100.0 | 1 | 105 |
| Charente-Maritime | 8.0 | 33.9 | 75.0 | 8 | 60 |
| Dordogne | 6.5 | 45.8 | 83.3 | 6 | 49 |
| Charente | 6.0 | 29.8 | 54.5 | 11 | 40 |
| Vienne | 1.7 | 26.1 | 30.8 | 13 | 26 |
| Lot-et-Garonne | 2.6 | 12.8 | 20.0 | 5 | 12 |
| Haute-Vienne | 1.0 | 14.7 | 50.0 | 4 | 11 |
| Corrèze | 3.3 | 12.0 | 0.0 | 2 | 11 |
| Creuse | 1.5 | 16.1 | 50.0 | 4 | 11 |
| Deux-Sèvres | 0.0 | 0.0 | 15.0 | 20 | 4 |
| Pyrénées-Atlantiques | 0.4 | 14.3 |  | 0 | 2 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### TER-2 — Combien de départs et quelle surface par département français ? (2006-2025, 15 premiers et rang de la Gironde)

| rang_surface | rang_departs | departement | departs | surface_ha | surface_moyenne_par_feu_ha |
|---|---|---|---|---|---|
| 1 | 4 | Gironde | 3555 | 35456 | 9.97 |
| 2 | 6 | Aude | 3215 | 25237 | 7.85 |
| 3 | 1 | Haute-Corse | 4992 | 24273 | 4.86 |
| 4 | 7 | Var | 2685 | 19842 | 7.39 |
| 5 | 5 | Hérault | 3232 | 16559 | 5.12 |
| 6 | 3 | Bouches-du-Rhône | 4302 | 15394 | 3.58 |
| 7 | 2 | Corse-du-Sud | 4694 | 13133 | 2.80 |
| 8 | 8 | Pyrénées-Orientales | 1935 | 10792 | 5.58 |
| 9 | 12 | Mayotte | 1378 | 7631 | 5.54 |
| 10 | 11 | Ardèche | 1608 | 6596 | 4.10 |
| 11 | 10 | Alpes-Maritimes | 1899 | 5393 | 2.84 |
| 12 | 13 | Gard | 1346 | 5131 | 3.81 |
| 13 | 9 | Landes | 1905 | 4558 | 2.39 |
| 14 | 46 | Ariège | 143 | 4278 | 29.92 |
| 15 | 16 | Lozère | 985 | 4211 | 4.27 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### TER-3 — Combien de jours de niveau « élevé » ou plus par département français et par saison ? (20 premiers sur 2024-2026)

| departement | saison_2024 | saison_2025 | saison_2026 | total | dont_tres_eleve |
|---|---|---|---|---|---|
| Gironde | 1 | 4 | 14 | 19 | 0 |
| Aude | 28 | 44 | 107 | 179 | 17 |
| Vaucluse | 27 | 53 | 81 | 161 | 23 |
| Var | 23 | 51 | 68 | 142 | 11 |
| Bouches-du-Rhône | 19 | 59 | 63 | 141 | 26 |
| Pyrénées-Orientales | 22 | 29 | 80 | 131 | 13 |
| Hérault | 20 | 29 | 78 | 127 | 9 |
| Gard | 5 | 38 | 82 | 125 | 13 |
| Drôme | 8 | 17 | 48 | 73 | 4 |
| Deux-Sèvres | 0 | 20 | 39 | 59 | 3 |
| Ardèche | 0 | 10 | 38 | 48 | 0 |
| Maine-et-Loire | 0 | 16 | 32 | 48 | 0 |
| Haute-Garonne | 1 | 10 | 35 | 46 | 4 |
| Aveyron | 0 | 6 | 39 | 45 | 0 |
| Indre | 0 | 11 | 31 | 42 | 1 |
| Vienne | 0 | 13 | 27 | 40 | 0 |
| Essonne | 0 | 2 | 35 | 37 | 1 |
| Allier | 0 | 5 | 31 | 36 | 0 |
| Loir-et-Cher | 0 | 5 | 31 | 36 | 0 |
| Corse-du-Sud | 3 | 14 | 18 | 35 | 0 |
| Vendée | 0 | 7 | 28 | 35 | 0 |

<details><summary>Requête SQL</summary>

```sql
SELECT dp.nom AS departement,
       count(*) FILTER (WHERE d.annee = 2024) AS saison_2024,
       count(*) FILTER (WHERE d.annee = 2025) AS saison_2025,
       count(*) FILTER (WHERE d.annee = 2026) AS saison_2026,
       count(*) AS total, count(*) FILTER (WHERE p.niveau = 4) AS dont_tres_eleve
FROM gold.fait_prevision_danger p JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
WHERE p.echeance_j = 1 AND p.niveau >= 3
GROUP BY dp.nom, p.code_dep
ORDER BY (p.code_dep = '33') DESC, total DESC LIMIT 21;
```
</details>

### AMP-1 — Quelle part de la surface brûlée vient des feux de plus de 100 ha ? (Gironde)

| taille | feux | part_feux_pct | surface_ha | part_surface_pct |
|---|---|---|---|---|
| < 1 ha | 2874 | 80.8 | 418 | 1.2 |
| 1-10 ha | 610 | 17.2 | 1417 | 4.0 |
| 10-100 ha | 56 | 1.6 | 1646 | 4.6 |
| 100-1 000 ha | 10 | 0.3 | 2647 | 7.5 |
| >= 1 000 ha | 5 | 0.1 | 29327 | 82.7 |

<details><summary>Requête SQL</summary>

```sql
SELECT CASE WHEN surface_parcourue_ha < 1 THEN '< 1 ha' WHEN surface_parcourue_ha < 10 THEN '1-10 ha'
            WHEN surface_parcourue_ha < 100 THEN '10-100 ha' WHEN surface_parcourue_ha < 1000 THEN '100-1 000 ha'
            ELSE '>= 1 000 ha' END AS taille,
       count(*) AS feux, round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_feux_pct,
       round(sum(surface_parcourue_ha)::numeric) AS surface_ha,
       round((100 * sum(surface_parcourue_ha) / sum(sum(surface_parcourue_ha)) OVER ())::numeric, 1) AS part_surface_pct
FROM gold.fait_incendie WHERE code_dep = '33'
GROUP BY 1 ORDER BY min(surface_parcourue_ha);
```
</details>

### AMP-2 — Quelles conditions météo et quel niveau annoncé les jours de départ des grands feux (>= 100 ha) ? (Gironde)

| date | commune | surface_ha | tmax_c | hr_min_pct | vent_max_kmh | pluie_30j_mm | jours_sans_pluie | niveau_annonce_veille |
|---|---|---|---|---|---|---|---|---|
| 2010-04-29 | Le Teich | 111 | 23.30 | 38.00 | 15.90 | 40.8 | 6 |  |
| 2011-07-02 | Lacanau | 306 | 28.90 | 19.00 | 13.10 | 35.5 | 10 |  |
| 2011-09-28 | Saint-Médard-en-Jalles | 108 | 31.00 | 29.00 | 10.40 | 34.3 | 4 |  |
| 2012-08-16 | Lacanau | 638 | 31.30 | 26.00 | 17.20 | 21.2 | 1 |  |
| 2014-04-23 | Captieux | 100 | 21.00 | 41.00 | 19.00 | 50.4 | 1 |  |
| 2015-07-24 | Saint-Jean-d'Illac | 563 | 28.20 | 44.00 | 22.90 | 7.8 | 2 |  |
| 2017-04-20 | Cissac-Médoc | 1076 | 15.70 | 27.00 | 18.80 | 33.9 | 18 |  |
| 2020-07-27 | Le Tuzan | 290 | 33.80 | 37.00 | 20.60 | 13.8 | 1 |  |
| 2020-09-17 | Lapouyade | 111 | 32.40 | 28.00 | 13.30 | 27.9 | 18 |  |
| 2021-04-03 | Avensan | 304 | 16.30 | 34.00 | 21.90 | 16.5 | 15 |  |
| 2022-07-12 | Landiras | 12552 | 34.90 | 19.00 | 13.00 | 85.0 | 12 |  |
| 2022-07-12 | La Teste-de-Buch | 5709 | 34.90 | 19.00 | 13.00 | 85.0 | 12 |  |
| 2022-08-12 | Landiras | 6743 | 36.30 | 29.00 | 13.40 | 9.2 | 14 |  |
| 2022-09-12 | Saumos | 3248 | 35.10 | 32.00 | 17.20 | 40.4 | 3 |  |
| 2022-09-18 | Arès | 116 | 23.00 | 26.00 | 14.00 | 25.3 | 3 |  |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### CAU-1 — Quelle est la répartition des causes en Gironde, et quelle part est inconnue ?

| cause | famille | feux | part_tous_feux_pct | part_causes_connues_pct | surface_ha |
|---|---|---|---|---|---|
| Inconnue | Inconnue | 2186 | 61.5 |  | 18064 |
| Naturelle | Naturelle | 496 | 14.0 | 36.2 | 282 |
| Accidentelle | Humaine | 356 | 10.0 | 26.0 | 624 |
| Involontaire (particulier) | Humaine | 191 | 5.4 | 14.0 | 287 |
| Malveillance | Humaine | 183 | 5.1 | 13.4 | 15946 |
| Involontaire (travaux) | Humaine | 143 | 4.0 | 10.4 | 252 |

<details><summary>Requête SQL</summary>

```sql
SELECT ca.libelle AS cause, ca.famille, count(*) AS feux,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS part_tous_feux_pct,
       CASE WHEN ca.libelle = 'Inconnue' THEN NULL
            ELSE round(100.0 * count(*) / sum(count(*)) FILTER (WHERE ca.libelle <> 'Inconnue') OVER (), 1) END
            AS part_causes_connues_pct,
       round(sum(f.surface_parcourue_ha)::numeric) AS surface_ha
FROM gold.fait_incendie f JOIN gold.dim_cause ca USING (cause_id)
WHERE f.code_dep = '33' GROUP BY ca.libelle, ca.famille ORDER BY feux DESC;
```
</details>

### DET-1 — Quelle part des feux a été détectée par satellite, selon leur surface ? (Nouvelle-Aquitaine, 2012-2017, VIIRS seul)

| taille | feux | detectes | detectes_pct |
|---|---|---|---|
| < 1 ha | 1715 | 12 | 0.7 |
| 1-10 ha | 572 | 34 | 5.9 |
| 10-100 ha | 51 | 11 | 21.6 |
| >= 100 ha | 6 | 4 | 66.7 |

<details><summary>Requête SQL</summary>

```sql
WITH f AS (
    SELECT f.incendie_id, f.surface_parcourue_ha AS s,
           EXISTS (SELECT 1 FROM gold.fait_detection_satellite x WHERE x.incendie_id = f.incendie_id) AS detecte
    FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id) JOIN gold.dim_departement dp USING (code_dep)
    WHERE dp.est_nouvelle_aquitaine AND d.annee BETWEEN 2012 AND 2017
)
SELECT CASE WHEN s < 1 THEN '< 1 ha' WHEN s < 10 THEN '1-10 ha' WHEN s < 100 THEN '10-100 ha' ELSE '>= 100 ha' END AS taille,
       count(*) AS feux, count(*) FILTER (WHERE detecte) AS detectes,
       round(100.0 * count(*) FILTER (WHERE detecte) / count(*), 1) AS detectes_pct
FROM f GROUP BY 1 ORDER BY min(s);
```
</details>

### DET-2 — Quel délai sépare la première détection satellite de l'alerte ? (feux rapprochés, Nouvelle-Aquitaine, 2012-2017)

| taille | feux_rapproches | detectes_avant_alerte | delai_median_h |
|---|---|---|---|
| < 10 ha | 136 | 54 | 0.2 |
| 10-100 ha | 54 | 13 | 0.7 |
| >= 100 ha | 16 | 2 | 6.0 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>

### DET-3 — Combien de détections satellite ne correspondent à aucun feu enregistré ? (Nouvelle-Aquitaine, 2012-2017)

| type_detection | detections | rapprochees_bdiff | sans_feu_bdiff_pct |
|---|---|---|---|
| végétation présumée | 17 272 | 981 | 94.3 |
| autre source fixe (industrie) | 428 | 1 | 99.8 |
| en mer | 3 | 0 | 100.0 |

<details><summary>Requête SQL</summary>

```sql
SELECT CASE type_point WHEN 0 THEN 'végétation présumée' WHEN 2 THEN 'autre source fixe (industrie)'
                       WHEN 3 THEN 'en mer' ELSE 'autre' END AS type_detection,
       count(*) AS detections, count(incendie_id) AS rapprochees_bdiff,
       round(100.0 * (count(*) - count(incendie_id)) / count(*), 1) AS sans_feu_bdiff_pct
FROM gold.fait_detection_satellite WHERE commune_sk IS NOT NULL
GROUP BY type_point ORDER BY detections DESC;
```
</details>

### SDIS-1 — Quelle part de l'activité des pompiers de Gironde représentent les feux de végétation ? (interventions DGSCGC 2008-2024)

| annee | nb_interventions | nb_incendies | nb_feux_vegetation | feux_vegetation_pct_interventions | feux_de_foret_bdiff |
|---|---|---|---|---|---|
| 2008 | 84 795 | 5838 | 410 | 0.48 | 129 |
| 2009 | 100 462 | 6731 | 878 | 0.87 | 266 |
| 2010 | 97 864 | 7240 |  |  | 356 |
| 2011 | 99 578 | 6986 |  |  | 314 |
| 2012 | 101 135 | 6770 |  |  | 192 |
| 2013 | 105 048 | 5719 |  |  | 79 |
| 2014 | 99 726 | 6045 | 406 | 0.41 | 122 |
| 2015 | 105 317 | 7186 | 681 | 0.65 | 228 |
| 2016 | 107 491 | 7258 | 668 | 0.62 | 200 |
| 2017 | 115 608 | 7706 | 527 | 0.46 | 181 |
| 2018 | 129 846 | 7316 | 481 | 0.37 | 122 |
| 2019 | 136 427 | 8068 | 506 | 0.37 | 161 |
| 2020 | 124 308 | 7618 | 448 | 0.36 | 145 |
| 2021 | 145 370 | 6604 | 275 | 0.19 | 65 |
| 2022 | 146 164 | 7297 | 640 | 0.44 | 245 |
| 2023 | 132 724 | 6253 | 313 | 0.24 | 103 |
| 2024 | 134 117 | 5453 | 175 | 0.13 | 29 |

<details><summary>Requête SQL</summary>

```sql
SELECT a.annee, a.nb_interventions, a.nb_incendies, a.nb_feux_vegetation,
       round(100.0 * a.nb_feux_vegetation / a.nb_interventions, 2) AS feux_vegetation_pct_interventions,
       (SELECT count(*) FROM gold.fait_incendie f JOIN gold.dim_date d USING (date_id)
         WHERE f.code_dep = '33' AND d.annee = a.annee) AS feux_de_foret_bdiff
FROM gold.fait_activite_sdis a WHERE a.code_dep = '33' AND a.service = '33'
ORDER BY a.annee;
```
</details>

### SDIS-2 — Comment évoluent les dépenses du SDIS de Gironde, par habitant, face aux autres SDIS de la région ? (OFGL 2012-2025)

| annee | depenses_sdis33_meur | sdis33_eur_par_hab | mediane_autres_sdis_na_eur_par_hab |
|---|---|---|---|
| 2012 | 159.9 | 109.2 | 78.7 |
| 2013 | 166.9 | 112.8 | 78.9 |
| 2014 | 167.2 | 111.9 | 77.5 |
| 2015 | 170.3 | 112.4 | 78.6 |
| 2016 | 182.7 | 118.9 | 76.6 |
| 2017 | 181.2 | 116.4 | 78.4 |
| 2018 | 181.5 | 115.0 | 78.5 |
| 2019 | 195.9 | 122.8 | 84.0 |
| 2020 | 196.0 | 121.9 | 80.7 |
| 2021 | 204.0 | 125.4 | 87.5 |
| 2022 | 213.6 | 129.6 | 90.2 |
| 2023 | 225.9 | 136.0 | 95.4 |
| 2024 | 223.3 | 132.9 | 96.2 |
| 2025 | 214.9 | 126.3 | 100.7 |

<details><summary>Requête SQL</summary>

```sql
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
```
</details>
