# Rapport de qualité des données

_Généré par `pipeline/generer_docs.py` le 2026-12-09. Ne pas modifier à la main : relancer le script._


Ce rapport rassemble les contrôles faits à chaque exécution du pipeline. Une règle de qualité est un test, avec un seuil et une action : **bloquer** (le pipeline s'arrête), **alerter** (le chiffre est publié avec sa limite) ou **tolérer** (limite connue, sans effet sur les décisions). Les limites des sources sont détaillées dans les [fiches des sources](sources/).

## 1. Volumes par couche

| Table bronze | Lignes reçues | Table silver correspondante | Lignes gardées |
|---|---:|---|---:|
| `bronze.bdiff_incendies` | 52 811 | `silver.incendie` | 52 811 |
| `bronze.mdf_niveaux` | 35 616 | `silver.danger_mdf` | 71 232 |
| `bronze.geo_communes` | 4 293 | `silver.commune` | 4 293 |
| `bronze.insee_mvt_communes` | 344 | `silver.mouvement_commune` | 344 |
| `bronze.openmeteo_quotidien` | 87 660 | `silver.meteo_jour` | 87 660 |
| `bronze.firms_detections` | 28 371 | `silver.detection` | 28 188 |
| `bronze.sdis_interventions` | 1 677 | `silver.sdis_activite` | 1 677 |
| `bronze.sdis_comptes` | 84 420 | `silver.sdis_finances` | 75 436 |
| `bronze.bdtopo_casernes` | 297 | `silver.caserne` | 297 |

Écarts attendus : la Météo des forêts a une ligne par jour avec deux échéances (J+1, J+2), dépliées en deux lignes en silver ; les comptes OFGL ne gardent que le budget principal et 9 agrégats (minimisation, D013) ; les détections FIRMS en double (même capteur, satellite, date, heure et position) sont retirées.

## 2. Contrôles de la couche silver (`silver.controles_qualite`)

| regle | nb_defauts | nb_total |
|---|---|---|
| caserne : type de centre non renseigné dans la BD TOPO | 3 | 297 |
| sdis : feux de végétation non renseignés (fichiers 2010-2013) | 396 | 1677 |
| firms : détection hors Nouvelle-Aquitaine (aucune commune à moins de 5 km) | 10485 | 28188 |
| mdf : niveau hors 1..4 | 0 | 71232 |
| incendie : surface parcourue négative ou vide | 0 | 52811 |
| incendie : cause inconnue | 25620 | 52811 |
| incendie NA : code INSEE absent du référentiel courant (fusions, rattrapées par l'historique) | 137 | 8947 |
| meteo : humidité relative hors 0..100 | 0 | 87660 |
| meteo : pluie négative | 0 | 87660 |
| incendie : date d'alerte hors de l'année déclarée | 0 | 52811 |
| incendie : surface forêt > surface parcourue | 0 | 52811 |

## 3. Tests de l'étoile gold (`gold.v_tests`)

| Test | Description | Défauts | Action si défaut |
|---|---|---:|---|
| T1_scd2_periodes | dim_commune : périodes sans chevauchement ni trou pour un même code INSEE | 0 | bloquer |
| T2_scd2_version_courante | dim_commune : exactement une version en vigueur par commune actuelle, au plus une par code | 0 | bloquer |
| T3_non_perte_incendies | fait_incendie : même nombre de feux et même surface totale que le brut BDIFF | 0 | bloquer |
| T4_rattachement_a_date | fait_incendie : la version de commune rattachée couvre la date d'alerte | 11 | alerter |

## 4. Remplissage des colonnes utilisées par les indicateurs (Gironde)

| Colonne | Lignes | Renseignées | Part |
|---|---:|---:|---:|
| feu : commune | 3 555 | 3 555 | 100.0 % |
| feu : date d'alerte | 3 555 | 3 555 | 100.0 % |
| feu : surface parcourue | 3 555 | 3 555 | 100.0 % |
| feu : cause connue (hors « Inconnue ») | 3 555 | 1 369 | 38.5 % |
| jour : humidité minimale | 7 305 | 7 305 | 100.0 % |
| jour : jours sans pluie | 7 305 | 7 305 | 100.0 % |
| jour : niveau Météo des forêts J+1 | 7 305 | 240 | 3.3 % |
| commune : centre (lat  lon) | 534 | 534 | 100.0 % |
| caserne : type de centre | 74 | 72 | 97.3 % |

Le niveau Météo des forêts n'existe que pendant la saison de publication (juin-septembre, depuis 2024) : son faible remplissage est attendu et ne bloque rien.

## 5. Limites connues, sans correction possible

| Limite | Effet sur les décisions | Traitement |
|---|---|---|
| 61,5 % des feux de Gironde sans cause connue (BDIFF) | Les conclusions sur les causes portent sur 4 feux sur 10 | Publié avec la part connue ; objectif O3 |
| 2024 : 29 feux seulement en Gironde (BDIFF) | Année sans doute incomplète | Signalée ; à confirmer par le SDIS 33 |
| Nomenclature des surfaces changée en 2023 (BDIFF) | Comparaison des surfaces par type de végétation | Seule la surface parcourue totale est utilisée |
| Un seul point météo par département (Open-Meteo) | Le vent local d'un feu n'est pas connu | Corrélations présentées comme telles |
| Météo des forêts : 2 saisons comparables (2024-2025) | Seuil « élevé » jugé sur 5 jours | Règle « jours très secs » en complément |
| Casernes : situation 2026 (BD TOPO) | Une caserne ouverte ou fermée entre 2006 et 2025 n'est pas vue | Liste figée au 8/12/2026 |
| Pas de donnée 2010-2013 pour les interventions (DGSCGC) | Série d'activité incomplète | Années laissées vides |
