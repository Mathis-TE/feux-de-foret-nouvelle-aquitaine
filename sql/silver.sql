-- =====================================================================
-- Couche SILVER (staging) : typage, unités, codes normalisés, dédoublonnage,
-- référentiel des communes historisé. Tous les champs utiles sont conservés ici ;
-- la couche gold n'en garde que ce que les questions exploitent (minimisation).
-- PostgreSQL 14+. Rejoué entièrement à chaque exécution (idempotent).
-- =====================================================================
DROP SCHEMA IF EXISTS silver CASCADE;
CREATE SCHEMA silver;

-- ---------------------------------------------------------------------
-- BDIFF : un incendie = (année, numéro). Surfaces m² -> ha. Codes sur 2 / 5 caractères.
-- ---------------------------------------------------------------------
CREATE TABLE silver.incendie AS
SELECT DISTINCT ON ("Année", "Numéro")
    "Année" || '-' || "Numéro"                                        AS incendie_id,
    "Année"::int                                                      AS annee,
    "Numéro"::int                                                     AS numero_bdiff,
    lpad("Département", 2, '0')                                       AS code_dep,
    lpad("Code INSEE", 5, '0')                                        AS code_insee,
    "Nom de la commune"                                               AS nom_commune,
    "Date de première alerte"::timestamp                              AS alerte_ts,
    "Date de première alerte"::timestamp::date                        AS date_alerte,
    "Surface parcourue (m2)"::double precision / 1e4                  AS surface_parcourue_ha,
    "Surface forêt (m2)"::double precision / 1e4                      AS surface_foret_ha,
    -- harmonisation des deux nomenclatures de surfaces (avant / depuis 2023)
    COALESCE("Autres surfaces naturelles hors forêt (m2)"::double precision,
             "Surface autres terres boisées (m2)"::double precision
               + COALESCE("Surfaces non boisées naturelles (m2)"::double precision, 0)) / 1e4
                                                                      AS surface_autre_naturelle_ha,
    COALESCE("Surfaces agricoles (m2)"::double precision,
             "Surfaces non boisées artificialisées (m2)"::double precision) / 1e4
                                                                      AS surface_agri_artif_ha,
    "Surface maquis garrigues (m2)"::double precision / 1e4           AS surface_maquis_ha,
    CASE WHEN "Année"::int >= 2023 THEN 'BDIFF_2023' ELSE 'BDIFF_AVANT_2023' END
                                                                      AS nomenclature_surfaces,
    "Précision des surfaces"                                          AS precision_surfaces,
    "Type de peuplement"::int                                         AS code_peuplement,
    COALESCE("Nature", 'Inconnue')                                    AS cause,
    -- champs sensibles (décès, bâtiments) : gardés en silver, jamais exposés en gold
    "Décès ou bâtiments touchés" = 'Oui'                              AS deces_ou_batiments,
    "Nombre de décès"::int                                            AS nb_deces,
    "Nombre de bâtiments totalement détruits"::int                    AS nb_batiments_detruits,
    "Nombre de bâtiments partiellement détruits"::int                 AS nb_batiments_endommages,
    "Précision de la donnée" IS NOT NULL                              AS donnee_partielle,
    _fichier_source, _ligne, _ingere_le
FROM bronze.bdiff_incendies
ORDER BY "Année", "Numéro", _ingere_le DESC, _ligne;
ALTER TABLE silver.incendie ADD PRIMARY KEY (incendie_id);

-- ---------------------------------------------------------------------
-- Météo des forêts (France entière) : une émission (vers 17-18 h) donne J+1 et J+2.
-- Une ligne par (département, date cible, échéance). Codes « 1 » / « 01 » harmonisés.
-- ---------------------------------------------------------------------
CREATE TABLE silver.danger_mdf AS
WITH e AS (
    SELECT DISTINCT ON (lpad(num_dep, 2, '0'), substr(date, 1, 10))
           lpad(num_dep, 2, '0')                            AS code_dep,
           COALESCE(nom_dep, dep_nom)                       AS nom_dep,
           substr(date, 1, 10)::date                        AS date_emission,
           niveau_j1::int AS j1, niveau_j2::int AS j2
    FROM bronze.mdf_niveaux
    ORDER BY lpad(num_dep, 2, '0'), substr(date, 1, 10), _ligne DESC
)
SELECT code_dep, nom_dep, date_emission, date_emission + 1 AS date_cible, 1 AS echeance_j, j1 AS niveau FROM e
UNION ALL
SELECT code_dep, nom_dep, date_emission, date_emission + 2, 2, j2 FROM e;

-- ---------------------------------------------------------------------
-- Communes : référentiel courant (geo.api.gouv.fr, COG en vigueur)
-- ---------------------------------------------------------------------
CREATE TABLE silver.commune AS
SELECT DISTINCT ON (lpad(code_insee, 5, '0'))
       lpad(code_insee, 5, '0') AS code_insee, commune AS nom, lpad(departement, 2, '0') AS code_dep,
       lat::double precision AS lat, lon::double precision AS lon,
       surface_ha::double precision AS surface_ha, population::int AS population
FROM bronze.geo_communes
ORDER BY lpad(code_insee, 5, '0'), _ligne;
ALTER TABLE silver.commune ADD PRIMARY KEY (code_insee);

-- ---------------------------------------------------------------------
-- Communes historisées (SCD2) à partir des mouvements INSEE depuis 2006 :
-- chaque mouvement clôt la version « avant » (libellé avant) la veille de sa date d'effet ;
-- la version courante est celle du référentiel geo.api.gouv.fr.
-- ---------------------------------------------------------------------
CREATE TABLE silver.mouvement_commune AS
SELECT date_eff::date AS date_effet, mod::int AS type_mouvement,
       com_av AS code_avant, libelle_av AS nom_avant, com_ap AS code_apres, libelle_ap AS nom_apres
FROM bronze.insee_mvt_communes;

CREATE TABLE silver.commune_version AS
WITH fins AS (            -- versions closes par un mouvement
    SELECT DISTINCT code_avant AS code_insee, nom_avant AS nom, date_effet - 1 AS date_fin
    FROM silver.mouvement_commune
),
courantes AS (            -- versions en vigueur
    SELECT code_insee, nom, NULL::date AS date_fin FROM silver.commune
),
toutes AS (SELECT * FROM fins UNION ALL SELECT * FROM courantes),
bornes AS (
    SELECT code_insee, nom, date_fin,
           COALESCE(lag(date_fin) OVER (PARTITION BY code_insee ORDER BY date_fin NULLS LAST) + 1,
                    DATE '1943-01-01') AS date_debut
    FROM toutes
),
-- successeur d'un code disparu : on suit la chaîne des fusions jusqu'à un code en vigueur
aretes AS (
    SELECT DISTINCT ON (code_avant) code_avant, code_apres
    FROM silver.mouvement_commune WHERE code_avant <> code_apres
    ORDER BY code_avant, date_effet DESC
),
chaine AS (
    WITH RECURSIVE c(code_insee, cible, profondeur) AS (
        SELECT DISTINCT code_insee, code_insee, 0 FROM toutes
        UNION ALL
        SELECT c.code_insee, a.code_apres, c.profondeur + 1
        FROM c JOIN aretes a ON a.code_avant = c.cible
        WHERE c.cible NOT IN (SELECT code_insee FROM silver.commune) AND c.profondeur < 10
    )
    SELECT DISTINCT ON (code_insee) code_insee, cible AS code_insee_actuel
    FROM c ORDER BY code_insee, profondeur DESC
)
SELECT b.code_insee, b.nom, left(b.code_insee, 2) AS code_dep, b.date_debut, b.date_fin,
       b.date_fin IS NULL AS est_courante, ch.code_insee_actuel
FROM bornes b JOIN chaine ch USING (code_insee);

-- ---------------------------------------------------------------------
-- Open-Meteo : un point par département et par jour
-- ---------------------------------------------------------------------
CREATE TABLE silver.meteo_jour AS
SELECT lpad(departement, 2, '0') AS code_dep, date::date AS date,
       temperature_2m_max::double precision          AS tmax_c,
       temperature_2m_mean::double precision         AS tmoy_c,
       precipitation_sum::double precision           AS pluie_mm,
       wind_speed_10m_max::double precision          AS vent_max_kmh,
       wind_gusts_10m_max::double precision          AS rafale_max_kmh,
       relative_humidity_2m_min::double precision    AS hr_min_pct,
       et0_fao_evapotranspiration::double precision  AS etp_mm,
       soil_moisture_0_to_7cm_mean::double precision AS humidite_sol_m3m3,
       'OPEN_METEO'::text AS source
FROM bronze.openmeteo_quotidien;

-- ---------------------------------------------------------------------
-- NASA FIRMS : une détection = capteur x satellite x date x heure x position.
-- Rattachement à la commune (référentiel courant) la plus proche, à moins de ~5 km.
-- ---------------------------------------------------------------------
CREATE TABLE silver.detection AS
WITH d AS (
    SELECT DISTINCT ON (instrument, satellite, acq_date, acq_time, latitude, longitude)
           latitude::double precision AS lat, longitude::double precision AS lon,
           acq_date::date AS date,
           make_time(left(lpad(acq_time, 4, '0'), 2)::int, right(lpad(acq_time, 4, '0'), 2)::int, 0) AS heure_utc,
           satellite, instrument AS capteur, confidence AS confiance,
           bright_ti4::double precision AS brillance_k,
           frp::double precision AS frp_mw, daynight AS jour_nuit, type::int AS type_point
    FROM bronze.firms_detections
    ORDER BY instrument, satellite, acq_date, acq_time, latitude, longitude
)
SELECT md5(concat_ws('|', d.capteur, d.satellite, d.date, d.heure_utc, d.lat, d.lon)) AS detection_id,
       d.*, p.code_insee, p.distance_km
FROM d
LEFT JOIN LATERAL (
    SELECT c.code_insee,
           111.2 * sqrt((c.lat - d.lat) ^ 2 + ((c.lon - d.lon) * cos(radians(d.lat))) ^ 2) AS distance_km
    FROM silver.commune c
    WHERE abs(c.lat - d.lat) < 0.1 AND abs(c.lon - d.lon) < 0.15
    ORDER BY (c.lat - d.lat) ^ 2 + ((c.lon - d.lon) * cos(radians(d.lat))) ^ 2
    LIMIT 1
) p ON p.distance_km <= 5;

-- ---------------------------------------------------------------------
-- Interventions des SIS (DGSCGC) : un service d'incendie x une année.
-- Les nombres sont écrits avec un séparateur de milliers illisible (« 1?786 ») : on ne garde que les chiffres.
-- BMPM (marins-pompiers de Marseille) -> 13 ; BSPP (Paris) -> 75.
-- ---------------------------------------------------------------------
CREATE TABLE silver.sdis_activite AS
SELECT "Année"::int AS annee,
       "Numéro" AS service,
       CASE upper("Numéro") WHEN 'BMPM' THEN '13' WHEN 'BSPP' THEN '75'
            ELSE lpad(upper("Numéro"), 2, '0') END AS code_dep,
       "Département" AS nom_dep,
       NULLIF(regexp_replace("Feux de végétations", '[^0-9]', '', 'g'), '')::int AS nb_feux_vegetation,
       NULLIF(regexp_replace("Incendies", '[^0-9]', '', 'g'), '')::int           AS nb_incendies,
       NULLIF(regexp_replace("Total interventions", '[^0-9]', '', 'g'), '')::int AS nb_interventions,
       _fichier_source
FROM bronze.sdis_interventions
WHERE "Année" ~ '^[0-9]{4}$';

-- ---------------------------------------------------------------------
-- Comptes des SDIS (OFGL) : un SDIS x une année x un agrégat. Budget principal seulement
-- (CBUDG = 1) pour ne pas compter deux fois les budgets annexes.
-- ---------------------------------------------------------------------
CREATE TABLE silver.sdis_finances AS
SELECT "Exercice"::int AS annee, lpad("Code Département", 2, '0') AS code_dep,
       "Nom Département" AS nom_dep, "Siren SDIS" AS siren_sdis,
       "Agrégat" AS agregat, "Montant"::numeric(16, 2) AS montant_eur,
       "Montant en € par habitant"::double precision AS montant_eur_par_hab,
       "Population totale SDIS"::int AS population_sdis
FROM bronze.sdis_comptes
WHERE "CBUDG" = '1';

-- ---------------------------------------------------------------------
-- Casernes de pompiers (IGN, BD TOPO, classe « zone d'activité ou d'intérêt », nature « Caserne de pompiers »),
-- Gironde et départements voisins (17, 24, 40, 47). Position = centre du bâtiment.
-- ---------------------------------------------------------------------
CREATE TABLE silver.caserne AS
SELECT row_number() OVER (ORDER BY insee_commune, lon, lat)::int AS caserne_id,
       lpad(insee_commune, 5, '0') AS code_insee, left(lpad(insee_commune, 5, '0'), 2) AS code_dep,
       type AS type_centre, en_service = '1' AS en_service,
       lon::double precision AS lon, lat::double precision AS lat
FROM bronze.bdtopo_casernes;

-- ---------------------------------------------------------------------
-- Contrôles de qualité : une règle = un nombre de lignes en défaut
-- ---------------------------------------------------------------------
CREATE TABLE silver.controles_qualite AS
SELECT 'incendie : surface parcourue négative ou vide' AS regle,
       count(*) FILTER (WHERE surface_parcourue_ha IS NULL OR surface_parcourue_ha < 0) AS nb_defauts,
       count(*) AS nb_total FROM silver.incendie
UNION ALL SELECT 'incendie : surface forêt > surface parcourue',
       count(*) FILTER (WHERE surface_foret_ha > surface_parcourue_ha + 1e-6), count(*) FROM silver.incendie
UNION ALL SELECT 'incendie : date d''alerte hors de l''année déclarée',
       count(*) FILTER (WHERE extract(year FROM date_alerte) <> annee), count(*) FROM silver.incendie
UNION ALL SELECT 'incendie NA : code INSEE absent du référentiel courant (fusions, rattrapées par l''historique)',
       count(*) FILTER (WHERE c.code_insee IS NULL), count(*)
       FROM silver.incendie i LEFT JOIN silver.commune c USING (code_insee)
       WHERE i.code_dep IN ('16','17','19','23','24','33','40','47','64','79','86','87')
UNION ALL SELECT 'incendie : cause inconnue', count(*) FILTER (WHERE cause = 'Inconnue'), count(*)
       FROM silver.incendie
UNION ALL SELECT 'mdf : niveau hors 1..4', count(*) FILTER (WHERE niveau NOT BETWEEN 1 AND 4), count(*)
       FROM silver.danger_mdf
UNION ALL SELECT 'meteo : humidité relative hors 0..100',
       count(*) FILTER (WHERE hr_min_pct NOT BETWEEN 0 AND 100), count(*) FROM silver.meteo_jour
UNION ALL SELECT 'meteo : pluie négative', count(*) FILTER (WHERE pluie_mm < 0), count(*) FROM silver.meteo_jour
UNION ALL SELECT 'firms : détection hors Nouvelle-Aquitaine (aucune commune à moins de 5 km)',
       count(*) FILTER (WHERE code_insee IS NULL), count(*) FROM silver.detection
UNION ALL SELECT 'caserne : type de centre non renseigné dans la BD TOPO',
       count(*) FILTER (WHERE type_centre = '?'), count(*) FROM silver.caserne
UNION ALL SELECT 'sdis : feux de végétation non renseignés (fichiers 2010-2013)',
       count(*) FILTER (WHERE nb_feux_vegetation IS NULL), count(*) FROM silver.sdis_activite;
