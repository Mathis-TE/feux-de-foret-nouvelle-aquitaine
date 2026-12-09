# Lignage des données

_Généré par `pipeline/generer_docs.py` le 2026-12-09. Ne pas modifier à la main : relancer le script._


Le lignage montre d'où vient chaque table : fichier source → bronze (copie brute) → silver (nettoyé) → gold (étoile) → bi (vues lues par Power BI). Il est tiré du code SQL (instructions `CREATE` et `INSERT`) et des dépendances enregistrées par PostgreSQL pour les vues. Les définitions des termes sont dans le [glossaire](glossaire.md).

## Des fichiers à l'étoile gold

```mermaid
flowchart LR
    data_incendies_csv["data/incendies.csv"] --> bronze_bdiff_incendies["bronze.bdiff_incendies"]
    data_meteo_foret_france_csv["data/meteo_foret_france.csv"] --> bronze_mdf_niveaux["bronze.mdf_niveaux"]
    data_communes_na_csv["data/communes_na.csv"] --> bronze_geo_communes["bronze.geo_communes"]
    data_referentiels_insee_mvt_communes_na_csv["data/referentiels/insee_mvt_communes_na.csv"] --> bronze_insee_mvt_communes["bronze.insee_mvt_communes"]
    data_meteo_quotidienne___csv["data/meteo_quotidienne/*.csv"] --> bronze_openmeteo_quotidien["bronze.openmeteo_quotidien"]
    data_firms___csv["data/firms/*.csv"] --> bronze_firms_detections["bronze.firms_detections"]
    data_interventions_interventions__csv["data/interventions/interventions*.csv"] --> bronze_sdis_interventions["bronze.sdis_interventions"]
    data_comptes_sdis_comptes_sdis___csv["data/comptes_sdis/comptes_sdis_*.csv"] --> bronze_sdis_comptes["bronze.sdis_comptes"]
    data_referentiels_casernes_bdtopo_csv["data/referentiels/casernes_bdtopo.csv"] --> bronze_bdtopo_casernes["bronze.bdtopo_casernes"]
    bronze_bdiff_incendies["bronze.bdiff_incendies"] --> gold_v_tests["gold.v_tests"]
    bronze_bdiff_incendies["bronze.bdiff_incendies"] --> silver_incendie["silver.incendie"]
    bronze_bdtopo_casernes["bronze.bdtopo_casernes"] --> silver_caserne["silver.caserne"]
    bronze_firms_detections["bronze.firms_detections"] --> silver_detection["silver.detection"]
    bronze_geo_communes["bronze.geo_communes"] --> silver_commune["silver.commune"]
    bronze_insee_mvt_communes["bronze.insee_mvt_communes"] --> silver_mouvement_commune["silver.mouvement_commune"]
    bronze_mdf_niveaux["bronze.mdf_niveaux"] --> silver_danger_mdf["silver.danger_mdf"]
    bronze_openmeteo_quotidien["bronze.openmeteo_quotidien"] --> silver_meteo_jour["silver.meteo_jour"]
    bronze_sdis_comptes["bronze.sdis_comptes"] --> silver_sdis_finances["silver.sdis_finances"]
    bronze_sdis_interventions["bronze.sdis_interventions"] --> silver_sdis_activite["silver.sdis_activite"]
    gold_dim_agregat_financier["gold.dim_agregat_financier"] --> gold_fait_finances_sdis["gold.fait_finances_sdis"]
    gold_dim_cause["gold.dim_cause"] --> gold_fait_incendie["gold.fait_incendie"]
    gold_dim_commune["gold.dim_commune"] --> gold_fait_detection_satellite["gold.fait_detection_satellite"]
    gold_dim_commune["gold.dim_commune"] --> gold_fait_incendie["gold.fait_incendie"]
    gold_dim_commune["gold.dim_commune"] --> gold_rejet_rattachement_commune["gold.rejet_rattachement_commune"]
    gold_dim_commune["gold.dim_commune"] --> gold_v_tests["gold.v_tests"]
    gold_dim_date["gold.dim_date"] --> gold_fait_detection_satellite["gold.fait_detection_satellite"]
    gold_dim_date["gold.dim_date"] --> gold_fait_incendie["gold.fait_incendie"]
    gold_dim_date["gold.dim_date"] --> gold_fait_meteo_jour["gold.fait_meteo_jour"]
    gold_dim_date["gold.dim_date"] --> gold_fait_prevision_danger["gold.fait_prevision_danger"]
    gold_dim_date["gold.dim_date"] --> gold_ml_departement_jour["gold.ml_departement_jour"]
    gold_dim_date["gold.dim_date"] --> gold_v_tests["gold.v_tests"]
    gold_dim_departement["gold.dim_departement"] --> gold_dim_caserne["gold.dim_caserne"]
    gold_dim_departement["gold.dim_departement"] --> gold_dim_commune["gold.dim_commune"]
    gold_dim_departement["gold.dim_departement"] --> gold_fait_activite_sdis["gold.fait_activite_sdis"]
    gold_dim_departement["gold.dim_departement"] --> gold_fait_finances_sdis["gold.fait_finances_sdis"]
    gold_dim_departement["gold.dim_departement"] --> gold_fait_incendie["gold.fait_incendie"]
    gold_dim_departement["gold.dim_departement"] --> gold_fait_meteo_jour["gold.fait_meteo_jour"]
    gold_dim_departement["gold.dim_departement"] --> gold_fait_prevision_danger["gold.fait_prevision_danger"]
    gold_dim_departement["gold.dim_departement"] --> gold_ml_departement_jour["gold.ml_departement_jour"]
    gold_dim_niveau_danger["gold.dim_niveau_danger"] --> gold_fait_prevision_danger["gold.fait_prevision_danger"]
    gold_fait_incendie["gold.fait_incendie"] --> gold_fait_detection_satellite["gold.fait_detection_satellite"]
    gold_fait_incendie["gold.fait_incendie"] --> gold_ml_departement_jour["gold.ml_departement_jour"]
    gold_fait_incendie["gold.fait_incendie"] --> gold_v_tests["gold.v_tests"]
    gold_fait_meteo_jour["gold.fait_meteo_jour"] --> gold_ml_departement_jour["gold.ml_departement_jour"]
    gold_fait_prevision_danger["gold.fait_prevision_danger"] --> gold_ml_departement_jour["gold.ml_departement_jour"]
    gold_periode["gold.periode"] --> gold_dim_date["gold.dim_date"]
    gold_periode["gold.periode"] --> gold_ml_departement_jour["gold.ml_departement_jour"]
    silver_caserne["silver.caserne"] --> gold_dim_caserne["gold.dim_caserne"]
    silver_caserne["silver.caserne"] --> silver_controles_qualite["silver.controles_qualite"]
    silver_commune["silver.commune"] --> gold_dim_commune["gold.dim_commune"]
    silver_commune["silver.commune"] --> gold_v_tests["gold.v_tests"]
    silver_commune["silver.commune"] --> silver_commune_version["silver.commune_version"]
    silver_commune["silver.commune"] --> silver_controles_qualite["silver.controles_qualite"]
    silver_commune["silver.commune"] --> silver_detection["silver.detection"]
    silver_commune_version["silver.commune_version"] --> gold_dim_commune["gold.dim_commune"]
    silver_danger_mdf["silver.danger_mdf"] --> gold_dim_departement["gold.dim_departement"]
    silver_danger_mdf["silver.danger_mdf"] --> gold_fait_prevision_danger["gold.fait_prevision_danger"]
    silver_danger_mdf["silver.danger_mdf"] --> gold_periode["gold.periode"]
    silver_danger_mdf["silver.danger_mdf"] --> silver_controles_qualite["silver.controles_qualite"]
    silver_detection["silver.detection"] --> gold_fait_detection_satellite["gold.fait_detection_satellite"]
    silver_detection["silver.detection"] --> gold_periode["gold.periode"]
    silver_detection["silver.detection"] --> silver_controles_qualite["silver.controles_qualite"]
    silver_incendie["silver.incendie"] --> gold_dim_cause["gold.dim_cause"]
    silver_incendie["silver.incendie"] --> gold_dim_commune["gold.dim_commune"]
    silver_incendie["silver.incendie"] --> gold_dim_departement["gold.dim_departement"]
    silver_incendie["silver.incendie"] --> gold_fait_incendie["gold.fait_incendie"]
    silver_incendie["silver.incendie"] --> gold_periode["gold.periode"]
    silver_incendie["silver.incendie"] --> gold_rejet_rattachement_commune["gold.rejet_rattachement_commune"]
    silver_incendie["silver.incendie"] --> silver_controles_qualite["silver.controles_qualite"]
    silver_meteo_jour["silver.meteo_jour"] --> gold_fait_meteo_jour["gold.fait_meteo_jour"]
    silver_meteo_jour["silver.meteo_jour"] --> gold_periode["gold.periode"]
    silver_meteo_jour["silver.meteo_jour"] --> silver_controles_qualite["silver.controles_qualite"]
    silver_mouvement_commune["silver.mouvement_commune"] --> silver_commune_version["silver.commune_version"]
    silver_sdis_activite["silver.sdis_activite"] --> gold_dim_departement["gold.dim_departement"]
    silver_sdis_activite["silver.sdis_activite"] --> gold_fait_activite_sdis["gold.fait_activite_sdis"]
    silver_sdis_activite["silver.sdis_activite"] --> silver_controles_qualite["silver.controles_qualite"]
    silver_sdis_finances["silver.sdis_finances"] --> gold_dim_departement["gold.dim_departement"]
    silver_sdis_finances["silver.sdis_finances"] --> gold_fait_finances_sdis["gold.fait_finances_sdis"]
```

## Des tables gold aux vues bi (Power BI)

Trop de liens pour un seul dessin lisible : le tableau donne, pour chaque vue `bi`, les objets qu'elle lit.

| Vue bi | Lit | Fichier SQL |
|---|---|---|
| `bi.commune` | `bi.zone_prioritaire`, `gold.dim_commune`, `gold.dim_departement` | `sql/kpi_powerbi.sql` |
| `bi.concentration_zone` | `bi.feu`, `bi.zone_prioritaire` | `sql/kpi_powerbi.sql` |
| `bi.detection` | `gold.dim_commune`, `gold.dim_date`, `gold.fait_detection_satellite` | `sql/kpi_powerbi.sql` |
| `bi.feu` | `bi.zone_prioritaire`, `gold.dim_cause`, `gold.dim_commune`, `gold.dim_date`, `gold.dim_departement`, `gold.dim_niveau_danger`, `gold.fait_incendie`, `gold.fait_prevision_danger` | `sql/kpi_powerbi.sql` |
| `bi.jour_departement` | `gold.dim_departement`, `gold.dim_niveau_danger`, `gold.ml_departement_jour` | `sql/kpi_powerbi.sql` |
| `bi.kpi_bruit` | `bi.kpi_serie` | `sql/kpi_bruit.sql` |
| `bi.kpi_i5_cinq_ans` | `bi.feu`, `bi.qr_commune_caserne` | `sql/kpi_bruit.sql` |
| `bi.kpi_options` | `bi.zone_prioritaire`, `gold.dim_commune`, `gold.dim_date`, `gold.fait_incendie`, `gold.fait_prevision_danger`, `gold.periode` | `sql/kpi_powerbi.sql` |
| `bi.kpi_serie` | `bi.feu`, `bi.qr_commune_caserne`, `bi.reco_commune`, `gold.ml_departement_jour` | `sql/kpi_bruit.sql` |
| `bi.kpi_seuil` | `gold.dim_date`, `gold.dim_departement`, `gold.dim_niveau_danger`, `gold.fait_incendie`, `gold.fait_prevision_danger`, `gold.periode` | `sql/kpi_powerbi.sql` |
| `bi.meteo_correlation` | `gold.ml_departement_jour` | `sql/kpi_powerbi.sql` |
| `bi.meteo_decile` | `gold.ml_departement_jour` | `sql/kpi_powerbi.sql` |
| `bi.meteo_regime` | `gold.ml_departement_jour` | `sql/kpi_powerbi.sql` |
| `bi.objectif` | `bi.feu`, `bi.qr_commune_caserne`, `bi.qr_zone_elargie`, `bi.reco_commune`, `gold.ml_departement_jour` | `sql/kpi_bruit.sql` |
| `bi.pluie_taille` | `bi.feu`, `gold.ml_departement_jour` | `sql/kpi_powerbi.sql` |
| `bi.qr_causes_periode` | `bi.feu` | `sql/recherche.sql` |
| `bi.qr_commune_caserne` | `gold.dim_caserne`, `gold.dim_commune` | `sql/recherche.sql` |
| `bi.qr_distance_caserne` | `bi.feu`, `bi.qr_commune_caserne` | `sql/recherche.sql` |
| `bi.qr_jours_secs_annee` | `gold.ml_departement_jour` | `sql/recherche.sql` |
| `bi.qr_taille_departement` | `bi.feu` | `sql/recherche.sql` |
| `bi.qr_taille_meteo` | `gold.dim_departement`, `gold.fait_incendie`, `gold.ml_departement_jour` | `sql/recherche.sql` |
| `bi.qr_zone_elargie` | `bi.feu`, `gold.dim_commune` | `sql/recherche.sql` |
| `bi.reco_action` | `bi.feu`, `bi.kpi_options`, `bi.qr_commune_caserne`, `bi.qr_zone_elargie`, `bi.reco_commune`, `bi.reco_interface`, `gold.fait_incendie`, `gold.fait_prevision_danger`, `gold.ml_departement_jour` | `sql/recommandations.sql` |
| `bi.reco_cible` | `bi.feu`, `bi.reco_jour_risque`, `gold.ml_departement_jour` | `sql/recommandations.sql` |
| `bi.reco_commune` | `bi.commune` | `sql/recommandations.sql` |
| `bi.reco_comparaison` | `bi.feu`, `bi.reco_interface`, `bi.reco_jour_risque`, `bi.reco_littoral`, `bi.reco_risque_meteo`, `gold.ml_departement_jour` | `sql/recommandations.sql` |
| `bi.reco_cout_annee` | `bi.feu`, `bi.sdis_finances` | `sql/recommandations.sql` |
| `bi.reco_cout_reference` |  | `sql/recommandations.sql` |
| `bi.reco_heure` | `bi.feu` | `sql/recommandations.sql` |
| `bi.reco_interface` | `bi.feu`, `bi.reco_commune` | `sql/recommandations.sql` |
| `bi.reco_jour_risque` | `gold.ml_departement_jour` | `sql/recommandations.sql` |
| `bi.reco_littoral` | `bi.feu`, `bi.reco_commune` | `sql/recommandations.sql` |
| `bi.reco_mois` | `bi.feu` | `sql/recommandations.sql` |
| `bi.reco_plafond` | `bi.feu` | `sql/recommandations.sql` |
| `bi.reco_risque_meteo` | `gold.ml_departement_jour` | `sql/recommandations.sql` |
| `bi.sdis_activite` | `gold.dim_departement`, `gold.fait_activite_sdis` | `sql/kpi_powerbi.sql` |
| `bi.sdis_finances` | `gold.dim_agregat_financier`, `gold.dim_departement`, `gold.fait_finances_sdis` | `sql/kpi_powerbi.sql` |
| `bi.zone_prioritaire` | `gold.dim_commune`, `gold.dim_date`, `gold.fait_incendie` | `sql/kpi_powerbi.sql` |

## Des fichiers aux sources

| Table bronze | Fichier(s) | Source (fiche) |
|---|---|---|
| `bronze.bdiff_incendies` | `data/incendies.csv` | BDIFF ([fiche](sources/fiche-bdiff.md)) |
| `bronze.mdf_niveaux` | `data/meteo_foret_france.csv` | Météo des forêts ([fiche](sources/fiche-meteo-des-forets.md)) |
| `bronze.geo_communes` | `data/communes_na.csv` | geo.api.gouv.fr ([fiche](sources/fiche-geo-api-gouv.md)) |
| `bronze.insee_mvt_communes` | `data/referentiels/insee_mvt_communes_na.csv` | COG INSEE ([fiche](sources/fiche-cog-insee.md)) |
| `bronze.openmeteo_quotidien` | `data/meteo_quotidienne/*.csv` | Open-Meteo, ERA5 ([fiche](sources/fiche-open-meteo.md)) |
| `bronze.firms_detections` | `data/firms/*.csv` | NASA FIRMS ([fiche](sources/fiche-firms.md)) |
| `bronze.sdis_interventions` | `data/interventions/interventions*.csv` | DGSCGC ([fiche](sources/fiche-dgscgc-interventions.md)) |
| `bronze.sdis_comptes` | `data/comptes_sdis/comptes_sdis_*.csv` | OFGL ([fiche](sources/fiche-ofgl-comptes-sdis.md)) |
| `bronze.bdtopo_casernes` | `data/referentiels/casernes_bdtopo.csv` | IGN BD TOPO ([fiche](sources/fiche-bdtopo-casernes.md)) |
