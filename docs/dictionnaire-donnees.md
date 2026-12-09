# Dictionnaire de données

_Généré par `pipeline/generer_docs.py` le 2026-12-09. Ne pas modifier à la main : relancer le script._


Chaque table et chaque vue des couches silver, gold et bi, avec ses colonnes. Le sens métier des colonnes et les règles de calcul sont dans le [glossaire](glossaire.md) et le [glossaire du dossier KPI](../kpi/G4_KPI_decisions_glossaire.md#h2-glossaire) ; le chemin de chaque table dans le [lignage](lignage.md). La couche bronze est une copie brute des fichiers (toutes les colonnes en texte, plus `_fichier_source`, `_ligne`, `_lot`, `_ingere_le`) : elle n'est pas détaillée ici.

| Couche | Objets | Rôle |
|---|---:|---|
| silver | 11 | données typées, nettoyées, dédoublonnées |
| gold | 17 | étoile : faits, dimensions, table d'apprentissage |
| bi | 38 | vues lues par Power BI et par le dossier KPI |

## Schéma `silver`

### `silver.caserne` (table  297 lignes)

Lit : `bronze.bdtopo_casernes`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `caserne_id` | integer | oui |  |
| `code_insee` | text | oui |  |
| `code_dep` | text | oui |  |
| `type_centre` | text | oui |  |
| `en_service` | boolean | oui |  |
| `lon` | double precision | oui |  |
| `lat` | double precision | oui |  |

### `silver.commune` (table  4 293 lignes)

Lit : `bronze.geo_communes`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_insee` | text | non | PK |
| `nom` | text | oui |  |
| `code_dep` | text | oui |  |
| `lat` | double precision | oui |  |
| `lon` | double precision | oui |  |
| `surface_ha` | double precision | oui |  |
| `population` | integer | oui |  |

### `silver.commune_version` (table  4 637 lignes)

Lit : `silver.commune`, `silver.mouvement_commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_insee` | text | oui |  |
| `nom` | text | oui |  |
| `code_dep` | text | oui |  |
| `date_debut` | date | oui |  |
| `date_fin` | date | oui |  |
| `est_courante` | boolean | oui |  |
| `code_insee_actuel` | text | oui |  |

### `silver.controles_qualite` (table  11 lignes)

Lit : `silver.caserne`, `silver.commune`, `silver.danger_mdf`, `silver.detection`, `silver.incendie`, `silver.meteo_jour`, `silver.sdis_activite`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `regle` | text | oui |  |
| `nb_defauts` | bigint | oui |  |
| `nb_total` | bigint | oui |  |

### `silver.danger_mdf` (table  71 232 lignes)

Lit : `bronze.mdf_niveaux`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_dep` | text | oui |  |
| `nom_dep` | text | oui |  |
| `date_emission` | date | oui |  |
| `date_cible` | date | oui |  |
| `echeance_j` | integer | oui |  |
| `niveau` | integer | oui |  |

### `silver.detection` (table  28 188 lignes)

Lit : `bronze.firms_detections`, `silver.commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `detection_id` | text | oui |  |
| `lat` | double precision | oui |  |
| `lon` | double precision | oui |  |
| `date` | date | oui |  |
| `heure_utc` | time without time zone | oui |  |
| `satellite` | text | oui |  |
| `capteur` | text | oui |  |
| `confiance` | text | oui |  |
| `brillance_k` | double precision | oui |  |
| `frp_mw` | double precision | oui |  |
| `jour_nuit` | text | oui |  |
| `type_point` | integer | oui |  |
| `code_insee` | text | oui |  |
| `distance_km` | double precision | oui |  |

### `silver.incendie` (table  52 811 lignes)

Lit : `bronze.bdiff_incendies`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `incendie_id` | text | non | PK |
| `annee` | integer | oui |  |
| `numero_bdiff` | integer | oui |  |
| `code_dep` | text | oui |  |
| `code_insee` | text | oui |  |
| `nom_commune` | text | oui |  |
| `alerte_ts` | timestamp without time zone | oui |  |
| `date_alerte` | date | oui |  |
| `surface_parcourue_ha` | double precision | oui |  |
| `surface_foret_ha` | double precision | oui |  |
| `surface_autre_naturelle_ha` | double precision | oui |  |
| `surface_agri_artif_ha` | double precision | oui |  |
| `surface_maquis_ha` | double precision | oui |  |
| `nomenclature_surfaces` | text | oui |  |
| `precision_surfaces` | text | oui |  |
| `code_peuplement` | integer | oui |  |
| `cause` | text | oui |  |
| `deces_ou_batiments` | boolean | oui |  |
| `nb_deces` | integer | oui |  |
| `nb_batiments_detruits` | integer | oui |  |
| `nb_batiments_endommages` | integer | oui |  |
| `donnee_partielle` | boolean | oui |  |
| `_fichier_source` | text | oui |  |
| `_ligne` | integer | oui |  |
| `_ingere_le` | timestamp with time zone | oui |  |

### `silver.meteo_jour` (table  87 660 lignes)

Lit : `bronze.openmeteo_quotidien`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_dep` | text | oui |  |
| `date` | date | oui |  |
| `tmax_c` | double precision | oui |  |
| `tmoy_c` | double precision | oui |  |
| `pluie_mm` | double precision | oui |  |
| `vent_max_kmh` | double precision | oui |  |
| `rafale_max_kmh` | double precision | oui |  |
| `hr_min_pct` | double precision | oui |  |
| `etp_mm` | double precision | oui |  |
| `humidite_sol_m3m3` | double precision | oui |  |
| `source` | text | oui |  |

### `silver.mouvement_commune` (table  344 lignes)

Lit : `bronze.insee_mvt_communes`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `date_effet` | date | oui |  |
| `type_mouvement` | integer | oui |  |
| `code_avant` | text | oui |  |
| `nom_avant` | text | oui |  |
| `code_apres` | text | oui |  |
| `nom_apres` | text | oui |  |

### `silver.sdis_activite` (table  1 677 lignes)

Lit : `bronze.sdis_interventions`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | integer | oui |  |
| `service` | text | oui |  |
| `code_dep` | text | oui |  |
| `nom_dep` | text | oui |  |
| `nb_feux_vegetation` | integer | oui |  |
| `nb_incendies` | integer | oui |  |
| `nb_interventions` | integer | oui |  |
| `_fichier_source` | text | oui |  |

### `silver.sdis_finances` (table  75 436 lignes)

Lit : `bronze.sdis_comptes`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | integer | oui |  |
| `code_dep` | text | oui |  |
| `nom_dep` | text | oui |  |
| `siren_sdis` | text | oui |  |
| `agregat` | text | oui |  |
| `montant_eur` | numeric | oui |  |
| `montant_eur_par_hab` | double precision | oui |  |
| `population_sdis` | integer | oui |  |

## Schéma `gold`

### `gold.dim_agregat_financier` (table  9 lignes)

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `agregat_id` | integer | non | PK |
| `libelle` | character varying | non |  |
| `famille` | character varying | non |  |

### `gold.dim_caserne` (table  297 lignes)

Lit : `gold.dim_departement`, `silver.caserne`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `caserne_id` | integer | non | PK |
| `code_insee` | character varying | non |  |
| `code_dep` | character varying | non | FK → `gold.dim_departement.code_dep` |
| `type_centre` | character varying | non |  |
| `en_service` | boolean | non |  |
| `lon` | double precision | non |  |
| `lat` | double precision | non |  |

### `gold.dim_cause` (table  6 lignes)

Lit : `silver.incendie`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `cause_id` | integer | non | PK |
| `libelle` | character varying | non |  |
| `famille` | character varying | non |  |

### `gold.dim_commune` (table  12 308 lignes)

Lit : `gold.dim_departement`, `silver.commune`, `silver.commune_version`, `silver.incendie`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `commune_sk` | integer | non | PK |
| `code_insee` | character varying | non |  |
| `nom` | character varying | non |  |
| `code_dep` | character varying | non | FK → `gold.dim_departement.code_dep` |
| `date_debut` | date | non |  |
| `date_fin` | date | oui |  |
| `est_courante` | boolean | non |  |
| `code_insee_actuel` | character varying | non |  |
| `origine` | character varying | non |  |
| `lat` | double precision | oui |  |
| `lon` | double precision | oui |  |
| `surface_ha` | double precision | oui |  |
| `population` | integer | oui |  |

### `gold.dim_date` (table  7 670 lignes)

Lit : `gold.periode`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `date_id` | integer | non | PK |
| `date` | date | non |  |
| `annee` | smallint | non |  |
| `mois` | smallint | non |  |
| `jour` | smallint | non |  |
| `jour_semaine` | smallint | non |  |
| `jour_annee` | smallint | non |  |
| `est_week_end` | boolean | non |  |
| `est_saison_feux` | boolean | non |  |

### `gold.dim_departement` (table  97 lignes)

Lit : `silver.danger_mdf`, `silver.incendie`, `silver.sdis_activite`, `silver.sdis_finances`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_dep` | character varying | non | PK |
| `nom` | character varying | oui |  |
| `est_nouvelle_aquitaine` | boolean | non |  |

### `gold.dim_niveau_danger` (table  4 lignes)

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `niveau` | smallint | non | PK |
| `libelle` | character varying | non |  |
| `couleur` | character varying | non |  |

### `gold.fait_activite_sdis` (table  1 677 lignes)

Lit : `gold.dim_departement`, `silver.sdis_activite`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | smallint | non | PK |
| `service` | character varying | non | PK |
| `code_dep` | character varying | non | FK → `gold.dim_departement.code_dep` |
| `nb_feux_vegetation` | integer | oui |  |
| `nb_incendies` | integer | oui |  |
| `nb_interventions` | integer | oui |  |

### `gold.fait_detection_satellite` (table  28 188 lignes)

Lit : `gold.dim_commune`, `gold.dim_date`, `gold.fait_incendie`, `silver.detection`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `detection_id` | character varying | non | PK |
| `date_id` | integer | non | FK → `gold.dim_date.date_id` |
| `heure_utc` | time without time zone | oui |  |
| `commune_sk` | integer | oui | FK → `gold.dim_commune.commune_sk` |
| `lat` | double precision | non |  |
| `lon` | double precision | non |  |
| `capteur` | character varying | non |  |
| `confiance` | character varying | oui |  |
| `frp_mw` | double precision | oui |  |
| `jour_nuit` | character varying | oui |  |
| `type_point` | smallint | oui |  |
| `incendie_id` | character varying | oui | FK → `gold.fait_incendie.incendie_id` |

### `gold.fait_finances_sdis` (table  11 671 lignes)

Lit : `gold.dim_agregat_financier`, `gold.dim_departement`, `silver.sdis_finances`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | smallint | non | PK |
| `code_dep` | character varying | non | PK; FK → `gold.dim_departement.code_dep` |
| `agregat_id` | integer | non | PK; FK → `gold.dim_agregat_financier.agregat_id` |
| `montant_eur` | numeric | non |  |
| `montant_eur_par_hab` | double precision | oui |  |

### `gold.fait_incendie` (table  52 811 lignes)

Lit : `gold.dim_cause`, `gold.dim_commune`, `gold.dim_date`, `gold.dim_departement`, `silver.incendie`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `incendie_id` | character varying | non | PK |
| `date_id` | integer | non | FK → `gold.dim_date.date_id` |
| `heure_alerte` | time without time zone | oui |  |
| `commune_sk` | integer | non | FK → `gold.dim_commune.commune_sk` |
| `code_dep` | character varying | non | FK → `gold.dim_departement.code_dep` |
| `cause_id` | integer | non | FK → `gold.dim_cause.cause_id` |
| `surface_parcourue_ha` | double precision | non |  |
| `surface_foret_ha` | double precision | oui |  |
| `precision_surfaces` | character varying | oui |  |
| `donnee_partielle` | boolean | non |  |

### `gold.fait_meteo_jour` (table  87 660 lignes)

Lit : `gold.dim_date`, `gold.dim_departement`, `silver.meteo_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `date_id` | integer | non | PK; FK → `gold.dim_date.date_id` |
| `code_dep` | character varying | non | PK; FK → `gold.dim_departement.code_dep` |
| `tmax_c` | double precision | oui |  |
| `tmoy_c` | double precision | oui |  |
| `pluie_mm` | double precision | oui |  |
| `vent_max_kmh` | double precision | oui |  |
| `rafale_max_kmh` | double precision | oui |  |
| `hr_min_pct` | double precision | oui |  |
| `etp_mm` | double precision | oui |  |
| `humidite_sol_m3m3` | double precision | oui |  |

### `gold.fait_prevision_danger` (table  71 232 lignes)

Lit : `gold.dim_date`, `gold.dim_departement`, `gold.dim_niveau_danger`, `silver.danger_mdf`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `date_id` | integer | non | PK; FK → `gold.dim_date.date_id` |
| `code_dep` | character varying | non | PK; FK → `gold.dim_departement.code_dep` |
| `echeance_j` | smallint | non | PK |
| `date_emission_id` | integer | non | FK → `gold.dim_date.date_id` |
| `niveau` | smallint | non | FK → `gold.dim_niveau_danger.niveau` |

### `gold.ml_departement_jour` (table  87 660 lignes)

Lit : `gold.dim_date`, `gold.dim_departement`, `gold.fait_incendie`, `gold.fait_meteo_jour`, `gold.fait_prevision_danger`, `gold.periode`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `date_id` | integer | non | PK; FK → `gold.dim_date.date_id` |
| `code_dep` | character varying | non | PK; FK → `gold.dim_departement.code_dep` |
| `tmax_c` | double precision | oui |  |
| `tmoy_c` | double precision | oui |  |
| `pluie_mm` | double precision | oui |  |
| `vent_max_kmh` | double precision | oui |  |
| `rafale_max_kmh` | double precision | oui |  |
| `hr_min_pct` | double precision | oui |  |
| `etp_mm` | double precision | oui |  |
| `humidite_sol_m3m3` | double precision | oui |  |
| `date` | date | oui |  |
| `mois` | smallint | oui |  |
| `jour_annee` | smallint | oui |  |
| `jour_semaine` | integer | oui |  |
| `est_saison_feux` | boolean | oui |  |
| `nb_feux` | bigint | oui |  |
| `surface_brulee_ha` | double precision | oui |  |
| `niveau_mdf_j1` | smallint | oui |  |
| `feu` | integer | oui |  |
| `pluie_7j_mm` | double precision | oui |  |
| `pluie_30j_mm` | double precision | oui |  |
| `tmax_moy_7j_c` | double precision | oui |  |
| `etp_30j_mm` | double precision | oui |  |
| `feu_lendemain` | integer | oui |  |
| `bilan_hydrique_30j_mm` | double precision | oui |  |
| `jours_sans_pluie` | bigint | oui |  |

### `gold.periode` (table  1 lignes)

Lit : `silver.danger_mdf`, `silver.detection`, `silver.incendie`, `silver.meteo_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `date_debut_calendrier` | date | oui |  |
| `date_fin_calendrier` | date | oui |  |
| `annee_debut_bdiff` | integer | oui |  |
| `annee_fin_bdiff` | integer | oui |  |
| `date_debut_ml` | date | oui |  |
| `date_fin_ml` | date | oui |  |
| `annee_debut_comparable` | integer | oui |  |
| `annee_fin_comparable` | integer | oui |  |

### `gold.rejet_rattachement_commune` (table  11 lignes)

Lit : `gold.dim_commune`, `silver.incendie`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `incendie_id` | text | oui |  |
| `code_insee` | text | oui |  |
| `nom_commune` | text | oui |  |
| `date_alerte` | date | oui |  |

### `gold.v_tests` (vue  4 lignes)

Lit : `bronze.bdiff_incendies`, `gold.dim_commune`, `gold.dim_date`, `gold.fait_incendie`, `silver.commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `test` | text | oui |  |
| `description` | text | oui |  |
| `nb_defauts` | bigint | oui |  |
| `action` | text | oui |  |

## Schéma `bi`

### `bi.commune` (vue  4 293 lignes)

Lit : `bi.zone_prioritaire`, `gold.dim_commune`, `gold.dim_departement`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_insee_actuel` | character varying | oui |  |
| `commune` | character varying | oui |  |
| `code_dep` | character varying | oui |  |
| `departement` | character varying | oui |  |
| `lat` | double precision | oui |  |
| `lon` | double precision | oui |  |
| `surface_ha` | double precision | oui |  |
| `population` | integer | oui |  |
| `zone_prioritaire` | boolean | oui |  |

### `bi.concentration_zone` (vue  2 lignes)

Lit : `bi.feu`, `bi.zone_prioritaire`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `groupe` | text | oui |  |
| `surface_ha` | double precision | oui |  |
| `nb_feux` | bigint | oui |  |
| `part_surface` | double precision | oui |  |
| `part_feux` | double precision | oui |  |

### `bi.detection` (vue  28 188 lignes)

Lit : `gold.dim_commune`, `gold.dim_date`, `gold.fait_detection_satellite`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `detection_id` | character varying | oui |  |
| `date` | date | oui |  |
| `annee` | smallint | oui |  |
| `heure_utc` | time without time zone | oui |  |
| `lat` | double precision | oui |  |
| `lon` | double precision | oui |  |
| `capteur` | character varying | oui |  |
| `confiance` | character varying | oui |  |
| `frp_mw` | double precision | oui |  |
| `jour_nuit` | character varying | oui |  |
| `type_point` | smallint | oui |  |
| `code_dep` | character varying | oui |  |
| `code_insee_actuel` | character varying | oui |  |
| `rapprochee_bdiff` | boolean | oui |  |

### `bi.feu` (vue  52 811 lignes)

Lit : `bi.zone_prioritaire`, `gold.dim_cause`, `gold.dim_commune`, `gold.dim_date`, `gold.dim_departement`, `gold.dim_niveau_danger`, `gold.fait_incendie`, `gold.fait_prevision_danger`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `incendie_id` | character varying | oui |  |
| `date` | date | oui |  |
| `annee` | smallint | oui |  |
| `mois` | smallint | oui |  |
| `jour_semaine` | smallint | oui |  |
| `heure` | integer | oui |  |
| `est_saison_feux` | boolean | oui |  |
| `code_dep` | character varying | oui |  |
| `departement` | character varying | oui |  |
| `est_nouvelle_aquitaine` | boolean | oui |  |
| `code_insee_a_date` | character varying | oui |  |
| `commune_a_date` | character varying | oui |  |
| `code_insee_actuel` | character varying | oui |  |
| `commune_actuelle` | character varying | oui |  |
| `zone_prioritaire` | boolean | oui |  |
| `cause` | character varying | oui |  |
| `famille_cause` | character varying | oui |  |
| `surface_parcourue_ha` | double precision | oui |  |
| `surface_foret_ha` | double precision | oui |  |
| `classe_taille` | text | oui |  |
| `niveau_annonce_veille` | smallint | oui |  |
| `niveau_libelle` | character varying | oui |  |
| `dans_fenetre_publication` | boolean | oui |  |

### `bi.jour_departement` (vue  87 660 lignes)

Lit : `gold.dim_departement`, `gold.dim_niveau_danger`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `date` | date | oui |  |
| `annee` | integer | oui |  |
| `mois` | smallint | oui |  |
| `code_dep` | character varying | oui |  |
| `departement` | character varying | oui |  |
| `nb_feux` | bigint | oui |  |
| `surface_brulee_ha` | double precision | oui |  |
| `feu` | integer | oui |  |
| `niveau_annonce_veille` | smallint | oui |  |
| `niveau_libelle` | character varying | oui |  |
| `tmax_c` | double precision | oui |  |
| `pluie_mm` | double precision | oui |  |
| `vent_max_kmh` | double precision | oui |  |
| `hr_min_pct` | double precision | oui |  |
| `humidite_sol_m3m3` | double precision | oui |  |
| `pluie_7j_mm` | double precision | oui |  |
| `pluie_30j_mm` | double precision | oui |  |
| `bilan_hydrique_30j_mm` | double precision | oui |  |
| `jours_sans_pluie` | bigint | oui |  |
| `classe_jours_sans_pluie` | text | oui |  |

### `bi.kpi_bruit` (vue  10 lignes)

Lit : `bi.kpi_serie`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `indicateur` | text | oui |  |
| `moyenne` | numeric | oui |  |
| `ecart_type` | numeric | oui |  |
| `minimum` | numeric | oui |  |
| `maximum` | numeric | oui |  |
| `pente_par_an` | numeric | oui |  |
| `correlation_annee` | numeric | oui |  |
| `plus_forte_variation_annuelle` | numeric | oui |  |
| `min_moyenne_3_ans` | numeric | oui |  |
| `max_moyenne_3_ans` | numeric | oui |  |

### `bi.kpi_i5_cinq_ans` (vue  16 lignes)

Lit : `bi.feu`, `bi.qr_commune_caserne`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee_fin` | integer | oui |  |
| `feux_5_ans` | numeric | oui |  |
| `i5_feux_1ha_eloignees_pct` | numeric | oui |  |

### `bi.kpi_options` (vue  6 lignes)

Lit : `bi.zone_prioritaire`, `gold.dim_commune`, `gold.dim_date`, `gold.fait_incendie`, `gold.fait_prevision_danger`, `gold.periode`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `option` | text | oui |  |
| `libelle` | text | oui |  |
| `saison` | smallint | oui |  |
| `departs_fenetre` | numeric | oui |  |
| `departs_zone` | numeric | oui |  |
| `departs_couverts` | numeric | oui |  |
| `departs_couverts_zone` | numeric | oui |  |
| `departs_couverts_hors_zone` | numeric | oui |  |
| `jours_dispositif_equivalents` | numeric | oui |  |
| `jours_declenches_sans_depart` | bigint | oui |  |
| `jours_declenches` | bigint | oui |  |
| `jours_renfort_zone` | bigint | oui |  |
| `jours_renfort_hors_zone` | bigint | oui |  |
| `part_surface_zone` | numeric | oui |  |

### `bi.kpi_serie` (vue  20 lignes)

Lit : `bi.feu`, `bi.qr_commune_caserne`, `bi.reco_commune`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | integer | oui |  |
| `i1_couverture_ete_pct` | numeric | oui |  |
| `i2_jours_tres_secs` | bigint | oui |  |
| `i3_jours_sans_feu_pct` | numeric | oui |  |
| `i4_couverture_printemps_pct` | numeric | oui |  |
| `feux_communes_eloignees` | bigint | oui |  |
| `i5_feux_1ha_eloignees_pct` | numeric | oui |  |
| `i6_feux_10ha_pct` | numeric | oui |  |
| `i7_cause_connue_pct` | numeric | oui |  |
| `i8_rapport_periurbain_rural` | numeric | oui |  |
| `i9_zone_prioritaire_pct` | numeric | oui |  |
| `i10_ha_par_jour_tres_sec` | numeric | oui |  |

### `bi.kpi_seuil` (vue  72 lignes)

Lit : `gold.dim_date`, `gold.dim_departement`, `gold.dim_niveau_danger`, `gold.fait_incendie`, `gold.fait_prevision_danger`, `gold.periode`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_dep` | character varying | oui |  |
| `departement` | character varying | oui |  |
| `saison` | smallint | oui |  |
| `seuil` | integer | oui |  |
| `seuil_libelle` | character varying | oui |  |
| `jours_publies` | bigint | oui |  |
| `jours_dispositif` | bigint | oui |  |
| `jours_dispositif_sans_depart` | bigint | oui |  |
| `departs_fenetre` | numeric | oui |  |
| `departs_couverts` | numeric | oui |  |

### `bi.meteo_correlation` (vue  8 lignes)

Lit : `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `variable` | text | oui |  |
| `correlation` | double precision | oui |  |
| `force_du_lien` | double precision | oui |  |
| `sens` | text | oui |  |

### `bi.meteo_decile` (vue  40 lignes)

Lit : `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `variable` | text | oui |  |
| `decile` | integer | oui |  |
| `nb_jours` | bigint | oui |  |
| `nb_jours_feu` | bigint | oui |  |
| `taux_jours_feu` | double precision | oui |  |

### `bi.meteo_regime` (vue  2 lignes)

Lit : `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `type_jour` | text | oui |  |
| `nb_jours` | bigint | oui |  |
| `nb_feux` | numeric | oui |  |
| `part_jours` | double precision | oui |  |
| `part_feux` | double precision | oui |  |

### `bi.objectif` (vue  5 lignes)

Lit : `bi.feu`, `bi.qr_commune_caserne`, `bi.qr_zone_elargie`, `bi.reco_commune`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `rang` | integer | oui |  |
| `code` | text | oui |  |
| `objectif` | text | oui |  |
| `question` | text | oui |  |
| `indicateur` | text | oui |  |
| `situation_reference` | text | oui |  |
| `valeur_reference` | numeric | oui |  |
| `cible` | numeric | oui |  |
| `unite` | text | oui |  |
| `echeance` | text | oui |  |
| `formulation` | text | oui |  |
| `sources` | text | oui |  |

### `bi.pluie_taille` (vue  47 lignes)

Lit : `bi.feu`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_dep` | character varying | oui |  |
| `ordre` | integer | oui |  |
| `pluie_7_jours` | text | oui |  |
| `nb_feux` | bigint | oui |  |
| `nb_feux_1ha` | bigint | oui |  |
| `nb_feux_10ha` | bigint | oui |  |
| `surface_ha` | double precision | oui |  |

### `bi.qr_causes_periode` (vue  4 lignes)

Lit : `bi.feu`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `periode` | text | oui |  |
| `nb_feux` | bigint | oui |  |
| `cause_connue_pct` | numeric | oui |  |
| `accident_imprudence_pct_connues` | numeric | oui |  |
| `malveillance_pct_connues` | numeric | oui |  |
| `naturelle_pct_connues` | numeric | oui |  |

### `bi.qr_commune_caserne` (vue  534 lignes)

Lit : `gold.dim_caserne`, `gold.dim_commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_insee_actuel` | character varying | oui |  |
| `commune` | character varying | oui |  |
| `surface_ha` | double precision | oui |  |
| `distance_km` | numeric | oui |  |
| `type_centre` | character varying | oui |  |

### `bi.qr_distance_caserne` (vue  4 lignes)

Lit : `bi.feu`, `bi.qr_commune_caserne`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `distance_caserne` | text | oui |  |
| `nb_communes` | bigint | oui |  |
| `nb_feux` | bigint | oui |  |
| `part_feux_1ha_pct` | numeric | oui |  |
| `part_feux_10ha_pct` | numeric | oui |  |
| `part_feux_10ha_sans_2022_pct` | numeric | oui |  |

### `bi.qr_jours_secs_annee` (vue  20 lignes)

Lit : `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | integer | oui |  |
| `jours_tres_secs` | bigint | oui |  |
| `nb_feux` | numeric | oui |  |

### `bi.qr_taille_departement` (vue  12 lignes)

Lit : `bi.feu`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_dep` | character varying | oui |  |
| `departement` | character varying | oui |  |
| `nb_feux` | bigint | oui |  |
| `part_feux_10ha_pct` | numeric | oui |  |
| `part_feux_10ha_sans_2022_pct` | numeric | oui |  |
| `surface_mediane_ha` | numeric | oui |  |
| `surface_totale_ha` | numeric | oui |  |

### `bi.qr_taille_meteo` (vue  12 lignes)

Lit : `gold.dim_departement`, `gold.fait_incendie`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `variable` | text | oui |  |
| `ordre_variable` | integer | oui |  |
| `ordre` | integer | oui |  |
| `classe` | text | oui |  |
| `nb_feux` | bigint | oui |  |
| `part_feux_10ha_pct` | numeric | oui |  |

### `bi.qr_zone_elargie` (vue  534 lignes)

Lit : `bi.feu`, `gold.dim_commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_insee_actuel` | character varying | oui |  |
| `nom` | character varying | oui |  |
| `surface_ha` | double precision | oui |  |
| `en_zone_elargie` | boolean | oui |  |

### `bi.reco_action` (vue  10 lignes)

Lit : `bi.feu`, `bi.kpi_options`, `bi.qr_commune_caserne`, `bi.qr_zone_elargie`, `bi.reco_commune`, `bi.reco_interface`, `gold.fait_incendie`, `gold.fait_prevision_danger`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `action` | text | oui |  |
| `ce_que_montrent_les_donnees` | text | oui |  |
| `part_des_feux_pct` | numeric | oui |  |
| `cout` | text | oui |  |
| `cout_ordre` | integer | oui |  |
| `quand` | text | oui |  |
| `page` | integer | oui |  |
| `objectif` | text | oui |  |

### `bi.reco_cible` (vue  6 lignes)

Lit : `bi.feu`, `bi.reco_jour_risque`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `action` | text | oui |  |
| `cible` | text | oui |  |
| `part_des_feux_pct` | numeric | oui |  |
| `part_des_hectares_pct` | numeric | oui |  |
| `feux_par_an` | numeric | oui |  |
| `hectares_par_an` | numeric | oui |  |

### `bi.reco_commune` (vue  534 lignes)

Lit : `bi.commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_insee_actuel` | character varying | oui |  |
| `commune` | character varying | oui |  |
| `surface_ha` | double precision | oui |  |
| `population` | integer | oui |  |
| `habitants_km2` | numeric | oui |  |
| `classe_densite` | integer | oui |  |
| `littoral` | boolean | oui |  |

### `bi.reco_comparaison` (vue  15 lignes)

Lit : `bi.feu`, `bi.reco_interface`, `bi.reco_jour_risque`, `bi.reco_littoral`, `bi.reco_risque_meteo`, `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `comparaison` | text | oui |  |
| `mesure` | text | oui |  |
| `valeur_a` | numeric | oui |  |
| `valeur_b` | numeric | oui |  |
| `unite` | text | oui |  |
| `a_retenir` | text | oui |  |
| `statut` | text | oui |  |

### `bi.reco_cout_annee` (vue  20 lignes)

Lit : `bi.feu`, `bi.sdis_finances`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | smallint | oui |  |
| `hectares_brules` | numeric | oui |  |
| `reboisement_bas_meur` | numeric | oui |  |
| `reboisement_haut_meur` | numeric | oui |  |
| `depenses_sdis_meur` | numeric | oui |  |

### `bi.reco_cout_reference` (vue  6 lignes)

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `poste` | text | oui |  |
| `valeur` | numeric | oui |  |
| `unite` | text | oui |  |
| `source` | text | oui |  |

### `bi.reco_heure` (vue  24 lignes)

Lit : `bi.feu`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `heure` | integer | oui |  |
| `heure_libelle` | text | oui |  |
| `creneau` | text | oui |  |
| `nb_feux` | bigint | oui |  |

### `bi.reco_interface` (vue  4 lignes)

Lit : `bi.feu`, `bi.reco_commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `classe_densite` | integer | oui |  |
| `type_commune` | text | oui |  |
| `nb_communes` | bigint | oui |  |
| `nb_feux` | numeric | oui |  |
| `feux_pour_10_km2` | numeric | oui |  |
| `ha_brules_par_feu` | numeric | oui |  |
| `part_des_feux_pct` | numeric | oui |  |

### `bi.reco_jour_risque` (vue  2 lignes)

Lit : `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `type_jour` | text | oui |  |
| `ordre` | integer | oui |  |
| `jours_par_an` | numeric | oui |  |
| `part_des_jours_pct` | numeric | oui |  |
| `part_des_feux_pct` | numeric | oui |  |
| `part_des_hectares_pct` | numeric | oui |  |
| `jours_avec_feu_pct` | numeric | oui |  |

### `bi.reco_littoral` (vue  4 lignes)

Lit : `bi.feu`, `bi.reco_commune`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `groupe` | text | oui |  |
| `saison` | text | oui |  |
| `ordre_saison` | integer | oui |  |
| `nb_feux` | bigint | oui |  |
| `feux_par_mois_100_km2` | numeric | oui |  |

### `bi.reco_mois` (vue  12 lignes)

Lit : `bi.feu`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `mois` | smallint | oui |  |
| `mois_libelle` | text | oui |  |
| `periode` | text | oui |  |
| `nb_feux` | bigint | oui |  |

### `bi.reco_plafond` (vue  3 lignes)

Lit : `bi.feu`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `ordre` | integer | oui |  |
| `libelle` | text | oui |  |
| `surface_evitee_pct` | numeric | oui |  |
| `feux_concernes_pct` | numeric | oui |  |

### `bi.reco_risque_meteo` (vue  15 lignes)

Lit : `gold.ml_departement_jour`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `variable` | text | oui |  |
| `ordre_variable` | integer | oui |  |
| `ordre` | integer | oui |  |
| `classe` | text | oui |  |
| `nb_jours` | bigint | oui |  |
| `jours_avec_feu_pct` | numeric | oui |  |
| `feux_par_jour` | numeric | oui |  |

### `bi.sdis_activite` (vue  1 677 lignes)

Lit : `gold.dim_departement`, `gold.fait_activite_sdis`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | smallint | oui |  |
| `code_dep` | character varying | oui |  |
| `departement` | character varying | oui |  |
| `est_nouvelle_aquitaine` | boolean | oui |  |
| `service` | character varying | oui |  |
| `nb_interventions` | integer | oui |  |
| `nb_incendies` | integer | oui |  |
| `nb_feux_vegetation` | integer | oui |  |

### `bi.sdis_finances` (vue  11 671 lignes)

Lit : `gold.dim_agregat_financier`, `gold.dim_departement`, `gold.fait_finances_sdis`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `annee` | smallint | oui |  |
| `code_dep` | character varying | oui |  |
| `departement` | character varying | oui |  |
| `est_nouvelle_aquitaine` | boolean | oui |  |
| `agregat` | character varying | oui |  |
| `famille` | character varying | oui |  |
| `montant_eur` | numeric | oui |  |
| `montant_eur_par_hab` | double precision | oui |  |

### `bi.zone_prioritaire` (vue  534 lignes)

Lit : `gold.dim_commune`, `gold.dim_date`, `gold.fait_incendie`

| Colonne | Type | Vide autorisé | Clé |
|---|---|---|---|
| `code_insee_actuel` | character varying | oui |  |
| `nom` | character varying | oui |  |
| `surface_ha` | double precision | oui |  |
| `departs_2006_2020` | bigint | oui |  |
| `densite_pour_1000_ha` | numeric | oui |  |
| `en_zone` | boolean | oui |  |
