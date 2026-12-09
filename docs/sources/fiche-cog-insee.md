# Fiche source : Code officiel géographique (COG), mouvements de communes

**Source n° 6 du projet** (historique du territoire) · fiche établie le 8/12/2026 à partir de `data/referentiels/insee_mvt_communes_na.csv`.

| Rubrique | Valeur |
|---|---|
| **Propriétaire et système** | INSEE, Code officiel géographique au 1er janvier 2026, fichier des mouvements de communes. https://www.insee.fr/fr/information/8740222 |
| **Mode d'accès et format** | Téléchargement du fichier national sur insee.fr (bloqué hors navigateur depuis le cloud), filtré sur les départements de Nouvelle-Aquitaine. CSV, séparateur `;`. |
| **Grain (une ligne = ?)** | Un mouvement : une commune avant (`com_av`, `libelle_av`) devient une commune après (`com_ap`, `libelle_ap`) à une date d'effet (`date_eff`), selon un type (`mod`). |
| **Emprise géographique** | Les 12 départements de Nouvelle-Aquitaine. |
| **Période réellement couverte** | Du 09/07/2006 au 01/01/2026 dans le fichier filtré [mesuré]. |
| **Date de dernière mise à jour** | Millésime 2026 (COG au 1er janvier 2026). |
| **Fréquence de mise à jour** | Annuelle (nouveau millésime chaque 1er janvier). |
| **Volumétrie** | 344 mouvements, 20 093 octets. Types : 317 fusions-associations (`mod = 32`), 24 changements de nom (`10`), 3 créations de communes nouvelles (`31`) [mesuré]. |
| **Clés disponibles** | `com_av`, `com_ap` → code INSEE de la BDIFF et de geo.api.gouv.fr. |
| **Données personnelles** | Aucune. |
| **Licence** | Licence Ouverte 2.0 (Etalab). |
| **Questions servies** | Toutes les questions à la commune : un feu d'une commune fusionnée depuis est rattaché à sa commune de l'époque, puis regroupé sur la commune d'aujourd'hui (dimension historisée, D010, D011). |
