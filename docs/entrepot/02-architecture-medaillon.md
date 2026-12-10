# 2. Architecture en médaillon (bronze, silver, gold)

L'entrepôt est une base **PostgreSQL** (par défaut `feux`) organisée en cinq schémas : un par couche (`bronze`, `silver`, `gold`), `meta` pour le journal des chargements et `bi`, qui contient les vues lues par Power BI ([`sql/kpi_powerbi.sql`](../../sql/kpi_powerbi.sql)). PostgreSQL a été retenu parce que le groupe le partage avec Power BI (connecteur natif) et qu'il gère les contraintes (PK, FK, `CHECK`) et les requêtes récursives utilisées par la dimension historisée. Les couches correspondent à `raw` / `staging` / `marts` du cours.

Code : [`pipeline/pipeline_medaillon.py`](../../pipeline/pipeline_medaillon.py) · SQL : [`sql/silver.sql`](../../sql/silver.sql), [`sql/gold_schema.sql`](../../sql/gold_schema.sql), [`sql/gold_alimentation.sql`](../../sql/gold_alimentation.sql), [`sql/tests.sql`](../../sql/tests.sql) · Requêtes : [`pipeline/requetes.py`](../../pipeline/requetes.py)

```bash
pip install "psycopg[binary]"
createdb feux                              # une fois
# connexion : variables PGHOST, PGPORT, PGDATABASE, PGUSER, PGPASSWORD (voir .env.example)
python pipeline/pipeline_medaillon.py      # reconstruit bronze, silver et gold, puis lance les tests
python pipeline/requetes.py                # exécute les requêtes et écrit docs/resultats-requetes.md
```

Le pipeline est **idempotent** : chaque exécution reconstruit bronze, silver et gold à l'identique ; seul `meta.journal_chargement` s'allonge d'une ligne par table et par lot. Il renvoie le code 1 si un test bloquant échoue.

## 2.1 Schéma général

```mermaid
flowchart LR
    subgraph SRC["Sources"]
        S1[("BDIFF<br/>incendies.csv")]
        S2[("Météo des forêts<br/>meteo_foret_france.csv")]
        S3[("Open-Meteo ERA5<br/>meteo_quotidienne/*.csv")]
        S4[("geo.api.gouv.fr<br/>communes_na.csv")]
        S4b[("INSEE COG<br/>insee_mvt_communes_na.csv")]
        S5[("NASA FIRMS<br/>firms/*.csv")]
        S6[("DGSCGC<br/>interventions/*.csv")]
        S7[("OFGL<br/>comptes_sdis/*.csv")]
    end

    subgraph B["BRONZE : brut, tracé (TEXT)"]
        B1["bdiff_incendies"]
        B2["mdf_niveaux"]
        B3["openmeteo_quotidien"]
        B4["geo_communes"]
        B4b["insee_mvt_communes"]
        B5["firms_detections"]
        B6["sdis_interventions"]
        B7["sdis_comptes"]
    end

    subgraph S["SILVER : propre, typé, conforme"]
        SV1["incendie"]
        SV2["danger_mdf"]
        SV3["meteo_jour"]
        SV4["commune"]
        SV4b["commune_version (SCD2)"]
        SV5["detection"]
        SV6["sdis_activite"]
        SV7["sdis_finances"]
        SQ["controles_qualite"]
    end

    subgraph G["GOLD : étoile, tests et features"]
        D["dim_date · dim_departement<br/>dim_commune (SCD2) · dim_cause<br/>dim_niveau_danger · dim_agregat_financier"]
        F1["fait_incendie"]
        F2["fait_prevision_danger"]
        F3["fait_meteo_jour"]
        F4["fait_detection_satellite"]
        F5["fait_activite_sdis"]
        F6["fait_finances_sdis"]
        ML["ml_departement_jour"]
        T["v_tests (T1 à T4)"]
    end

    S1 --> B1 --> SV1 --> F1
    S2 --> B2 --> SV2 --> F2
    S3 --> B3 --> SV3 --> F3
    S4 --> B4 --> SV4 --> SV4b
    S4b --> B4b --> SV4b --> D
    S5 --> B5 --> SV5 --> F4
    S6 --> B6 --> SV6 --> F5
    S7 --> B7 --> SV7 --> F6
    F1 & F2 & F3 --> ML
    D & F1 --> T
    F1 --> USE1["D1 : où concentrer<br/>les moyens"]
    F2 & ML --> USE2["D2 : seuil Météo<br/>des forêts"]
    ML --> USE3["Modèle ML feu J+1"]

    classDef bronze fill:#f0d9c0,stroke:#8b5a2b,color:#000
    classDef silver fill:#e8e8e8,stroke:#7f8c8d,color:#000
    classDef gold fill:#fcf3c4,stroke:#b7950b,color:#000
    class B1,B2,B3,B4,B4b,B5,B6,B7 bronze
    class SV1,SV2,SV3,SV4,SV4b,SV5,SV6,SV7,SQ silver
    class D,F1,F2,F3,F4,F5,F6,ML,T gold
```

## 2.2 Rôle et règles de chaque couche

| | Bronze | Silver | Gold |
|---|---|---|---|
| **Rôle** | Copie fidèle de la source, rejouable | Une version propre et unique de chaque entité, tous champs conservés | Données prêtes pour la décision et le ML, limitées aux attributs exploités |
| **Format** | Toutes colonnes en `TEXT`, chargées par `COPY` | Types stricts : `DATE`, `DOUBLE PRECISION`, `INTEGER`, `NUMERIC` | Étoile : dimensions + faits, clés entières |
| **Transformations** | Aucune, seulement l'ajout de `_fichier_source`, `_ligne`, `_lot` et `_ingere_le` | Typage, unités (m² → ha), codes sur 2 ou 5 caractères, dédoublonnage, harmonisation des nomenclatures | Jointures, agrégats, variables calculées (fenêtres glissantes), cible décalée |
| **Qualité** | `meta.journal_chargement` : lignes par table et par lot | Table `controles_qualite` : une règle = un compte de défauts | Contraintes PK, FK, `CHECK`, `NOT NULL` + vue `v_tests` (bloquer / alerter) |
| **Qui l'utilise** | Responsable pipeline (débogage) | Responsable qualité | Analystes, data scientists, direction |

## 2.3 Transformations silver importantes

| Problème constaté en bronze | Traitement silver |
|---|---|
| Les surfaces BDIFF sont en m² | Conversion en hectares |
| **Deux nomenclatures de surfaces** : avant 2023 (autres terres boisées, non boisées naturelles ou artificialisées) et depuis 2023 (autres surfaces naturelles hors forêt, agricoles) | Deux colonnes harmonisées en silver, `surface_autre_naturelle_ha` et `surface_agri_artif_ha`, plus un marqueur `nomenclature_surfaces` (non reprises en gold, faute de question qui les exploite) |
| 49 % des fiches France n'ont pas de cause, dont 61 % en Gironde | `cause = 'Inconnue'`, famille « Inconnue » : on ne l'impute pas |
| La date Météo des forêts est la date **d'émission** (vers 18 h), pas le jour concerné | Dépivotage en une ligne par (département, **date cible**, échéance J+1 / J+2) |
| 137 feux de Nouvelle-Aquitaine (1,5 %) ont un code INSEE de commune fusionnée | Dimension historisée (SCD2) construite avec les mouvements du COG INSEE : le feu est rattaché à la version de sa date, et `code_insee_actuel` donne la commune d'aujourd'hui. 11 feux codés après la fusion sont signalés (test T4, table `gold.rejet_rattachement_commune`). |
| FIRMS : la brillance s'appelle `brightness` (MODIS) ou `bright_ti4` (VIIRS) ; une même détection peut être téléchargée deux fois | Colonne unique de brillance ; identifiant = hachage (capteur, satellite, date, heure, position), puis dédoublonnage ; commune la plus proche à moins de 5 km |
| Interventions DGSCGC : un fichier par année, en latin-1, libellés de service variables (« SDIS 33 », BMPM, BSPP) | Code département extrait du libellé (BMPM → 13, BSPP → 75) ; feux de végétation laissés vides en 2010-2013 (non publiés) |
| Comptes OFGL : budgets principal et annexes mélangés | Budget principal seulement (`CBUDG = 1`), 9 agrégats retenus |
| Pyrénées-Atlantiques : pas de données BDIFF en 2010-2011 | Cible mise à `NULL` (et non 0) dans `ml_departement_jour` |
| Clé naturelle BDIFF | `incendie_id = année-numéro`, après vérification de l'absence de doublon |

## 2.4 Résultat de l'exécution (7/12/2026)

| Contrôle silver | Défauts / total |
|---|---|
| Surface parcourue négative ou vide | 0 / 52 811 |
| Surface forêt > surface parcourue | 0 / 52 811 |
| Date d'alerte hors de l'année déclarée | 0 / 52 811 |
| Cause inconnue | 25 620 / 52 811 |
| Code INSEE absent du référentiel courant (NA), rattrapé par l'historique | 137 / 8 947 |
| Niveau Météo des forêts hors 1..4 | 0 / 71 232 |
| Humidité ou pluie hors bornes | 0 / 87 660 |
| FIRMS : détection sans commune NA à moins de 5 km | 10 485 / 28 188 |
| SDIS : feux de végétation non renseignés (2010-2013) | 396 / 1 677 |

| Table gold | Lignes |
|---|---|
| `fait_incendie` | 52 811 (France, 2006-2025) |
| `fait_prevision_danger` | 71 232 (France, saisons 2024 à 2026, J+1 et J+2) |
| `fait_meteo_jour` | 87 660 (12 départements NA, 2006-2025) |
| `fait_detection_satellite` | 28 188 (VIIRS 2012-2025, rectangle autour de la NA ; 17 703 rattachées à une commune, 982 à un feu BDIFF) |
| `fait_activite_sdis` | 1 677 (services × années, 2008-2024) |
| `fait_finances_sdis` | 11 671 (départements × années × 9 agrégats, 2012-2025) |
| `ml_departement_jour` | 87 660 (12 départements × 7 305 jours) |
| `dim_commune` | 12 308 versions (4 637 issues du COG, dont 344 historiques) |

| Test (`gold.v_tests`) | Résultat |
|---|---|
| T1 périodes SCD2 sans chevauchement ni trou | OK |
| T2 une seule version courante par commune | OK |
| T3 aucun feu perdu entre bronze et gold (nombre et surface) | OK |
| T4 version de commune couvrant la date d'alerte | Alerte : 11 feux (codage tardif) |

Une seconde exécution donne des tables identiques (empreinte md5 de chaque table comparée avant et après).

## 2.5 Évolutions prévues

1. **Bronze daté** : garder une copie par date de téléchargement, pour suivre les corrections a posteriori de la BDIFF.
2. **FIRMS complet** : seules les archives VIIRS 2012-2017 sont présentes. Relancer `python pipeline/telecharger_sources.py --sources firms` pour 2018-2025 et MODIS, puis le pipeline.
3. **BDIFF 2026** : intégrer la saison 2026 (feu de Saumos) dès sa publication.
