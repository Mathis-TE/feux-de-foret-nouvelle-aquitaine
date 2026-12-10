---
title: "Dossier KPI : E. Le plan d'attribution"
subtitle: "Groupe G4 · Ahmed ABBADI, Amine ASBANE, Mathis TE · MD5 HETIC 2026/2027 · version du 8 décembre 2026"
---

Partie **E** de la consigne. Le plan du dossier est dans le [README](README.md). Il porte sur l'objectif de rang 1, **O1** (renfort les jours très secs), dont le ROI est en [G](G4_KPI_objectifs_classement_ROI.md#g-dossier-de-roi-de-lobjectif-de-rang-1-o1). Les indicateurs I1, I2 et I10 sont définis dans les [fiches](G4_KPI_fiches_indicateurs.md) et n'y sont pas recopiés.

La recommandation n'est pas déployée. Ce plan dit d'abord ce qui se vérifie déjà sur les données disponibles, puis comment attribuer le reste une fois la règle appliquée (saisons 2027-2031, bilan d'étape sur 2027-2029).

# E.0 Ce qui se vérifie déjà sur les données [mesuré]

- **La règle désigne les jours de feu :** 7 % des jours, 28 % des feux, 92 % des hectares (`bi.reco_jour_risque`).
- **Ce n'est pas l'effet d'une seule année :** couverture des feux d'été de 28,1 % sur 2006-2015 et 30,3 % sur 2016-2025 (`bi.kpi_serie`).
- **Ce qui ne se vérifie pas :** que le renfort ces jours-là réduit les hectares. Aucune date de renfort réel n'est publiée [non trouvé].

# E.1 Ce qu'on veut attribuer

| Élément | Contenu |
|---|---|
| Action évaluée | Renfort déclenché les jours très secs en Gironde, saisons 2027-2031 (O1), bilan d'étape sur 2027-2029. |
| Indicateur suivi | I10 : hectares brûlés par jour très sec. I1 est suivi à côté pour vérifier que la règle est appliquée. |
| Variation attendue | Une baisse d'au moins 13,3 % des hectares par jour très sec (seuil de rentabilité de la lecture centrale au coût d'un jour de guet, G.4), 26,1 % au coût d'un jour de colonne de renfort ; 34,7 à 68,0 % dans la lecture prudente. |
| Référence | Médiane 2016-2025 des hectares par jour très sec en Gironde, sans renfort ciblé connu. |
| Bruit | Non estimable de façon stable : deux années (2017, 2022) portent l'essentiel des hectares (fiche I10). C'est la principale difficulté du plan. |

# E.2 Les explications possibles d'une baisse

| Explication | Ce qu'on observerait si elle était vraie | Comment la vérifier |
|---|---|---|
| **L'action a produit la baisse** | Les hectares par jour très sec baissent en Gironde, mais pas dans les départements voisins sans renfort ; la baisse porte sur les jours très secs et pas sur les autres jours ; la taille des feux (part des feux de 1 ha ou plus) baisse aussi ces jours-là. | Comparer Gironde et groupe témoin (E.3), jours très secs et autres jours (double différence). |
| **Autre chose a changé en même temps** | La baisse se voit aussi en Landes et en Lot-et-Garonne, ou aussi les jours ordinaires : printemps humide, moins de feux partout, nouveaux moyens aériens nationaux, campagne de prévention d'État, débroussaillement (O4). | Même calcul sur le groupe témoin et sur les jours ordinaires ; relevé des changements de moyens nationaux (rapports de la Sécurité civile). |
| **Ce n'est pas un vrai changement** | Une saison sans grand feu donne mécaniquement peu d'hectares ; un changement de la BDIFF (nomenclature des surfaces de 2023) ou une saisie incomplète (comme 2024 en Gironde, 29 feux) fait baisser les chiffres. | Lecture en médiane sur trois saisons ; contrôle du nombre de feux déclarés (seuil plancher, pre-mortem C.11) ; comparaison avec FIRMS pour les feux de plus de 10 ha. |

Une corrélation entre renfort et baisse des hectares ne dirait pas pourquoi les hectares baissent : la météo de la saison agit à la fois sur le nombre de jours de renfort et sur les hectares.

# E.3 Le point de comparaison

- **Groupe témoin :** les Landes et le Lot-et-Garonne, les jours très secs, sur la même saison. Ces départements partagent le massif landais avec la Gironde et ne recevraient pas la règle.
- **Pourquoi il est comparable :** même massif, même climat. Sur 2006-2025, la part des feux de 10 ha ou plus est proche : 1,8 % en Gironde et 2,1 % dans les Landes sans 2022 [mesuré, `bi.qr_taille_departement`].
- **Ce qui l'empêche de l'être parfaitement :**
  - le Lot-et-Garonne a moins de forêt et peu de feux (488 en 20 ans, 0,7 % de 10 ha ou plus) ;
  - les Landes ont leur propre SDIS, qui peut changer ses règles lui aussi ;
  - un seul point météo par département ;
  - les grands feux ne tombent pas les mêmes années (2022 a touché surtout la Gironde).
- **Test de comparabilité sur l'historique (à faire avant 2027) :** sur 2006-2025, calculer chaque année les hectares par jour très sec en Gironde et dans les Landes, et vérifier que les deux séries montent et baissent ensemble (corrélation des séries annuelles hors 2022). Si elles ne sont pas liées, le témoin est écarté et seule la comparaison avant/après en Gironde reste, avec une conclusion plus faible.

# E.4 La règle de lecture, fixée avant de regarder les résultats

1. **Calcul de l'effet :** (médiane des hectares par jour très sec en Gironde 2027-2031 ÷ médiane 2016-2025 ; premier calcul sur 2027-2029) comparé au même rapport pour le groupe témoin. L'effet est la différence entre les deux rapports.
2. **On conclut à un effet si** les trois conditions sont réunies :
   - la Gironde baisse d'au moins 13,3 % de plus que le témoin ;
   - la règle a été appliquée, avec I1 d'au moins 32 % chaque saison ;
   - la part des feux de 1 ha ou plus les jours très secs baisse elle aussi en Gironde.
3. **On ne conclut pas** si la baisse est la même dans le témoin, si elle tient à une seule saison, si une saison est marquée « à confirmer » (BDIFF incomplète), ou si I1 est sous 30 %.
4. **Le résultat se lit en hectares par jour très sec, jamais en hectares par an**, pour ne pas confondre une saison calme et un effet.

# E.5 Les limites

- Trois saisons ne suffisent pas pour un phénomène dominé par de rares grands feux : sans grand feu en 2027-2029, le bilan d'étape conclura probablement « les données ne permettent pas de trancher » ; c'est pourquoi le verdict porte sur les cinq saisons 2027-2031, comme le ROI.
- Sans les dates de renfort réel, on mesure l'effet d'une **règle**, pas d'un **renfort** : si le SDIS n'applique pas la règle à la lettre, l'effet est dilué.
- Le plan ne permet pas de séparer l'effet du renfort de celui des autres actions lancées en même temps en Gironde (O2, O4, O5).
- La règle est calculée sur la météo observée le jour même ; la décision réelle se prend la veille sur une prévision.
