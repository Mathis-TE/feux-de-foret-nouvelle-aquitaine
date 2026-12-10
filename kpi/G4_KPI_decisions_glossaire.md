---
title: "Dossier KPI : H. Décisions et glossaire du cours de KPI"
subtitle: "Groupe G4 · Ahmed ABBADI, Amine ASBANE, Mathis TE · MD5 HETIC 2026/2027 · version du 8 décembre 2026"
---

Partie **H** de la consigne. Le plan du dossier est dans le [README](README.md). Les décisions techniques de l'entrepôt (D001 à D017) sont dans le [journal des décisions](../docs/journal-decisions.md) ; celles qui suivent ne concernent que les indicateurs (codes K01 à K12). Les termes de l'entrepôt, du métier et des sources sont dans le [glossaire du projet](../docs/glossaire.md) ; ceux du cours de KPI et des métriques sont ici, et n'y sont pas recopiés.

# H.1 Les décisions

| N° | Date | Décision | Raison | Ce que ça coûte |
|---|---|---|---|---|
| K01 | 2026-12-08 | **Historique retenu pour le bruit : Gironde 2006-2025**, 2022 compris. | C'est toute la période commune à la BDIFF et à l'ERA5. Retirer 2022 cacherait le risque qu'on veut couvrir ; les hectares sont toujours donnés avec et sans 2022. | Le bruit des hectares est très grand (I10 non estimable). |
| K02 | 2026-12-08 | **Les indicateurs se lisent sur trois saisons** (cinq pour I5 et I8). | Le bruit d'une saison dépasse l'écart visé pour I1, I4, I5, I8 ([fiches](G4_KPI_fiches_indicateurs.md), D). | Bilan d'étape fin 2029 (trois saisons) pour O1, O3 et O5 ; verdict de tous les objectifs fin 2031. |
| K03 | 2026-12-08 | **Groupe de comparaison : Landes et Lot-et-Garonne**, jours très secs, même saison. | Même massif et même climat ; le Lot-et-Garonne a peu de feux ([plan d'attribution](G4_KPI_attribution.md), E.3). | Si leurs séries ne suivent pas celle de la Gironde, seule la comparaison avant/après reste. |
| K04 | 2026-12-08, revue le 2026-12-10 | **Période évaluée : saisons 2027 à 2031 pour les cinq objectifs et pour le ROI, avec un bilan d'étape fin 2029.** | Première saison où la règle peut s'appliquer : été 2027 (commande). Cinq saisons, car O2 et O4 reposent sur peu de feux et ne se lisent que sur cinq ans (K02) ; le ROI est aussi calculé sur cinq ans. Les objectifs lus chaque année (O1, O3, O5) ont un bilan d'étape après trois saisons. | Avant le 10/12, les échéances différaient (2027-2029, 2026-2030, 2027-2031) ; 2026-2030 était une erreur : la saison 2026 est passée et absente de nos données (BDIFF jusqu'en 2025). Les périodes de référence restent différentes, chacune pour une raison : O1 sur les étés 2024-2025 (6,3 % : seuls étés où le niveau de danger annoncé est connu ; la cible de 32 % vient de 2006-2025), O5 sur 2022-2025 (années qui n'ont pas servi à tracer la zone élargie), O2, O3 et O4 sur 2021-2025 (cinq dernières années). |
| K05 | 2026-12-08 | **Les cibles des objectifs sont des valeurs mesurées**, jamais choisies librement. | Règle du groupe : aucune information supposée. | Certaines cibles sont modestes (O4 vise à garder l'égalité déjà atteinte). |
| K06 | 2026-12-08 | **Indicateur impossible à calculer : couverture par le renfort réel.** Les dates de renfort ne sont pas publiées. **Décision : approximer** par les jours très secs (proxy déclaré, I1), **et collecter** : demande au SDIS 33. | Sans proxy, O1 n'aurait pas de valeur de départ. | Le biais du proxy (météo du jour au lieu de la prévision de la veille) n'est pas mesuré. |
| K07 | 2026-12-08 | **Indicateur impossible à calculer : délai d'arrivée des secours.** **Décision : approximer** par la distance à vol d'oiseau entre le centre de la commune et la caserne la plus proche (I5), **et collecter** auprès du SDIS. | Seule donnée ouverte : la position des casernes (BD TOPO). | Le biais n'a pas de sens connu (route, taille des communes). |
| K08 | 2026-12-08 | **Indicateur impossible à calculer : part des terrains débroussaillés.** **Décision : approximer** par la densité d'habitants (I8). Collecter les contrôles de débroussaillement auprès de la DDTM 33. | Le zonage de l'IGN donne l'obligation, pas sa réalisation. | Une commune dense sans forêt compte comme interface. |
| K09 | 2026-12-08 | **Renoncer** à mesurer la vitesse de propagation. | La BDIFF ne donne ni la durée ni l'heure d'extinction ; aucune source ouverte ne la donne. On mesure la taille finale à la place (QR1). | La question « les feux vont-ils plus vite dans les Landes ? » n'a qu'une réponse partielle. |
| K10 | 2026-12-08 | **Objectif reporté : réduire les feux d'imprudence** (fusionné dans O4). | 55 % des causes inconnues sur 2021-2025 : une baisse des « imprudences » pourrait venir d'une baisse des causes renseignées. | 21 feux par an d'imprudence connue (2021-2025) ne sont pas visés par une cible propre jusqu'au premier bilan de O3. |
| K11 | 2026-12-08 | **Objectif abandonné : faire revenir les feux de 10 ha ou plus à 1,6 %** (gardé en contexte, I6). | Écart visé (0,6 point) plus petit que le bruit (0 à 4,9 %). | Pas de cible sur les grands feux à l'échelle du département ; O2 vise les communes éloignées seulement. |
| K12 | 2026-12-08 | **Objectif abandonné : la vigilance de printemps comme objectif séparé** (fusionné dans O1). | Même levier, mêmes jours. | Plus de suivi séparé du coût du printemps : I4 garde la couverture. |
| K13 | 2026-12-09 | **Règle des jours très secs : humidité minimale de l'air sous 35 %** (au lieu de « sous 40 % et au moins 5 jours sans pluie »). | Sur 25 combinaisons essayées (notebook, piste 3.5), elle retient moins de jours (7,1 % contre 8,0 %) pour presque autant de feux (28,0 % contre 29,4 %) et plus d'hectares (91,7 % contre 80,0 % ; 57,9 % contre 47,6 % sans 2022). Décision de Mathis, 9/12. | Couverture du printemps plus faible (23,1 % contre 31,0 %, I4) ; seuil choisi et mesuré sur la même période, à revérifier sur les étés suivants. |

# H.2 Glossaire

Chaque terme est écrit pour une personne qui ne connaît ni les feux de forêt, ni les indicateurs, ni la technique. Les colonnes « Règle » donnent ce qu'il faut pour refaire le calcul.

## Termes du cours de KPI

| Terme | Ce que ça veut dire | Règle dans ce dossier | Exemple |
|---|---|---|---|
| **Indicateur (KPI)** | Un chiffre suivi dans le temps pour savoir si une décision marche. KPI veut dire *Key Performance Indicator*, indicateur clé. | Chaque indicateur a une fiche à 9 rubriques. | I1, couverture des feux d'été par les jours de renfort. |
| **KPI principal / secondaire / garde-fou / contexte** | Le principal répond à une question de décision (un seul par question) ; le secondaire le complète ; le garde-fou empêche de tricher avec le principal ; le contexte situe l'année sans décider. | Rôles en C.12. | I1 principal, I2 secondaire et garde-fou, I6 contexte. |
| **Objectif SMART** | Un objectif Spécifique, Mesurable, Atteignable, Réaliste et Temporel : un résultat chiffré, une échéance, une condition. | Trois formulations : action, objectif, objectif SMART (B.3). | « Sur 2027-2031, au moins 32 % des feux d'été partent un jour de renfort. » |
| **Situation de référence** | La valeur de l'indicateur au départ, avant l'action. Sans elle, on ne peut pas dire si l'objectif est atteint. | Toujours mesurée sur l'entrepôt. | Cause connue pour 45,0 % des feux de 2021-2025. |
| **Référence (de comparaison)** | La valeur à laquelle on compare un résultat, choisie avant de le regarder, à la même saison. | Écrite dans chaque fiche (D). | I1 2027 comparé à la moyenne 2016-2025 (30,3 %). |
| **Bruit** | La variation normale d'un chiffre d'une année à l'autre, sans qu'on ait rien fait. Un écart plus petit que le bruit ne prouve rien. | Écart-type, plus forte variation annuelle et bornes des moyennes sur trois ans, après test de tendance (`bi.kpi_bruit`). | I1 varie de 6 % à 51 % selon les années. |
| **Tendance** | Une hausse ou une baisse régulière dans le temps, à distinguer du bruit. | Pente par an et corrélation avec l'année ; on parle de tendance si la corrélation dépasse 0,4 en valeur absolue. | I9 baisse de 0,9 point par an (corrélation −0,62). |
| **Seuil d'alerte** | Une valeur qui, si elle est franchie, déclenche une décision écrite à l'avance. Ce n'est pas la cible. | Placé au-delà de la valeur la plus extrême observée sur la même durée. | I2 : plus de 45 jours très secs par an en moyenne sur trois ans → revoir le budget. |
| **Attribution** | Montrer que c'est bien l'action, et pas autre chose, qui a fait bouger l'indicateur. | Plan en partie E : explications possibles, point de comparaison, règle de lecture. | Le renfort a-t-il fait baisser les hectares, ou la saison a-t-elle été humide ? |
| **Groupe témoin (point de comparaison)** | Un territoire semblable qui ne reçoit pas l'action, pour voir ce qui se serait passé sans elle. | Landes et Lot-et-Garonne (K03). | — |
| **Double différence** | Comparer l'évolution de ceux qui reçoivent l'action à l'évolution du groupe témoin, pour retirer ce qui change pour tout le monde. | E.4. | Baisse en Gironde moins baisse dans les Landes. |
| **Corrélation / causalité** | Deux chiffres qui bougent ensemble sont corrélés ; cela ne prouve pas que l'un cause l'autre. | Les résultats de ce dossier sont des corrélations, jamais présentés comme des causes. | Plus de vent va avec plus de grands feux (QR1). |
| **Baseline** | Ce qui se passe si on ne fait rien de nouveau. Seul ce que l'action ajoute à la baseline compte dans le ROI. | G.2 : le dispositif actuel, guet compris. | Le coût du guet est déjà payé : il n'entre pas dans le ROI. |
| **ROI (retour sur investissement)** | Ce que l'action rapporte comparé à ce qu'elle coûte. | (bénéfices − coûts) ÷ coûts, sur 5 ans (2027-2031). | ROI au plafond de +453 % dans la lecture centrale (G.4). |
| **Coûts initiaux / récurrents / cachés** | Payés une fois / chaque année / sans apparaître dans un budget. | G.3. | Jours de renfort sans aucun feu (coût caché). |
| **Bénéfices directs / évités / non monétaires** | Une recette / une dépense qu'on n'a plus à faire / un gain sans prix (vies, paysage). | G.4. | Reboisement évité : 2 000 à 4 000 € par hectare. |
| **Plafond du bénéfice** | Le bénéfice maximal, si l'action évitait tout ce qu'elle vise. | Hectares visés × prix par hectare. | 0,57 M€ par an (lecture centrale). |
| **Efficacité minimale** | La part des hectares que l'action doit éviter pour couvrir son coût. | Coût ÷ plafond du bénéfice. | 13,3 % (coût d'un jour de guet) à 26,1 % (coût d'un jour de colonne de renfort) dans la lecture centrale. |
| **Scénarios prudent / central / optimiste** | Trois lectures des chiffres, de la moins favorable à la plus favorable. | G.4. | — |
| **Sensibilité** | Faire varier un seul paramètre à la fois pour voir s'il change la conclusion. | G.6. | Coût d'un jour × 2 : efficacité minimale de 36,2 %. |
| **Hypothèse critique** | Le paramètre qui fait changer la décision pour la plus petite variation. | G.6 : l'efficacité du renfort, sans aucune valeur connue. | — |
| **Délai de retour** | L'année où le gain cumulé dépasse le coût cumulé. | G.5. | — |
| **RACER** | Cinq critères pour juger un indicateur : Pertinent (*Relevant*), Accepté, Crédible, Facile à calculer (*Easy*), Robuste. | Une phrase par critère dans chaque fiche. | — |
| **Détournement (effet Goodhart)** | Quand un chiffre devient une cible, on peut le faire bouger sans améliorer la réalité. | Écrit dans chaque fiche, avec son garde-fou. | Déclencher plus souvent fait monter I1. |
| **Garde-fou** | Un contrôle qui empêche le détournement, sans mesurer la même chose que l'indicateur. | Types : contrepoids, volume, seuil plancher, échantillon, règle fixée à l'avance. | I2 (nombre de jours) pour I1. |
| **Risque résiduel** | Ce que le garde-fou ne voit pas. | Écrit dans chaque fiche. | — |
| **Pre-mortem** | Imaginer que l'indicateur a échoué dans un an, et chercher pourquoi, pour s'en protéger dès maintenant. | C.11. | — |
| **Proxy (approximation)** | Un chiffre disponible utilisé à la place d'un chiffre qui n'existe pas, avec son biais déclaré. | Rubrique 7 de chaque fiche ; K06 à K08. | Distance à la caserne à la place du délai d'arrivée. |
| **Biais** | Erreur qui va toujours dans le même sens (surestimation ou sous-estimation). | — | I1 surestime probablement la couverture. |
| **Statuts [mesuré], [sourcé], [estimé], [non trouvé]** | D'où vient chaque chiffre : calculé sur nos données / lu dans un document cité / calculé à partir des deux avec une règle écrite / cherché sans être trouvé. Le cours parle d'« établi » pour mesuré et sourcé, et d'« hypothèse » ; ce dossier n'en contient aucune. | Aucun chiffre n'est donné sans statut. | — |

## Termes des métriques et des données

| Terme | Ce que ça veut dire | Règle de calcul et source | Exemple |
|---|---|---|---|
| **Feu** | Un incendie inscrit dans la BDIFF (base officielle des feux de forêt), à partir de sa première alerte. | Une ligne de la BDIFF = un feu (`Année`, `Numéro`). | 3 555 feux en Gironde de 2006 à 2025. |
| **Jour très sec** | Un jour où l'air devient très sec dans la journée. | Humidité minimale de l'air sous 35 %, en Gironde (ERA5). Règle choisie parmi 25 essais (K13). | 26 jours par an en moyenne ; 7 % des jours, 28 % des feux, 92 % des hectares. |
| **Humidité minimale de l'air** | La part la plus basse de vapeur d'eau dans l'air au cours de la journée. Plus elle est basse, plus la végétation sèche vite. | ERA5, `relative_humidity_2m_min`, en %. | 40 % en moyenne les jours avec feu, 50 % les autres (MET-3). |
| **Jours sans pluie** | Nombre de jours d'affilée sans pluie avant le jour compté. | Pluie du jour sous 1 mm (ERA5, `precipitation_sum`). | — |
| **Dispositif renforcé (renfort)** | Les moyens en plus que le SDIS engage les jours de danger : patrouilles, engins pré-positionnés, guet. | Contenu publié [sourcé, CRC 2023, partie 3.6] : depuis 2023, sept groupes d'intervention feux de forêt (quatre engins et un véhicule de commandement), doublés à partir du risque « sévère » ; huit camions par départ de feu dès le risque « modéré ». Le niveau de risque est fixé chaque jour par le SDIS (météo, état du massif, pression incendiaire, engins disponibles). Lien avec la Météo des forêts et coût [non trouvé]. | Coûts journaliers publiés les plus proches : 3,55 k€ par jour de guet, 4,5 à 7,0 k€ par jour de colonne de renfort du SDIS 33 (CRC 2023). |
| **Jour de renfort** | Un jour où le dispositif renforcé est en place. Dans ce dossier, approché par un jour très sec (K06). | — | — |
| **Couverture des feux** | Sur 100 feux, combien partent un jour où le renfort est en place. | Fiche I1. | 32,4 % des feux d'été de 2006-2025 avec la règle des jours très secs. |
| **Zone prioritaire** | Les communes où partent le plus de feux par km², où l'on concentre les moyens. | Communes classées par feux par km² sur une période passée, ajoutées jusqu'à une part fixée de la surface du département (fiche I9). | 62 communes, 20 % de la surface ; 121 communes, 35 % dans O5. |
| **Commune éloignée d'une caserne** | Commune dont le centre est à 9 km ou plus, à vol d'oiseau, de la caserne de pompiers en service la plus proche. | BD TOPO (casernes), geo.api.gouv.fr (centre des communes) ; `bi.qr_commune_caserne`. | 22 communes, dont Landiras et Hostens. |
| **Distance à vol d'oiseau** | La distance en ligne droite, sans suivre les routes. | 111,2 × √(Δlat² + (Δlon × cos(lat))²) km. | — |
| **Feu de 1 ha / de 10 ha ou plus** | Un feu dont la surface parcourue atteint 1 hectare (un carré de 100 m de côté, environ un terrain et demi de football) ou 10 hectares. | BDIFF, `Surface parcourue (m2)` ÷ 10 000. | 2,0 % des feux de Gironde atteignent 10 ha. |
| **Hectares brûlés** | La surface parcourue par le feu, toutes végétations confondues. | Somme de `Surface parcourue (m2)` ÷ 10 000. | 35 456 ha en Gironde sur 2006-2025, dont 28 728 en 2022. |
| **Cause connue** | Un feu dont l'enquête a établi l'origine. | `Nature` différente de « inconnue » (6 causes dans la BDIFF). | 45,0 % des feux de 2021-2025. |
| **Accident, imprudence, travaux** | Feux partis sans intention : accident (ligne électrique, véhicule), imprudence d'un particulier (mégot, barbecue, brûlage), travaux (engin agricole ou forestier). | `Nature` = accidentelle, involontaire (particulier), involontaire (travaux). | 40,9 % des causes connues sur 2021-2025. |
| **Malveillance** | Feu allumé volontairement. | `Nature` = malveillance. | 5 % des feux, 45 % des hectares en Gironde. |
| **Commune périurbaine / rurale** | Commune de 100 à 500 habitants par km² / de 25 à 100 habitants par km². | Population et surface de geo.api.gouv.fr. | 175 communes périurbaines, 252 rurales en Gironde. |
| **Densité de feux** | Nombre de feux rapporté à la surface. | Feux ÷ surface, pour 10 km². | 4,40 feux pour 10 km² en périurbain sur 2006-2025. |
| **Interface forêt-habitat** | Les zones où la forêt touche les maisons. Approchée par la densité d'habitants (K08). | — | — |
| **Obligations légales de débroussaillement (OLD)** | Obligation pour un propriétaire de couper la végétation autour de sa maison, en général sur 50 m, en zone boisée ou à moins de 200 m d'un bois [sourcé, Code forestier, art. L131-10 et L134-6]. | Zonage IGN (data.gouv.fr) ; réalisation [non trouvé]. | Environ 30 % respectées en France [sourcé, [mission parlementaire sur les feux de forêt, rapport du 26/09/2026](https://www.banquedesterritoires.fr/sites/default/files/2026-09/Rapport%20_Feux%20de%20for%C3%AAt%2027092026.pdf), p. 15]. |
| **Réanalyse ERA5** | Une reconstitution de la météo passée, heure par heure, par un modèle qui combine toutes les mesures disponibles. | Open-Meteo, un point par département. | — |
| **Moyenne glissante sur trois ans** | La moyenne de l'année et des deux années précédentes, recalculée chaque année. | — | I1 : de 15,9 % à 37,6 %. |
| **Écart-type** | La distance moyenne des valeurs à leur moyenne : plus il est grand, plus le chiffre varie. | — | 14,6 jours pour I2. |
| **Médiane** | La valeur du milieu quand on range les valeurs : la moitié est au-dessus, la moitié en dessous. Moins sensible qu'une moyenne à une année extrême. | — | 257 ha brûlés par an en médiane, 1 773 en moyenne. |

## Divergences entre sources, et ce que nous tranchons

| Concept | Source A | Source B | Ce que nous retenons |
|---|---|---|---|
| **Jour de danger** | Météo des forêts : niveau de danger annoncé par Météo-France, publié de juin à septembre seulement. | Notre *jour très sec* : humidité observée, toute l'année. | Le jour très sec pour les objectifs (il existe sur 20 ans et au printemps) ; la Météo des forêts comme repère sur 2024-2025. |
| **Feu** | BDIFF : un incendie déclaré, avec une surface. | FIRMS (satellite) : un point chaud détecté, qui peut être un brûlage agricole ou une usine. | La BDIFF compte les feux ; FIRMS ne sert qu'à vérifier les grands feux (D012). |
| **Surface brûlée** | BDIFF, surface parcourue (toutes végétations). | BDIFF, surface de forêt seule. | La surface parcourue, car les feux de lande et de friche comptent pour le SDIS. |
| **Caserne** | BD TOPO : bâtiment de nature « caserne de pompiers », position du bâtiment. | SDIS 33 : centre d'incendie et de secours (CIS), avec ses effectifs [non trouvé]. | La BD TOPO, seule source ouverte ; un centre peut avoir plusieurs bâtiments. |
| **Cause « humaine »** | BDIFF : 6 causes, la malveillance à part. | Langage courant : tout feu allumé par une personne. | Nous séparons « accident, imprudence, travaux » (évitables par la prévention) et « malveillance » (surveillance, enquête). |
