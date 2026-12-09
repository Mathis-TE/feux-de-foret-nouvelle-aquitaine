# 3. Sources de données pour la détection et la prédiction des feux en Nouvelle-Aquitaine

Le modèle repose sur **5 sources essentielles**, une par rôle et sans doublon. Les liens, conditions d'accès, licences et sources écartées sont dans [`docs/sources.md`](../sources.md). Ce document en donne la qualité (fiches d'identité) et l'usage (matrice questions × sources).

## 3.1 Inventaire

| # | Source | Rôle | Grain | Période | Accès | Statut |
|---|---|---|---|---|---|---|
| S1 | BDIFF | **Cible** : les feux à expliquer et à prédire | 1 feu | 2006-2025 | Export CSV manuel | ✅ en local |
| S2 | Archives Météo des forêts | **Indice à évaluer** : le seuil de déclenchement (Q2, Q3) | 1 département × 1 jour × échéance J+1 / J+2 | depuis juin 2024, de juin à septembre | data.gouv.fr, sans clé | ✅ saisons 2024, 2025, 2026 en local |
| S3 | geo.api.gouv.fr | **Référentiel** : clé commune → département, coordonnées | 1 commune | courant | API sans clé | ✅ en local |
| S4 | Open-Meteo (réanalyse ERA5) | **Variables explicatives** de la prédiction | 1 département × 1 jour | 2006-2025 | API sans clé (non commercial) | ✅ 12 départements en local |
| S5 | NASA FIRMS (VIIRS) | **Détection** par satellite | 1 point chaud | 2012-2025 | API, clé gratuite | ✅ 28 188 détections en local |
| S6 | COG INSEE, mouvements de communes | **Historique** des communes (fusions) | 1 mouvement | 1943-2026 | insee.fr, sans clé | ✅ 344 mouvements en Nouvelle-Aquitaine |
| S7 | DGSCGC, statistiques des SIS | **Contexte** : activité des pompiers | 1 service × 1 année | 2008-2024 (sans 2010-2013 pour les feux de végétation) | data.gouv.fr | ✅ en local |
| S8 | OFGL, comptes des SDIS | **Contexte** : dépenses des pompiers | 1 SDIS × 1 année × 1 agrégat | 2012-2025 | data.ofgl.fr | ✅ en local |
| S9 | IGN BD TOPO, casernes de pompiers | **Distance des secours** (QR3) | 1 bâtiment | situation 2026 | WFS data.geopf.fr | ✅ 297 casernes (5 départements), 74 en Gironde |

## 3.2 Fiches d'identité

### S1 : BDIFF, Base de données des incendies de forêt en France
- **Fichier :** `data/incendies.csv`, concaténation de `incendies2006-2016/` et `incendies2017-2025/`. Séparateur `;`.
- **Volumétrie :** 52 811 feux en France, dont 8 947 en Nouvelle-Aquitaine et 3 555 en Gironde. Clé (`Année`, `Numéro`), sans doublon.
- **Définitions :** la date d'alerte est l'heure où l'information parvient au CODIS. La surface parcourue est la surface totale, toute végétation confondue (`Définitions.pdf`).
- **Qualité :**
  - cause manquante dans 49 % des cas en France et 61 % en Gironde ;
  - surfaces le plus souvent estimées ;
  - nomenclature des surfaces changée en 2023 (harmonisée en silver) ;
  - pas de données pour le 64 en 2010-2011 ;
  - 2024 sans doute incomplète en Gironde (29 feux, contre 103 en 2023 et 129 en 2025) ;
  - 137 feux de Nouvelle-Aquitaine (1,5 %) sur des communes fusionnées depuis.
- **Mise à jour :** fréquence non vérifiée (ni les exports ni leurs notices ne l'indiquent). Fiche détaillée : [`docs/sources/fiche-bdiff.md`](../sources/fiche-bdiff.md).

### S2 : Archives de la Météo des forêts
- **Fichiers :**
  - `data/meteo_foret_na.csv` (Nouvelle-Aquitaine), avec les colonnes `date` (émission), `num_dep`, `niveau_j1`, `niveau_j2` ;
  - `data/meteo_foret_france.csv` (France entière), produit par le script de téléchargement.
- **Piège :** la ligne émise le jour D vaut pour D+1 (J+1) et D+2 (J+2). Elle est dépivotée et recalée sur le jour cible en silver.
- **Qualité :** trois saisons en local (2024, 2025, 2026), sans doublon ni niveau hors bornes. Les trois archives n'ont pas le même format (séparateur, nom de la colonne du libellé, code département sur 1 ou 2 caractères) ; le script de téléchargement les harmonise. Comparaison avec les feux possible pour 2024 et 2025 seulement, la BDIFF s'arrêtant fin 2025. Fiche détaillée : [`docs/sources/fiche-meteo-des-forets.md`](../sources/fiche-meteo-des-forets.md).

### S3 : geo.api.gouv.fr
- **Fichier :** `data/communes_na.csv`, 4 293 communes des 12 départements (code INSEE, centre, surface, population).
- **Qualité :** c'est le référentiel courant. Les communes fusionnées depuis un feu n'y figurent plus ; elles sont conservées en gold avec `existe_referentiel = FALSE`.

### S4 : Open-Meteo (réanalyse ERA5)
- **Fichiers :** `data/meteo_quotidienne/<dep>.csv`, un point par département (centre moyen des communes), 2006-2025, pour les 12 départements.
- **Variables :** températures max et moyenne, pluie, vent et rafales max, humidité relative min, évapotranspiration (ETP), humidité du sol.
- **Qualité :** aucune valeur hors bornes (87 660 lignes). Un seul point reste grossier pour la Gironde et les Landes, qui sont très étendues.

### S5 : NASA FIRMS
- **Fichiers :** `data/firms/<capteur>_<année>.csv` (archives `VIIRS_SNPP_SP` et `MODIS_SP`), sur l'emprise de la Nouvelle-Aquitaine.
- **Contenu :** position, date et heure UTC, satellite, confiance, brillance, puissance radiative (FRP), jour ou nuit.
- **Qualité :** FIRMS détecte aussi les brûlages agricoles et les sites industriels. Il faut filtrer sur la confiance et croiser avec la BDIFF ; le pipeline rattache chaque point chaud à un feu de la même commune, à un jour près.

## 3.3 Matrice questions × sources

Les questions sont celles de l'analyse de la commande (`docs/analyse/commande-mathis-te.md`). ● source indispensable · ○ source utile

| Question | S1 BDIFF | S2 Météo des forêts | S3 Communes | S4 Open-Meteo | S5 FIRMS |
|---|---|---|---|---|---|
| Q1. Communes et périodes qui concentrent les départs et les surfaces en Gironde | ● | | ● | | ○ |
| Q2. Part des jours avec feu par niveau Météo des forêts, feux partis en niveau faible ou modéré | ● | ● | | ○ | |
| Q3. Même relation niveau → feux dans les autres départements de la région | ● | ● | ● | ○ | |
| Q4. Position de la Gironde face aux autres départements français | ● | ○ | | | |
| ML. Prédire un feu à J+1 par département | ● | ○ | ● | ● | |
| Détection. Repérer un départ avant l'alerte | ○ | | ● | | ● |

Chaque question est couverte par au moins une source indispensable, et chaque source sert au moins une question : aucune n'est superflue. Les données internes du SDIS 33 (seuil actuel, coût du dispositif, CIS) restent nécessaires pour chiffrer un seuil en euros ; elles sont à demander au commanditaire.
