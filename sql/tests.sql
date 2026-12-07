-- =====================================================================
-- Les quatre tests de l'entrepôt (livrable « étoile historisée »).
-- Chaque test compte des défauts ; 0 = réussi. L'action dit quoi faire si le test échoue :
--   bloquer = le pipeline sort en erreur (code 1) ; alerter = message, chargement conservé.
-- Le pipeline lit la vue gold.v_tests après chaque chargement.
-- =====================================================================
CREATE OR REPLACE VIEW gold.v_tests AS

-- T1. Historisation : pour un même code INSEE, les périodes de validité ne se chevauchent pas
--     et ne laissent pas de trou (une date = une seule version).
SELECT 'T1_scd2_periodes'::text AS test,
       'dim_commune : périodes sans chevauchement ni trou pour un même code INSEE'::text AS description,
       (SELECT count(*) FROM (
            SELECT code_insee, date_debut,
                   lag(date_fin) OVER (PARTITION BY code_insee ORDER BY date_debut) AS fin_precedente
            FROM gold.dim_commune) p
        WHERE fin_precedente IS NOT NULL AND date_debut <> fin_precedente + 1)
     + (SELECT count(*) FROM gold.dim_commune WHERE date_fin < date_debut) AS nb_defauts,
       'bloquer'::text AS action

UNION ALL
-- T2. Une seule version courante par code, et chaque commune du référentiel actuel en a une.
SELECT 'T2_scd2_version_courante',
       'dim_commune : exactement une version en vigueur par commune actuelle, au plus une par code',
       (SELECT count(*) FROM (SELECT code_insee FROM gold.dim_commune WHERE est_courante
                              GROUP BY code_insee HAVING count(*) > 1) x)
     + (SELECT count(*) FROM silver.commune c
        WHERE NOT EXISTS (SELECT 1 FROM gold.dim_commune d WHERE d.code_insee = c.code_insee AND d.est_courante)),
       'bloquer'

UNION ALL
-- T3. Non-perte : chaque fiche BDIFF distincte du brut se retrouve une fois dans le fait,
--     et la surface totale se réconcilie avec la source (écart < 1 m²).
SELECT 'T3_non_perte_incendies',
       'fait_incendie : même nombre de feux et même surface totale que le brut BDIFF',
       abs((SELECT count(DISTINCT ("Année", "Numéro")) FROM bronze.bdiff_incendies)
           - (SELECT count(*) FROM gold.fait_incendie))
     + CASE WHEN abs((SELECT sum(s) FROM (SELECT DISTINCT ON ("Année", "Numéro")
                                              "Surface parcourue (m2)"::double precision / 1e4 AS s
                                          FROM bronze.bdiff_incendies
                                          ORDER BY "Année", "Numéro", _ingere_le DESC, _ligne) b)
                     - (SELECT sum(surface_parcourue_ha) FROM gold.fait_incendie)) < 1e-4
            THEN 0 ELSE 1 END,
       'bloquer'

UNION ALL
-- T4. Requête à date : chaque feu pointe vers la version de sa commune en vigueur le jour de l'alerte
--     (même code INSEE, date d'alerte dans la période de validité).
SELECT 'T4_rattachement_a_date',
       'fait_incendie : la version de commune rattachée couvre la date d''alerte',
       (SELECT count(*) FROM gold.fait_incendie f
          JOIN gold.dim_commune c USING (commune_sk) JOIN gold.dim_date d USING (date_id)
         WHERE d.date NOT BETWEEN c.date_debut AND COALESCE(c.date_fin, DATE '9999-12-31')),
       'alerter';
