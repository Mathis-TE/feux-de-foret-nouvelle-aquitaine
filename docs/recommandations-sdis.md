# Recommandations au SDIS 33 : prévention et détection des feux de forêt

Dernière mise à jour : 2026-12-08

**Ordre de lecture.** Les recommandations viennent **après** les objectifs SMART : chacune sert un des cinq objectifs du [dossier KPI](../kpi/G4_KPI_objectifs_classement_ROI.md#b3-cinq-objectifs-retenus), fixés à partir d'un état des lieux mesuré. Elles sont rangées dans l'ordre du classement des objectifs (impact × coût, partie F du dossier KPI).

**Règle.** Aucun chiffre supposé. Chaque chiffre porte son statut : **[mesuré]** = calculé dans l'entrepôt (vue SQL citée), **[sourcé]** = publié ailleurs (document cité), **[estimé]** = calculé à partir des deux avec la règle écrite, **[non trouvé]** = cherché sans succès, demandé au SDIS 33 ([demandes-sdis33.md](demandes-sdis33.md)). Les termes sont définis dans le [glossaire](glossaire.md).

**Sources des chiffres mesurés.** Feux : BDIFF (bdiff.agriculture.gouv.fr), Gironde 2006-2025. Météo : Open-Meteo (réanalyse ERA5). Danger annoncé : Météo des forêts (Météo-France), étés 2024-2025. Communes : geo.api.gouv.fr et COG INSEE 2026. Casernes : IGN BD TOPO (2026). Satellite : NASA FIRMS (VIIRS) 2012-2025.

## 1. Les objectifs, et les recommandations qui les servent

| Rang | Objectif SMART | Situation de référence [mesuré] | Recommandations |
|---|---|---|---|
| 1 | **O1** : au moins 32 % des feux d'été partent un jour de renfort, avec au plus 26 jours de renfort par an (2027-2031, bilan d'étape fin 2029) | 6,3 % des feux d'été 2024-2025 partis un jour de danger « élevé », le niveau qui déclenche le renfort (règle actuelle du SDIS [non trouvé]) ; la cible vient de la règle « jours très secs », qui aurait couvert 32,4 % des feux d'été de 2006-2025 (`bi.objectif`) | R1, R2, R3, R4 |
| 2 | **O5** : au moins 47 % des feux dans la zone prioritaire (2027-2031, bilan d'étape fin 2029) | 31 % des feux de 2022-2025 dans la zone actuelle (`bi.objectif`) | R5 |
| 3 | **O3** : cause connue pour au moins 65 % des feux, chaque année de 2027 à 2031 | 45,0 % sur 2021-2025 (`bi.qr_causes_periode`) | R6 |
| 4 | **O4** : pas plus de feux par km² en périurbain qu'en rural (2027-2031) | Rapport 0,95 sur 2021-2025 (`bi.objectif`) | R7, R8 |
| 5 | **O2** : de 31,6 % à 23,8 % de feux de 1 ha ou plus dans les 22 communes à 9 km ou plus d'une caserne (2027-2031) | 31,6 % sur 2021-2025 (`bi.objectif`) | R9, R10 |

## 2. Les recommandations

| # | Recommandation | Ce qui la justifie | Objectif |
|---|---|---|---|
| R1 | **Déclencher le renfort les jours très secs** (humidité minimale de l'air sous 35 %), en plus du niveau de la Météo des forêts | Ces jours sont 7 % des jours mais portent 28 % des feux et 92 % des hectares brûlés de Gironde [mesuré, `bi.reco_jour_risque`]. Le niveau « élevé » ne couvre que 6,3 % des feux d'été 2024-2025, sur 5 jours [mesuré, `bi.kpi_options`]. | O1 |
| R2 | **Appliquer la même règle en mars-avril**, quand la Météo des forêts n'est pas publiée | 719 feux partis en mars-avril de 2006 à 2025 ; la règle en aurait couvert 23,1 % [mesuré, `bi.kpi_serie`] : moins qu'en été, à suivre (indicateur I4). | O1 |
| R3 | **Décider sur l'annonce de la veille (J+1), pas de l'avant-veille (J+2)** | 7,0 % des feux des étés 2024-2025 sont tombés un jour où l'annonce à J+2 était plus basse que celle de J+1 [mesuré, `bi.reco_action`]. | O1 |
| R4 | **Renforcer la surveillance de 14 h à 18 h** les jours de renfort | 41,9 % des feux de Gironde sont signalés entre 14 h et 18 h [mesuré, `bi.reco_action`]. | O1 |
| R5 | **Élargir la zone prioritaire à 121 communes (35 % du territoire)**, définies sur les feux de 2012-2021 | La zone actuelle (62 communes, définie sur 2006-2020) captait 47 % des feux jusqu'en 2021, 31 % depuis 2022 ; la zone élargie aurait capté 48,2 % des feux de 2022-2025 [mesuré, `bi.qr_zone_elargie`]. | O5 |
| R6 | **Faire une enquête de cause sur chaque feu** | Cause inconnue pour 61,5 % des feux de Gironde [mesuré, BDIFF] ; la malveillance passe de 6,1 % des causes connues (2006-2010) à 31,5 % (2021-2025) [mesuré, `bi.qr_causes_periode`]. Elle fait 5 % des feux mais 45 % des hectares [mesuré, `bi.reco_comparaison`]. | O3 |
| R7 | **Contrôler le débroussaillement dans les communes périurbaines** (100 à 500 habitants par km²) | Sur 2006-2020, ces communes avaient plus de feux par km² que les communes rurales ; l'écart a disparu sur 2021-2025 (0,58 contre 0,61 feu pour 10 km²) [mesuré, `bi.reco_interface`, `bi.objectif`]. Environ 30 % des obligations de débroussaillement seraient réalisées en France [sourcé, [mission parlementaire sur les feux de forêt, rapport du 26/09/2026](https://www.banquedesterritoires.fr/sites/default/files/2026-09/Rapport%20_Feux%20de%20for%C3%AAt%2027092026.pdf), p. 15]. Effet du débroussaillement sur le nombre de feux en Gironde [non trouvé]. | O4 |
| R8 | **Prévenir sur le littoral toute l'année, pas seulement l'été** | Les 19 communes du littoral ont plus de feux par km² que le reste de la Gironde : +36 % en juillet-août, +44 % le reste de l'année [mesuré, `bi.reco_littoral`]. Pas d'effet propre à l'été touristique. | O4 |
| R9 | **Pré-positionner un engin les jours très secs dans les 22 communes à 9 km ou plus d'une caserne** (Médoc, Sud-Gironde) | Au-delà de 9 km, 25,5 % des feux dépassent 1 ha, contre 15,0 % à moins de 3 km (2006-2025) [mesuré, `bi.qr_distance_caserne`]. Délai d'arrivée réel [non trouvé]. | O2 |
| R10 | **Garder le guet humain et les caméras comme détection principale** ; le satellite confirme | VIIRS ne voit que 1,0 % des feux de moins de 1 ha, et les voit en médiane après l'alerte [mesuré, DET-1 et DET-2, FIRMS 2012-2025]. | O2 |

## 3. Ce que coûtent les feux et la prévention

| Poste | Chiffre | Statut et source |
|---|---|---|
| Dépenses du SDIS 33 | 215 M€ en 2025, 126 € par habitant (médiane des autres SDIS de la région : 101 €) | [mesuré, SDIS-2, comptes OFGL] |
| Jour de guet | 3,55 k€ (3 575 861 € sur 2017-2022, 168 jours d'armement par an) | [estimé à partir de la chambre régionale des comptes Nouvelle-Aquitaine, rapport sur le SDIS de la Gironde, 2023, tableau n° 1] |
| Jour de colonne de renfort du SDIS 33 | 4,5 à 7,0 k€ (18 117 € pour 4 jours dans l'Aude en 2021 ; 27 857 € pour 4 jours dans le Gard en 2022 ; 48 464 € pour 7 jours dans le Var en 2017, remboursés par l'État) | [estimé à partir de la chambre régionale des comptes, 2023, tableau n° 9] |
| Jour de renfort en Gironde | Coût non suivi par le SDIS 33 | [non trouvé ; la chambre régionale des comptes, 2023, partie 3.5, note que le SDIS ne suit pas ce coût] |
| Reboisement | 2 000 à 4 000 € par hectare | [sourcé, DGPE, citée par le Sénat, rapport n° 856, 2022] |
| Reboisement des 28 728 ha de 2022 | 57 à 115 M€ | [estimé : hectares mesurés × fourchette DGPE] |
| Prévention et lutte | 1 € de prévention peut éviter jusqu'à 29 € de lutte | [sourcé, [mission parlementaire sur les feux de forêt, rapport du 26/09/2026](https://www.banquedesterritoires.fr/sites/default/files/2026-09/Rapport%20_Feux%20de%20for%C3%AAt%2027092026.pdf), p. 13] |
| Aide au débroussaillement (projet) | Crédit d'impôt de 50 %, plafonné à 5 000 € par foyer | [sourcé, [mission parlementaire sur les feux de forêt, rapport du 26/09/2026](https://www.banquedesterritoires.fr/sites/default/files/2026-09/Rapport%20_Feux%20de%20for%C3%AAt%2027092026.pdf), p. 18] |
| Coût d'une journée de dispositif renforcé | — | [non trouvé] |

Le calcul du retour sur investissement de R1 (objectif O1) est dans le [dossier KPI, partie G](../kpi/G4_KPI_objectifs_classement_ROI.md#g-dossier-de-roi-de-lobjectif-de-rang-1-o1).

## Limites

- La BDIFF s'arrête fin 2025 : le feu de Saumos (juillet 2026) n'y est pas.
- La Météo des forêts n'est croisée avec les feux que sur deux étés (2024-2025).
- Les liens présentés sont des corrélations mesurées, pas des causes prouvées. L'effet réel de chaque action n'est pas mesuré : le [plan d'attribution](../kpi/G4_KPI_attribution.md) dit comment le mesurer.
- Les coûts externes sont des chiffres nationaux ou d'une seule année, pas des coûts du SDIS 33.
