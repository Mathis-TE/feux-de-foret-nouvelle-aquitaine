# Généalogie des données : des fichiers bruts au rapport Power BI

_Rapport rédigé le 9/12/2026. Tous les volumes cités ont été mesurés en rejouant `pipeline/pipeline_medaillon.py` le 9/12/2026 sur les fichiers `data/` du dépôt, dans l'état où ils sont sur le poste de Mathis. Quand un chiffre vient d'un autre document, ce document est cité. Les mots techniques renvoient au [glossaire](glossaire.md) ; les décisions numérotées Dxxx au [journal des décisions](journal-decisions.md)._

## Sommaire

1. [En bref](#1-en-bref)
2. [Comment se lit ce rapport](#2-comment-se-lit-ce-rapport)
3. [Étape 0 : des producteurs aux fichiers de `data/`](#3-étape-0--des-producteurs-aux-fichiers-de-data)
4. [Étape 1 : bronze, la copie fidèle](#4-étape-1--bronze-la-copie-fidèle)
5. [Étape 2 : silver, le nettoyage](#5-étape-2--silver-le-nettoyage)
6. [Étape 3 : gold, le modèle en étoile](#6-étape-3--gold-le-modèle-en-étoile)
7. [Étape 4 : bi, les vues préparées pour Power BI](#7-étape-4--bi-les-vues-préparées-pour-power-bi)
8. [Étape 5 : le modèle Power BI](#8-étape-5--le-modèle-power-bi)
9. [Suivre un chiffre de bout en bout](#9-suivre-un-chiffre-de-bout-en-bout)
10. [Tableau récapitulatif des volumes](#10-tableau-récapitulatif-des-volumes)
11. [Anomalies et limites relevées en écrivant ce rapport](#11-anomalies-et-limites-relevées-en-écrivant-ce-rapport)
12. [Comment vérifier ce rapport](#12-comment-vérifier-ce-rapport)

---

## 1. En bref

Les données du projet traversent six étapes. Chaque étape lit uniquement la précédente, ce qui permet de remonter n'importe quel chiffre du rapport Power BI jusqu'à la ligne du fichier d'origine.

| Étape | Où | Ce qui se passe | Volume |
|---|---|---|---|
| 0. Acquisition | sites des producteurs → `data/` | téléchargement (script ou export manuel), journal des téléchargements | 9 sources, 49 fichiers CSV lus par le pipeline |
| 1. Bronze | schéma `bronze` | copie fidèle, tout en texte, avec l'origine de chaque ligne | 9 tables, 295 489 lignes |
| 2. Silver | schéma `silver` | types, unités, codes harmonisés, doublons retirés, historique des communes, contrôles qualité | 11 tables |
| 3. Gold | schéma `gold` | modèle en étoile : 8 dimensions, 6 tables de faits, 1 table d'apprentissage, 4 tests | 16 tables + 1 vue de tests |
| 4. BI | schéma `bi` | 41 vues qui calculent les indicateurs, une vue par tableau du rapport | 41 vues |
| 5. Power BI | `powerbi/feux de forêt.pbip` | import de 35 vues `bi` et de `gold.v_tests`, 6 relations, 36 mesures DAX | 36 tables importées |

Le tout est rejoué par une seule commande, `python pipeline/pipeline_medaillon.py`, en une minute environ (durée citée par [compte-rendu-travaux.md](compte-rendu-travaux.md)). Chaque exécution reconstruit bronze, silver, gold et bi à l'identique : c'est l'**idempotence** (glossaire). Seul le journal `meta.journal_chargement` s'allonge d'une ligne par source.

Les quatre tests de l'étoile passent ou alertent comme prévu : T1, T2, T3 à 0 défaut ; T4 à 11 défauts, qui est une alerte connue (D011, voir § 6.5).

---

## 2. Comment se lit ce rapport

Le projet suit une **architecture médaillon** (glossaire) : trois étages de rangement, du plus brut au plus prêt à l'emploi.

- **Bronze** (« raw » dans le cours) : les fichiers tels que reçus, sans rien corriger.
- **Silver** (« staging ») : les mêmes données, nettoyées et rendues comparables.
- **Gold** (« marts ») : un **schéma en étoile** (glossaire) : des tables de **faits** (un feu, un jour de météo…) reliées à des **dimensions** (la date, la commune, le département…).
- Un quatrième étage, **bi**, contient des **vues** (glossaire) : des requêtes enregistrées que Power BI lit comme des tables.

Le dessin complet des liens entre tables est dans [lignage.md](lignage.md), généré automatiquement à partir du code SQL par `pipeline/generer_docs.py`. Ce rapport-ci explique en mots **pourquoi** et **comment** chaque lien transforme la donnée.

Les fichiers de code concernés, dans l'ordre d'exécution :

| Ordre | Fichier | Rôle |
|---|---|---|
| 1 | `pipeline/pipeline_medaillon.py`, fonction `bronze()` | lecture des CSV et chargement en bronze |
| 2 | `sql/silver.sql` | couche silver et contrôles qualité |
| 3 | `sql/gold_schema.sql` | création des tables gold (colonnes, clés, contraintes) |
| 4 | `sql/gold_alimentation.sql` | remplissage des tables gold |
| 5 | `sql/tests.sql` | vue `gold.v_tests` (tests T1 à T4) |
| 6 | `sql/kpi_powerbi.sql` | vues bi de base (feux, communes, jours, KPI des seuils, météo, SDIS) |
| 7 | `sql/recherche.sql` | vues bi des questions de recherche (`bi.qr_*`) |
| 8 | `sql/recommandations.sql` | vues bi des recommandations (`bi.reco_*`) |
| 9 | `sql/kpi_bruit.sql` | vues bi du bruit des indicateurs et des objectifs SMART |
| 10 | `sql/territoires.sql` | vues bi de comparaison des territoires (Nouvelle-Aquitaine, France) |

---

## 3. Étape 0 : des producteurs aux fichiers de `data/`

Le pipeline ne va jamais sur Internet. Il lit seulement des fichiers déjà présents dans `data/`. Les sources accessibles par **API** (glossaire) sont téléchargées une seule fois par `pipeline/telecharger_sources.py`, qui inscrit chaque fichier écrit dans `data/_journal_telechargements.csv` (source, fichier, date, nombre de lignes, empreinte SHA-256). Les autres sont des exports faits à la main depuis le site du producteur. Les liens, licences et limites de chaque source sont détaillés dans [sources.md](sources.md) et dans les fiches de `docs/sources/`.

| # | Source (producteur) | Comment le fichier a été obtenu | Fichier(s) lu(s) par le pipeline | Lignes |
|---|---|---|---|---:|
| 1 | BDIFF, feux de forêt (ministère de l'Agriculture, IGN) | deux exports manuels du site, France entière, « type de feu : F » : 2006-2016 (28 251 feux annoncés par l'export) et 2017-2025 (24 560). Les deux fichiers commencent par 3 lignes d'en-tête descriptif. Ils ont été mis bout à bout dans `data/incendies.csv`, sans ces lignes. | `incendies.csv` | 52 811 |
| 2 | Météo des forêts (Météo-France) | `telecharger_sources.py --sources mdf` : une archive compressée par saison (`data/brut/meteo_des_forets/*.csv.gz`), réunies en un fichier France entière | `meteo_foret_france.csv` | 35 616 |
| 3 | Communes (geo.api.gouv.fr) | `telecharger_sources.py --sources communes` : code, nom, centre, surface, population des 12 départements de Nouvelle-Aquitaine | `communes_na.csv` | 4 293 |
| 4 | Mouvements de communes, COG 2026 (INSEE) | fichier national téléchargé depuis insee.fr, filtré sur la Nouvelle-Aquitaine ([fiche](sources/fiche-cog-insee.md)) | `referentiels/insee_mvt_communes_na.csv` | 344 |
| 5 | Open-Meteo, réanalyse ERA5 | `telecharger_sources.py --sources openmeteo` : un point par département (centre moyen de ses communes), un jour par ligne, 2006-2025 | `meteo_quotidienne/<dep>.csv` (12 fichiers) | 87 660 |
| 6 | NASA FIRMS, capteur VIIRS | `telecharger_sources.py --sources firms` : rectangle -1,8° / 42,75° / 2,65° / 47,2° (ouest, sud, est, nord), par tranches de 5 jours | `firms/VIIRS_SNPP_SP_<année>.csv` (14 fichiers, 2012-2025) | 28 371 |
| 7 | Interventions des SIS (DGSCGC) | un fichier annuel par année publiée ([fiche](sources/fiche-dgscgc-interventions.md)) | `interventions/interventions<année>.csv` (17 fichiers, 2008-2024) | 1 677 |
| 8 | Comptes des SDIS (OFGL) | export 2012-2025 ([fiche](sources/fiche-ofgl-comptes-sdis.md)) | `comptes_sdis/comptes_sdis_2012_2025.csv` | 84 420 |
| 9 | Casernes de pompiers, BD TOPO (IGN) | service WFS de la Géoplateforme, filtre « Caserne de pompiers », départements 17, 24, 33, 40, 47, réduit au centre de chaque emprise ([fiche](sources/fiche-bdtopo-casernes.md)) | `referentiels/casernes_bdtopo.csv` | 297 |

Le fichier `data/meteo_foret_na.csv` (extrait Nouvelle-Aquitaine de la Météo des forêts, 4 452 lignes selon le journal des téléchargements) n'est pas lu par le pipeline : il sert au notebook.

Contrôle fait pour ce rapport : 28 251 + 24 560 = 52 811, soit exactement le nombre de lignes de `data/incendies.csv`. La concaténation des deux exports BDIFF n'a donc ni perdu ni ajouté de feu.

---

## 4. Étape 1 : bronze, la copie fidèle

**Code :** fonction `bronze()` de `pipeline/pipeline_medaillon.py`.

**Principe.** On recopie chaque fichier dans une table, sans rien interpréter. Toutes les colonnes sont stockées en texte : une date mal écrite ou un nombre avec un séparateur bizarre arrive tel quel, et l'erreur sera traitée (et comptée) en silver, pas cachée au chargement.

**Ce que fait le code, pour chaque source :**

1. Il cherche les fichiers avec le motif de la source (par exemple `meteo_quotidienne/*.csv`), avec le bon séparateur (`;` ou `,`) et le bon encodage (UTF-8, ou Latin-1 pour les interventions).
2. Il réunit les colonnes de tous les fichiers d'une même source. C'est nécessaire pour les interventions : les fichiers 2010 à 2013 ont 16 colonnes, les autres années 70 (commentaire du code). Une colonne absente d'un fichier reste vide pour ses lignes.
3. Il ignore les lignes entièrement vides et remplace les cellules vides par une valeur nulle.
4. Il ajoute quatre colonnes de **provenance** à chaque ligne : `_fichier_source` (le chemin du fichier), `_ligne` (le numéro de ligne dans ce fichier), `_lot` (un identifiant unique de l'exécution) et `_ingere_le` (l'heure du chargement). Grâce à elles, n'importe quelle ligne de l'entrepôt peut être retrouvée dans son fichier d'origine.
5. Il inscrit dans `meta.journal_chargement` le nombre de fichiers et de lignes chargés pour la source.

Le schéma `bronze` est effacé puis recréé à chaque exécution. Seul le schéma `meta` est conservé d'une exécution à l'autre.

| Table bronze | Fichiers | Lignes |
|---|---:|---:|
| `bronze.bdiff_incendies` | 1 | 52 811 |
| `bronze.mdf_niveaux` | 1 | 35 616 |
| `bronze.geo_communes` | 1 | 4 293 |
| `bronze.insee_mvt_communes` | 1 | 344 |
| `bronze.openmeteo_quotidien` | 12 | 87 660 |
| `bronze.firms_detections` | 14 | 28 371 |
| `bronze.sdis_interventions` | 17 | 1 677 |
| `bronze.sdis_comptes` | 1 | 84 420 |
| `bronze.bdtopo_casernes` | 1 | 297 |
| **Total** | **49** | **295 489** |

Chaque nombre de lignes bronze est égal au nombre de lignes du fichier, en-tête retiré : rien n'est perdu à cette étape.

---

## 5. Étape 2 : silver, le nettoyage

**Code :** `sql/silver.sql`.

**Principe.** Silver garde toutes les informations utiles, mais rendues propres et comparables : bons types (date, nombre), unités communes (hectares), codes écrits de la même façon (département sur 2 caractères, commune sur 5), **dédoublonnage** (glossaire). Silver garde aussi des champs qui ne serviront pas en gold, pour pouvoir y revenir sans recharger les fichiers. Les champs sensibles y restent, mais ne montent jamais en gold (§ 5.1).

### 5.1 Feux : `bronze.bdiff_incendies` → `silver.incendie` (52 811 → 52 811)

- **Identifiant.** Un feu est identifié par son année et son numéro BDIFF ; `incendie_id` vaut « année-numéro » (par exemple `2006-1680`). S'il existait deux lignes pour le même feu, seule la plus récente serait gardée. Il n'y en a aucune : 52 811 couples (année, numéro) distincts pour 52 811 lignes.
- **Codes.** Département complété à 2 caractères, code INSEE de la commune à 5 (`lpad`), pour que « 1 » et « 01 » ne fassent qu'un.
- **Date.** La date de première alerte devient un horodatage (`alerte_ts`) et une date (`date_alerte`). C'est elle qui date le feu (D001).
- **Surfaces.** Converties de m² en hectares (division par 10 000, D005). La BDIFF a changé de nomenclature des surfaces en 2023 : les anciennes et les nouvelles colonnes sont regroupées en deux familles comparables (`surface_autre_naturelle_ha`, `surface_agri_artif_ha`), et la colonne `nomenclature_surfaces` indique de quelle version vient chaque feu.
- **Cause.** Une cause vide devient « Inconnue », sans jamais être devinée (D006). 25 620 feux sur 52 811 sont dans ce cas.
- **Champs sensibles.** Décès et bâtiments détruits sont gardés en silver mais **jamais** copiés en gold (D007, [minimisation.md](minimisation.md)).
- **Provenance.** `_fichier_source`, `_ligne` et `_ingere_le` sont conservés.

### 5.2 Météo des forêts : `bronze.mdf_niveaux` → `silver.danger_mdf` (35 616 → 71 232)

- Une ligne du fichier est une **émission** : Météo-France publie, en fin d'après-midi, le niveau de danger pour le lendemain (J+1) et le surlendemain (J+2).
- Silver « déplie » chaque émission en deux lignes : une pour J+1, une pour J+2, chacune avec sa **date cible** (le jour concerné). D'où 35 616 × 2 = 71 232 lignes. C'est ce décalage qui permet de comparer un feu au niveau **annoncé la veille** (D002).
- Le code département est harmonisé (« 1 » et « 01 »). En cas de deux émissions le même jour pour un département, la dernière ligne du fichier est gardée.
- Couverture mesurée : dates cibles J+1 du 4/06/2024 au 6/10/2026, 96 départements.

### 5.3 Communes : `bronze.geo_communes` → `silver.commune` (4 293 → 4 293)

Référentiel des communes **d'aujourd'hui** des 12 départements de Nouvelle-Aquitaine : code INSEE, nom, département, centre (latitude, longitude), surface en hectares, population. Une ligne par code INSEE.

### 5.4 Historique des communes : `bronze.insee_mvt_communes` → `silver.mouvement_commune` (344) → `silver.commune_version` (4 637)

C'est l'étape la plus délicate, parce que les communes changent : entre 2006 et 2026, des communes ont fusionné ou changé de nom. Un feu de 2006 à Marcillac (33267) a eu lieu sur une commune qui n'existe plus depuis le 1/01/2019 : elle fait aujourd'hui partie de Val-de-Livenne (33380).

1. `silver.mouvement_commune` type les 344 mouvements de l'INSEE : 317 fusions-associations, 24 changements de nom, 3 créations de communes nouvelles (types 32, 10 et 31 ; décompte mesuré, identique à la [fiche COG](sources/fiche-cog-insee.md)).
2. `silver.commune_version` construit une **version de commune** (glossaire) pour chaque période de validité :
   - chaque mouvement **clôt** la version « avant » la veille de sa date d'effet (344 versions closes) ;
   - les 4 293 communes du référentiel courant sont les versions **en vigueur** (date de fin vide) ;
   - la date de début d'une version est le lendemain de la fin de la version précédente du même code, ou le 1/01/1943 par défaut ;
   - pour chaque code disparu, le code remonte la **chaîne des fusions** jusqu'à une commune qui existe aujourd'hui (`code_insee_actuel`), avec une profondeur maximale de 10.

Résultat : 4 637 versions (4 293 en vigueur + 344 closes), pour 4 507 codes INSEE distincts. C'est la base de la **dimension historisée SCD2** (glossaire, D010).

### 5.5 Météo quotidienne : `bronze.openmeteo_quotidien` → `silver.meteo_jour` (87 660 → 87 660)

Une ligne par département et par jour, du 1/01/2006 au 31/12/2025, pour les 12 départements (12 × 7 305 jours = 87 660). Les huit variables sont typées et renommées en français avec leur unité : température maximale et moyenne (°C), pluie (mm), vent et rafales maximaux (km/h), humidité minimale de l'air (%), **évapotranspiration** (mm, glossaire), humidité du sol (m³/m³).

### 5.6 Détections satellite : `bronze.firms_detections` → `silver.detection` (28 371 → 28 188)

- **Dédoublonnage.** Une détection est définie par le capteur, le satellite, la date, l'heure et la position. 183 lignes identiques sur ces cinq critères sont retirées.
- **Heure.** L'heure FIRMS (par exemple `37` pour 00 h 37, en temps universel) est remise au format heure.
- **Rattachement à une commune.** Chaque détection est rattachée à la commune d'aujourd'hui dont le centre est le plus proche, si ce centre est à 5 km ou moins. La distance est calculée « à plat » (1° de latitude ≈ 111,2 km, longitude corrigée par le cosinus de la latitude). 17 703 détections sont ainsi rattachées ; les 10 485 autres sont dans le rectangle de téléchargement mais à plus de 5 km de toute commune de Nouvelle-Aquitaine (le rectangle déborde sur les régions voisines, l'Espagne et l'océan). Elles restent dans la table, sans commune.
- Champs écartés (minimisation) : `scan`, `track`, `version`, `bright_ti5`.

### 5.7 Interventions des SIS : `bronze.sdis_interventions` → `silver.sdis_activite` (1 677 → 1 677)

- Les nombres sont écrits avec un séparateur de milliers illisible dans les fichiers (« 1?786 ») : le code ne garde que les chiffres.
- Les deux services qui ne sont pas des SDIS départementaux sont rattachés à leur département : marins-pompiers de Marseille (BMPM) → 13, pompiers de Paris (BSPP) → 75.
- Seuls trois comptages sont gardés : feux de végétation, incendies, total des interventions (D013). Les 396 lignes des fichiers 2010-2013 n'ont pas de feux de végétation : la valeur reste vide, pas zéro.

### 5.8 Comptes des SDIS : `bronze.sdis_comptes` → `silver.sdis_finances` (84 420 → 75 436)

On ne garde que le **budget principal** (`CBUDG = 1`) : les 8 984 lignes de budgets annexes sont écartées pour ne pas compter deux fois la même dépense. Les 63 agrégats de l'OFGL restent en silver ; le tri se fait en gold.

### 5.9 Casernes : `bronze.bdtopo_casernes` → `silver.caserne` (297 → 297)

Chaque caserne reçoit un numéro, son code commune est complété à 5 caractères, son département déduit des 2 premiers, et « en service » devient vrai/faux.

### 5.10 Contrôles qualité : `silver.controles_qualite`

Silver se termine par une table de 11 règles. Chaque règle compte les lignes en défaut. Résultat de l'exécution du 9/12 (identique à [rapport-qualite.md](rapport-qualite.md)) :

| Règle | Défauts | Sur |
|---|---:|---:|
| incendie : surface parcourue négative ou vide | 0 | 52 811 |
| incendie : surface forêt > surface parcourue | 0 | 52 811 |
| incendie : date d'alerte hors de l'année déclarée | 0 | 52 811 |
| incendie : cause inconnue | 25 620 | 52 811 |
| incendie NA : code INSEE absent du référentiel courant (rattrapé par l'historique) | 137 | 8 947 |
| mdf : niveau hors 1 à 4 | 0 | 71 232 |
| météo : humidité relative hors 0 à 100 | 0 | 87 660 |
| météo : pluie négative | 0 | 87 660 |
| firms : détection à plus de 5 km de toute commune de la région | 10 485 | 28 188 |
| caserne : type de centre non renseigné | 3 | 297 |
| sdis : feux de végétation non renseignés (fichiers 2010-2013) | 396 | 1 677 |

Les règles à 0 défaut confirment que le nettoyage n'a pas laissé passer de valeur impossible. Les autres sont des **limites des sources**, publiées avec les chiffres, pas des erreurs du pipeline.

---

## 6. Étape 3 : gold, le modèle en étoile

**Code :** `sql/gold_schema.sql` (structure) puis `sql/gold_alimentation.sql` (remplissage). Le dessin UML est dans [entrepot/04-modele-uml.md](entrepot/04-modele-uml.md) ; chaque colonne est décrite dans [dictionnaire-donnees.md](dictionnaire-donnees.md).

**Principe.** Gold ne garde que ce qui sert les questions (minimisation). Chaque table de faits a un **grain** précis (ce que représente une ligne) et pointe vers des dimensions partagées par **clés étrangères** (glossaire). Les contraintes de la base (niveau entre 1 et 4, surface positive, humidité entre 0 et 100…) refusent toute ligne incohérente.

### 6.1 Les bornes de période : `gold.periode` (1 ligne)

Aucune année n'est écrite en dur dans gold (D015) : les bornes sont lues dans les données.

| Borne | Valeur mesurée | Règle |
|---|---|---|
| Calendrier | 1/01/2006 → 31/12/2026 | de la première à la dernière date de toutes les sources, en années entières |
| BDIFF | 2006 → 2025 | première et dernière année de feux |
| Table d'apprentissage | 1/01/2006 → 31/12/2025 | jours couverts à la fois par la BDIFF et par la météo |
| Saisons comparables | 2024 → 2025 | années où existent à la fois la Météo des forêts (J+1) et la BDIFF |

La saison 2026 de la Météo des forêts est chargée, mais la BDIFF n'a pas encore 2026 : 2026 n'entre donc pas dans les saisons comparables.

### 6.2 Dimensions

| Table | Lignes | D'où viennent les lignes |
|---|---:|---|
| `dim_date` | 7 670 | un jour par ligne, du 1/01/2006 au 31/12/2026 (bornes de `gold.periode`), avec année, mois, jour de la semaine, week-end, saison feux (juin à septembre, D004) |
| `dim_departement` | 97 | union des codes département de la BDIFF, de la Météo des forêts et des deux sources SDIS ; nom pris dans la Météo des forêts, à défaut l'OFGL, à défaut la DGSCGC ; drapeau « Nouvelle-Aquitaine » pour les 12 départements de la région |
| `dim_commune` (SCD2) | 12 308 | 4 637 versions de Nouvelle-Aquitaine venues de `silver.commune_version` (origine COG) + 7 671 communes hors région citées par la BDIFF, en une version unique sans historique (origine BDIFF). Clé de substitution `commune_sk` ; centre, surface et population copiés sur la version en vigueur |
| `dim_caserne` | 297 | `silver.caserne`, départements connus de `dim_departement` (17 : 72, 24 : 43, 33 : 74, 40 : 60, 47 : 48) |
| `dim_cause` | 6 | les 6 causes distinctes de la BDIFF, classées en familles Naturelle / Humaine / Inconnue |
| `dim_niveau_danger` | 4 | écrite dans le code : 1 Faible (vert), 2 Modéré (jaune), 3 Élevé (orange), 4 Très élevé (rouge) |
| `dim_agregat_financier` | 9 | écrite dans le code : les 9 agrégats OFGL utiles à la question des moyens du SDIS (D013), chacun dans une famille Dépenses / Personnel / Équipement / Recettes |

### 6.3 Faits

| Table | Grain (une ligne =) | Lignes | Transformation depuis silver |
|---|---|---:|---|
| `fait_incendie` | un feu | 52 811 | date → `date_id` (AAAAMMJJ) ; cause → `cause_id` ; commune → **version de la commune en vigueur le jour de l'alerte** (§ 6.5) ; champs sensibles et surfaces détaillées non copiés |
| `fait_prevision_danger` | un département × un jour cible × une échéance | 71 232 | copie de `silver.danger_mdf`, dates converties en `date_id` |
| `fait_meteo_jour` | un département × un jour | 87 660 | copie de `silver.meteo_jour` |
| `fait_detection_satellite` | une détection | 28 188 | commune → version en vigueur ; **rapprochement avec un feu BDIFF** : même commune d'aujourd'hui, alerte entre la veille et le lendemain de la détection, le plus grand feu en cas de choix. 982 détections sont ainsi rapprochées d'un feu |
| `fait_activite_sdis` | un service × une année | 1 677 | copie de `silver.sdis_activite` |
| `fait_finances_sdis` | un SDIS × une année × un agrégat | 11 671 | seuls les 9 agrégats retenus (12 152 lignes silver), puis somme par année, département et agrégat |

### 6.4 Table d'apprentissage : `gold.ml_departement_jour` (87 660)

Une ligne = un département de Nouvelle-Aquitaine × un jour de la période d'apprentissage (12 × 7 305), **jours sans feu compris** : c'est ce qui permet de comparer les jours avec et sans feu. Elle est construite ainsi :

1. une grille de tous les jours × les 12 départements ;
2. la météo du jour (`fait_meteo_jour`) ;
3. le nombre de feux et la surface brûlée ce jour-là dans le département (`fait_incendie`) ; 0 s'il n'y en a pas ;
4. le niveau de danger annoncé la veille (`fait_prevision_danger`, échéance J+1), vide hors saison de publication ;
5. des cumuls glissants : pluie sur 7 et 30 jours, température maximale moyenne sur 7 jours, évapotranspiration sur 30 jours, **bilan hydrique** sur 30 jours (pluie moins évapotranspiration, glossaire), **jours sans pluie** consécutifs (glossaire ; un jour « avec pluie » = au moins 1 mm) ;
6. la cible `feu_lendemain` : y a-t-il eu un feu le lendemain dans le département ?

Correction finale : la BDIFF n'a aucun feu pour les Pyrénées-Atlantiques (64) en 2010 et 2011 ([sources.md](sources.md)). Pour ne pas faire croire à deux années sans feu, les 730 jours concernés ont un nombre de feux **vide** (inconnu), pas zéro.

### 6.5 Le rattachement d'un feu à sa commune « à date »

C'est l'étape qui garantit qu'aucun feu n'est perdu ni compté deux fois quand les communes changent.

1. Pour chaque feu, on cherche la version de sa commune (même code INSEE) en vigueur le jour de l'alerte. Exemple mesuré : le feu `2006-1680`, alerté le 30/07/2006 à Marcillac (33267), pointe vers la version « Marcillac, du 1/01/1943 au 31/12/2018 ». Cette version indique que le territoire fait aujourd'hui partie de Val-de-Livenne (33380).
2. Si aucune version ne couvre la date (11 feux : code d'une commune déjà fusionnée à la date du feu, retard de mise à jour dans la BDIFF), le feu est rattaché à la version la plus proche du même code et inscrit dans `gold.rejet_rattachement_commune` (D011). Le test T4 le signale.
3. Pour les cartes et les classements, les feux sont ensuite **regroupés sur la commune d'aujourd'hui** (`code_insee_actuel`, D014). En Nouvelle-Aquitaine, 137 feux sont dans ce cas (code d'une commune fusionnée depuis).

### 6.6 Les tests : `gold.v_tests`

| Test | Vérifie | Défauts | Si défaut |
|---|---|---:|---|
| T1 | les versions d'une même commune ne se chevauchent pas et ne laissent pas de trou | 0 | bloquer |
| T2 | une seule version en vigueur par commune actuelle | 0 | bloquer |
| T3 | `fait_incendie` a le même nombre de feux et la même surface totale que le brut BDIFF (**non-perte**) | 0 | bloquer |
| T4 | la version rattachée couvre bien la date d'alerte | 11 | alerter |

Le test T3 est la preuve centrale de la généalogie : entre le fichier BDIFF et la table de faits, aucun feu et aucun hectare n'a été perdu. En Gironde par exemple, 3 555 feux et 35 455,6 ha dans le brut, 3 555 feux et 35 455,6 ha dans `fait_incendie`.

---

## 7. Étape 4 : bi, les vues préparées pour Power BI

**Principe.** Power BI ne lit jamais directement les tables gold : il lit 41 **vues** du schéma `bi`. Chaque vue fait les jointures et les calculs une fois pour toutes, en SQL, là où on peut les relire et les tester. Une vue n'est pas une copie : elle se recalcule à chaque lecture, donc elle reste toujours alignée sur gold. Le tableau complet « vue → tables lues » est dans [lignage.md](lignage.md).

### 7.1 Vues de base (`sql/kpi_powerbi.sql`)

| Vue | Lignes | Ce qu'elle fait |
|---|---:|---|
| `bi.feu` | 52 811 | un feu par ligne, avec tout ce qu'il faut pour filtrer : date, heure, département, commune à date et commune actuelle, zone prioritaire, cause et famille, surface et classe de taille (< 1 ha… ≥ 1 000 ha), niveau annoncé la veille et « dans la fenêtre de publication » |
| `bi.zone_prioritaire` | 534 | communes de Gironde classées par densité de départs 2006-2020, ajoutées jusqu'à couvrir 20 % de la surface du département : 62 communes en zone. Période de définition volontairement fixe, avant la période évaluée (atelier KPI) |
| `bi.commune` | 4 293 | communes actuelles de Nouvelle-Aquitaine avec centre, surface, population et drapeau zone prioritaire (carte D1) |
| `bi.jour_departement` | 87 660 | la table d'apprentissage lisible : météo, feux, niveau annoncé, classes de jours sans pluie |
| `bi.kpi_seuil` | 72 | par département, saison comparable et seuil (2, 3, 4) : jours publiés, jours de dispositif, jours sans départ, départs couverts |
| `bi.kpi_options` | 6 | Gironde, options A / B / C × saisons 2024 et 2025 : départs couverts, jours-dispositif équivalents, jours déclenchés sans départ |
| `bi.meteo_decile`, `bi.meteo_correlation`, `bi.meteo_regime`, `bi.pluie_taille` | 40, 8, 2, 47 | liens entre météo et feux (corrélations, pas des causes) |
| `bi.concentration_zone` | 2 | part de la surface et part des feux de la zone prioritaire |
| `bi.sdis_activite`, `bi.sdis_finances` | 1 677, 11 671 | activité et budget des SDIS, avec le nom du département |
| `bi.detection` | 28 188 | détections satellite avec leur commune actuelle et « rapprochée d'un feu BDIFF » |

### 7.2 Questions de recherche (`sql/recherche.sql`)

`bi.qr_taille_departement` (12), `bi.qr_taille_meteo` (12), `bi.qr_causes_periode` (4), `bi.qr_commune_caserne` (534), `bi.qr_distance_caserne` (4), `bi.qr_jours_secs_annee` (20), `bi.qr_zone_elargie` (534). Elles mesurent l'état des lieux de chaque question de [questions-recherche.md](questions-recherche.md). Exemple de transformation : `bi.qr_commune_caserne` calcule, pour chaque commune de Gironde, la distance en ligne droite entre son centre et la caserne en service la plus proche (même formule que le rattachement FIRMS, D017).

### 7.3 Recommandations (`sql/recommandations.sql`)

13 vues `bi.reco_*` (de 2 à 534 lignes) : feux par heure et par mois, densité d'habitants (approximation du débroussaillement), littoral (approximation du tourisme), coûts de reboisement comparés aux dépenses du SDIS 33, jours très secs (humidité minimale sous 35 %, D019), plafonds de surface, comparaisons. `bi.reco_cout_reference` (6 lignes) est la seule vue qui ne lit aucune table : elle contient les coûts publiés, écrits dans le code avec leur source (document et page).

### 7.4 Bruit des indicateurs et objectifs (`sql/kpi_bruit.sql`)

`bi.kpi_serie` (20 : séries annuelles des indicateurs), `bi.kpi_bruit` (10 : moyenne, écart-type, bornes, tendance), `bi.kpi_i5_cinq_ans` (16 : indicateur I5 sur 5 ans glissants), `bi.objectif` (5 : objectifs SMART, situation de référence mesurée et cible).

### 7.5 Comparaison des territoires (`sql/territoires.sql`, ajouté le 10/12)

`bi.territoire_departement` (13 : les 12 départements de Nouvelle-Aquitaine et la région entière ; feux et hectares par an et pour 100 km², part des hectares de 2022, cause connue, jours très secs, dépenses du SDIS par habitant), `bi.territoire_france` (93 : départements de métropole classés par hectares brûlés, avec et sans 2022 ; le code « 97 » est exclu, voir section 11), `bi.territoire_annee` (60 : feux et hectares par an pour la Gironde, les Landes et les autres départements de la région). Surfaces : somme des communes (`bi.commune`) ; années : `gold.periode`.

---

## 8. Étape 5 : le modèle Power BI

**Fichiers :** `powerbi/feux de forêt.pbip` ; modèle dans `powerbi/feux de forêt.SemanticModel/definition/`.

- **Connexion.** Chaque table du modèle est une requête Power Query `PostgreSQL.Database("localhost:5433", "feux")` qui lit **une vue** `bi` (ou `gold.v_tests`). Le port 5433 est celui publié par le conteneur Docker du projet (README).
- **Mode import.** Power BI copie le résultat des vues dans le fichier au moment de l'actualisation. Pour voir de nouvelles données, il faut relancer le pipeline **puis** actualiser le rapport.
- **Tables importées : 36.** 35 vues `bi` et `gold.v_tests`. Six vues ne sont pas importées : elles servent d'étape intermédiaire à d'autres vues ou sont lues par le dossier KPI (`kpi/`) : `bi.qr_commune_caserne`, `bi.qr_zone_elargie`, `bi.reco_commune`, `bi.kpi_serie`, `bi.kpi_bruit`, `bi.kpi_i5_cinq_ans`.
- **Relations : 6.** `bi feu`, `bi detection` et `bi zone_prioritaire` sont reliées à `bi commune` par `code_insee_actuel` ; `bi feu`, `bi detection` et `bi jour_departement` ont chacune une table de dates créée automatiquement par Power BI.
- **Mesures DAX : 36** (glossaire « Mesure (DAX) »), réparties dans 10 tables, dont 14 dans `bi kpi_options` et 8 dans `bi feu`. Elles font seulement des sommes, des comptes et des rapports sur les colonnes déjà calculées en SQL.

---

## 9. Suivre un chiffre de bout en bout

### 9.1 « 3 555 feux en Gironde, 35 455,6 ha »

| Étape | Où | Valeur |
|---|---|---|
| Fichier | `data/incendies.csv`, colonne `Département` = 33 | 3 555 lignes |
| Bronze | `bronze.bdiff_incendies` | 3 555 lignes, 35 455,6 ha (m² ÷ 10 000) |
| Silver | `silver.incendie` (`code_dep` = '33') | 3 555 |
| Gold | `gold.fait_incendie` (`code_dep` = '33') | 3 555 feux, 35 455,6 ha (test T3 : 0 écart) |
| BI | `bi.feu` (`code_dep` = '33') | 3 555 |
| Power BI | table `bi feu`, filtre département = Gironde | 3 555 |

Sur ces 3 555 feux, 128 ont eu lieu un jour où un niveau de danger avait été publié la veille (colonne `dans_fenetre_publication` de `bi.feu`).

### 9.2 Un feu sur une commune disparue

Feu `2006-1680`, Marcillac, 30/07/2006 : ligne du fichier → `bronze.bdiff_incendies` (avec `_fichier_source` = `data/incendies.csv` et son numéro de ligne) → `silver.incendie` (code 33267) → `gold.fait_incendie`, rattaché à la version « Marcillac 1943-2018 » de `gold.dim_commune` → `bi.feu`, où `commune_a_date` = Marcillac et `commune_actuelle` = Val-de-Livenne → compté sur Val-de-Livenne dans la carte Power BI.

### 9.3 Le niveau « annoncé la veille » d'un jour de feu

Ligne de `meteo_foret_france.csv` émise le jour J (date d'émission) → `bronze.mdf_niveaux` → `silver.danger_mdf`, dépliée en J+1 et J+2 avec leur date cible → `gold.fait_prevision_danger` (échéance 1) → joint au feu par département et date dans `bi.feu` (`niveau_annonce_veille`) et dans `gold.ml_departement_jour` (`niveau_mdf_j1`).

---

## 10. Tableau récapitulatif des volumes

| Source | Fichier(s) | Bronze | Silver | Gold | Vue bi principale |
|---|---|---:|---:|---:|---|
| BDIFF | `incendies.csv` | 52 811 | `incendie` 52 811 | `fait_incendie` 52 811 | `bi.feu` 52 811 |
| Météo des forêts | `meteo_foret_france.csv` | 35 616 | `danger_mdf` 71 232 | `fait_prevision_danger` 71 232 | `bi.kpi_seuil` 72, `bi.kpi_options` 6 |
| geo.api.gouv.fr | `communes_na.csv` | 4 293 | `commune` 4 293 | `dim_commune` (4 293 versions en vigueur) | `bi.commune` 4 293 |
| COG INSEE | `insee_mvt_communes_na.csv` | 344 | `mouvement_commune` 344 → `commune_version` 4 637 | `dim_commune` 12 308 (dont 7 671 hors région, origine BDIFF) | (via `bi.feu`) |
| Open-Meteo | `meteo_quotidienne/*.csv` | 87 660 | `meteo_jour` 87 660 | `fait_meteo_jour` 87 660 ; `ml_departement_jour` 87 660 | `bi.jour_departement` 87 660 |
| NASA FIRMS | `firms/*.csv` | 28 371 | `detection` 28 188 | `fait_detection_satellite` 28 188 | `bi.detection` 28 188 |
| DGSCGC | `interventions/*.csv` | 1 677 | `sdis_activite` 1 677 | `fait_activite_sdis` 1 677 | `bi.sdis_activite` 1 677 |
| OFGL | `comptes_sdis/*.csv` | 84 420 | `sdis_finances` 75 436 | `fait_finances_sdis` 11 671 | `bi.sdis_finances` 11 671 |
| BD TOPO | `casernes_bdtopo.csv` | 297 | `caserne` 297 | `dim_caserne` 297 | `bi.qr_distance_caserne` 4 |

Chaque écart entre deux colonnes est expliqué plus haut : dépliage J+1 / J+2 (§ 5.2), doublons FIRMS (§ 5.6), budgets annexes puis agrégats retenus et sommés (§ 5.8, § 6.3), versions historiques des communes (§ 5.4, § 6.2).

---

## 11. Anomalies et limites relevées en écrivant ce rapport

Les limites connues des sources sont dans [rapport-qualite.md](rapport-qualite.md), § 5. En rejouant le pipeline pour ce rapport, quatre points nouveaux sont apparus.

1. **Les départements d'outre-mer sont fusionnés en un seul code « 97 ».** Le code complète les codes département avec `lpad(code, 2, '0')`. Or `lpad` coupe aussi les codes trop longs : 971, 972, 973, 974 et 976 deviennent tous « 97 ». C'est le cas dans `silver.incendie` (1 378 feux), `silver.danger_mdf`, `silver.sdis_activite` et `silver.sdis_finances`. Dans `gold.dim_departement`, ce « 97 » porte le nom « Mayotte », et `gold.fait_finances_sdis` additionne les comptes de 6 SDIS d'outre-mer sur une même ligne. **Aucun effet sur la Gironde ni sur la Nouvelle-Aquitaine**, mais les totaux « France » des vues SDIS et BDIFF sont faux pour l'outre-mer. Correction simple : ne compléter que les codes d'un seul caractère (`CASE WHEN length(code) = 1 THEN '0' || code ELSE code END`).
2. **« 28 188 détections FIRMS en Nouvelle-Aquitaine » est inexact.** [sources.md](sources.md) et D012 le disent, mais 28 188 est le total après dédoublonnage dans le rectangle de téléchargement. Seules 17 703 détections sont à 5 km ou moins d'une commune de la région ; 10 485 sont hors région (contrôle silver). **Corrigé le 9/12** dans `sources.md`, D012, `reponses-questions.md`, le glossaire et `entrepot/02-architecture-medaillon.md`.
3. **Le compte rendu de travaux n'est plus à jour sur FIRMS.** [compte-rendu-travaux.md](compte-rendu-travaux.md) cite 11 188 détections et 4 886 hors région : ce sont les chiffres d'avant l'ajout des années 2018 à 2025. **Corrigé le 9/12.**
4. **Le lien entre les deux exports BDIFF et `data/incendies.csv` n'est fait par aucun script du dépôt actuel.** La concaténation a été vérifiée ici (28 251 + 24 560 = 52 811), mais elle n'est pas rejouable automatiquement. C'est le seul maillon de la généalogie qui dépend d'une manipulation à la main.

---

## 12. Comment vérifier ce rapport

1. Lancer la base et le pipeline (README) : `docker compose up -d --build` puis `docker compose exec python python pipeline/pipeline_medaillon.py`. Le script affiche les lignes bronze par source, les contrôles qualité, la volumétrie gold et les tests.
2. Retrouver l'origine d'une ligne : en bronze, `SELECT _fichier_source, _ligne FROM bronze.bdiff_incendies WHERE "Année" = '2006' AND "Numéro" = '1680';`
3. Compter les lignes d'une vue : `SELECT count(*) FROM bi.feu WHERE code_dep = '33';`
4. Régénérer le dessin du lignage, le dictionnaire et le rapport qualité : `python pipeline/generer_docs.py`.
