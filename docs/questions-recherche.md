# Questions de recherche

Dernière mise à jour : 2026-12-08

Ce document répond aux questions « de recherche » de la commande du SDIS 33 : des questions en « pourquoi ? » ou « peut-on éviter ? », plus larges que les questions de comptage de [reponses-questions.md](reponses-questions.md). Pour chacune : la décision qu'elle éclaire, les données utilisées et leur source, le résultat mesuré, ce que les données ne permettent pas de dire, et l'objectif SMART qui en découle (détaillé dans le [dossier KPI](../kpi/G4_KPI_objectifs_classement_ROI.md)).

**Règle du projet.** Aucun chiffre supposé. Chaque chiffre porte une étiquette :
- **[mesuré]** : calculé sur notre entrepôt, avec le nom de la vue SQL qui le produit ;
- **[sourcé]** : tiré d'un document public, cité ;
- **[non trouvé]** : la donnée n'existe pas en accès libre ; elle est listée dans [demandes-sdis33.md](demandes-sdis33.md).

Les vues `bi.qr_*` sont dans [`sql/recherche.sql`](../sql/recherche.sql), exécuté par le pipeline. Les termes en italique sont définis dans le [glossaire](glossaire.md).

**Sources des données utilisées ici**
| Code | Source | Ce qu'elle apporte |
|---|---|---|
| BDIFF | Base de données des incendies de forêt en France, bdiff.agriculture.gouv.fr, extraction 2006-2025 | Date, commune, surface et cause de chaque feu |
| ERA5 | Open-Meteo Historical Weather (*réanalyse* ERA5, ECMWF), un point par département | Vent, humidité, pluie de chaque jour |
| BD TOPO | IGN, BD TOPO, couche `zone_d_activite_ou_d_interet`, nature « Caserne de pompiers », Licence Ouverte, extraction du 8/12/2026 | Position des 74 casernes de Gironde |
| COMMUNES | geo.api.gouv.fr (INSEE / Etalab) et COG INSEE 2026 | Surface, population, centre et historique des communes |

---

## Correspondance avec les questions de l'analyse de la commande

Chaque question posée dans [docs/analyse](analyse/) a au moins un objectif SMART.

| Question de l'analyse (auteur) | Où elle est traitée | Objectif SMART |
|---|---|---|
| Quelles communes concentrent les départs et la surface, à quelles périodes ? (Mathis Q1, Ahmed Q1-Q2) | KPI Q2, LOC-1 à LOC-4, TEMP-1 à TEMP-4 | O5 (zone prioritaire) |
| Part des jours avec feu par niveau de la Météo des forêts ; feux des jours « faible » ou « modéré » (Mathis Q2, Ahmed Q3) | KPI Q1, IND-1 à IND-6 | O1 |
| Combien de jours renforcer et combien de feux sous le seuil ? (Ahmed Q4) | KPI Q1, R2 | O1 |
| Un même niveau vaut-il la même chose ailleurs en Nouvelle-Aquitaine et en France ? (Mathis Q3-Q4, Ahmed Q5) | R3, TER-1 à TER-3 | O1 (règle propre à la Gironde) |
| Le changement climatique augmente-t-il la fréquence des incendies ? (Amine Q1) | QR4 ci-dessous, KPI Q8 | Veille annuelle avec seuil d'alerte (dossier KPI, B.4 et fiche I2) |
| Les feux passés permettent-ils de prédire les zones à risque ? (Amine Q2) | KPI Q2, QR3 | O5, O2 |
| L'IA peut-elle améliorer la prévision ? (Amine Q3) | Notebook, partie 3 (préparation du *machine learning*) ; hors dossier KPI | aucun : le modèle n'est pas encore entraîné |
| Les feux se propagent-ils plus vite dans les Landes, et pourquoi ? (commande) | QR1, KPI Q4 | O2 |
| Les feux d'origine humaine peuvent-ils être évités ? (commande) | QR2, KPI Q5 | O3, O4 |
| Comment préparer une brigade à X km du feu, qui met Y minutes à arriver ? (commande) | QR3, KPI Q7 | O2 |
| Les feux sont-ils plus fréquents là où vivent et passent les gens (habitations, tourisme) ? (Mathis, 8/12) | QR5, KPI Q9 | O4 |

---

## QR1. Les feux se propagent-ils plus vite dans les Landes qu'ailleurs, et pourquoi ?

**Décision éclairée :** où pré-positionner les engins pour éviter qu'un feu devienne grand (D1).

**Ce qui est mesurable.** La BDIFF donne la surface finale de chaque feu, pas sa durée ni sa vitesse. **La vitesse de propagation n'est donc pas mesurable [non trouvé]** avec les données ouvertes. On mesure à la place la part des feux qui deviennent grands (10 ha ou plus).

**Résultat 1 : les Landes ne font pas de plus grands feux que la Gironde [mesuré, `bi.qr_taille_departement`, BDIFF 2006-2025].**
| Département | Feux | Part des feux de 10 ha ou plus | Sans l'année 2022 | Surface médiane |
|---|---:|---:|---:|---:|
| Gironde | 3 555 | 2,0 % | 1,8 % | 0,10 ha |
| Landes | 1 905 | 2,6 % | 2,1 % | 0,12 ha |
| Dordogne | 1 073 | 3,4 % | 2,7 % | 0,40 ha |
| Lot-et-Garonne | 488 | 0,8 % | 0,7 % | 0,15 ha |
| Pyrénées-Atlantiques | 215 | 9,3 % | 9,4 % | 0,04 ha |
| Deux-Sèvres | 32 | 31,3 % | 27,3 % | 1,82 ha |

Dans le massif landais (Gironde, Landes), les feux sont nombreux mais restent petits : la moitié fait moins de 0,12 ha. Les départements peu boisés ou peu équipés ont moins de feux, mais une plus grande part de grands feux (Deux-Sèvres : 32 feux en 20 ans, dont 10 de 10 ha ou plus).

**Résultat 2 : pourquoi un feu devient grand [mesuré, `bi.qr_taille_meteo`, BDIFF + ERA5, 12 départements, 2006-2025].** Part des feux qui atteignent 10 ha selon la météo du jour du départ :
| Facteur | Conditions calmes | Conditions extrêmes | Rapport |
|---|---|---|---:|
| Rafales de vent | moins de 30 km/h : 2,2 % (4 163 feux) | 60 km/h ou plus : 8,5 % (106 feux) | × 3,9 |
| Humidité minimale de l'air | 55 % ou plus : 1,4 % (1 093 feux) | moins de 30 % : 6,3 % (1 360 feux) | × 4,5 |
| Jours sans pluie | il a plu ce jour : 1,7 % (1 566 feux) | 15 jours ou plus : 4,5 % (978 feux) | × 2,6 |

Le vent, l'air sec et la sécheresse vont avec des feux plus grands. Ce sont des *corrélations* : elles ne prouvent pas que chaque facteur, seul, agrandit le feu.

**Limites.** Un seul point météo par département (la réanalyse ne voit pas le vent local du feu). La BDIFF ne dit ni l'heure d'extinction ni les moyens engagés.

**Objectif lié : O2** (que les feux des communes éloignées des casernes ne deviennent pas plus grands qu'ailleurs). La part des feux de 10 ha ou plus reste suivie comme indicateur de contexte (I6).

---

## QR2. Les feux d'origine humaine peuvent-ils être évités ?

**Décision éclairée :** mettre l'argent dans la prévention (campagnes, débroussaillement, enquêtes) ou dans la lutte.

**Résultat 1 : la plupart des causes connues sont humaines [mesuré, `bi.qr_causes_periode`, BDIFF Gironde].**
| Période | Feux | Cause connue | Accident, imprudence, travaux (part des causes connues) | Malveillance | Naturelle (foudre) |
|---|---:|---:|---:|---:|---:|
| 2006-2010 | 1 240 | 39,8 % | 49,9 % | 6,1 % | 44,0 % |
| 2011-2015 | 935 | 37,4 % | 54,3 % | 12,3 % | 33,4 % |
| 2016-2020 | 809 | 33,3 % | 55,4 % | 10,8 % | 33,8 % |
| 2021-2025 | 571 | 45,0 % | 40,9 % | 31,5 % | 27,6 % |

Sur 2021-2025, environ 72 % des causes connues sont humaines (accident, imprudence, travaux ou malveillance). Les accidents et imprudences sont en principe évitables par la prévention ; la malveillance relève de la surveillance et de l'enquête. La malveillance passe de 6 % à 31 % des causes connues en vingt ans.

**Résultat 2 : la malveillance fait peu de feux mais beaucoup d'hectares [mesuré, `bi.reco_comparaison`].** 5 % des feux de Gironde, 45 % des hectares brûlés (2006-2025).

**Ce que les données ne disent pas.**
- 61,5 % des feux de Gironde n'ont pas de cause connue [mesuré, BDIFF] : on ne connaît la part humaine que sur 4 feux sur 10.
- Les mégots ne sont pas une catégorie de la BDIFF (6 causes seulement) : leur part est **[non trouvé]** ; au plus, les imprudences de particuliers font 14 % des causes connues [mesuré].
- L'effet d'une campagne de prévention sur le nombre de feux n'a jamais été mesuré en Gironde **[non trouvé]**. Repère externe : 90 % des maisons détruites lors des grands feux étaient sur des terrains mal débroussaillés [sourcé, dossier de presse feux de forêt 2026, p. 12].

**Réponse.** Oui en partie : au moins 4 causes connues sur 10 sont des accidents ou imprudences, donc évitables en principe. Mais on ne peut pas dire combien de feux une action précise évite, faute de cause pour 6 feux sur 10.

**Objectifs liés : O3** (connaître la cause d'au moins 65 % des feux) **et O4** (débroussaillement et prévention des imprudences près des habitations).

---

## QR3. Comment préparer une brigade qui est à X km du feu et met Y minutes à intervenir ?

**Décision éclairée :** où pré-positionner des moyens les jours à risque (D1).

**Données.** Les 74 casernes de pompiers de Gironde en service [BD TOPO]. Pour chaque commune, distance à vol d'oiseau entre le centre de la commune et la caserne la plus proche [mesuré, `bi.qr_commune_caserne`]. Moyenne 5,1 km, maximum 11,6 km (Saint-Michel-de-Castelnau).

**Résultat : plus la commune est loin d'une caserne, plus ses feux dépassent 1 ha [mesuré, `bi.qr_distance_caserne`, BDIFF Gironde 2006-2025].**
| Distance à la caserne la plus proche | Communes | Feux | Feux de 1 ha ou plus | Feux de 10 ha ou plus |
|---|---:|---:|---:|---:|
| Moins de 3 km | 71 | 949 | 15,0 % | 1,7 % |
| 3 à 6 km | 156 | 1 456 | 19,6 % | 2,3 % |
| 6 à 9 km | 115 | 946 | 21,4 % | 1,6 % |
| 9 km ou plus | 22 | 204 | 25,5 % | 3,4 % |

Au-delà de 9 km, un feu a 1,7 fois plus de chances de dépasser 1 ha qu'à moins de 3 km. Les 22 communes concernées sont surtout dans le Médoc (Valeyrac, Saint-Seurin-de-Cadourne…) et le Sud-Gironde (Landiras, Hostens, Louchats, Budos…).

**Évolution [mesuré].** Dans ces 22 communes, la part des feux de 1 ha ou plus est passée de 20,3 % (2006-2010) à 31,6 % (2021-2025), contre 16,5 % à 24,3 % pour toute la Gironde.

**Ce que les données ne disent pas.**
- Le **délai d'arrivée des secours (Y minutes) n'est pas publié [non trouvé]** : à demander au SDIS 33.
- La distance est à vol d'oiseau, depuis le centre de la commune, pas depuis le point de départ du feu (la BDIFF ne donne que la commune).
- Les casernes sont celles d'aujourd'hui : une caserne ouverte ou fermée entre 2006 et 2025 n'est pas prise en compte.
- C'est une corrélation : les communes éloignées sont aussi plus boisées.

**Objectif lié : O2** : sur 2027-2031, ramener la part des feux de 1 ha ou plus dans les 22 communes à 9 km ou plus d'une caserne de 31,6 % (2021-2025) à 23,8 % (reste de la Gironde).

---

## QR4. Le changement climatique rend-il les jours à risque plus fréquents ?

**Décision éclairée :** faut-il prévoir une hausse durable du budget de renfort ?

**Résultat : pas de tendance sur 20 ans en Gironde [mesuré, `bi.qr_jours_secs_annee`, ERA5 2006-2025].** Un *jour très sec* (humidité minimale de l'air sous 35 %) se produit en moyenne 25,9 jours par an (écart-type 14,6 jours), entre 4 (2008, 2024) et 56 (2011). La pente est de +0,47 jour par an, mais la corrélation avec l'année n'est que de 0,19 (non significative : p = 0,42) : aucune tendance mesurable.

Les jours très secs pèsent lourd : 7 % des jours, mais 28 % des feux et 92 % des hectares brûlés [mesuré, `bi.reco_jour_risque`].

**Ce que les données ne disent pas.** Vingt ans sont courts pour un climat ; la Météo des forêts n'existe que depuis 2023. Les projections climatiques (Météo-France, DRIAS) ne sont pas dans l'entrepôt.

**Objectif lié :** veille annuelle. Chaque 1er mars de 2028 à 2032, publier le nombre de jours très secs de l'année passée (années 2027 à 2031, même horizon que les objectifs) ; si la moyenne des trois dernières années dépasse 45 jours (au-delà de la plus haute moyenne sur trois ans de 2006-2025, 40,7 jours), revoir le budget de renfort de O1. Le SDIS n'agit pas sur le climat : ce n'est pas un des cinq objectifs retenus, mais le seuil d'alerte de l'indicateur I2 du dossier KPI.

---

## QR5. Les feux sont-ils plus fréquents là où vivent et passent les gens ?

**Décision éclairée :** où contrôler le débroussaillement et où faire de la prévention touristique.

**Résultat 1 : interface forêt-habitations [mesuré, `bi.reco_interface`, BDIFF + COMMUNES].** Sur 2006-2025, les communes périurbaines (100 à 500 habitants par km²) ont 4,40 feux pour 10 km², contre 2,61 dans les communes très peu habitées. **Mais l'écart a disparu sur 2021-2025** : 0,58 feu pour 10 km² dans les communes périurbaines, contre 0,61 dans les communes rurales.

**Résultat 2 : tourisme [mesuré, `bi.reco_littoral`].** Les 19 communes du littoral ont plus de feux par km² que le reste de la Gironde, de +36 % en juillet-août et de +44 % le reste de l'année. Le littoral brûle plus toute l'année : on ne voit pas d'effet propre à l'été touristique.

**Ce que les données ne disent pas.**
- La densité d'habitants est une *approximation* de l'interface forêt-habitat, pas une mesure des terrains débroussaillés. Le taux de débroussaillement réel par commune est **[non trouvé]** ; le zonage des obligations (IGN) dit où il faut débroussailler, pas où c'est fait. Repère national : environ 30 % des obligations de débroussaillement seraient respectées [sourcé, [mission parlementaire sur les feux de forêt, rapport du 26/09/2026](https://www.banquedesterritoires.fr/sites/default/files/2026-09/Rapport%20_Feux%20de%20for%C3%AAt%2027092026.pdf), p. 15].
- La fréquentation touristique par commune n'est pas chargée (INSEE, capacité d'hébergement : à ajouter).

**Objectif lié : O4** : sur 2027-2031, les communes périurbaines n'ont pas plus de feux par km² que les communes rurales.
