# Fiche source : comptes des SDIS (OFGL)

**Source n° 8 du projet** (contexte : dépenses des pompiers) · fiche établie le 8/12/2026 à partir de `data/comptes_sdis/comptes_sdis_2012_2025.csv`.

| Rubrique | Valeur |
|---|---|
| **Propriétaire et système** | Observatoire des finances et de la gestion publique locales (OFGL), à partir des comptes de gestion de la DGFiP. |
| **Mode d'accès et format** | Jeu « Comptes des SDIS 2012-2025 », https://www.data.gouv.fr/datasets/comptes-des-sdis-2012-2025 (aussi sur data.ofgl.fr). CSV, séparateur `;`. |
| **Grain (une ligne = ?)** | Un budget d'un SDIS, une année (`Exercice`) et un agrégat comptable (`Agrégat`), avec le montant total et le montant par habitant. |
| **Emprise géographique** | Tous les SDIS de France. |
| **Période réellement couverte** | Exercices 2012 à 2025. |
| **Fréquence de mise à jour** | Annuelle. |
| **Volumétrie** | 84 420 lignes, 21 colonnes, 15 227 363 octets. 75 436 lignes gardées en silver (budget principal, `CBUDG = 1`) [mesuré]. |
| **Clés disponibles** | `Code Département` → `dim_departement`. |
| **Données personnelles** | Aucune : comptes publics agrégés. |
| **Licence** | Licence Ouverte 2.0 (Etalab). |
| **Questions servies** | SDIS-2 (dépenses du SDIS 33 par habitant face aux autres SDIS de la région) ; comparaison des coûts des feux (page « coûts » du rapport). |

## Remarques
- 9 agrégats gardés en gold (minimisation, D013).
- Les comptes n'isolent pas le coût d'une journée de dispositif renforcé : cette donnée est demandée au SDIS 33.
