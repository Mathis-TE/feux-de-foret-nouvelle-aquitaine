# Dossier KPI · Groupe G4

Ahmed ABBADI, Amine ASBANE, Mathis TE · MD5 HETIC 2026/2027 · cours de Marine Prost · rendu du 11 décembre 2026.

**Sujet.** La direction du SDIS 33 (Gironde) doit décider, pour l'été 2027, où concentrer ses moyens (D1) et quand déclencher son dispositif renforcé (D2). Ce dossier transforme ces décisions en objectifs SMART, en indicateurs et en un dossier de ROI.

**Règle du groupe.** Aucun chiffre supposé. Chaque chiffre est **[mesuré]** sur l'entrepôt PostgreSQL du projet, **[sourcé]** dans un document cité, **[estimé]** à partir des deux avec une règle écrite, ou **[non trouvé]**.

## Où trouver chaque partie de la consigne

| Partie | Contenu | Fichier |
|---|---|---|
| A | Diagnostic : quatre niveaux, hypothèse stratégique et verdict, limites | [G4_KPI_diagnostic.md](G4_KPI_diagnostic.md) |
| B | Questions Q1 à Q9, cinq objectifs SMART retenus, fusions | [G4_KPI_objectifs_classement_ROI.md](G4_KPI_objectifs_classement_ROI.md#b-les-objectifs) |
| C | Fiches des indicateurs I1 à I10 (9 rubriques, RACER, détournement, garde-fou, risque résiduel), pre-mortem, rôles, indicateurs écartés | [G4_KPI_fiches_indicateurs.md](G4_KPI_fiches_indicateurs.md) |
| D | Référence, bruit, seuil d'alerte de chaque indicateur ; l'écart visé dépasse-t-il le bruit ? | [G4_KPI_fiches_indicateurs.md](G4_KPI_fiches_indicateurs.md) (section D de chaque fiche) ; calcul : [`sql/kpi_bruit.sql`](../sql/kpi_bruit.sql) |
| E | Plan d'attribution de O1 | [G4_KPI_attribution.md](G4_KPI_attribution.md) |
| F | Classement impact × coût | [G4_KPI_objectifs_classement_ROI.md](G4_KPI_objectifs_classement_ROI.md#f-le-classement) |
| G | Dossier de ROI de O1 | [G4_KPI_objectifs_classement_ROI.md](G4_KPI_objectifs_classement_ROI.md#g-dossier-de-roi-de-lobjectif-de-rang-1-o1) |
| H | Décisions K01 à K12 et glossaire du cours de KPI | [G4_KPI_decisions_glossaire.md](G4_KPI_decisions_glossaire.md) |
| Atelier 1 | Cadrage, arbre de KPI, fiches de la couverture par les options A, B, C, P1, P2/P3 (rendu de l'atelier, gardé tel quel) | [G4_Atelier1_KPI_v3.md](G4_Atelier1_KPI_v3.md), [PDF](G4_Atelier1_KPI_v3.pdf), version précédente [v2](G4_Atelier1_KPI_v2.pdf) |

## Les cinq objectifs en une ligne

| Rang | Objectif | Question | Cible |
|---|---|---|---|
| 1 | O1 · Renfort les jours très secs | Q1, Q6 | 32 % des feux d'été sous renfort, contre 6,3 % aujourd'hui, au plus 26 jours par an (2027-2031, bilan d'étape fin 2029) |
| 2 | O5 · Zone prioritaire élargie | Q2 | 47 % des feux dans la zone (2027-2031, bilan d'étape fin 2029), contre 31 % aujourd'hui |
| 3 | O3 · Causes connues | Q5 | 65 % des feux avec une cause connue, contre 45 % |
| 4 | O4 · Feux près des habitations | Q5, Q9 | Pas plus de feux par km² en périurbain qu'en rural (2027-2031) |
| 5 | O2 · Communes éloignées des casernes | Q4, Q7 | De 31,6 % à 23,8 % de feux de 1 ha ou plus (2027-2031) |

## Hors du dossier KPI (non évalués ici)

- Les questions de recherche détaillées : [`docs/questions-recherche.md`](../docs/questions-recherche.md).
- Les réponses aux questions de comptage : [`docs/reponses-questions.md`](../docs/reponses-questions.md).
- Le rapport Power BI : `powerbi/feux de forêt.pbip` (page « Objectifs SMART » avant les recommandations).
