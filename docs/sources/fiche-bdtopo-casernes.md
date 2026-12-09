# Fiche source : IGN BD TOPO, casernes de pompiers

**Source n° 9 du projet** (distance des secours) · fiche établie le 8/12/2026 à partir de l'extraction `data/referentiels/casernes_bdtopo.csv`.

| Rubrique | Valeur |
|---|---|
| **Propriétaire et système** | Institut national de l'information géographique et forestière (IGN), BD TOPO version 3, servie par la Géoplateforme (https://data.geopf.fr). |
| **Mode d'accès et format** | Service WFS `https://data.geopf.fr/wfs/ows`, couche `BDTOPO_V3:zone_d_activite_ou_d_interet`, filtre `nature = 'Caserne de pompiers'`, départements 17, 24, 33, 40, 47. Réponse GeoJSON (polygones), réduite à un CSV : commune, type de centre, en service, longitude et latitude du centre du polygone. |
| **Grain (une ligne = ?)** | Une emprise de caserne (un bâtiment ou un terrain). Un centre de secours peut en avoir plusieurs. |
| **Emprise géographique** | Charente-Maritime (72), Dordogne (43), Gironde (74), Landes (60), Lot-et-Garonne (48) : 297 casernes [mesuré]. Les départements voisins de la Gironde sont gardés pour ne pas sous-estimer la caserne la plus proche d'une commune frontalière. |
| **Période réellement couverte** | Situation de la BD TOPO au moment de l'extraction (8/12/2026). Pas d'historique : une caserne fermée entre 2006 et 2025 n'apparaît pas. |
| **Date de dernière mise à jour** | Édition courante de la BD TOPO (mise à jour trimestrielle annoncée par l'IGN) ; date exacte de l'objet non extraite. |
| **Volumétrie** | 297 lignes, 9 366 octets. |
| **Clés disponibles** | `insee_commune` → `dim_commune` ; position → distance à chaque commune (`bi.qr_commune_caserne`). |
| **Données personnelles** | Aucune : équipements publics. |
| **Licence** | Licence Ouverte 2.0 (Etalab) : réutilisation libre, citer « IGN, BD TOPO ». |
| **Questions servies** | QR3 et objectif O2 ([questions-recherche.md](../questions-recherche.md)). |

## Remarques
- **Types de centre** (champ `nature_detaillee`) : CIS 140, CS 80, CPI 56, CSP 13, état-major SDIS 5, non renseigné 3 [mesuré]. Les 3 non renseignés sont gardés (contrôle silver « type de centre non renseigné »).
- **Toutes en service** (`etat_de_l_objet` = en service) dans l'extraction.
- **Accès :** le WFS est bloqué par le proxy de l'environnement cloud ; l'extraction a été faite depuis le navigateur du poste.
- **Limite :** la BD TOPO ne donne ni les effectifs ni les engins d'une caserne : à demander au SDIS 33.
