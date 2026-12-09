# Tableau de minimisation des données

Dernière mise à jour : 2026-12-08

Pour chaque champ des sources : la question qu'il sert, s'il est personnel (même indirectement), et la décision : **garder**, **pseudonymiser** ou **écarter**. Le RGPD (règlement (UE) 2016/679, article 5) impose de ne garder que ce qui sert la finalité : préparer les décisions D1 (où concentrer les moyens) et D2 (quand renforcer) du SDIS 33. Les questions sont listées dans [reponses-questions.md](reponses-questions.md) et [questions-recherche.md](questions-recherche.md) ; les décisions Dxxx dans le [journal](journal-decisions.md).

**Bilan.** Aucune source ne contient de nom, d'adresse ou d'identifiant de personne. Deux risques indirects existent (décès et bâtiments détruits de la BDIFF ; position précise d'un point chaud FIRMS) : ils sont traités ci-dessous, et le second reste une action à faire avant une diffusion publique. Aucun champ n'est pseudonymisé, car aucun n'identifie une personne ; les champs à risque sont écartés de la couche gold.

## BDIFF (feux)

| Champ | Question servie | Personnel ? | Décision | Justification |
|---|---|---|---|---|
| `Année`, `Numéro` | Identifiant du feu | Non | Garder | Clé, dédoublonnage |
| `Département`, `Code INSEE`, `Nom de la commune` | LOC-1 à LOC-4, D1, QR3, QR5 | Non | Garder | Maille la plus fine disponible |
| `Date de première alerte` | TEMP, IND, MET, toutes les questions par jour | Non | Garder | Rattachement au jour et à la météo |
| `Surface parcourue (m2)` | LOC-2, AMP-1, QR1, QR3, objectifs O2, O5 | Non | Garder | Taille du feu |
| `Surface forêt (m2)` | AMP-1 | Non | Garder | Part forestière |
| Autres surfaces par type (8 champs) | Aucune | Non | Écarter de gold (gardées en silver) | Nomenclature changée en 2023 ; aucune question ne les utilise |
| `Précision des surfaces`, `Précision de la donnée` | Contrôles de qualité | Non | Garder | Filtres de qualité |
| `Type de peuplement` | Aucune | Non | Écarter | Vide en Nouvelle-Aquitaine (0 %) |
| `Nature` (cause) | CAU-1, QR2, objectif O3 | Indirect faible (malveillance + commune + date) | Garder | Publié seulement agrégé (part par période) |
| `Décès ou bâtiments touchés`, `Nombre de décès`, `Nombre de bâtiments totalement / partiellement détruits` | Aucune | **Oui, indirectement** : croisés avec une commune et une date, ils peuvent désigner une victime ou un propriétaire | Écarter de gold (D007) | Aucune question ne les utilise ; gardés en silver seulement, jamais exposés à Power BI |

## Météo des forêts, Open-Meteo, geo.api.gouv.fr, COG INSEE

| Source | Champs gardés | Personnel ? | Décision | Justification |
|---|---|---|---|---|
| Météo des forêts | `date`, `num_dep`, `niveau_j1`, `niveau_j2` | Non | Garder | IND-1 à IND-6, D2 |
| Open-Meteo | 8 variables quotidiennes (température, pluie, vent, rafales, humidité, évapotranspiration, humidité du sol) | Non | Garder | MET, QR1, jours très secs (O1) |
| geo.api.gouv.fr | `code`, `nom`, `centre`, `surface`, `population` | Non (population agrégée à la commune) | Garder | LOC-4, QR3, QR5 |
| COG INSEE | `date_eff`, `mod`, `com_av`, `libelle_av`, `com_ap`, `libelle_ap` | Non | Garder | Dimension historisée (D010) |

## FIRMS, DGSCGC, OFGL, BD TOPO

| Source | Champs gardés | Champs écartés | Personnel ? | Justification |
|---|---|---|---|---|
| NASA FIRMS | position, date, heure, capteur, satellite, confiance, puissance (FRP), jour/nuit, type | `scan`, `track`, `version`, `bright_ti5` | **Indirect** : la position à 375 m d'un brûlage peut désigner une parcelle | Positions gardées pour le rapprochement avec la BDIFF. La vue `bi.detection` (Power BI) expose encore la latitude et la longitude : **à arrondir à 0,01° (environ 1 km)** avant toute diffusion publique du rapport ; usage interne au SDIS en attendant |
| DGSCGC | feux de végétation, incendies, total des interventions | les 68 autres colonnes (accidents, malaises, autolyses…) | Non (comptages par département) | SDIS-1 seulement (D013) |
| OFGL | exercice, département, agrégat, montant, montant par habitant (budget principal, 9 agrégats) | budgets annexes, autres agrégats, colonnes descriptives | Non | SDIS-2 et coûts (D013) |
| IGN BD TOPO | commune, type de centre, en service, longitude, latitude | autres attributs de l'objet | Non (équipements publics) | QR3, objectif O2 (D017) |
