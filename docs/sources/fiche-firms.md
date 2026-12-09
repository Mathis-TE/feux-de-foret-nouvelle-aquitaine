# Fiche source : NASA FIRMS, points chauds détectés par satellite (VIIRS)

**Source n° 5 du projet** (détection) · fiche établie le 8/12/2026 à partir des fichiers `data/firms/VIIRS_SNPP_SP_<année>.csv` (2012 à 2025).

| Rubrique | Valeur |
|---|---|
| **Propriétaire et système** | NASA, *Fire Information for Resource Management System* (FIRMS), alimenté par LANCE. https://firms.modaps.eosdis.nasa.gov |
| **Mode d'accès et format** | API par zone (`/api/area/csv/{clé}/VIIRS_SNPP_SP/{emprise}/{jours}/{date}`), clé gratuite `FIRMS_MAP_KEY` dans `.env`. CSV, séparateur `,`. Téléchargé par `pipeline/telecharger_sources.py --sources firms`. |
| **Grain (une ligne = ?)** | Un point chaud : un pixel de 375 m vu chaud par le capteur VIIRS du satellite Suomi NPP, à une date et une heure (UTC). Clé : capteur + satellite + date + heure + position. |
| **Emprise géographique** | Rectangle autour de la Nouvelle-Aquitaine (longitude −1,8 à 2,65, latitude 42,75 à 47,2) : il déborde sur l'Espagne et les régions voisines. 10 485 détections n'ont aucune commune de la région à moins de 5 km [mesuré, `silver.controles_qualite`]. |
| **Période réellement couverte** | Du 25/01/2012 au 31/12/2025, vérifié dans les fichiers. Archive « SP » (*standard processing*), qui remplace les données quasi temps réel. |
| **Date de dernière mise à jour** | Non affichée dans les fichiers. Téléchargés en décembre 2026. |
| **Fréquence de mise à jour** | Archive standard publiée avec quelques mois de décalage ; deux passages du satellite par jour (vers 13 h 30 et 1 h 30, heure solaire). |
| **Volumétrie** | 14 fichiers, 28 371 lignes, 2 235 479 octets ; 28 188 détections après dédoublonnage [mesuré, `silver.detection`]. |
| **Clés disponibles** | Latitude et longitude → commune la plus proche à moins de 5 km (formule de distance du [glossaire du dossier KPI](../../kpi/G4_KPI_decisions_glossaire.md#termes-des-métriques-et-des-données)) ; date → `dim_date` ; rapprochement avec un feu BDIFF de la même commune d'aujourd'hui, de la veille au lendemain de l'alerte. |
| **Données personnelles** | Aucune. Une position précise d'un feu de jardin pourrait, croisée avec un cadastre, désigner un propriétaire : les positions ne sont publiées qu'agrégées à la commune. |
| **Licence** | Données ouvertes de la NASA ; toute diffusion cite FIRMS (https://earthdata.nasa.gov/firms) et LANCE. |
| **Questions servies** | DET-1 à DET-3 ([reponses-questions.md](../reponses-questions.md)) ; contrôle des grands feux dans le plan d'attribution. |

## Remarques
- **Ce que FIRMS voit mal :** 1,0 % seulement des feux de moins de 1 ha sont détectés, contre 57,1 % des feux de 100 ha ou plus [mesuré, DET-1].
- **Ce que FIRMS voit en trop :** 94,3 % des points « végétation » n'ont aucun feu de forêt BDIFF (brûlages agricoles, feux hors forêt) ; 428 points sont des sources industrielles fixes (`type = 2`) [mesuré, DET-3].
- **MODIS** (1 km, depuis 2000) n'est pas chargé : il ne voit pas mieux les petits feux.
