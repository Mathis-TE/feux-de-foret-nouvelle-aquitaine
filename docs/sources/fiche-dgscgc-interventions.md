# Fiche source : interventions des services d'incendie et de secours (DGSCGC)

**Source n° 7 du projet** (contexte : activité des pompiers) · fiche établie le 8/12/2026 à partir de `data/interventions/interventions<année>.csv` (2008 à 2024).

| Rubrique | Valeur |
|---|---|
| **Propriétaire et système** | Ministère de l'Intérieur, Direction générale de la sécurité civile et de la gestion des crises (DGSCGC), statistiques annuelles des SIS. |
| **Mode d'accès et format** | Jeu « Interventions réalisées par les services d'incendie et de secours », https://www.data.gouv.fr/datasets/interventions-realisees-par-les-services-d-incendie-et-de-secours ; un CSV par année, séparateur `;`, encodage Latin-1. |
| **Grain (une ligne = ?)** | Un service d'incendie et de secours (un par département, plus quelques services particuliers) et une année. |
| **Emprise géographique** | France entière (98 à 99 services par année). |
| **Période réellement couverte** | 2008 à 2024. Les fichiers 2010 à 2013 n'ont que 16 colonnes et pas de colonne « Feux de végétations » : 396 lignes sans cette valeur [mesuré, `silver.controles_qualite`]. |
| **Fréquence de mise à jour** | Annuelle. |
| **Volumétrie** | 17 fichiers, 1 677 lignes ; jusqu'à 71 colonnes (types de feux, d'accidents, de secours). |
| **Clés disponibles** | `Numéro` (département) → `dim_departement`. |
| **Données personnelles** | Aucune : comptages annuels par département. |
| **Licence** | Licence Ouverte (data.gouv.fr). |
| **Questions servies** | SDIS-1 (part des feux de végétation dans l'activité) ; contexte de D1. |

## Remarques
- 3 colonnes gardées seulement (feux de végétation, incendies, total des interventions) : les autres ne servent aucune question (minimisation, D013).
- Les « feux de végétation » de la DGSCGC comptent tous les feux d'espaces naturels ; la BDIFF ne compte que les feux de forêt : les deux nombres ne se comparent pas directement (glossaire, « Feu de végétation »).
