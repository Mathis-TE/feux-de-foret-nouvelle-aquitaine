# Rapport : entrepôt de données feux de forêt Nouvelle-Aquitaine

**Commanditaire :** Direction du SDIS 33 (Gironde) · **Objet :** saison feux 2027 · **Échéance de réponse :** 11 décembre 2026
**Projet :** HETIC 2026/2027, Modélisation et pipeline de données (EU01) · **Dépôt :** `feux-de-foret-nouvelle-aquitaine`
**Version :** 18/11/2026, premier jet de l'entrepôt avant la phase de machine learning

---

## Sommaire

1. [Contexte et objectifs](#1-contexte-et-objectifs)
2. [Questions analytiques](#2-questions-analytiques)
3. [Graphe de connaissance](#3-graphe-de-connaissance)
4. [Sources de données](#4-sources-de-données)
5. [Architecture en médaillon](#5-architecture-en-médaillon)
6. [Modèle de la base (UML)](#6-modèle-de-la-base-uml)
7. [Qualité, conformité et données personnelles](#7-qualité-conformité-et-données-personnelles)
8. [Premiers résultats](#8-premiers-résultats)
9. [Vers le machine learning](#9-vers-le-machine-learning)
10. [Limites, risques et prochaines étapes](#10-limites-risques-et-prochaines-étapes)
11. [Questions à poser au SDIS 33](#11-questions-à-poser-au-sdis-33)

---

## 1. Contexte et objectifs

Le SDIS de la Gironde s'attend à un été 2027 au moins aussi actif que celui de 2026. Son budget ne lui permet pas de renforcer le dispositif sur tout le département pendant tout l'été. La direction doit trancher deux points :

1. **Où** concentrer les moyens humains et financiers ?
2. **À partir de quel niveau de la Météo des forêts** déclencher le dispositif renforcé (patrouilles, guet) ? Le seuil actuel est contesté : on observe à la fois des fausses alertes et des feux partis par niveau faible.

Elle veut aussi savoir comment l'indice se comporte en Gironde, dans les autres départements de Nouvelle-Aquitaine et par rapport au reste du territoire national.

**Objectif de ce livrable :** construire l'entrepôt de données qui permettra de répondre à ces questions, puis d'entraîner un modèle de **prédiction** (probabilité de départ de feu à J+1) et de **détection** (points chauds satellites). L'entrepôt est la condition du machine learning : un modèle entraîné sur des données mal datées, en double ou sans les jours sans feu donnerait des résultats faux.

## 2. Questions analytiques

Synthèse des analyses individuelles de la partie B (`docs/analyse/`). Chaque question doit mener à une décision différente selon la réponse.

| # | Question | Si la réponse est… | …la direction fait |
|---|---|---|---|
| Q1 | Quelles communes et quelles périodes concentrent les départs et les surfaces en Gironde ? | Les feux sont concentrés | Patrouilles et guet ciblés sur ces secteurs et ces créneaux |
| | | Les feux sont diffus | Détection rapide et sensibilisation à grande échelle |
| Q2 | Pour chaque niveau Météo des forêts, quelle part des jours a connu un feu ? Combien de feux sont partis en niveau faible ou modéré ? | Beaucoup de feux dès « modéré » | Abaisser le seuil |
| | | Beaucoup de jours « élevé » sans feu | Relever le seuil ou déclencher par secteur |
| Q3 | La relation niveau → feux est-elle la même dans les autres départements de la région ? | Oui | Seuil régional commun, mutualisation avec les SDIS voisins |
| | | Non | Seuil propre à la Gironde |
| Q4 | Où se situe la Gironde parmi les départements français ? | Parmi les plus touchés | Argument pour demander des moyens à l'État ou à la Région |
| | | Dans la moyenne | Travailler à budget constant |

## 3. Graphe de connaissance

> Détail : [`docs/entrepot/01-graphe-de-connaissance.md`](entrepot/01-graphe-de-connaissance.md) · RDF : [`ontologie_feux.ttl`](entrepot/graphe/ontologie_feux.ttl)

Le graphe relie quatre familles de concepts :
- **Décision :** question, seuil, dispositif renforcé, centre de secours.
- **Phénomène :** incendie, cause, surface, détection satellite.
- **Danger :** niveau Météo des forêts, météo, sécheresse.
- **Territoire :** région, département, commune, massif, zone météo.

Il fixe quatre règles sémantiques qui conditionnent toute l'analyse :
- un feu est daté par **l'alerte** ;
- le niveau Météo des forêts est une **prévision**, émise le jour D pour D+1 et D+2 ;
- la **commune** est la maille commune à toutes les sources ;
- **danger** et **risque** sont distincts.

## 4. Sources de données

> Liste, liens et licences : [`docs/sources.md`](sources.md) · Fiches d'identité et matrice questions × sources : [`docs/entrepot/03-sources-de-donnees.md`](entrepot/03-sources-de-donnees.md)

Le modèle repose sur **5 sources essentielles**, une par rôle et sans doublon :

| Rôle | Source | État |
|---|---|---|
| **Cible** (ce qu'on veut prédire) | BDIFF : 52 811 feux en France de 2006 à 2025, dont 8 947 en Nouvelle-Aquitaine | en local |
| **Indice à évaluer** | Archives de la Météo des forêts (depuis juin 2024) | en local : saisons 2024, 2025 et 2026 |
| **Référentiel** | geo.api.gouv.fr : communes, coordonnées, surface, population | en local |
| **Variables explicatives** | Open-Meteo, réanalyse ERA5 : météo quotidienne 2006-2025 | en local (12 départements) |
| **Détection** | NASA FIRMS, points chauds MODIS et VIIRS, à recouper avec la BDIFF | à télécharger (clé obtenue) |

D'autres sources ont été étudiées puis écartées parce qu'elles étaient redondantes ou n'apportaient rien à un modèle département × jour : stations Météo-France, indice FWI Copernicus, Corine Land Cover, BD Forêt. La justification est dans `docs/sources.md`. Les données internes du SDIS (seuil actuel, coût du dispositif, CIS) restent à demander.

## 5. Architecture en médaillon

> Détail : [`docs/entrepot/02-architecture-medaillon.md`](entrepot/02-architecture-medaillon.md) · Code : [`pipeline/pipeline_medaillon.py`](../pipeline/pipeline_medaillon.py)

| Couche | Contenu | Garanties |
|---|---|---|
| **Bronze** | Copie brute de chaque source, en texte, avec fichier d'origine et horodatage d'ingestion | Rejouable, traçable |
| **Silver** | Données typées, en hectares, codes normalisés, dédoublonnées, nomenclatures de surfaces 2023 et avant 2023 harmonisées, Météo des forêts recalée sur le jour cible | Contrôles de qualité chiffrés |
| **Gold** | Schéma en étoile (5 dimensions, 4 faits) limité aux attributs exploités, et table de features `ml_departement_jour`, qui reprend les variables du notebook | Contraintes PK, FK et CHECK |

Le pipeline reconstruit tout l'entrepôt DuckDB en une commande, en environ une seconde. Le DDL se transpose sur PostgreSQL en remplaçant `DOUBLE` par `DOUBLE PRECISION`.

## 6. Modèle de la base (UML)

> Détail : [`docs/entrepot/04-modele-uml.md`](entrepot/04-modele-uml.md) · DDL : [`sql/gold_schema.sql`](../sql/gold_schema.sql)

- **Diagramme de classes conceptuel :** 10 classes, construites uniquement à partir des données exploitées. Chaque classe porte en stéréotype la source qui l'alimente : le territoire (geo.api), le temps (calendrier), l'incendie et sa cause (BDIFF), la prévision de danger (Météo des forêts), la météo (Open-Meteo), la détection (FIRMS), et une classe dérivée `JourDepartement` pour l'apprentissage. Chaque attribut est relié à son champ source et aux questions qu'il sert (§4.2 du document UML). Les classes de décision (seuil, dispositif, CIS) n'ont pas de source : elles sont retirées en attendant les données du SDIS.
- **Modèle physique en étoile** : 5 dimensions et 4 tables de faits de grains différents, une par source « événementielle ». La couche gold ne garde que les attributs exploités ; les autres champs nettoyés restent en silver :
  - `fait_incendie` : un feu (BDIFF) ;
  - `fait_prevision_danger` : un département × un jour × une échéance (Météo des forêts) ;
  - `fait_meteo_jour` : un département × un jour (Open-Meteo) ;
  - `fait_detection_satellite` : un point chaud (FIRMS).

Point de conception clé : **tous les jours sans feu sont conservés**. Sans eux, impossible de mesurer les fausses alertes de l'indice ou d'entraîner un classifieur.

## 7. Qualité, conformité et données personnelles

**Contrôles exécutés le 18/11/2026**

| Règle | Résultat |
|---|---|
| Surfaces cohérentes (positives, forêt ≤ total) | 0 défaut sur 52 811 |
| Date d'alerte dans l'année déclarée | 0 défaut |
| Doublons (année, numéro) | 0 |
| Code INSEE absent du référentiel actuel (Nouvelle-Aquitaine) | 137 feux (1,5 %), dus aux communes fusionnées |
| Cause inconnue | 49 % en France, **61 % en Gironde** |
| Niveaux Météo des forêts et valeurs météo dans leurs bornes | 0 défaut |

**Points d'attention**
- **Surfaces estimées :** la plupart des surfaces BDIFF sont estimées et non mesurées. Il faut en tenir compte avant de comparer de petits feux entre eux.
- **Données récentes à consolider :** la Gironde n'a que 29 feux enregistrés en 2024, contre 103 en 2023 et 129 en 2025. C'est possiblement une saisie incomplète, à faire confirmer par le SDIS avant toute conclusion sur cette année.
- **Trou dans les données :** le 64 n'a pas de données BDIFF en 2010-2011. La cible y est mise à « inconnue » et non à 0.

**Données personnelles (RGPD)**
- Les sources open data utilisées ne contiennent **aucune donnée nominative**. Le grain le plus fin est la commune.
- Les données internes du SDIS (interventions, effectifs) pourraient en contenir. Elles seront agrégées au CIS et au jour avant leur entrée en silver, et ne seront pas versées dans le dépôt Git.
- **Licences :**
  - **BDIFF :** ce n'est **pas** une licence ouverte. D'après les mentions légales fournies avec l'export, la réutilisation est autorisée sans but commercial, à condition de ne pas modifier les données, de citer bdiff.agriculture.gouv.fr et d'indiquer que les droits de reproduction sont réservés. Les données transformées de l'entrepôt doivent donc être présentées comme dérivées de la BDIFF.
  - Licence Ouverte Etalab 2.0 pour la Météo des forêts (Météo-France) et geo.api.gouv.fr.
  - CC BY 4.0 pour les données Open-Meteo, et API gratuite réservée à un usage non commercial.
  - Données NASA FIRMS libres, avec une mention de source demandée.
  - Détail par source : [`docs/sources.md`](sources.md).

## 8. Premiers résultats

Ces résultats sont issus de requêtes sur la couche gold. Ce sont des **constats exploratoires**, pas encore des recommandations.

**Q4. La Gironde face au territoire national (BDIFF 2006-2025)**
- La Gironde est le **1ᵉʳ département français pour la surface parcourue** (35 456 ha) et le **4ᵉ en nombre de feux** (3 555), derrière la Haute-Corse, la Corse-du-Sud et les Bouches-du-Rhône.
- Elle concentre **72 % de la surface brûlée de Nouvelle-Aquitaine**.
- **2022 pèse 81 %** de sa surface brûlée sur 20 ans (28 728 ha).
- **15 feux de plus de 100 ha font 90 % de la surface.** L'enjeu est donc double : limiter le nombre de départs, et surtout empêcher qu'un départ devienne un grand feu.

**Q1. Où et quand ?**
- **Concentration spatiale :** 369 des 534 communes de Gironde ont connu au moins un feu. Pourtant, **36 communes concentrent 50 % des départs** et 100 communes en concentrent 80 %. On y trouve La Teste-de-Buch, Cestas, Lacanau, Saint-Jean-d'Illac, Salles, Sainte-Hélène et Saint-Médard-en-Jalles, c'est-à-dire le massif landais et le pourtour du Bassin d'Arcachon et de la métropole.
- **Saisonnalité :** juillet et août comptent pour 41 % des départs. Mais **35 % des feux girondins éclosent hors de la saison juin-septembre**, avec un pic au printemps (mars-avril). À cette période, **la Météo des forêts n'est pas publiée**.
- **Heure :** pic d'alerte entre 14 h et 18 h.
- **Lien avec la sécheresse :** la probabilité qu'un jour connaisse au moins un feu en Gironde passe de 12,5 % les jours de pluie à **55,8 % après 14 jours ou plus sans pluie**. La moyenne est de 24,2 %.

**Q2 et Q3. L'indice Météo des forêts (saisons 2024 et 2025, Nouvelle-Aquitaine)**

La saison 2026 est téléchargée mais ne peut pas encore être comparée aux feux : la BDIFF s'arrête au 31/12/2025.

| Niveau annoncé la veille (J+1) | Jours × départements | % de jours avec au moins un feu | Nombre de feux |
|---|---|---|---|
| 1 Faible | 2 346 | 6,0 % | 174 |
| 2 Modéré | 455 | 29,0 % | 229 |
| 3 Élevé | 79 | 43,0 % | 56 |
| 4 Très élevé | 0 | | |

En Gironde seule, la part des jours avec feu passe de 21,6 % (faible, 185 jours) à 64,0 % (modéré, 50 jours) et 80 % (élevé, 5 jours seulement).

Le tableau éclaire le désaccord entre chefs de centre :
- **L'indice discrimine bien les jours.** Plus le niveau annoncé est haut, plus la part des jours avec feu est forte : un jour « modéré » est près de 5 fois plus susceptible de connaître un feu qu'un jour « faible ».
- **Mais une part importante des feux part par niveau faible :** 38 % des feux des deux saisons (32 % en 2025, 76 % en 2024, saison très calme), parce que ces jours sont de loin les plus nombreux.
- **La conséquence pour le seuil :** il ne peut pas se fixer en regardant seulement « combien de feux à tel niveau ». Il faut mettre en balance, pour chaque seuil candidat, les feux couverts et le nombre de jours de dispositif à payer.
- **Limite :** deux saisons seulement, dont une très calme, et très peu de jours « élevé » en Gironde. Les résultats seront à consolider avec la BDIFF 2026.

## 9. Vers le machine learning

La table `gold.ml_departement_jour` est prête pour un premier modèle.

- **Cible :** `feu_lendemain`, c'est-à-dire au moins un feu à J+1 dans le département. C'est la même échéance que la Météo des forêts, ce qui rend la comparaison directe.
- **Variables :**
  - la météo du jour ;
  - le cumul de pluie sur 7 et 30 jours, l'ETP sur 30 jours, les jours sans pluie, l'humidité du sol ;
  - le calendrier : mois, jour de l'année, jour de la semaine ;
  - le bilan hydrique sur 30 jours (pluie − ETP), comme dans le notebook ;
- **Découpage temporel :** entraînement sur 2006-2019, validation sur 2020-2022, test sur 2023-2025. Pas de découpage aléatoire, qui ferait fuiter la météo des jours voisins.
- **Modèles :**
  - une **règle de référence**, qui déclenche si le niveau Météo des forêts atteint au moins N ;
  - une régression logistique ;
  - du gradient boosting, avec LightGBM ou XGBoost.
- **Évaluation orientée décision :**
  - la courbe *feux couverts* en fonction des *jours de dispositif déclenchés*, et non la seule exactitude ;
  - le rappel et la précision ;
  - avec le coût journalier du SDIS, un **coût total par seuil**.
- **Étape 2 :** passer de la maille département à la maille commune (plusieurs points Open-Meteo par département), pour un déclenchement par secteur.
- **Détection :** recouper les points chauds FIRMS avec la BDIFF (distance et date) pour mesurer le délai entre détection et alerte, puis filtrer les brûlages agricoles.

## 10. Limites, risques et prochaines étapes

| Limite ou risque | Impact | Action | Responsable (rôle) |
|---|---|---|---|
| Météo des forêts limitée à 2024 en local | Q2 et Q3 non concluantes | `python pipeline/telecharger_sources.py --sources mdf` | Sources |
| FIRMS pas encore téléchargé | Table de détection vide | `python pipeline/telecharger_sources.py --sources firms` (clé dans `.env`), puis relancer le pipeline | Sources / Pipeline |
| Un seul point météo par département | Gironde et Landes mal représentées | Grille de points Open-Meteo | Pipeline |
| 61 % de causes inconnues en Gironde | Analyse des causes fragile | Ne pas imputer, croiser avec les données du SDIS si possible | Qualité |
| BDIFF 2024 peut-être incomplète | Biais sur les années récentes | Faire valider par le SDIS 33 | Chef·fe de projet |
| Pas de données de coût ni de moyens | Impossible de chiffrer un seuil en euros | Demande formelle au SDIS (§11) | Chef·fe de projet |
| Communes fusionnées | 1,5 % des feux non géolocalisés | Table de passage INSEE | Qualité |

**Planning d'ici au 11 décembre**
1. **Semaine du 23 novembre :** compléter les téléchargements (Météo des forêts, FIRMS), transformer les contrôles de qualité en tests.
2. **Semaine du 30 novembre :** analyse complète Q1 à Q4, courbes de seuil, premier modèle de référence.
3. **Semaine du 7 décembre :** recommandation à la direction (seuil, secteurs prioritaires, extension printanière), avec les limites associées.

## 11. Questions à poser au SDIS 33

1. Quel est le **seuil de déclenchement actuel** (niveau, échéance J+1 ou J+2) ?
2. Que contient le dispositif renforcé, et **combien coûte une journée** de dispositif ?
3. Le dispositif peut-il être déclenché **par secteur** (massif, CIS) plutôt que sur tout le département ?
4. Qu'est-ce qui coûte le plus à la direction : **rater un feu, ou payer des jours inutiles** ? C'est cet arbitrage qui fixe le compromis du seuil.
5. Les données BDIFF 2024 de la Gironde sont-elles **complètes** ?
6. Pouvez-vous fournir l'implantation des **CIS et des tours de guet**, ainsi que les données d'intervention agrégées par jour ?
