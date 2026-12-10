# Spécification du projet : fil conducteur

**Projet :** feux de forêt en Nouvelle-Aquitaine, commande du SDIS 33 (Gironde) · **Groupe G4 :** Ahmed ABBADI, Amine ASBANE, Mathis TE · **Mise à jour :** 2026-12-08

Ce document suit le raisonnement du groupe, de la commande jusqu'aux recommandations. Pour chaque étape, il donne la question posée, ce qui a été décidé et pourquoi, les formules utilisées et le fichier où se trouve le détail. Il ne recopie pas les autres pièces : les définitions sont dans le [glossaire](glossaire.md), les décisions numérotées (Dxxx) dans le [journal des décisions](journal-decisions.md), les fiches d'indicateurs dans le [dossier KPI](../kpi/G4_Atelier1_KPI_v3.md), la chronologie détaillée dans le [compte rendu des travaux](compte-rendu-travaux.md).

---

## Étape 0. La commande

**Question.** Que demande la direction du SDIS 33 ?

Après le feu de Saumos (juillet 2026), la direction doit prendre deux décisions pour l'été 2027 :

- **D1. Où concentrer les moyens** : quelles communes ou quels secteurs surveiller en priorité.
- **D2. Quand déclencher le dispositif renforcé** (patrouilles, guet, engins prépositionnés) : à partir de quel niveau de la Météo des forêts annoncé la veille.

Elle demande aussi de situer la Gironde dans la région et en France.

**Source :** [document de cadrage](sources/sujets/UE01.A%20—%20Document%20de%20cadrage%20du%20projet.md).

## Étape 1. Analyser la commande

**Question.** Quelles questions, si on y répond, changent la décision ? Quels mots ne comprend-on pas ?

Chaque membre a fait son analyse ([Mathis](analyse/commande-mathis-te.md), [Ahmed](analyse/commande-ahmed-abbadi.md), [Amine](analyse/commande-Amine%20ASBANE.md)). Une question n'est gardée que si elle passe le test : « si la réponse est X, la direction fait A ; si elle est Y, elle fait B ; si A = B, la question est inutile ».

Les questions retenues ont été regroupées par famille et codées. Elles sont toutes écrites en SQL dans [`sql/questions.sql`](../sql/questions.sql) :

| Famille | Codes | Décision servie |
|---|---|---|
| Où (localisation) | LOC-1 à LOC-4 | D1 |
| Quand (mois, heure, jour, tendance) | TEMP-1 à TEMP-4 | D1, D2 |
| Météo des jours de départ | MET-1 à MET-4 | D2 |
| Indice Météo des forêts | IND-1 à IND-6 | D2 |
| Comparaison des territoires | TER-1 à TER-3 | contexte |
| Ampleur (grands feux) | AMP-1, AMP-2 | D1 |
| Causes | CAU-1 | contexte |
| Détection satellite | DET-1 à DET-3 | contexte |
| Activité et budget du SDIS | SDIS-1, SDIS-2 | contexte (coûts) |

Les mots incompris (départ de feu, dispositif renforcé, seuil, niveau, etc.) sont devenus les premières entrées du [glossaire](glossaire.md).

## Étape 2. Trouver et trier les sources

**Question.** Quelles données publiques permettent de répondre, et laquelle retenir pour chaque rôle ?

Quinze sources ont été repérées, puis réduites à une source par rôle pour éviter de compter deux fois la même chose ([inventaire](entrepot/03-sources-de-donnees.md), [licences](sources.md), fiches d'identité dans [`docs/sources/`](sources/)) :

| Rôle | Source retenue | Période |
|---|---|---|
| Les feux (la cible) | BDIFF, base de données sur les incendies de forêt en France | 2006-2025 |
| L'indice à évaluer | Archives de la Météo des forêts (Météo-France) | saisons 2024-2026 |
| Le territoire | geo.api.gouv.fr + mouvements de communes INSEE (COG) | en vigueur + historique depuis 2006 |
| La météo observée | Open-Meteo (réanalyse ERA5) | 2006-2025 |
| La détection | NASA FIRMS (VIIRS) | 2012-2025 |
| Les moyens du SDIS | Interventions DGSCGC, comptes OFGL | 2008-2024, 2012-2025 |
| La distance des secours | IGN BD TOPO, casernes de pompiers (D017) | situation 2026 |

Sources écartées : stations Météo-France, FWI Copernicus, Corine Land Cover, BD Forêt (redondantes ou trop lourdes pour un grain département × jour). Point d'attention : la BDIFF n'est pas sous Licence Ouverte (usage non commercial, citation obligatoire).

## Étape 3. Fixer le sens des mots avant de compter

**Question.** Que compte-t-on exactement, pour que deux personnes obtiennent le même chiffre ?

Décisions de sens (détail dans le [journal](journal-decisions.md)) :

| Décision | Règle |
|---|---|
| D001 | Un **départ de feu** = une fiche BDIFF, datée par sa **date de première alerte**. |
| D002 | Un feu est comparé au **niveau annoncé la veille** (échéance J+1). |
| D003 | Grain commun : **un département × un jour**. |
| D004 | **Saison feux** = juin à septembre (publication de la Météo des forêts). |
| D005 | Surfaces en **hectares**, deux nomenclatures BDIFF harmonisées. |
| D006 | Cause vide = **« Inconnue »**, jamais devinée. |
| D007 | Décès et bâtiments détruits gardés en silver, **jamais exposés** en gold. |

**Formules de cette étape**

- Surface en hectares : `surface_ha = surface_m² / 10 000`.
- Harmonisation des surfaces BDIFF (nomenclature changée en 2023) : `autres surfaces naturelles = « Autres surfaces naturelles hors forêt »` si la colonne existe (avant 2023), sinon `« Surface autres terres boisées » + « Surfaces non boisées naturelles »`.
- Jour concerné par une prévision : `date cible = date d'émission + 1 jour` (J+1) ou `+ 2 jours` (J+2).

## Étape 4. Construire l'entrepôt

**Question.** Comment rendre les chiffres reproductibles et vérifiables ?

Architecture médaillon ([architecture](entrepot/02-architecture-medaillon.md), [modèle UML](entrepot/04-modele-uml.md), [graphe de connaissance](entrepot/01-graphe-de-connaissance.md)) :

- **Bronze** : copie brute, tout en texte, avec le fichier et la ligne d'origine.
- **Silver** : typage, unités, codes harmonisés, dédoublonnage, contrôles qualité.
- **Gold** : schéma en étoile (faits : incendie, prévision de danger, météo du jour, détection satellite, activité du SDIS ; dimensions : date, commune historisée, département, niveau, cause).
- **bi** : vues lues par Power BI.

Premier entrepôt sur DuckDB (18/11), remplacé par PostgreSQL le 7/12 (D009) pour être partagé et lu par Power BI. Le pipeline est rejoué en entier à chaque exécution (`pipeline/pipeline_medaillon.py`, environ 1 minute).

Décisions de cette étape : D009 (PostgreSQL), D010 (commune historisée), D011 (communes déjà fusionnées), D012 (FIRMS réintégrée), D013 (moyens du SDIS), D014 (carte sur la commune d'aujourd'hui), D015 (bornes de période calculées).

**Formules de cette étape**

- **Dédoublonnage** : une ligne par clé (BDIFF : année + numéro ; Météo des forêts : département + date ; FIRMS : capteur + satellite + date + heure + position). En cas de doublon, la ligne ingérée le plus récemment gagne.
- **Commune historisée (SCD2)** : un feu pointe vers la version de sa commune telle que `date_debut ≤ date d'alerte ≤ date_fin`. Chaque mouvement INSEE clôt la version précédente la veille de sa date d'effet.
- **Rattachement d'une détection satellite** à la commune la plus proche, si elle est à 5 km ou moins :
  `distance (km) = 111,2 × √( (lat_commune − lat_point)² + ((lon_commune − lon_point) × cos(lat_point))² )`
  (approximation plane : 1 degré de latitude ≈ 111,2 km).
- **Test T3 (non-perte)** : nombre de feux distincts du brut = nombre de feux en gold, et `| surface totale brute − surface totale gold | < 1 m²`.
- **Période calculée (D015)** : calendrier du 1er janvier de la première date au 31 décembre de la dernière, toutes sources ; saisons comparables = années où existent à la fois la BDIFF et la Météo des forêts (2024-2025 aujourd'hui).

**Vérification :** 4 tests automatiques (`sql/tests.sql`, vue `gold.v_tests`) : périodes de commune sans chevauchement (T1), une seule version courante (T2), non-perte (T3), requête à date (T4).

## Étape 5. Préparer les variables météo

**Question.** Comment décrire la sécheresse d'un jour avec des variables connues la veille ?

Table `gold.ml_departement_jour` (un département de la région × un jour, 2006-2025), construite dans [`sql/gold_alimentation.sql`](../sql/gold_alimentation.sql).

**Formules**

- Pluie des 7 jours : `pluie_7j = Σ pluie` sur le jour et les 6 jours précédents.
- Pluie des 30 jours : `pluie_30j = Σ pluie` sur le jour et les 29 jours précédents.
- Température maximale moyenne sur 7 jours : `tmax_moy_7j = moyenne(tmax)` sur 7 jours.
- Évapotranspiration sur 30 jours : `etp_30j = Σ ETP` sur 30 jours.
- **Bilan hydrique sur 30 jours** : `bilan_hydrique_30j = pluie_30j − etp_30j` (négatif = le sol perd plus d'eau qu'il n'en reçoit).
- **Jours sans pluie** : nombre de jours depuis le dernier jour où il est tombé au moins 1 mm.
- Jour avec feu : `feu = 1` si au moins un départ dans le département ce jour-là, sinon 0.
- **Cible du modèle** : `feu_lendemain = feu du jour suivant`. Elle vaut « inconnue » (NULL, jamais 0) pour les Pyrénées-Atlantiques en 2010-2011, absentes de la BDIFF.

## Étape 6. Répondre aux questions (exploration)

**Question.** Que disent les données sur D1 et D2 ?

Les réponses sont calculées depuis PostgreSQL dans [`nouvelle_aquitaine.ipynb`](../nouvelle_aquitaine.ipynb) (partie 2) et dans [`docs/resultats-requetes.md`](resultats-requetes.md). Les trois requêtes décisionnelles sont dans [`sql/requetes_decisionnelles.sql`](../sql/requetes_decisionnelles.sql) :

- **R1 (D1)** : départs par commune de Gironde sur les 10 dernières années, rattachés à date puis regroupés sur la commune d'aujourd'hui.
- **R2 (D2)** : pour chaque seuil possible, jours de dispositif et départs couverts.
- **R3 (D2, contexte)** : un même niveau annoncé donne-t-il autant de feux en Gironde, dans la région et en France ?

**Formules**

- Part des jours avec feu pour un niveau annoncé : `jours avec au moins un départ / jours annoncés à ce niveau` (R3, IND-2, TER-1).
- Départs par jour : `départs / jours annoncés à ce niveau` (R3).
- Densité de départs d'une commune : `départs / surface (ha) × 1 000` (départs pour 1 000 ha) (LOC-4).
- Part de la surface brûlée due aux grands feux : `surface des feux ≥ 100 ha / surface totale` (AMP-1).
- Taux de jours avec feu par décile : chaque variable météo est découpée en 10 groupes de même effectif (déciles), puis `jours avec feu du décile / jours du décile` (vue `bi.meteo_decile`).
- **Corrélation de Pearson** entre une variable et le fait qu'un feu parte : `r = cov(x, feu) / (σ_x × σ_feu)`, entre −1 et 1 (vue `bi.meteo_correlation`). La **corrélation de Spearman** est la même formule appliquée aux rangs. Ce sont des liens, jamais présentés comme des causes.
- Jour « chaud et sec » : `tmax ≥ 23 °C` et `humidité minimale ≤ 45 %` ; on compare la part des jours et la part des feux de ce régime (vue `bi.meteo_regime`).
- Dépense du SDIS par habitant : `dépenses totales / population` (SDIS-2).

**Principaux résultats** (détail dans le [compte rendu](compte-rendu-travaux.md#6-résultats-clés)) : la plupart des feux de Gironde partent un jour annoncé « modéré » ; 62 communes (20 % du territoire) concentrent 45 % des feux de 2006-2025 ; les feux partent surtout par air sec et chaud.

## Étape 6 bis. Les questions de recherche

**Question.** Pourquoi un feu devient-il grand ? La distance des secours compte-t-elle ? Les feux d'origine humaine sont-ils évitables ? Les jours à risque deviennent-ils plus fréquents ? Y a-t-il plus de feux là où vivent les gens ?

Document : [questions-recherche.md](questions-recherche.md), vues `bi.qr_*` de [`sql/recherche.sql`](../sql/recherche.sql) (D018).

**Formules**

- Part des grands feux : `feux de 10 ha ou plus / feux`, par département, et selon la météo du jour du départ (`bi.qr_taille_meteo`).
- Distance à la caserne la plus proche (vol d'oiseau, km) : `111,2 × √((lat_c − lat_k)² + ((lon_c − lon_k) × cos(lat_c))²)`, depuis le centre de la commune c vers chaque caserne k en service ; on garde le minimum (`bi.qr_commune_caserne`).
- Part des causes humaines : `feux d'accident, d'imprudence ou de travaux / feux de cause connue`, par période de 5 ans (`bi.qr_causes_periode`).
- Jour très sec : `humidité minimale < 35 %` (seuil choisi parmi 25 combinaisons d'humidité et de jours sans pluie, notebook piste 3.5) ; tendance = pente de la régression du nombre de jours très secs sur l'année.

**Résultats [mesuré]** : la vitesse de propagation n'est pas mesurable (BDIFF sans durée) ; au-delà de 9 km d'une caserne, 25,5 % des feux dépassent 1 ha, contre 15,0 % à moins de 3 km ; la malveillance passe de 6 % à 31 % des causes connues ; aucune tendance du nombre de jours très secs sur 2006-2025.

## Étape 7. De la décision aux indicateurs (atelier KPI)

**Question.** Quel chiffre permet de choisir la règle de déclenchement de l'été 2027 ?

La décision D2 est formulée comme un choix entre trois options :

- **A.** Tout le département, dès le niveau « élevé » (la règle actuelle n'est pas publiée [non trouvé] : A n'est qu'une option comparée).
- **B.** Tout le département, dès « modéré ».
- **C.** Dès « modéré » dans une **zone prioritaire** couvrant 20 % de la surface, dès « élevé » ailleurs.

Les fiches complètes, l'arbre de KPI, les tests de sensibilité et les effets pervers sont dans le [dossier KPI](../kpi/G4_Atelier1_KPI_v3.md). Le calcul est dans [`G4_Atelier1_calcul.ipynb`](../G4_Atelier1_calcul.ipynb) et dans la vue `bi.kpi_options` ([`sql/kpi_powerbi.sql`](../sql/kpi_powerbi.sql)).

**Formules**

- **Zone prioritaire** : les communes de Gironde sont classées par densité de départs sur 2006-2020 (`départs 2006-2020 / surface × 1 000`), de la plus forte à la plus faible, puis ajoutées tant que la surface cumulée avant elles reste sous 20 % de la surface du département. La zone est définie **avant** la période évaluée (2021 et après), pour ne pas se valider sur ses propres données.
- **KPI de décision, couverture des départs** :
  `C = départs de la saison survenus un jour où la règle déclenche le dispositif sur leur commune / départs de la saison`
  avec A : niveau J+1 ≥ 3 partout ; B : niveau ≥ 2 partout ; C : niveau ≥ 2 en zone, ≥ 3 ailleurs.
- **P1, part des départs dans la zone prioritaire** : `p = départs dans la zone / départs en Gironde`.
- **Indice de concentration** : `part des départs dans la zone / part de la surface de la zone` (1 = aucune concentration).
- **P2 / P3, couverture temporelle au seuil s** : `c(s) = Σ_{n ≥ s} F_n / Σ_n F_n`, où `F_n` est le nombre de départs un jour annoncé au niveau n. P2 s'applique à la zone (c_z), P3 au reste (c_h).
- **Décomposition exacte** : `C = p × c_z + (1 − p) × c_h`. Vérification pour l'option C sur 2021-2025 : 0,319 × 0,481 + 0,681 × 0,028 = 0,173.
- **Coût d'une règle en jours-dispositif équivalents** (approximation, coût supposé proportionnel à la surface) :
  `jours-dispositif = s_z × J_zone + (1 − s_z) × J_hors zone`, où `s_z` est la part de surface de la zone et `J` le nombre de jours où le seuil est atteint.
- **Efficacité** : `départs couverts par jour-dispositif = départs couverts / jours-dispositif`.
- **Jours déclenchés sans départ** (fausses alertes) : `jours déclenchés sans aucun départ couvert / jours déclenchés`.
- **Poids de l'année la plus lourde** : `départs de 2022 / départs de 2021-2025` (48,7 %), lu avec la moyenne et la médiane annuelles.
- **Proxy du niveau avant 2024** (la Météo des forêts n'existe pas avant juin 2024) :
  1. pour chaque jour de saison, 6 variables Open-Meteo sont orientées pour que « plus grand = plus dangereux » : température maximale (+), humidité minimale (−), vent maximal (+), évapotranspiration (+), humidité du sol (−), pluie des 14 jours (−) ;
  2. chaque variable est remplacée par son rang centile (entre 0 et 1) ;
  3. `score = moyenne des 6 rangs centiles` ;
  4. les seuils sont calés sur 2024-2025 : `t2 = quantile du score à (1 − f2)` et `t3 = quantile à (1 − f3)`, où f2 et f3 sont les parts réelles des jours annoncés ≥ « modéré » (23,1 %) et ≥ « élevé » (2,1 %) ;
  5. `niveau proxy = 1 + [score ≥ t2] + [score ≥ t3]`.
  Accord avec le niveau réel sur 2024-2025 : 86,6 % des jours.

**Résultat** : sur 2021-2025, l'option A couvre 2,4 % des départs, B 48,4 %, C 17,3 %. C couvre 2,8 départs par jour-dispositif, contre 1,9 pour B. Le classement résiste aux tests de sensibilité.

## Étape 7 bis. Les objectifs SMART, le bruit et le ROI (dossier KPI)

**Question.** Quel résultat chiffré viser pour chaque question, à partir de la situation d'aujourd'hui, et l'écart visé dépasse-t-il la variation normale d'une année à l'autre ?

Dossier : [`kpi/`](../kpi/README.md) (parties A à H de la consigne), vues `bi.kpi_serie`, `bi.kpi_bruit`, `bi.objectif` de [`sql/kpi_bruit.sql`](../sql/kpi_bruit.sql). Cinq objectifs retenus (O1 à O5), dix indicateurs (I1 à I10).

**Formules**

- Bruit d'un indicateur : écart-type annuel, plus forte variation d'une année à la suivante, bornes des moyennes sur trois ans ; tendance testée par la pente et la corrélation avec l'année.
- Seuil d'alerte : au-delà de la valeur la plus extrême observée en moyenne sur trois ans (cinq pour les petits effectifs).
- `ROI = (bénéfices − coûts) / coûts`, sur 5 ans (2027-2031) ; efficacité minimale = `coût / bénéfice plafond`.

Les recommandations (étape 10) ne viennent qu'après ces objectifs, et chacune en sert un.

## Étape 8. Préparer le machine learning

**Question.** Peut-on prévoir un jour de feu mieux que l'indice ?

Partie 3 de [`nouvelle_aquitaine.ipynb`](../nouvelle_aquitaine.ipynb). Aucun modèle n'est encore entraîné : la table et le plan sont prêts.

**Formules**

- **Centrage-réduction** avant l'ACP et le k-means : `z = (x − moyenne) / écart-type`.
- **ACP** : on garde le nombre de composantes qui expliquent au moins 80 % de la variance cumulée des variables météo.
- **k-means** : regroupe les jours en k groupes en minimisant l'inertie (somme des distances au carré de chaque jour au centre de son groupe). k est choisi avec le **score de silhouette** `s = (b − a) / max(a, b)`, où a est la distance moyenne d'un point à son groupe et b au groupe voisin le plus proche (k = 4 retenu pour les jours).
- **Profils de communes** : départs pour 1 000 ha, surface médiane brûlée, part des départs en été (juin-septembre) et au printemps (mars-avril), part des causes humaines ; communes avec au moins 3 départs.

**Résultat** : la cible est rare (6,4 % des département × jour) ; un axe de sécheresse résume l'essentiel de la météo ; un régime « chaud et sec » fait 22 % des jours et 60 % des feux.

## Étape 9. Restituer à la direction (Power BI)

**Question.** Comment rendre la réponse lisible par une direction qui n'est pas technicienne ?

Rapport `powerbi/feux de forêt.pbip`, construit sur les vues `bi`, version « direction générale » : chaque titre est la conclusion chiffrée, sans jargon (« feu », « renfort », « communes prioritaires »). 14 pages, dans l'ordre du raisonnement : les constats (quand renforcer, où renforcer, le danger annoncé, contexte, météo et feux, causes et taille, quand le risque explose, les constats en chiffres), les questions de recherche, les objectifs SMART, puis les recommandations (que faire, ce que visent les actions, débroussaillement, tourisme et coûts), et en dernière page la comparaison des territoires (Gironde face aux départements de Nouvelle-Aquitaine et de France). Chaque page cite ses sources en bas. Guide : [`docs/powerbi/guide-rapport-powerbi.md`](powerbi/guide-rapport-powerbi.md).

Mesures principales : feux couverts par règle, jours de renfort, feux par jour de renfort, part des feux dans les communes prioritaires. Les formules sont celles de l'étape 7.

## Étape 10. Recommander

**Question.** Que conseiller au SDIS 33, et à quel coût ?

Document : [recommandations au SDIS](recommandations-sdis.md), vues dans [`sql/recommandations.sql`](../sql/recommandations.sql). Chaque recommandation est rattachée à un objectif SMART (colonne `objectif` de `bi.reco_action`).

**Formules**

- Feux par heure d'alerte et par mois : `départs du créneau / départs totaux`.
- Pression touristique (approximation) : feux des communes du littoral comparés au reste de la Gironde, l'été et le reste de l'année.
- **Coût évité par la prévention** : `surface brûlée évitée × coût de reboisement + coût de lutte évité`, avec un reboisement de 2 000 à 4 000 € par hectare [sourcé, DGPE citée par le Sénat, rapport n° 856, 2022]. Exemple [estimé] : les 28 728 ha de 2022 représentent 57 à 115 M€ de reboisement seul.

## Ce qui reste ouvert

- **À demander au SDIS 33** : la liste complète est dans [demandes-sdis33.md](demandes-sdis33.md) (règle actuelle, coût d'un jour de renfort, dates de renfort réel, délai d'arrivée des secours, moyens par feu, coût d'une enquête de cause).
- **Limites des données** : deux saisons seulement où la Météo des forêts et la BDIFF se recoupent (2024-2025) ; FIRMS (satellite) limité à deux passages par jour ; 61 % des causes inconnues en Gironde.
- **Dossier KPI** : complet (parties A à H) dans [`kpi/`](../kpi/README.md). L'effet réel des actions reste à mesurer après leur mise en place (plan d'attribution).
