-- =====================================================================
-- Couche GOLD (marts) — schéma en étoile de l'entrepôt feux de forêt (PostgreSQL)
-- Une table de faits par grain ; dimensions conformes partagées : date, département, commune.
-- La dimension commune est historisée (SCD de type 2) : un fait pointe vers la version
-- de la commune en vigueur à sa date.
-- Ne contient que les attributs exploités par les questions (minimisation) ;
-- les autres champs nettoyés restent disponibles en silver.
-- =====================================================================
DROP SCHEMA IF EXISTS gold CASCADE;
CREATE SCHEMA gold;

-- ------------------------------- Dimensions --------------------------
CREATE TABLE gold.dim_date (
    date_id          INTEGER PRIMARY KEY,          -- AAAAMMJJ
    date             DATE     NOT NULL UNIQUE,
    annee            SMALLINT NOT NULL,
    mois             SMALLINT NOT NULL CHECK (mois BETWEEN 1 AND 12),
    jour             SMALLINT NOT NULL,
    jour_semaine     SMALLINT NOT NULL CHECK (jour_semaine BETWEEN 1 AND 7),  -- 1 = lundi (ISO)
    jour_annee       SMALLINT NOT NULL,
    est_week_end     BOOLEAN  NOT NULL,
    est_saison_feux  BOOLEAN  NOT NULL               -- juin à septembre (saison Météo des forêts)
);

CREATE TABLE gold.dim_departement (
    code_dep               VARCHAR(3) PRIMARY KEY,  -- '33', '2A', '974'
    nom                    VARCHAR,
    est_nouvelle_aquitaine BOOLEAN NOT NULL
);

-- Dimension commune historisée (SCD2). Clé de substitution commune_sk ;
-- clé métier code_insee ; période de validité [date_debut, date_fin] (date_fin NULL = en vigueur).
CREATE TABLE gold.dim_commune (
    commune_sk        INTEGER PRIMARY KEY,
    code_insee        VARCHAR(5) NOT NULL,
    nom               VARCHAR    NOT NULL,
    code_dep          VARCHAR(3) NOT NULL REFERENCES gold.dim_departement (code_dep),
    date_debut        DATE       NOT NULL,
    date_fin          DATE,                          -- NULL = version en vigueur
    est_courante      BOOLEAN    NOT NULL,
    code_insee_actuel VARCHAR(5) NOT NULL,           -- commune d'aujourd'hui qui couvre ce territoire
    origine           VARCHAR    NOT NULL CHECK (origine IN ('COG', 'BDIFF')),
                                                     -- COG = historique INSEE (Nouvelle-Aquitaine) ;
                                                     -- BDIFF = commune hors région, version unique
    lat               DOUBLE PRECISION,              -- attributs du référentiel courant
    lon               DOUBLE PRECISION,              -- (renseignés sur la version en vigueur)
    surface_ha        DOUBLE PRECISION,
    population        INTEGER,
    UNIQUE (code_insee, date_debut),
    CHECK (date_fin IS NULL OR date_fin >= date_debut),
    CHECK (est_courante = (date_fin IS NULL))
);

-- Caserne de pompiers (BD TOPO IGN). Rattachée à sa commune d'implantation (référentiel courant).
CREATE TABLE gold.dim_caserne (
    caserne_id       INTEGER PRIMARY KEY,
    code_insee       VARCHAR(5) NOT NULL,           -- commune d'implantation
    code_dep         VARCHAR(3) NOT NULL REFERENCES gold.dim_departement (code_dep),
    type_centre      VARCHAR    NOT NULL,           -- CIS, CSP, CS, CPI, SDIS ou ? (non renseigné)
    en_service       BOOLEAN    NOT NULL,
    lon              DOUBLE PRECISION NOT NULL,
    lat              DOUBLE PRECISION NOT NULL
);

CREATE TABLE gold.dim_cause (
    cause_id         INTEGER PRIMARY KEY,
    libelle          VARCHAR NOT NULL UNIQUE,       -- valeur BDIFF « Nature »
    famille          VARCHAR NOT NULL CHECK (famille IN ('Naturelle', 'Humaine', 'Inconnue'))
);

CREATE TABLE gold.dim_niveau_danger (
    niveau           SMALLINT PRIMARY KEY CHECK (niveau BETWEEN 1 AND 4),
    libelle          VARCHAR NOT NULL,
    couleur          VARCHAR NOT NULL
);
INSERT INTO gold.dim_niveau_danger VALUES
    (1, 'Faible', 'Vert'), (2, 'Modéré', 'Jaune'), (3, 'Élevé', 'Orange'), (4, 'Très élevé', 'Rouge');

CREATE TABLE gold.dim_agregat_financier (
    agregat_id       INTEGER PRIMARY KEY,
    libelle          VARCHAR NOT NULL UNIQUE,       -- libellé OFGL
    famille          VARCHAR NOT NULL CHECK (famille IN ('Dépenses', 'Recettes', 'Personnel', 'Équipement'))
);

-- --------------------------------- Faits ------------------------------
-- Grain : un incendie (fiche BDIFF). Mesures additives : surfaces.
CREATE TABLE gold.fait_incendie (
    incendie_id              VARCHAR PRIMARY KEY,   -- '<année>-<numéro BDIFF>'
    date_id                  INTEGER NOT NULL REFERENCES gold.dim_date (date_id),
    heure_alerte             TIME,
    commune_sk               INTEGER NOT NULL REFERENCES gold.dim_commune (commune_sk),  -- version à la date
    code_dep                 VARCHAR(3) NOT NULL REFERENCES gold.dim_departement (code_dep),
    cause_id                 INTEGER NOT NULL REFERENCES gold.dim_cause (cause_id),
    surface_parcourue_ha     DOUBLE PRECISION NOT NULL CHECK (surface_parcourue_ha >= 0),
    surface_foret_ha         DOUBLE PRECISION CHECK (surface_foret_ha >= 0),
    precision_surfaces       VARCHAR,               -- 'Estimées' / 'Mesurées' (filtre qualité)
    donnee_partielle         BOOLEAN NOT NULL       -- fiche signalée partielle (filtre qualité)
);

-- Grain : un département x un jour cible x une échéance (J+1 ou J+2). Mesure non additive : niveau.
CREATE TABLE gold.fait_prevision_danger (
    date_id          INTEGER  NOT NULL REFERENCES gold.dim_date (date_id),   -- jour concerné
    code_dep         VARCHAR(3) NOT NULL REFERENCES gold.dim_departement (code_dep),
    echeance_j       SMALLINT NOT NULL CHECK (echeance_j IN (1, 2)),
    date_emission_id INTEGER  NOT NULL REFERENCES gold.dim_date (date_id),
    niveau           SMALLINT NOT NULL REFERENCES gold.dim_niveau_danger (niveau),
    PRIMARY KEY (date_id, code_dep, echeance_j)
);

-- Grain : un département x un jour (point représentatif du département).
-- Mesures : pluie et ETP additives dans le temps ; températures, vent, humidité non additives.
CREATE TABLE gold.fait_meteo_jour (
    date_id          INTEGER NOT NULL REFERENCES gold.dim_date (date_id),
    code_dep         VARCHAR(3) NOT NULL REFERENCES gold.dim_departement (code_dep),
    tmax_c           DOUBLE PRECISION,
    tmoy_c           DOUBLE PRECISION,
    pluie_mm         DOUBLE PRECISION CHECK (pluie_mm >= 0),
    vent_max_kmh     DOUBLE PRECISION,
    rafale_max_kmh   DOUBLE PRECISION,
    hr_min_pct       DOUBLE PRECISION CHECK (hr_min_pct BETWEEN 0 AND 100),
    etp_mm           DOUBLE PRECISION,
    humidite_sol_m3m3 DOUBLE PRECISION,
    PRIMARY KEY (date_id, code_dep)
);

-- Grain : une détection satellite (NASA FIRMS, VIIRS / MODIS). Mesure non additive : FRP.
CREATE TABLE gold.fait_detection_satellite (
    detection_id     VARCHAR PRIMARY KEY,
    date_id          INTEGER NOT NULL REFERENCES gold.dim_date (date_id),
    heure_utc        TIME,
    commune_sk       INTEGER REFERENCES gold.dim_commune (commune_sk),   -- commune la plus proche (< 5 km)
    lat              DOUBLE PRECISION NOT NULL,
    lon              DOUBLE PRECISION NOT NULL,
    capteur          VARCHAR NOT NULL,              -- VIIRS / MODIS
    confiance        VARCHAR,                       -- l / n / h (VIIRS) ou 0-100 (MODIS)
    frp_mw           DOUBLE PRECISION,              -- puissance radiative du feu
    jour_nuit        VARCHAR(1),                    -- D / N
    type_point       SMALLINT,                      -- 0 = végétation présumée, 2 = autre source fixe, 3 = offshore
    incendie_id      VARCHAR REFERENCES gold.fait_incendie (incendie_id)  -- rapprochement BDIFF (J-1..J+1)
);

-- Grain : un service d'incendie (SIS) x une année. Mesures additives (comptages).
CREATE TABLE gold.fait_activite_sdis (
    annee              SMALLINT   NOT NULL,
    service            VARCHAR    NOT NULL,         -- numéro de département, BMPM ou BSPP
    code_dep           VARCHAR(3) NOT NULL REFERENCES gold.dim_departement (code_dep),
    nb_feux_vegetation INTEGER,                     -- NULL : non publié en 2010-2013
    nb_incendies       INTEGER,
    nb_interventions   INTEGER,
    PRIMARY KEY (annee, service)
);

-- Grain : un SDIS (département) x une année x un agrégat financier (budget principal).
-- Mesure additive : montant ; non additive : montant par habitant.
CREATE TABLE gold.fait_finances_sdis (
    annee               SMALLINT   NOT NULL,
    code_dep            VARCHAR(3) NOT NULL REFERENCES gold.dim_departement (code_dep),
    agregat_id          INTEGER    NOT NULL REFERENCES gold.dim_agregat_financier (agregat_id),
    montant_eur         NUMERIC(16, 2) NOT NULL,
    montant_eur_par_hab DOUBLE PRECISION,
    PRIMARY KEY (annee, code_dep, agregat_id)
);
