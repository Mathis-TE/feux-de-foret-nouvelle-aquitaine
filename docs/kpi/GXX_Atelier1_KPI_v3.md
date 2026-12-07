---
title: "Atelier 1 KPI : de la décision au premier chiffre"
subtitle: "Groupe GXX · Ahmed ABBADI, Amine ASBANE, Mathis TE · MD5 HETIC 2026/2027 · version 3, mise à jour du 7 décembre 2026 (séance du 19 novembre 2026)"
---

**Territoire :** Gironde (33) · **Décideur :** direction du SDIS 33 · **Fichier de calcul :** `GXX_Atelier1_calcul.ipynb`, à lancer depuis la racine du dépôt `feux-de-foret-nouvelle-aquitaine` une fois l'entrepôt PostgreSQL construit (voir le README). **Tableau de bord :** `powerbi/feux de forêt.pbip`, page « Décision D2 ».

Méthode et vocabulaire du polycopié « Définition de KPIs » (sections 1 à 9). Tous les chiffres sont produits par le notebook à partir de l'entrepôt PostgreSQL (couche gold) et peuvent être recalculés tels quels.

> **Ce qui change dans cette version 3.** Les KPI sont recalculés sur l'entrepôt PostgreSQL au lieu des fichiers bruts, avec quatre apports. **(1)** La commune est historisée avec le Code officiel géographique de l'INSEE : les 20 feux codés sur une commune fusionnée depuis (Cantenac, Cantois, Marcillac, Prignac-en-Médoc, Saint-Genis-du-Bois, Salignac), qui étaient perdus à la jointure, sont rattachés à la commune d'aujourd'hui. Aucune ligne n'est plus perdue. Cela fait monter P1 de 30,9 % à **33,5 %** et C option C de 15,8 % à **17,3 %**. **(2)** La Météo des forêts France entière et les détections satellite NASA FIRMS (2012-2017) permettent les contrôles de la section F. **(3)** Les comptes des SDIS (OFGL) et leurs interventions (DGSCGC) donnent l'ordre de grandeur du budget. **(4)** Les KPI sont restitués dans Power BI à partir du schéma `bi` de l'entrepôt. Le classement des options et la conclusion ne changent pas. Les chiffres qui ont changé sont en **gras** dans les tableaux.

# A. Cadrer la décision

## A.1 Les cinq composantes (tableau 4)

| Composante | Question à se poser | SDIS 33 |
|---|---|---|
| **Décideur** | Qui signe ? | Le directeur départemental du SDIS 33, sur proposition du service prévision |
| **Décision** | Quel acte concret ? | Fixer la règle de déclenchement du dispositif renforcé (patrouilles, guet, pré-positionnement) : où et à partir de quel niveau de la Météo des forêts annoncé la veille |
| **Options** | Entre quoi choisit-il ? | **A.** Tout le département, niveau « élevé » (hypothèse de règle actuelle, à confirmer). **B.** Tout le département, dès « modéré ». **C.** Dès « modéré » dans une zone prioritaire couvrant 20 % de la surface, « élevé » ailleurs. |
| **Périmètre** | Quel territoire ? | Les 534 communes de Gironde, 10 381 km² ; feux de forêt de la BDIFF ; saison juin-septembre |
| **Horizon** | Quand décide-t-on, quand juge-t-on ? | Règle arrêtée avant le 11 décembre 2026 ; bilan à l'automne 2027, puis sur trois saisons |

## A.2 La question de décision

> **Pour l'été 2027, le directeur du SDIS 33 doit-il déclencher le dispositif renforcé sur tout le département au niveau « élevé » de la Météo des forêts (A), sur tout le département dès « modéré » (B), ou dès « modéré » dans une zone prioritaire couvrant 20 % du territoire et à « élevé » ailleurs (C) ?**

Elle est fermée et appelle une réponse du type « l'option C, parce qu'elle couvre le plus de départs par jour de dispositif payé ».

## A.3 Objectif du défi servi

**Outiller les pompiers.** La question transforme deux jeux publics (BDIFF, Météo des forêts) en une règle que le SDIS applique chaque jour de la saison, sans dépendre d'une analyse à refaire.

# B. Inventorier et trier

## B.1 Dix indicateurs candidats (sections 2 et 3)

| # | Indicateur | Maillon | Amont / aval | Levier / contexte |
|---|---|---|---|---|
| 1 | Départs de feu de la saison | Résultats | Aval | Contexte |
| 2 | Jours annoncés ≥ seuil par la Météo des forêts | — (contexte météo) | Amont | Contexte |
| 3 | Couverture des départs par le dispositif | Réalisations | Aval | Levier |
| 4 | Part des départs dans la zone prioritaire | Résultats | Aval | Levier (choix de zone) |
| 5 | Couverture temporelle du seuil | Réalisations | Aval | Levier (seuil) |
| 6 | Jours déclenchés sans départ (fausses alertes) | Moyens | Aval | Levier |
| 7 | Jours-dispositif consommés | Moyens | Amont | Levier |
| 8 | Surface médiane des feux couverts | Résultats | Aval | Levier (attaque) |
| 9 | ~~Surface brûlée annuelle~~ | Impacts | Aval | Contexte |
| 10 | ~~Part des feux de cause connue~~ | Réalisations | Aval | Levier (enquête) |

## B.2 Test du KPI : « si la valeur double ou est divisée par deux, qui fait quoi différemment ? »

- **9, barré pour cette décision.** 2022 représente 98,0 % de la surface brûlée en Gironde sur 2021-2025 : la valeur double ou se divise par deux selon qu'un grand feu a lieu ou non. Aucune règle de déclenchement ne changerait. Elle est suivie à côté de l'arbre, comme le polycopié le fait pour les bâtiments touchés.
- **10, barré pour cette décision.** Si la part de causes connues double, c'est le service d'enquête qui change sa pratique, pas le dispositif. Elle reste un indicateur de qualité de la donnée (section 11, « cause inconnue ») : la cause n'est renseignée que pour 45 % des feux de Gironde en 2021-2025.
- **1 et 2, conservés comme contexte.** Ils ne pilotent rien mais servent de dénominateurs : la base de la couverture et celle du coût.
- **3 à 8, conservés.** S'ils doublent ou se divisent par deux, le SDIS change la zone, le seuil ou le budget.

## B.3 Critère RACER le plus fragile (tableau 3)

| # | Indicateur conservé | Critère fragile | Raison |
|---|---|---|---|
| 1 | Départs de la saison | **Robuste** | Baisse si l'on déclare moins les petits feux : 29 départs en Gironde en 2024, 129 en 2025 |
| 2 | Jours ≥ seuil | **Crédible** | La Météo des forêts mesure un danger météo, pas une probabilité de feu : risque de contresens |
| 3 | Couverture | **Facile** | La Météo des forêts n'existe que depuis 2024 : proxy nécessaire avant |
| 4 | Part dans la zone | **Robuste** | Une commune peut sous-déclarer pour sortir de la zone |
| 5 | Couverture temporelle | **Facile** | Deux saisons comparables seulement (2024, 2025) |
| 6 | Fausses alertes | **Robuste** | Un feu non déclaré transforme un bon jour en fausse alerte |
| 7 | Jours-dispositif | **Accepté** | Le SDIS doit valider la conversion en jours-département équivalents |
| 8 | Surface médiane des feux couverts | **Facile** | Les jours de déploiement réel ne sont pas publiés (voir C.1) |

# C. GQM et arbre de KPIs

## C.1 Objectif, questions, mesures (section 5, tableau 6)

| Objectif | Questions | Mesures |
|---|---|---|
| À budget de dispositif donné, **maximiser la part des départs de feu de l'été 2027 qui surviennent pendant que le dispositif renforcé est déployé sur leur commune** | **Q1.** Le niveau annoncé la veille désigne-t-il les jours où les feux partent, et à quel coût en jours ? | 5, 2, 6, 7 |
| | **Q2.** Les départs se concentrent-ils sur une partie stable du territoire ? | 4, 1 |
| | **Q3.** Les feux qui partent sous dispositif restent-ils plus petits ? | 8 (**question sans mesure fiable**, voir ci-dessous) |

L'indicateur 3, la couverture, répond à l'objectif lui-même : c'est le KPI de décision. Les indicateurs 9 et 10 ne répondent à aucune question : supprimés.

**Manque de données signalé (section 5).** Pour répondre à Q3, il faut les dates et secteurs où le dispositif a réellement été déployé. Ils ne sont pas publiés et seront demandés au SDIS. Sans eux, comparer les feux « couverts » aux autres reviendrait à comparer des jours chauds à des jours frais : c'est le piège causalité / corrélation de la section 11.

## C.2 Arbre

![Arbre de KPIs, SDIS 33. En pointillés : indicateurs de contexte. À droite : indicateur compagnon suivi à côté de l'arbre.](img/arbre.png)

- **KPI de décision :** couverture des départs par le dispositif, C.
- **KPIs de pilotage :** P1 part des départs dans la zone prioritaire (p) ; P2 couverture temporelle dans la zone (c~z~) ; P3 couverture temporelle hors zone (c~h~).
- **Opérationnels :** densité de départs par commune, départs par commune et par an, départs par niveau annoncé, jours par niveau annoncé.
- **Contexte (pointillés) :** jours de danger annoncés ≥ seuil. On le suit, on ne le pilote pas.
- **À côté de l'arbre :** les jours déclenchés sans départ et les jours-dispositif consommés. Section 11, « détection » : rappel et fausses alertes sont inséparables. Optimiser la couverture seule pousserait à déclencher tous les jours.

## C.3 Relations écrites en équation (section 6.1)

**1. Exacte.** Un départ est soit dans la zone, soit hors zone :

> C = p × c~z~ + (1 − p) × c~h~

Vérification pour l'option C, saisons 2021-2025 : 0,319 × 0,481 + 0,681 × 0,028 = **0,173**, égal au C mesuré directement (17,3 %). Pour les options A et B, la règle est la même partout, donc c~z~ = c~h~ = C : seule la branche seuil agit.

**2. Exacte.** Couverture temporelle au seuil s : c(s) = Σ~n≥s~ F~n~ / Σ~n~ F~n~, où F~n~ est le nombre de départs un jour annoncé au niveau n.

**3. Approchée.** Coût d'une règle, en jours-département équivalents :

> Jours-dispositif ≈ part de surface de la zone × J(≥ seuil zone) + (1 − part de surface) × J(≥ seuil hors zone)

Approchée parce qu'elle suppose un coût proportionnel à la surface couverte. C'est à confirmer avec le SDIS, car le guet et les patrouilles ont des coûts fixes.

## C.4 Branche sur laquelle agit chaque option

| Option | Branche de l'arbre |
|---|---|
| **A.** Tout le département, « élevé » | Seuil seulement : c~z~ = c~h~ = c(3). Coût minimal. |
| **B.** Tout le département, « modéré » | Seuil seulement : c~z~ = c~h~ = c(2). C monte, fausses alertes et jours-dispositif aussi. |
| **C.** « Modéré » en zone, « élevé » ailleurs | Zone (P1), puis seuil différencié : c~z~ = c(2) et c~h~ = c(3) |

# D. Trois fiches KPI (section 7, tableau 7)

Les champs 11 (cible) et 12 (seuil d'action) sont traités en décembre. Le champ 11 donne ici la valeur de référence calculée.

## D.1 KPI de décision · Couverture des départs par le dispositif

| # | Champ | Contenu |
|---|---|---|
| 1 | Nom | Couverture des départs par le dispositif renforcé |
| 2 | Question servie | Objectif (sommet de l'arbre), via Q1 et Q2 |
| 3 | Définition | Sur 100 départs de feu de l'été, combien surviennent un jour où le dispositif renforcé est déclenché sur leur commune. |
| 4 | Formule | C = départs de juin à septembre dont le jour et la commune sont couverts par la règle ÷ départs de juin à septembre en Gironde. Règle : A = niveau ≥ 3 partout ; B = niveau ≥ 2 partout ; C = niveau ≥ 2 dans la zone prioritaire, ≥ 3 ailleurs. Niveau = niveau annoncé la veille (`niveau_j1`, jour d'émission + 1). Chaque feu est rattaché à la commune en vigueur le jour de l'alerte, puis à la commune d'aujourd'hui (dimension historisée) : aucun feu n'est exclu. |
| 5 | Unité | % |
| 6 | Sources | Entrepôt PostgreSQL `feux`, tables `gold.fait_incendie`, `gold.dim_commune` (historisée), `gold.fait_prevision_danger`, `gold.fait_meteo_jour`, alimentées par : BDIFF, Ministère de l'Agriculture (site IGN), https://bdiff.agriculture.gouv.fr/incendies, export type de feu F, 2006-2025 : `Année`, `Code INSEE`, `Date de première alerte` · Archives de la Météo des forêts, Météo-France, https://www.data.gouv.fr/datasets/archives-de-la-meteo-des-forets, saisons 2024-2025 : `date`, `num_dep`, `niveau_j1` · API Découpage administratif, Etalab, https://geo.api.gouv.fr/departements/33/communes : `code_insee`, `surface_ha` · Open-Meteo Historical Weather API (ERA5), https://open-meteo.com/en/docs/historical-weather-api, pour le proxy : `temperature_2m_max`, `relative_humidity_2m_min`, `wind_speed_10m_max`, `et0_fao_evapotranspiration`, `soil_moisture_0_to_7cm_mean`, `precipitation_sum` · Code officiel géographique, mouvements de communes, INSEE, https://www.insee.fr/fr/information/8740222 : `date_eff`, `com_av`, `com_ap` |
| 7 | Maille spatiale | Commune pour le calcul, département pour la restitution |
| 8 | Période et fréquence | Saison juin-septembre ; calcul en fin de saison, revue en octobre |
| 9 | Type | Réalisations · aval · levier |
| 10 | Propriétaire | Directeur départemental du SDIS 33 |
| 11 | Valeur de référence | Saisons 2021-2025 (proxy) : **A 2,4 %**, **B 48,4 %**, **C 17,3 %** (v2 : 15,8 %) des 417 départs de saison. Saisons 2024-2025 (Météo des forêts réelle) : A 6,3 %, B 62,2 %, C 22,0 %. Cible : décembre. |
| 12 | Seuil d'action | Décembre |
| 13 | Limites connues | Proxy avant 2024 (voir ci-dessous). Le dispositif n'est pas réellement déclenché de cette façon dans l'historique : C mesure ce que *chaque règle aurait couvert*, pas un effet sur les feux. Les petits feux non déclarés manquent au dénominateur. À lire toujours avec les jours-dispositif et les fausses alertes. |

**Faisabilité.** BDIFF : Gironde 2006-2025, 3 555 feux, commune et date d'alerte renseignées à 100 %, tous rattachés à une commune actuelle grâce à l'historique INSEE, dont 417 départs de saison sur 2021-2025. Météo des forêts : maille départementale uniquement, saisons 2024 à 2026, comparables à la BDIFF sur 2024-2025 seulement (238 jours). Open-Meteo : 2006-2025, 100 % des jours renseignés pour la Gironde.

**Proxy déclaré (section 8).** L'indicateur souhaité utilise le niveau Météo des forêts annoncé la veille, qui n'existe pas avant juin 2024. Pour 2021-2023, il est remplacé par un **score de danger météo** calculé avec Open-Meteo : moyenne des rangs centiles de 6 variables (température maximale, humidité minimale, vent, évapotranspiration, humidité du sol, pluie des 14 jours). Ce score est découpé en niveaux calés pour que, sur 2024-2025, la part de jours ≥ « modéré » (23,1 %) et ≥ « élevé » (2,1 %) soit celle de la Météo des forêts réelle. Accord avec le niveau réel : 86,6 % des jours, 88,2 % sur la limite « modéré ».

**Biais attendu.** Le proxy repose sur la météo observée et non sur une prévision : il devrait légèrement surestimer la couverture. Mesuré sur 2024-2025, l'écart est de −4 à +2 points selon l'option. La limite « élevé » repose sur 5 jours seulement, ce qui la rend instable (testé en E.4).

## D.2 KPI de pilotage P1 · Part des départs dans la zone prioritaire

| # | Champ | Contenu |
|---|---|---|
| 1 | Nom | Part des départs dans la zone prioritaire |
| 2 | Question servie | Q2 |
| 3 | Définition | Sur 100 départs de l'année, combien partent dans les communes de la zone prioritaire, qui couvrent 20 % de la surface du département. |
| 4 | Formule | Départs~zone,année~ ÷ départs~Gironde,année~. Zone : communes classées par densité de départs (départs / km²) sur **2006-2020**, ajoutées jusqu'à 20 % de la surface. Elle est définie avant la période mesurée, pour ne pas l'évaluer sur les données qui l'ont construite. Indice de concentration = part ÷ part de surface (1 = aucune concentration). |
| 5 | Unité | % et indice sans unité |
| 6 | Sources | BDIFF : `Année`, `Numéro`, `Code INSEE` · API Découpage administratif : `code_insee`, `surface_ha` · COG INSEE (mouvements de communes) pour rattacher les anciens codes |
| 7 | Maille spatiale | Commune (calcul), département (restitution) |
| 8 | Période et fréquence | Année civile ; mise à jour annuelle après validation BDIFF |
| 9 | Type | Résultats · aval · levier (choix de la zone) |
| 10 | Propriétaire | Chef du service prévision du SDIS 33 |
| 11 | Valeur de référence | **33,5 %** des départs 2021-2025 (v2 : 30,9 %) dans 20,2 % de la surface (62 communes), indice **1,66** ; 26,4 % en 2025. Moyenne annuelle 33,2 %, médiane 33,0 %. Cible : décembre. |
| 12 | Seuil d'action | Décembre |
| 13 | Limites connues | Petits effectifs : 3 départs sur 8 km² suffisent à placer une commune dans le haut du classement. La géographie des départs se déplace : la part baisse de 52 % (2021) à 26 % (2025). Effet de boucle possible : plus de patrouilles fait déclarer plus de petits feux dans la zone. |

**Faisabilité.** 2006-2025 ; commune renseignée à 100 % ; plus aucune ligne perdue. En v2, 20 lignes sur 3 555 (0,56 %) étaient perdues à la jointure à cause de 6 communes fusionnées (Cantenac, Cantois, Marcillac, Prignac-en-Médoc, Saint-Genis-du-Bois, Salignac). Elles sont maintenant rattachées à la commune nouvelle, qui est souvent dans la zone prioritaire : c'est ce qui fait monter P1.

| Année | Départs dans la zone (brut) | Départs en Gironde (base) | Part (normalisé) | Indice |
|---|---:|---:|---:|---:|
| 2021 | **34** | 65 | **52,3 %** | **2,59** |
| 2022 | **83** | **245** | **33,9 %** | **1,68** |
| 2023 | **34** | 103 | **33,0 %** | **1,64** |
| 2024 | 6 | 29 | 20,7 % | **1,03** |
| 2025 | **34** | 129 | **26,4 %** | **1,31** |
| **2021-2025** | **191** | **571** | **33,5 %** | **1,66** |

Sensibilité de P1 : zone à 10 % de la surface, 18,4 % des départs ; zone définie sur 2011-2020, 35,0 % ; zone définie par la surface brûlée, 27,7 % ; zone recalculée chaque année sur les 5 années précédentes, 36,3 % ; normalisation par la population, 22,2 %. Une zone fixée d'avance capte 1,1 à 1,8 fois sa part de surface, loin des 59 % qu'atteindrait une zone construite *a posteriori* sur 2021-2025.

## D.3 KPI de pilotage P2 / P3 · Couverture temporelle du seuil

| # | Champ | Contenu |
|---|---|---|
| 1 | Nom | Couverture temporelle du seuil, c(s) |
| 2 | Question servie | Q1 |
| 3 | Définition | Sur 100 départs de la saison dans un secteur, combien surviennent un jour où le niveau annoncé la veille atteignait le seuil s. P2 l'applique à la zone prioritaire, P3 au reste du département. |
| 4 | Formule | c(s) = Σ~n≥s~ F~n~ / Σ~n~ F~n~. Jour concerné = date d'émission ramenée à l'heure de Paris + 1 jour. Seuls les départs dans la fenêtre de publication de la Météo des forêts sont comptés ; ceux hors fenêtre sont publiés à côté. |
| 5 | Unité | % |
| 6 | Sources | Archives de la Météo des forêts : `date`, `num_dep`, `niveau_j1` · BDIFF : `Département`, `Code INSEE`, `Date de première alerte` |
| 7 | Maille spatiale | Département pour le niveau (aucune donnée infra-départementale), commune pour les départs |
| 8 | Période et fréquence | Saison de publication (début juin à fin septembre) ; fin de saison |
| 9 | Type | Réalisations · aval · levier (seuil) |
| 10 | Propriétaire | Chef du service prévision du SDIS 33 |
| 11 | Valeur de référence | Gironde, saisons 2024-2025 (Météo des forêts réelle) : **c(3) = 6,2 %**, **c(2) = 61,7 %** des 128 départs dans la fenêtre. Option C sur 2021-2025 (proxy) : P2 = c~z~ = 48,1 % ; P3 = c~h~ = 2,8 %. Cible : décembre. |
| 12 | Seuil d'action | Décembre |
| 13 | Limites connues | Petits effectifs : 5 jours « élevé » en deux saisons en Gironde, aucun « très élevé ». 30 départs de 2024-2025 sur 158 (19 %) sont hors fenêtre de publication. Le niveau est un danger météo, pas une probabilité de feu. Indicateur compagnon : part des jours déclenchés sans départ, 33 % au seuil « modéré » sur 2021-2025 (proxy). |

**Faisabilité.** Archives 2024, 2025 et 2026, mais la BDIFF s'arrête au 31/12/2025, donc 2 saisons comparables. Niveau renseigné pour 100 % des jours publiés.

# E. Consolider, calculer et tester le KPI de décision

## E.1 Consolidation

| Élément | Choix |
|---|---|
| Sources jointes | BDIFF × API Découpage administratif (clé : **code Insee**) ; BDIFF × Open-Meteo et BDIFF × Météo des forêts (clé : **département + jour**) |
| Maille retenue | Commune × jour pour le calcul ; département × saison pour la restitution |
| Entrepôt | PostgreSQL, architecture médaillon (bronze, silver, gold) ; commune historisée (SCD de type 2) avec le COG INSEE ; 4 tests automatiques, dont la non-perte des feux entre le brut et la couche gold |
| Lignes perdues | **Aucune** (v2 : 20 sur 3 555 à la jointure communes) ; aucune à la jointure météo (Open-Meteo couvre 100 % des jours) |

## E.2 KPI de décision, 2021-2025 (sur le modèle du tableau 9)

Niveau de danger estimé par le proxy pour toutes les années. Valeur brute : départs couverts. Base de normalisation : départs de la saison (juin-septembre). Valeur normalisée : C.

| Année | Base : départs de saison | A : couverts | A : C | B : couverts | B : C | C : couverts | C : C | Jours ≥ modéré | Jours ≥ élevé |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2021 | 23 | 0 | 0,0 % | 4 | 17,4 % | 4 | 17,4 % | 5 | 0 |
| 2022 | 203 | 0 | 0,0 % | 110 | 54,2 % | **34** | **16,7 %** | 31 | 0 |
| 2023 | 64 | 0 | 0,0 % | 14 | 21,9 % | **6** | **9,4 %** | 15 | 0 |
| 2024 | 25 | 0 | 0,0 % | 5 | 20,0 % | 2 | 8,0 % | 10 | 0 |
| 2025 | 102 | 10 | 9,8 % | 69 | 67,6 % | 26 | 25,5 % | 45 | 5 |
| **2021-2025** | **417** | **10** | **2,4 %** | **192** | **48,4 %** | **72** | **17,3 %** | **106** | **5** |
| Jours-dispositif | | 5 | | 106 | | 25,4 | | | |
| Départs couverts par jour-dispositif | | 2,0 | | 1,9 | | **2,8** | | | |

## E.3 Moyenne, médiane, poids de l'année la plus lourde (section 9.3)

| Option | Moyenne annuelle | Médiane annuelle | Période agrégée |
|---|---:|---:|---:|
| A | 2,0 % | 0,0 % | 2,4 % |
| B | 36,2 % | 21,9 % | 48,4 % |
| C | **15,4 %** | **16,7 %** | **17,3 %** |

**2022** pèse **48,7 %** des départs de saison de la période. L'écart entre la médiane de B (21,9 %) et son agrégat (48,4 %) vient des deux grosses saisons, 2022 et 2025, où « modéré » a été annoncé souvent et où beaucoup de feux sont partis. La médiane décrit la saison ordinaire et c'est elle qui sert la décision : en saison ordinaire, B couvre environ un départ sur cinq. L'option C est la plus régulière d'une année à l'autre.

## E.4 Test de sensibilité

| Variante | C option A | C option B | C option C | Jours A / B / C |
|---|---:|---:|---:|---:|
| Référence | 2,4 % | 48,4 % | **17,3 %** | 5 / 106 / 25,4 |
| Limite « élevé » calée sur la Nouvelle-Aquitaine (2,7 % des jours) | 3,4 % | 48,4 % | **18,2 %** | 8 / 106 / 27,8 |
| Limite « élevé » = 5 % des jours les plus dangereux | 5,3 % | 48,4 % | **19,9 %** | 13 / 106 / 31,8 |
| Limite « modéré » calée sur la Nouvelle-Aquitaine (18,5 % des jours) | 2,4 % | 44,6 % | **15,1 %** | 5 / 87 / 21,6 |
| Zone prioritaire à 10 % de la surface | 2,4 % | 48,4 % | 9,8 % | 5 / 106 / 15,3 |
| Contrôle : Météo des forêts réelle, 2024-2025 | 6,3 % | 62,2 % | 22,0 % | — |

**La conclusion ne change pas.** Dans toutes les variantes, l'option A couvre au plus 6 % des départs, B entre 45 % et 62 %, C entre 10 % et 22 %. Le classement B > C > A en couverture est stable.

## E.5 Lecture

1. En valeur brute, B « couvre » 192 départs contre 72 pour C, et l'on choisirait B. Rapporté aux jours de dispositif payés, C couvre 2,8 départs par jour contre 1,9 pour B.
2. Le chiffre normalisé montre surtout que la règle supposée actuelle (A) ne couvre presque aucun départ : 2,4 % sur 2021-2025, 6,2 % avec la Météo des forêts réelle. La plupart des feux de Gironde partent par niveau « modéré ».
3. Cette lecture résiste au test de sensibilité et à la mise à jour des données (version 3) : le classement des options ne bouge pas, et l'avantage de C par jour payé se renforce. Le choix entre B et C dépend du nombre de jours-dispositif que le budget 2027 permet, que nous demanderons au SDIS pour fixer cible et seuil en décembre.

# F. Effets pervers et éthique (sections 3 et 11)

**Risque 1 · Goodhart.** Si la couverture devient la cible, le moyen le plus simple de la faire monter est de déclencher plus souvent, ou de moins déclarer les petits feux partis hors dispositif. **Risque 2 · stigmatisation.** P1 publié désigne nommément des communes « prioritaires » : effet sur leur image, le tourisme et l'immobilier, et incitation pour une commune à sous-déclarer pour sortir de la liste.

**Parade.** Ne jamais publier C sans les jours-dispositif et les fausses alertes. Le contrôler par un indicateur produit par quelqu'un d'autre : les alertes reçues par le CTA-CODIS et les détections satellites, comme le préconise la section 11. Les détections NASA FIRMS sont maintenant dans l'entrepôt, mais elles ne suffisent pas encore : sur 2012-2017, seuls 7 des 22 feux de Gironde de 10 ha ou plus ont été vus par le satellite VIIRS, et presque aucun petit feu. Ce contrôle vaut pour les grands feux, pas pour les départs. Publier la zone à la maille du massif ou du secteur de centre de secours, jamais comme un classement de communes.

# Annexe · Questions à poser au SDIS 33 avant décembre

1. Quelle est la règle de déclenchement actuelle ? (L'option A suppose « élevé » sur tout le département.)
2. Quel est le coût d'une journée de dispositif, et comment varie-t-il avec la surface couverte ? Cela valide l'équation approchée C.3 n° 3. Les comptes publics (OFGL) donnent seulement l'enveloppe : 214,9 M€ de dépenses totales du SDIS 33 en 2025, soit 126 € par habitant, dont 157,3 M€ de personnel. Ils ne permettent pas d'isoler le dispositif renforcé.
3. Combien de jours-dispositif le budget 2027 permet-il ? Ce sera la base de la cible, avec la méthode « politique » ou « historique » du tableau 10.
4. Pouvez-vous transmettre les dates et secteurs de déploiement réel 2021-2025 ? Ils sont nécessaires pour répondre à Q3.
