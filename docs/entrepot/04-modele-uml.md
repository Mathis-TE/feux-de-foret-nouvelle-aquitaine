# 4. Modèle de la base de données (UML)

Le modèle est construit **à partir des données que l'on va exploiter**, et seulement d'elles. Chaque classe est alimentée par une des 8 sources retenues (indiquée en stéréotype). Chaque attribut correspond à un champ source précis et sert au moins une question atomique, ou un contrôle de qualité.

Deux niveaux :
1. **Diagramme de classes UML (conceptuel)** : les objets et leurs associations, indépendamment de la technique.
2. **Modèle physique gold (relationnel)** : le schéma en étoile créé par [`sql/gold_schema.sql`](../../sql/gold_schema.sql) et testé sur les données réelles.

## 4.0 Traçabilité : sources → modèle

| # | Source | Rôle | Fichier produit | Classe(s) UML | Table(s) gold |
|---|---|---|---|---|---|
| 1 | BDIFF | Cible | `data/incendies.csv` | `Incendie`, `Cause` | `fait_incendie`, `dim_cause` |
| 2 | Météo des forêts | Indice à évaluer | `data/meteo_foret_france.csv` | `PrevisionDanger`, `NiveauDanger` | `fait_prevision_danger`, `dim_niveau_danger` |
| 3 | geo.api.gouv.fr | Référentiel courant | `data/communes_na.csv` | `Commune`, `Departement` | `dim_commune` (version courante), `dim_departement` |
| 3b | INSEE COG (mouvements de communes) | Historique du territoire | `data/referentiels/insee_mvt_communes_na.csv` | `VersionCommune` | `dim_commune` (versions historiques, SCD2) |
| 4 | Open-Meteo (ERA5) | Variables explicatives | `data/meteo_quotidienne/<dep>.csv` | `ObservationMeteo` | `fait_meteo_jour` |
| 5 | NASA FIRMS | Détection satellite | `data/firms/*.csv` | `DetectionSatellite` | `fait_detection_satellite` |
| 6 | DGSCGC (statistiques des SDIS) | Activité des SDIS | `data/interventions/interventions*.csv` | `SDIS`, `ActiviteAnnuelle` | `fait_activite_sdis` |
| 7 | OFGL (comptes des SDIS) | Budget des SDIS | `data/comptes_sdis/comptes_sdis_*.csv` | `BudgetAnnuel`, `AgregatFinancier` | `fait_finances_sdis`, `dim_agregat_financier` |
| 8 | IGN BD TOPO (casernes de pompiers) | Distance des secours (QR3) | `data/referentiels/casernes_bdtopo.csv` | `Caserne` | `dim_caserne` |
| — | Calendrier (dérivé) | Axe temporel | — | `Jour` | `dim_date` |
| — | Bornes des sources (dérivé) | Période d'étude calculée (D015) | — | `PeriodeEtude` | `periode` |
| — | Contrôle de qualité (dérivé) | Feux sans version de commune à leur date | — | `RejetRattachementCommune` | `rejet_rattachement_commune` |
| — | Dérivée des sources 1, 2, 4 | Apprentissage | `data/dataset_modele.csv` | `JourDepartement` | `ml_departement_jour` |

## 4.1 Diagramme de classes UML (conceptuel)

```mermaid
classDiagram
    direction LR

    class Departement {
        <<geo.api>>
        +String codeDep
        +String nom
        +Boolean estNouvelleAquitaine
    }
    class Commune {
        <<geo.api>>
        +String codeInsee
        +String nom
        +Float lat
        +Float lon
        +Float surfaceHa
        +Integer population
    }
    class VersionCommune {
        <<INSEE COG>>
        +String codeInsee
        +String nom
        +Date dateDebut
        +Date dateFin
        +Boolean estCourante
        +String codeInseeActuel
    }
    class Jour {
        <<calendrier>>
        +Date date
        +Integer annee
        +Integer mois
        +Integer jour
        +Integer jourAnnee
        +Integer jourSemaine
        +Boolean estWeekEnd
        +Boolean saisonFeux
    }
    class Caserne {
        <<BD TOPO IGN>>
        +Integer caserneId
        +String codeInsee
        +String typeCentre
        +Boolean enService
        +Float lon
        +Float lat
    }
    class PeriodeEtude {
        <<dérivée>>
        +Date dateDebutCalendrier
        +Date dateFinCalendrier
        +Integer anneeDebutBdiff
        +Integer anneeFinBdiff
        +Date dateDebutMl
        +Date dateFinMl
        +Integer anneeDebutComparable
        +Integer anneeFinComparable
    }
    class RejetRattachementCommune {
        <<contrôle qualité>>
        +String incendieId
        +String codeInsee
        +String nomCommune
        +Date dateAlerte
    }
    class Incendie {
        <<BDIFF>>
        +String incendieId
        +DateTime alerte
        +Float surfaceParcourueHa
        +Float surfaceForetHa
        +String precisionSurfaces
        +Boolean donneePartielle
    }
    class Cause {
        <<BDIFF>>
        +String libelle
        +String famille
    }
    class PrevisionDanger {
        <<Météo des forêts>>
        +Date dateEmission
        +Integer echeanceJ
    }
    class NiveauDanger {
        <<enumeration>>
        1 FAIBLE
        2 MODERE
        3 ELEVE
        4 TRES_ELEVE
    }
    class ObservationMeteo {
        <<Open-Meteo>>
        +Float tmaxC
        +Float tmoyC
        +Float pluieMm
        +Float ventMaxKmh
        +Float rafaleMaxKmh
        +Float hrMinPct
        +Float etpMm
        +Float humiditeSolM3m3
    }
    class DetectionSatellite {
        <<FIRMS>>
        +String detectionId
        +DateTime acquisition
        +Float lat
        +Float lon
        +String capteur
        +String confiance
        +Float frpMw
        +String jourNuit
        +Integer typePoint
    }
    class SDIS {
        <<DGSCGC>>
        +String service
    }
    class ActiviteAnnuelle {
        <<DGSCGC>>
        +Integer annee
        +Integer nbFeuxVegetation
        +Integer nbIncendies
        +Integer nbInterventions
    }
    class BudgetAnnuel {
        <<OFGL>>
        +Integer annee
        +Decimal montantEur
        +Float montantEurParHab
    }
    class AgregatFinancier {
        <<OFGL>>
        +String libelle
        +String famille
    }
    class JourDepartement {
        <<dérivée>>
        +Integer nbFeux
        +Float surfaceBruleeHa
        +Boolean feu
        +Boolean feuLendemain
        +Integer niveauMdfJ1
        +Float pluie7jMm
        +Float pluie30jMm
        +Float tmaxMoy7jC
        +Float etp30jMm
        +Float bilanHydrique30jMm
        +Integer joursSansPluie
    }

    Departement "1" *-- "1..*" Commune : regroupe
    Commune "1" *-- "1..*" VersionCommune : historique
    VersionCommune "0..*" --> "1" Commune : fusionnée dans (codeInseeActuel)
    VersionCommune "1" -- "0..*" Incendie : lieu d'éclosion (à la date)
    VersionCommune "0..1" -- "0..*" DetectionSatellite : commune la plus proche (< 5 km)
    Jour "1" -- "0..*" DetectionSatellite : jour d'acquisition
    DetectionSatellite "0..*" --> "0..1" Incendie : correspond à (J±1)
    Departement "1" -- "1..*" SDIS : est couvert par
    SDIS "1" *-- "0..*" ActiviteAnnuelle : publie
    Departement "1" -- "0..*" BudgetAnnuel : budget du SDIS
    BudgetAnnuel "0..*" --> "1" AgregatFinancier : agrégat
    Jour "1" -- "0..*" Incendie : jour d'alerte
    Incendie "0..*" --> "1" Cause : a pour cause
    Departement "1" -- "0..*" PrevisionDanger : concerne
    Jour "1" -- "0..*" PrevisionDanger : jour cible
    Jour "1" -- "0..*" PrevisionDanger : jour d'émission
    Departement "1" -- "0..*" Caserne : compte
    Caserne ..> VersionCommune : située dans (codeInsee)
    RejetRattachementCommune ..> Incendie : feu sans version de commune à sa date
    PeriodeEtude ..> Jour : bornes du calendrier et des tables dérivées
    PrevisionDanger "0..*" --> "1" NiveauDanger : niveau
    Departement "1" -- "0..*" ObservationMeteo : relevée pour
    Jour "1" -- "0..*" ObservationMeteo : du jour
    Departement "1" -- "0..*" JourDepartement : concerne
    Jour "1" -- "0..*" JourDepartement : concerne
    Incendie ..> JourDepartement : compté dans
    ObservationMeteo ..> JourDepartement : cumulée dans
    PrevisionDanger ..> JourDepartement : niveau J+1
```


**Lecture du diagramme**
- **Les stéréotypes** (`«BDIFF»`, `«Open-Meteo»`…) indiquent la source qui alimente chaque classe. `«calendrier»` est une dimension générée ; `«dérivée»` est calculée à partir des autres classes.
- **Les jours sans feu sont représentés** : une commune peut n'avoir aucun incendie (`0..*`), et `JourDepartement` contient une ligne par département et par jour. C'est indispensable pour mesurer les fausses alertes de l'indice et pour entraîner un modèle.
- **Un feu a une seule commune d'éclosion et un seul jour d'alerte**, même s'il dure plusieurs jours. Il est rattaché à la **version de la commune en vigueur ce jour-là** (`VersionCommune`), qui sait vers quelle commune actuelle elle a été fusionnée.
- **Une détection satellite** est un point chaud vu par VIIRS ou MODIS. Elle est rattachée à la commune la plus proche (moins de 5 km) et, quand c'est possible, à un feu BDIFF de la même commune actuelle à un jour près. Beaucoup de points n'ont pas de feu BDIFF : brûlages, sites industriels, feux non forestiers.
- **Le SDIS** n'a que des données **annuelles** : activité (DGSCGC) et budget (OFGL). Elles servent au contexte des décisions, pas à l'analyse jour par jour.
- **La prévision de danger** est portée par un département, un jour cible et une échéance (J+1 ou J+2). Elle garde sa date d'émission pour qu'un feu soit comparé au niveau **annoncé la veille**.
- **Deux liens entre `Jour` et `PrevisionDanger`** : le jour cible (le jour dont on prévoit le danger) et le jour d'émission (le jour où la carte est publiée). En base, `dim_date` joue donc deux rôles pour `fait_prevision_danger` (`date_id` et `date_emission_id`) : c'est une *dimension à rôles multiples*.
- **`Caserne`** vient de la BD TOPO de l'IGN (casernes de pompiers en service, position du bâtiment). Elle sert à la distance entre chaque commune et la caserne la plus proche (question QR3).
- **`PeriodeEtude`** garde les dates de début et de fin de chaque source ; le calendrier et les tables dérivées la lisent, pour qu'aucune date ne soit écrite en dur (D015).
- **`RejetRattachementCommune`** liste les feux qu'on n'a pas pu rattacher à la version de leur commune à la date du feu (contrôle de qualité, test T4).
- **Les flèches pointillées** (dépendances) montrent ce qui est agrégé dans `JourDepartement` : les feux (cible), la météo (cumuls et sécheresse) et le niveau annoncé la veille (référence).

## 4.2 Attributs exploités et justification

| Classe | Attribut | Champ source | Sert à |
|---|---|---|---|
| Departement | codeDep, nom, estNouvelleAquitaine | BDIFF `Département` ; MdF `nom_dep` | Jointures ; filtre région ; TER-2 (France) |
| Commune | codeInsee, nom, lat, lon | geo.api `code_insee`, `commune`, `lat`, `lon` | LOC-1 à LOC-3 ; point météo du département |
| Commune | surfaceHa | geo.api `surface_ha` | LOC-4 (départs rapportés à la surface) |
| Commune | population | geo.api `population` | Contexte des communes prioritaires (LOC) |
| VersionCommune | codeInsee, nom, dateDebut, dateFin | INSEE `date_eff`, `com_av`, `libelle_av`, `com_ap`, `libelle_ap` | Rattachement « à date » d'un feu ; tests T1, T2, T4 |
| VersionCommune | codeInseeActuel | dérivé (chaîne des fusions) | R1 et LOC sur le territoire actuel |
| Jour | date, annee, mois, jourAnnee, jourSemaine, saisonFeux | calendrier | TEMP-1, TEMP-3, TEMP-4 ; IND-6 (hors saison) |
| Incendie | incendieId | BDIFF `Année` + `Numéro` | Identifiant |
| Incendie | alerte | BDIFF `Date de première alerte` | Jour (toutes les questions) ; TEMP-2 (heure) |
| Incendie | surfaceParcourueHa | BDIFF `Surface parcourue (m2)` | LOC-2, AMP-1, AMP-2, TER-2 |
| Incendie | surfaceForetHa | BDIFF `Surface forêt (m2)` | AMP-1 (part forestière de la surface brûlée) |
| Incendie | precisionSurfaces, donneePartielle | BDIFF `Précision des surfaces`, `Précision de la donnée` | Filtres de qualité (section 8 du rapport) |
| Cause | libelle, famille | BDIFF `Nature` | CAU-1 |
| PrevisionDanger | dateEmission, echeanceJ, niveau | MdF `date`, `niveau_j1`, `niveau_j2` | IND-1 à IND-6, TER-1, TER-3 |
| ObservationMeteo | les 8 variables | Open-Meteo | MET-1 à MET-4, AMP-2 ; variables du modèle |
| DetectionSatellite | acquisition, lat, lon | FIRMS `acq_date`, `acq_time`, `latitude`, `longitude` | DET-1, DET-2 |
| DetectionSatellite | capteur, confiance, frpMw, jourNuit, typePoint | FIRMS `instrument`, `confidence`, `frp`, `daynight`, `type` | DET-3 ; filtre des sources fixes |
| SDIS, ActiviteAnnuelle | service, annee, nbFeuxVegetation, nbIncendies, nbInterventions | DGSCGC « Feux de végétation », « Incendies », total des interventions | SDIS-1 |
| BudgetAnnuel, AgregatFinancier | annee, montantEur, montantEurParHab, libelle | OFGL `exer`, `agregat`, `montant`, `euros_par_habitant` (budget principal) | SDIS-2 |
| JourDepartement | cibles et indicateurs | dérivés | Modèle de prédiction J+1 |

**Ce qui a été retiré** parce que rien ne l'exploite :
- **Classes de décision** (`CentreSecours`, `DispositifRenforce`, `SeuilDeclenchement`) : aucune source ne les alimente. Les données publiques du SDIS sont annuelles ; le seuil actuel et le coût d'une journée de dispositif renforcé restent à demander au SDIS 33.
- **`Region`** : une seule région, réduite à l'attribut `estNouvelleAquitaine`.
- **`Peuplement`, surface maquis-garrigues** : champs vides en Nouvelle-Aquitaine (0 %).
- **Surfaces par catégorie** (autres surfaces naturelles, agricoles) **et dégâts** (décès, bâtiments) : aucune question ne les utilise. Les dégâts sont aussi des données sensibles, qu'il vaut mieux ne pas diffuser (minimisation). Ces champs restent nettoyés et harmonisés dans la couche **silver**, disponibles si une question future en a besoin.

## 4.3 Modèle physique gold (schéma en étoile)

<!-- DEBUT erDiagram genere par pipeline/generer_docs.py -->
_Généré par `pipeline/generer_docs.py` le 2026-12-09. Ne pas modifier à la main : relancer le script._

```mermaid
erDiagram
    dim_departement ||--o{ dim_caserne : "code_dep"
    dim_departement ||--o{ dim_commune : "code_dep"
    dim_departement ||--o{ fait_activite_sdis : "code_dep"
    dim_commune |o--o{ fait_detection_satellite : "commune_sk"
    dim_date ||--o{ fait_detection_satellite : "date_id"
    fait_incendie |o--o{ fait_detection_satellite : "incendie_id"
    dim_agregat_financier ||--o{ fait_finances_sdis : "agregat_id"
    dim_departement ||--o{ fait_finances_sdis : "code_dep"
    dim_cause ||--o{ fait_incendie : "cause_id"
    dim_departement ||--o{ fait_incendie : "code_dep"
    dim_commune ||--o{ fait_incendie : "commune_sk"
    dim_date ||--o{ fait_incendie : "date_id"
    dim_departement ||--o{ fait_meteo_jour : "code_dep"
    dim_date ||--o{ fait_meteo_jour : "date_id"
    dim_departement ||--o{ fait_prevision_danger : "code_dep"
    dim_date ||--o{ fait_prevision_danger : "date_emission_id"
    dim_date ||--o{ fait_prevision_danger : "date_id"
    dim_niveau_danger ||--o{ fait_prevision_danger : "niveau"
    dim_departement ||--o{ ml_departement_jour : "code_dep"
    dim_date ||--o{ ml_departement_jour : "date_id"
    dim_agregat_financier {
        integer agregat_id PK
        character_varying libelle
        character_varying famille
    }
    dim_caserne {
        integer caserne_id PK
        character_varying code_insee
        character_varying code_dep FK
        character_varying type_centre
        boolean en_service
        double_precision lon
        double_precision lat
    }
    dim_cause {
        integer cause_id PK
        character_varying libelle
        character_varying famille
    }
    dim_commune {
        integer commune_sk PK
        character_varying code_insee
        character_varying nom
        character_varying code_dep FK
        date date_debut
        date date_fin
        boolean est_courante
        character_varying code_insee_actuel
        character_varying origine
        double_precision lat
        double_precision lon
        double_precision surface_ha
        integer population
    }
    dim_date {
        integer date_id PK
        date date
        smallint annee
        smallint mois
        smallint jour
        smallint jour_semaine
        smallint jour_annee
        boolean est_week_end
        boolean est_saison_feux
    }
    dim_departement {
        character_varying code_dep PK
        character_varying nom
        boolean est_nouvelle_aquitaine
    }
    dim_niveau_danger {
        smallint niveau PK
        character_varying libelle
        character_varying couleur
    }
    fait_activite_sdis {
        smallint annee PK
        character_varying service PK
        character_varying code_dep FK
        integer nb_feux_vegetation
        integer nb_incendies
        integer nb_interventions
    }
    fait_detection_satellite {
        character_varying detection_id PK
        integer date_id FK
        time_without_time_zone heure_utc
        integer commune_sk FK
        double_precision lat
        double_precision lon
        character_varying capteur
        character_varying confiance
        double_precision frp_mw
        character_varying jour_nuit
        smallint type_point
        character_varying incendie_id FK
    }
    fait_finances_sdis {
        smallint annee PK
        character_varying code_dep PK,FK
        integer agregat_id PK,FK
        numeric montant_eur
        double_precision montant_eur_par_hab
    }
    fait_incendie {
        character_varying incendie_id PK
        integer date_id FK
        time_without_time_zone heure_alerte
        integer commune_sk FK
        character_varying code_dep FK
        integer cause_id FK
        double_precision surface_parcourue_ha
        double_precision surface_foret_ha
        character_varying precision_surfaces
        boolean donnee_partielle
    }
    fait_meteo_jour {
        integer date_id PK,FK
        character_varying code_dep PK,FK
        double_precision tmax_c
        double_precision tmoy_c
        double_precision pluie_mm
        double_precision vent_max_kmh
        double_precision rafale_max_kmh
        double_precision hr_min_pct
        double_precision etp_mm
        double_precision humidite_sol_m3m3
    }
    fait_prevision_danger {
        integer date_id PK,FK
        character_varying code_dep PK,FK
        smallint echeance_j PK
        integer date_emission_id FK
        smallint niveau FK
    }
    ml_departement_jour {
        integer date_id PK,FK
        character_varying code_dep PK,FK
        double_precision tmax_c
        double_precision tmoy_c
        double_precision pluie_mm
        double_precision vent_max_kmh
        double_precision rafale_max_kmh
        double_precision hr_min_pct
        double_precision etp_mm
        double_precision humidite_sol_m3m3
        date date
        smallint mois
        smallint jour_annee
        integer jour_semaine
        boolean est_saison_feux
        bigint nb_feux
        double_precision surface_brulee_ha
        smallint niveau_mdf_j1
        integer feu
        double_precision pluie_7j_mm
        double_precision pluie_30j_mm
        double_precision tmax_moy_7j_c
        double_precision etp_30j_mm
        integer feu_lendemain
        double_precision bilan_hydrique_30j_mm
        bigint jours_sans_pluie
    }
    periode {
        date date_debut_calendrier
        date date_fin_calendrier
        integer annee_debut_bdiff
        integer annee_fin_bdiff
        date date_debut_ml
        date date_fin_ml
        integer annee_debut_comparable
        integer annee_fin_comparable
    }
    rejet_rattachement_commune {
        text incendie_id
        text code_insee
        text nom_commune
        date date_alerte
    }
```
<!-- FIN erDiagram -->


### Grain de chaque table de faits

| Table | Une ligne = | Mesures | Questions servies |
|---|---|---|---|
| `fait_incendie` | un feu (fiche BDIFF) | surface parcourue, surface forestière | LOC, TEMP, AMP, CAU, TER-2 |
| `fait_prevision_danger` | un département × un jour cible × une échéance | niveau 1 à 4 | IND, TER-1, TER-3 |
| `fait_meteo_jour` | un département × un jour | 8 variables météo | MET, AMP-2 |
| `fait_detection_satellite` | un point chaud FIRMS | puissance radiative (FRP, additive), confiance | DET-1 à DET-3 |
| `fait_activite_sdis` | un service × une année | feux de végétation, incendies, interventions (additives) | SDIS-1 |
| `fait_finances_sdis` | un département × une année × un agrégat | montant (additif), montant par habitant (non additif) | SDIS-2 |
| `ml_departement_jour` | un département × un jour (table de travail) | cibles et indicateurs dérivés | modèle de prédiction |

### Matrice en bus (dimensions conformes)

| Fait \ Dimension | dim_date | dim_departement | dim_commune | dim_cause | dim_niveau_danger | dim_agregat_financier |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| fait_incendie | ✔ | ✔ | ✔ (SCD2) | ✔ | | |
| fait_prevision_danger | ✔ (cible + émission) | ✔ | | | ✔ | |
| fait_meteo_jour | ✔ | ✔ | | | | |
| fait_detection_satellite | ✔ | via commune | ✔ (SCD2) | | | |
| fait_activite_sdis | année | ✔ | | | | |
| fait_finances_sdis | année | ✔ | | | | ✔ |
| ml_departement_jour | ✔ | ✔ | | | ✔ (niveau J+1) | |

Les faits SDIS sont annuels : on les relie au calendrier par `dim_date.annee`, sans clé de jour.

### Dimension historisée `dim_commune` (SCD type 2)

Entre 2006 et 2026, 344 changements de communes ont eu lieu en Nouvelle-Aquitaine (fusions, communes nouvelles, changements de nom). Un feu de 2010 déclaré à une commune fusionnée en 2017 doit rester rattaché à **la commune de l'époque**, tout en pouvant être compté sur **le territoire d'aujourd'hui**.

- **Une ligne par version** : `commune_sk` est la clé de substitution, `(code_insee, date_debut)` est unique. La version courante a `date_fin = NULL` et `est_courante = true`.
- **Construction** : les mouvements du COG INSEE ferment une version la veille de la date d'effet. La version courante vient du référentiel geo.api.gouv.fr. Les communes hors région citées par BDIFF reçoivent une version unique (`origine = 'BDIFF'`).
- **`code_insee_actuel`** suit la chaîne des fusions (requête récursive) jusqu'à la commune d'aujourd'hui.
- **Rattachement d'un feu** : la version dont la période couvre la date d'alerte ; à défaut, la version la plus proche. Ce dernier cas est signalé par le test T4 (11 feux codés par le SDIS sur une commune déjà fusionnée).
- **Deux lectures** : « à date » (jointure sur `commune_sk`) ou « territoire actuel » (regroupement sur `code_insee_actuel`, requête R1).

### Tests de l'étoile (`gold.v_tests`)

| Test | Vérifie | Action en cas d'échec | Résultat |
|---|---|---|---|
| T1_scd2_periodes | Pas de chevauchement ni de trou entre les versions d'une commune | bloquer | 0 anomalie |
| T2_scd2_version_courante | Exactement une version courante par commune | bloquer | 0 anomalie |
| T3_non_perte_incendies | Même nombre de feux et même surface totale entre bronze et gold (France entière) | bloquer | 0 écart |
| T4_rattachement_a_date | Chaque feu tombe dans la période de sa version de commune | alerter | 11 feux (codage tardif, D011) |

Le pipeline s'arrête avec un code d'erreur si un test « bloquer » échoue.

### Table de features `gold.ml_departement_jour`
Elle reprend **exactement les variables du tableau `modele` du notebook**, avec une ligne par département et par jour pour les 12 départements de 2006 à 2025 (87 660 lignes), jours sans feu compris. Elle contient aussi les colonnes météo du jour, non détaillées dans le diagramme. La dernière cellule du notebook compare les deux tables colonne par colonne : l'écart est nul (aux arrondis près) et les valeurs manquantes tombent sur les mêmes lignes.

| Notebook (`modele`) | Gold (`ml_departement_jour`) |
|---|---|
| `nb_feux`, `surface_brulee_ha`, `feu` | `nb_feux`, `surface_brulee_ha`, `feu` |
| `feu_lendemain` | `feu_lendemain` (cible J+1) |
| `pluie_7j`, `pluie_30j` | `pluie_7j_mm`, `pluie_30j_mm` |
| `tmax_moy_7j` | `tmax_moy_7j_c` |
| `et0_cumul_30j` | `etp_30j_mm` |
| `bilan_hydrique_30j` | `bilan_hydrique_30j_mm` |
| `jours_sans_pluie` | `jours_sans_pluie` |
| `niveau_danger` | `niveau_mdf_j1` |
| `mois`, `jour_annee`, `jour_semaine` (0 = lundi) | `mois`, `jour_annee`, `jour_semaine` (0 = lundi ; `dim_date` reste en norme ISO, 1 = lundi) |

### Choix de modélisation
- **Gold minimal, silver complet** : la couche gold ne garde que les attributs exploités. Les autres champs nettoyés (surfaces par catégorie, dégâts, peuplement) restent en silver, prêts si une question future en a besoin.
- **Étoile plutôt que flocon** : les dimensions sont petites. On accepte la redondance de `code_dep` dans `fait_incendie` pour éviter une jointure dans toutes les requêtes départementales.
- **Clé de date entière `AAAAMMJJ`** : elle est lisible, triable et commune à toutes les tables de faits.
- **Prévision séparée de l'observation** : `fait_prevision_danger` garde l'échéance et la date d'émission, pour ne jamais comparer un feu à un niveau publié après coup.
- **Communes fusionnées** : dimension historisée SCD2 alimentée par le COG INSEE (voir plus haut), plutôt qu'un simple drapeau.
- **FIRMS en table de faits séparée** : une détection n'est pas un feu. Le lien vers `fait_incendie` est facultatif et sert à mesurer la part des feux vus par satellite (DET-2).
- **SDIS au grain annuel** : on ne fabrique pas de données journalières. Les montants par habitant sont stockés mais ne s'additionnent pas.
