---
title: "Dossier KPI : C. Fiches d'indicateurs et jeu v0 · D. Référence, bruit, seuil d'alerte"
subtitle: "Groupe G4 · Ahmed ABBADI, Amine ASBANE, Mathis TE · MD5 HETIC 2026/2027 · version du 8 décembre 2026"
---

Parties **C** et **D** de la consigne. Le plan du dossier est dans le [README](README.md). Les objectifs O1 à O5 et les questions Q1 à Q9 sont définis dans [`G4_KPI_objectifs_classement_ROI.md`](G4_KPI_objectifs_classement_ROI.md) ; les termes en italique dans le [glossaire du dossier KPI](G4_KPI_decisions_glossaire.md#h2-glossaire). Les fiches de l'atelier 1 (couverture par les options A, B, C ; P1 ; P2/P3) restent dans [`G4_Atelier1_KPI_v3.md`](G4_Atelier1_KPI_v3.md) : le jeu v0 ci-dessous les remplace ou les reprend (voir C.12).

**Sources des champs** (fiches complètes dans [`docs/sources/`](../docs/sources/)) :
- **BDIFF** : Base de données des incendies de forêt, https://bdiff.agriculture.gouv.fr/incendies, export 2006-2025. Champs `Année`, `Numéro`, `Code INSEE`, `Date de première alerte`, `Surface parcourue (m2)`, `Nature` (cause).
- **ERA5** : Open-Meteo Historical Weather API (réanalyse ERA5), https://open-meteo.com/en/docs/historical-weather-api, point de la préfecture. Champs `relative_humidity_2m_min`, `precipitation_sum`.
- **COMMUNES** : API Découpage administratif, https://geo.api.gouv.fr (`code`, `surface`, `population`, `centre`) et COG INSEE 2026, mouvements de communes (`date_eff`, `com_av`, `com_ap`).
- **BD TOPO** : IGN, couche `BDTOPO_V3:zone_d_activite_ou_d_interet`, `nature = 'Caserne de pompiers'`, Licence Ouverte, extraction du 8/12/2026 (`data/referentiels/casernes_bdtopo.csv`).

**Calcul des séries annuelles (bruit).** Les valeurs des sections D viennent de la requête [`sql/kpi_bruit.sql`](../sql/kpi_bruit.sql), commitée, lancée sur la couche `gold` / `bi` que lisent les indicateurs. Pour chaque indicateur : moyenne, écart-type, minimum, maximum, pente par an et corrélation avec l'année (test de tendance), plus forte variation d'une année à la suivante, et moyennes glissantes sur trois ans (cinq pour les petits effectifs).

**Historique retenu pour le bruit : Gironde, 2006-2025.** C'est toute la BDIFF disponible et toute la période où l'ERA5 est chargée. On garde 2022 dans le calcul du bruit, car un tel été peut se reproduire, mais on lit les hectares avec et sans 2022.

**Règle commune pour le seuil d'alerte.** Le seuil est placé au-delà de la valeur la plus extrême observée en moyenne glissante sur la même durée que la lecture de l'objectif (trois ans ou cinq ans). Il n'est pas la cible de l'objectif : il déclenche une décision écrite.

---

# C.1 I1 · Couverture des feux d'été par les jours de renfort (KPI principal de Q1, objectif O1)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q1 ; O1 (au moins 32 % des feux d'été sous renfort). |
| 2 | Formule | Numérateur : feux de Gironde de juin à septembre partis un *jour très sec*. Dénominateur : feux de Gironde de juin à septembre. Unité : %. |
| 3 | Paramètres | Seuil d'humidité minimale : 35 %, choisi parmi 25 combinaisons d'humidité et de jours sans pluie (notebook, piste 3.5). Le baisser à 30 % réduit les jours de renfort et la couverture ; le relever à 40 % fait l'inverse. Changer un paramètre change la règle de déclenchement, donc la décision D2. Fenêtre « été » : juin-septembre, celle de la Météo des forêts. |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; saisons 2006-2025 ; un département et un jour ; calcul chaque octobre. |
| 5 | Source exacte et champs | BDIFF (`Date de première alerte`, `Code INSEE`) ; ERA5 (`relative_humidity_2m_min`, `precipitation_sum`) ; table `gold.ml_departement_jour` (`nb_feux`, `hr_min_pct`). |
| 6 | Lignes utilisables | 100 % : 7 305 jours sur 7 305 ont l'humidité et la pluie ; 3 555 feux sur 3 555 ont une date et une commune [mesuré]. |
| 7 | Proxy et biais | **Proxy :** la météo observée le jour même (ERA5) remplace la prévision connue la veille, qui n'est pas archivée pour l'humidité. **Biais :** surestimation probable de la couverture, car une prévision se trompe parfois ; non mesuré. |
| 8 | Décision éclairée | Garder, élargir ou resserrer la règle « jours très secs » pour l'été suivant. |
| 9 | Propriétaire | Calcule : l'équipe data (pipeline). Relit : le chef du service prévision du SDIS 33. |

**RACER**
- **Relevant :** il mesure directement ce que la commande demande pour D2 : la part des feux qu'une règle de déclenchement couvre.
- **Accepted :** acceptable pour les deux groupes de chefs de centre, car il se lit avec le nombre de jours (I2) et les jours sans feu (I3), ce qui répond aux deux critiques ; non encore présenté au SDIS.
- **Credible :** calculé sur la BDIFF officielle et une réanalyse reconnue, avec un biais déclaré.
- **Easy :** une requête sur une table existante, recalculée par le pipeline en environ une minute.
- **Robust :** pas de tendance (pente +0,55 point par an, corrélation 0,17) mais un fort bruit annuel ; robuste seulement en moyenne sur trois saisons.

**Détournement :** le SDIS peut faire monter I1 en déclenchant aussi des jours qui ne sont pas très secs (par exemple tous les week-ends d'août). La couverture monte, le coût aussi, sans que la règle soit meilleure.
**Garde-fou :** I2, nombre de jours de renfort par an (indicateur de volume), avec un plafond fixé à l'avance : 26 jours en moyenne.
**Risque résiduel :** le garde-fou ne voit pas un déplacement des jours : on peut garder 26 jours mais choisir des jours différents de la règle. Un contrôle par échantillon (dates de renfort réel comparées à la règle) est nécessaire, et demande les dates au SDIS.

**D. Référence, bruit, seuil d'alerte**
- **Référence :** moyenne 2016-2025 de la même règle, même fenêtre juin-septembre (saisonnalité tenue) : 29,8 %. Choisie avant de lire les résultats 2027.
- **Bruit [mesuré] :** pas de tendance (corrélation 0,17). Écart-type annuel 19,0 points ; de 0 % (2021) à 63,7 % (2025) ; plus forte variation d'une année à la suivante : 59,7 points. Moyenne sur trois saisons : de 8,0 % à 42,2 %.
- **Seuil d'alerte :** moyenne des trois dernières saisons sous 7 %, au-delà du plus bas observé (8,0 %). **Décision :** la règle ne désigne plus les jours de feu ; revoir les variables (vent, humidité du sol) avant la saison suivante.
- **L'écart visé dépasse-t-il le bruit ?** La situation de référence de O1 est 6,3 % (renfort au niveau « élevé », étés 2024-2025). La cible (32 %) est la valeur historique de la règle (32,4 %) arrondie : O1 vise à atteindre ce que la règle donne historiquement, une fois appliquée. Le test est que la couverture réelle ne tombe pas sous le bas de la plage (8,0 %).

---

# C.2 I2 · Jours de renfort par an (KPI secondaire de O1, garde-fou de I1, veille de Q8)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q1 et Q8 ; O1 (au plus 26 jours par an en moyenne). |
| 2 | Formule | Nombre de *jours très secs* de l'année civile en Gironde. Unité : jours. |
| 3 | Paramètres | Le même que I1 (humidité sous 35 %) ; un seuil plus strict réduit le nombre de jours, donc le coût. |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; un jour ; bilan annuel au 1er mars. |
| 5 | Source exacte et champs | ERA5 (`relative_humidity_2m_min`) ; vue `bi.qr_jours_secs_annee`. |
| 6 | Lignes utilisables | 100 % (7 305 jours) [mesuré]. |
| 7 | Proxy et biais | Les jours très secs remplacent les jours de renfort réel, dont les dates sont [non trouvé]. Biais : inconnu tant que le SDIS ne donne pas ses dates. |
| 8 | Décision éclairée | Budget de renfort de l'année suivante. |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : la direction financière du SDIS 33. |

**RACER**
- **Relevant :** c'est le volume de la décision, donc son coût.
- **Accepted :** un nombre de jours se comprend sans explication.
- **Credible :** calcul direct sur la réanalyse.
- **Easy :** une ligne par année dans une vue existante.
- **Robust :** pas de tendance nette (pente +0,47 jour par an, corrélation 0,19, non significative : p = 0,42).

**Détournement :** on peut réduire I2 en ne comptant que les jours de juin à septembre, ce qui exclut le printemps.
**Garde-fou :** règle fixée à l'avance : l'année civile entière est comptée ; I4 suit la couverture du printemps.
**Risque résiduel :** le garde-fou ne voit pas un renfort plus léger (moins d'engins par jour) qui baisserait le coût sans baisser I2.

**D. Référence, bruit, seuil d'alerte**
- **Référence :** moyenne 2006-2025, 25,9 jours par an.
- **Bruit [mesuré] :** écart-type 14,6 jours ; de 4 (2008, 2024) à 56 (2011) ; plus forte variation d'une année à la suivante : 34 jours. Moyenne sur trois ans : de 7,3 à 40,7 jours.
- **Seuil d'alerte :** moyenne des trois dernières années au-dessus de 45 jours, au-delà du plus haut observé (40,7). **Décision :** revoir le budget de renfort de O1 ; c'est aussi la veille climat de Q8.

---

# C.3 I3 · Part des jours de renfort sans feu (garde-fou de I1)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q1 ; O1. Répond à la critique des « fausses alertes ». |
| 2 | Formule | Numérateur : jours très secs sans aucun feu en Gironde. Dénominateur : jours très secs. Unité : %. |
| 3 | Paramètres | Ceux de I1. Une règle plus large augmente I3. |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; un jour ; annuel. |
| 5 | Source exacte et champs | ERA5 et BDIFF via `gold.ml_departement_jour` (`nb_feux`, `hr_min_pct`, `jours_sans_pluie`). |
| 6 | Lignes utilisables | 100 % [mesuré]. |
| 7 | Proxy et biais | Un jour sans feu inscrit à la BDIFF peut avoir eu un départ éteint très vite et non déclaré : I3 surestime les jours « inutiles ». |
| 8 | Décision éclairée | Resserrer la règle si trop de jours de renfort n'ont aucun feu. |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : le chef du service prévision. |

**RACER** — Relevant : mesure le coût sans effet de la règle. Accepted : répond à un des deux groupes de chefs de centre. Credible : même table que I1. Easy : même requête. Robust : **tendance à la hausse** (corrélation 0,49, +1,43 point par an), liée à la baisse du nombre de feux ; il se compare donc à la période récente.
**Détournement :** déclarer davantage de petits feux les jours de renfort fait baisser I3.
**Garde-fou :** contrôle par échantillon : part des feux de moins de 0,1 ha les jours de renfort, comparée aux autres jours.
**Risque résiduel :** ne voit pas un renfort qui empêche des départs (un jour sans feu peut être un succès).

**D. Référence, bruit, seuil d'alerte**
- **Référence :** 2016-2025 (après la tendance), même règle. Sur 2006-2025, 24 % des jours très secs n'ont aucun feu [mesuré, `bi.reco_jour_risque` : un feu 76,0 % de ces jours] ; moyenne 2016-2025 : 32,4 %.
- **Bruit [mesuré] :** de 7,1 % (2020) à 75,0 % (2024, 4 jours très secs seulement) ; écart-type 17,4 points ; moyenne sur trois ans de 15,2 % à 53,4 %.
- **Seuil d'alerte :** moyenne sur trois ans au-dessus de 55 %. **Décision :** resserrer la règle (humidité sous 30 %).

---

# C.4 I4 · Couverture des feux de mars-avril (KPI secondaire de O1, Q6)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q6 ; volet printemps de O1 (au moins 31 %). |
| 2 | Formule | Feux de mars-avril partis un jour très sec ÷ feux de mars-avril. Unité : %. |
| 3 | Paramètres | Ceux de I1, et la fenêtre (mars-avril, période où le guet est armé mais aucun niveau de danger publié). |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; un jour ; bilan en mai. |
| 5 | Source exacte et champs | Mêmes que I1. |
| 6 | Lignes utilisables | 100 % ; 2016 n'a aucun feu en mars-avril, donc pas de valeur [mesuré]. |
| 7 | Proxy et biais | Même proxy que I1. |
| 8 | Décision éclairée | Publier ou non une vigilance de printemps. |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : le chef du service prévision. |

**RACER** — Relevant : le printemps fait 20 % des feux (TEMP-1) sans indice publié. Accepted : facile à expliquer. Credible : même méthode que I1. Easy : même requête. Robust : **faible** : de 2 à 103 feux par an, donc très bruité ; lu sur trois ans.
**Détournement :** déclencher tous les jours de mars-avril ferait 100 %.
**Garde-fou :** volume : nombre de jours de vigilance au printemps, plafonné à l'avance à 4 par an (moyenne des jours très secs de mars-avril : 4,4).
**Risque résiduel :** les années sans feu de printemps n'apportent aucune information.

**D. Référence, bruit, seuil d'alerte**
- **Référence :** 2006-2025, 23,1 % (166 feux sur 719).
- **Bruit [mesuré] :** pas de tendance (corrélation 0,17) ; de 0 % à 66,7 % ; écart-type 20,8 points ; moyenne sur trois ans de 9,6 % à 41,1 %.
- **Seuil d'alerte :** moyenne sur trois ans sous 9 %. **Décision :** abandonner le volet printemps de la règle, ou lui donner sa propre règle (après 10 jours sans pluie, action 6 de `bi.reco_cible`).

---

# C.5 I5 · Part des feux de 1 ha ou plus dans les communes éloignées d'une caserne (KPI principal de Q7, objectif O2)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q4 et Q7 ; O2 (de 31,6 % à 23,8 % sur 2027-2031). |
| 2 | Formule | Numérateur : feux de 1 ha ou plus dans les communes dont le centre est à 9 km ou plus de la caserne en service la plus proche. Dénominateur : feux de ces communes. Unité : %. |
| 3 | Paramètres | Seuil de distance (9 km : 22 communes ; 6 km en ajouterait 115) ; seuil de taille (1 ha). Un seuil de distance plus bas élargit le pré-positionnement, donc son coût. |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; un feu ; bilan sur cinq ans. |
| 5 | Source exacte et champs | BDIFF (`Code INSEE`, `Surface parcourue (m2)`) ; BD TOPO (position des casernes, `etat_de_l_objet`) ; COMMUNES (`centre`) ; vues `bi.qr_commune_caserne`, `bi.qr_distance_caserne`. |
| 6 | Lignes utilisables | 100 % des feux ont une surface ; 534 communes sur 534 ont un centre ; 74 casernes de Gironde sur 74 ont une position [mesuré]. |
| 7 | Proxy et biais | **Proxy :** la distance à vol d'oiseau depuis le centre de la commune remplace le délai d'arrivée des secours sur chaque feu, [non trouvé]. **Biais :** sens inconnu : la route allonge le trajet (sous-estimation du délai), mais un feu peut partir près de la caserne dans une grande commune (surestimation). Les casernes sont celles de 2026. |
| 8 | Décision éclairée | Pré-positionner ou non des engins dans les communes éloignées les jours très secs. |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : le chef du groupement opérations du SDIS 33. |

**RACER** — Relevant : relie directement la distance des secours à la taille des feux (exemple de la commande). Accepted : une distance en km se comprend. Credible : sources officielles (IGN, BDIFF), mais proxy déclaré. Easy : deux vues existantes. Robust : **faible** : environ 8 feux par an dans ces communes ; lecture sur cinq ans seulement.
**Détournement :** classer moins de feux au-dessus de 1 ha (surface arrondie à la baisse) ferait baisser I5.
**Garde-fou :** indicateur contrepoids : hectares brûlés dans ces communes (une sous-déclaration des surfaces ferait baisser les deux, mais un écart entre feux et hectares se verrait).
**Risque résiduel :** ne voit pas l'effet d'une nouvelle caserne : la liste des 22 communes doit être figée au 8/12/2026 (règle fixée à l'avance).

**D. Référence, bruit, seuil d'alerte**
- **Référence :** reste de la Gironde sur la même période (23,8 % sur 2021-2025), qui tient compte de la hausse générale des feux de 1 ha ou plus (16,5 % en 2006-2010, 24,3 % en 2021-2025).
- **Bruit [mesuré] :** part annuelle de 0 % à 50 % (2 à 21 feux par an). Feux regroupés sur cinq ans (`bi.kpi_i5_cinq_ans`) : de 18,0 % à 38,5 %, avec une hausse depuis 2019.
- **Seuil d'alerte :** moyenne sur cinq ans au-dessus de 40 %. **Décision :** demander au SDIS le délai d'arrivée réel dans ces communes et étudier une implantation.
- **L'écart visé dépasse-t-il le bruit ?** De l'ordre du bruit (7,8 points pour une plage de 20 points) : voir B.3.

---

# C.6 I6 · Part des feux de 10 ha ou plus (contexte de Q4)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q4 ; ancien objectif O2, devenu contexte (B.4). |
| 2 | Formule | Feux de Gironde de 10 ha ou plus ÷ feux de Gironde. Unité : %. |
| 3 | Paramètres | Seuil de taille (10 ha). |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; un feu ; annuel. |
| 5 | Source exacte et champs | BDIFF (`Surface parcourue (m2)`) ; vue `bi.feu`. |
| 6 | Lignes utilisables | 100 % [mesuré]. |
| 7 | Proxy et biais | Aucun proxy. La nomenclature des surfaces a changé en 2023 (fiche BDIFF). |
| 8 | Décision éclairée | Aucune seule : il situe l'année (année calme ou à grands feux). |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : le chef du service prévision. |

**RACER** — Relevant : décrit le phénomène que la commande craint. Accepted : oui. Credible : oui. Easy : oui. Robust : non pour piloter (écart visé plus petit que le bruit), d'où son rôle de contexte.
**Détournement / garde-fou / risque résiduel :** indicateur de contexte, sans cible : pas d'intérêt à le détourner. Il sert lui-même de contrepoids à I5.

**D. Référence, bruit, seuil d'alerte**
- **Référence :** 2006-2025, 1,9 % par an en moyenne.
- **Bruit [mesuré] :** de 0 % à 4,9 % ; écart-type 1,6 point ; légère hausse (corrélation 0,31). Moyenne sur trois ans de 0,3 % à 4,3 %.
- **Seuil d'alerte :** moyenne sur trois ans au-dessus de 4,5 %. **Décision :** retour d'expérience sur l'attaque initiale avec le SDIS.

---

# C.7 I7 · Part des feux à cause connue (KPI principal de Q5, objectif O3)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q5 ; O3 (au moins 65 % dès 2027). |
| 2 | Formule | Feux de Gironde dont la `Nature` n'est pas « inconnue » ÷ feux de Gironde. Unité : %. |
| 3 | Paramètres | La liste des causes comptées « connues ». La BDIFF a 6 causes ; « involontaire » sans précision est comptée connue. |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; un feu ; annuel. |
| 5 | Source exacte et champs | BDIFF (`Nature`) ; `gold.dim_cause` ; vue `bi.qr_causes_periode`. |
| 6 | Lignes utilisables | 100 % : le champ est toujours rempli, « inconnue » compris [mesuré]. |
| 7 | Proxy et biais | Aucun proxy. |
| 8 | Décision éclairée | Financer ou non des enquêtes de cause ; viser les actions de prévention (O4). |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : la cellule de recherche des causes (RCCI) du SDIS et de la police. |

**RACER** — Relevant : sans cause, on ne sait pas quels feux sont évitables (QR2). Accepted : oui. Credible : champ officiel. Easy : oui. Robust : pas de tendance nette (corrélation 0,25).
**Détournement :** classer des feux en « involontaire » sans enquête réelle fait monter I7.
**Garde-fou :** contrôle par échantillon : chaque année, 20 fiches tirées au hasard sont relues avec le rapport d'enquête.
**Risque résiduel :** l'échantillon ne voit pas une erreur de cause (une malveillance classée en accident).

**D. Référence, bruit, seuil d'alerte**
- **Référence :** 2021-2025, 45,0 %.
- **Bruit [mesuré] :** de 28,6 % (2019) à 65,0 % (2023) ; écart-type 9,0 points ; plus forte variation d'une année à la suivante : 28,7 points. Moyenne sur trois ans de 31,6 % à 50,3 %.
- **Seuil d'alerte :** moyenne sur trois ans sous 30 %. **Décision :** audit du circuit des enquêtes avec la préfecture.
- **L'écart visé dépasse-t-il le bruit ?** Oui : +20 points, plus de deux écarts-types.

---

# C.8 I8 · Rapport des densités de feux périurbain / rural (KPI principal de Q9, objectif O4)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q9 et Q5 ; O4 (rapport au plus 1,0 sur 2027-2031). |
| 2 | Formule | (Feux des communes de 100 à 500 hab./km² ÷ leur surface) ÷ (feux des communes de 25 à 100 hab./km² ÷ leur surface). Sans unité. |
| 3 | Paramètres | Bornes de densité (100 et 500 hab./km²) ; population de référence (dernière population légale). Des bornes différentes changent les communes visées par les contrôles. |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; une commune et une année ; bilan sur cinq ans. |
| 5 | Source exacte et champs | BDIFF (`Code INSEE`) ; COMMUNES (`population`, `surface`) ; vues `bi.reco_commune`, `bi.reco_interface`. |
| 6 | Lignes utilisables | 100 % des 534 communes ont une population et une surface [mesuré]. |
| 7 | Proxy et biais | **Proxy :** la densité d'habitants remplace la longueur d'interface forêt-habitat et la part de terrains débroussaillés, [non trouvé]. **Biais :** une commune dense sans forêt compte comme interface : sous-estimation de l'écart réel. La population est celle d'aujourd'hui pour toute la période. |
| 8 | Décision éclairée | Où concentrer les contrôles de débroussaillement. |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : le service prévention du SDIS 33 avec la DDTM 33. |

**RACER** — Relevant : relie habitat et feux. Accepted : oui. Credible : moyen (proxy). Easy : oui. Robust : faible année par année (0,49 à 2,17), lu sur cinq ans.
**Détournement :** reclasser des communes d'une classe à l'autre change le rapport.
**Garde-fou :** règle fixée à l'avance : classes calculées une fois sur la population légale de 2026, liste figée.
**Risque résiduel :** ne voit pas un déplacement des feux vers les communes urbaines.

**D. Référence, bruit, seuil d'alerte**
- **Référence :** 2021-2025, rapport 0,95 (0,58 contre 0,61 feu pour 10 km²).
- **Bruit [mesuré] :** pas de tendance nette (corrélation −0,24) ; de 0,49 à 2,17 ; moyenne sur trois ans de 0,8 à 1,8.
- **Seuil d'alerte :** moyenne sur trois ans au-dessus de 1,9. **Décision :** campagne de contrôle des obligations de débroussaillement dans les communes périurbaines.

---

# C.9 I9 · Part des feux dans la zone prioritaire (KPI principal de Q2, objectif O5)

Reprend la fiche P1 de l'atelier ([v3, D.2](G4_Atelier1_KPI_v3.md)) : formule, sources et limites n'y sont pas recopiés. Ce qui change : la zone est élargie à 121 communes (O5), et les rubriques manquantes sont ajoutées ici.

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q2 ; O5 (au moins 47 % sur 2027-2031, bilan d'étape sur 2027-2029). |
| 3 | Paramètres | Part de surface de la zone (20 % ou 35 %) et période qui la définit (2006-2020 ou 2012-2021). À 35 %, la zone capte 48,2 % des feux de 2022-2025 au lieu de 31 %. |
| 6 | Lignes utilisables | 100 % des feux rattachés à une commune actuelle [mesuré]. |
| 7 | Proxy et biais | Aucun proxy. |
| 8 | Décision éclairée | Taille et contour de la zone où l'on concentre les moyens. |

**RACER** — Relevant : c'est la décision D1. Accepted : nommer des communes peut les stigmatiser (atelier, F). Credible : oui. Easy : oui. Robust : **tendance à la baisse** (corrélation −0,62, −0,9 point par an) : la zone vieillit.
**Détournement :** redessiner la zone chaque année sur les feux de l'année ferait monter I9 sans rien prévoir.
**Garde-fou :** règle fixée à l'avance : la zone est définie sur les dix années qui précèdent la période évaluée, jamais sur la période elle-même.
**Risque résiduel :** ne voit pas que la zone élargie dilue les moyens (35 % de la surface).

**D. Référence, bruit, seuil d'alerte**
- **Référence :** 2006-2021, 47 % ; 2022-2025, 31 %.
- **Bruit [mesuré] :** de 20,7 % (2024) à 52,3 % (2021) ; écart-type 8,6 points ; moyenne sur trois ans de 26,7 % à 50,6 %.
- **Seuil d'alerte :** moyenne sur trois ans sous 25 %. **Décision :** abandonner la logique de zone au profit d'une règle par jour (O1) sur tout le département.

---

# C.10 I10 · Hectares brûlés par jour très sec (indicateur du bénéfice de O1, ROI, Q3)

| # | Rubrique | Contenu |
|---|---|---|
| 1 | Question et objectif | Q3 ; mesure le bénéfice du ROI de O1 (G.4, G.7). |
| 2 | Formule | Hectares brûlés en Gironde les jours très secs ÷ nombre de jours très secs. Unité : ha par jour. |
| 3 | Paramètres | Ceux de I1. |
| 4 | Périmètre, période, granularité, fréquence | Gironde ; 2006-2025 ; un jour ; annuel. |
| 5 | Source exacte et champs | BDIFF (`Surface parcourue (m2)`) ; ERA5 ; `gold.ml_departement_jour` (`surface_brulee_ha`). |
| 6 | Lignes utilisables | 100 % [mesuré]. |
| 7 | Proxy et biais | Les jours très secs remplacent les jours de renfort réel [non trouvé]. |
| 8 | Décision éclairée | Garder ou non le renfort après 2029 (le ROI est-il confirmé ?). |
| 9 | Propriétaire | Calcule : l'équipe data. Relit : la direction du SDIS 33. |

**RACER** — Relevant : c'est le bénéfice visé. Accepted : oui. Credible : oui. Easy : oui. Robust : **non** : 2022 vaut 608 ha par jour très sec, 2017 vaut 43, les autres années 20 ou moins ; une seule année fait la moyenne.
**Détournement :** comparer une période sans grand feu à une période avec grand feu ferait conclure à un effet.
**Garde-fou :** règle fixée à l'avance : la comparaison se fait en médiane et sans 2022 (plan d'attribution).
**Risque résiduel :** un grand feu un jour qui n'est pas très sec n'est pas compté.

**D. Référence, bruit, seuil d'alerte**
- **Référence :** médiane 2016-2025 des hectares par jour très sec.
- **Bruit :** **non estimable** de façon stable : deux années (2017, 2022) font l'essentiel des hectares ; écart-type 134,8 ha pour une moyenne de 37,1 ha.
- **Seuil d'alerte :** une année au-dessus de 45 ha par jour très sec (au-delà de 2017, le maximum hors 2022 : 43 ha). **Décision :** retour d'expérience sur les feux de l'année avant de poursuivre le renfort.

---

# C.11 Pre-mortem du jeu v0

*Nous sommes en décembre 2027, et le jeu d'indicateurs a échoué. Pourquoi ?*

| Rang | Raison plausible | Probabilité | Gravité | Garde-fou |
|---|---|---|---|---|
| 1 | Le SDIS ne transmet ni ses dates de renfort ni son coût d'un jour : I1, I2 et I10 restent calculés sur les jours très secs et non sur le renfort réel, et le ROI reste un plafond. | Forte | Forte | Demande écrite au SDIS avant le 31 mars 2027 ([`docs/demandes-sdis33.md`](../docs/demandes-sdis33.md)) ; sans réponse, I1 est publié avec la mention « règle, pas renfort réel ». |
| 2 | La BDIFF 2027 est publiée tard (au printemps 2028) ou incomplète, comme 2024 en Gironde (29 feux) : le bilan d'octobre ne peut pas être fait. | Moyenne | Forte | Seuil plancher : si une année compte moins de la moitié des feux de la moyenne des cinq années précédentes, elle est marquée « à confirmer » et n'entre pas dans les moyennes. |
| 3 | La règle « jours très secs » ne marche pas avec la prévision de la veille (biais du proxy) et le SDIS ne l'applique pas. | Moyenne | Moyenne | — |

# C.12 Rôle de chaque indicateur

| Indicateur | Rôle | Question de décision |
|---|---|---|
| I1 Couverture des feux d'été par les jours de renfort | **KPI principal** | Q1 (D2) |
| I2 Jours de renfort par an | KPI secondaire (volume) et garde-fou de I1 | Q1, Q8 |
| I3 Part des jours de renfort sans feu | Garde-fou de I1 | Q1 |
| I4 Couverture des feux de mars-avril | KPI secondaire | Q6 |
| I5 Feux de 1 ha ou plus dans les communes éloignées | **KPI principal** | Q7 (D1) |
| I6 Part des feux de 10 ha ou plus | Contexte, contrepoids de I5 | Q4 |
| I7 Part des feux à cause connue | **KPI principal** | Q5 |
| I8 Rapport des densités périurbain / rural | **KPI principal** | Q9 |
| I9 Part des feux dans la zone prioritaire | **KPI principal** | Q2 (D1) |
| I10 Hectares brûlés par jour très sec | KPI secondaire (bénéfice du ROI) | Q3 |

**Indicateurs écartés** (test : si la valeur double, qui fait quoi différemment ?)

| Indicateur | Raison |
|---|---|
| Couverture par les options A, B, C de l'atelier (niveau de la Météo des forêts) | Remplacé par I1 : deux saisons seulement de recoupement (2024-2025) et 5 jours « élevé » en Gironde. Gardé dans l'atelier comme repère. |
| Indice de concentration de la zone (part des feux ÷ part de surface) | Doublon de I9 : il bouge exactement avec lui. |
| Feux par jour de la semaine (TEMP-3) | Si la valeur double un jour donné, personne ne change de décision : le renfort se décide sur la météo. |
| Part des feux vus par satellite (DET-1) | Si elle double, le SDIS ne change pas son guet : le satellite passe deux fois par jour et confirme plus qu'il n'alerte. |
| Dépenses du SDIS par habitant (SDIS-2) | Contexte budgétaire, aucune décision de la commande n'en dépend. |
| Feux sur le littoral l'été (QR5) | Si la valeur double l'été, rien ne change : le littoral a plus de feux toute l'année (+36 % l'été, +44 % le reste de l'année), donc pas d'action propre à l'été touristique. |
