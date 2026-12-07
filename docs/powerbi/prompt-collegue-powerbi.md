# Prompt à copier-coller : construire le rapport Power BI

Copier tout le bloc ci-dessous dans Claude (ou un autre assistant), depuis le dossier du dépôt ouvert dans Power BI Desktop.

```text
Tu m'aides à construire, dans Power BI Desktop, le tableau de bord KPI d'un projet étudiant (HETIC, MD5 2026/2027) sur les feux de forêt en Gironde, pour la direction du SDIS 33. Guide-moi pas à pas, une page à la fois, et attends que je confirme avant de passer à l'étape suivante. Écris en français. Donne les mesures DAX prêtes à coller, et pour chaque visuel : le type, les champs à glisser (Axe, Valeurs, Légende, Info-bulles), les filtres et le titre.

CONTEXTE DE LA DÉCISION
Pour l'été 2027, le directeur du SDIS 33 doit choisir la règle de déclenchement du dispositif renforcé (patrouilles, guet, pré-positionnement) à partir du niveau de la Météo des forêts annoncé la veille (1 faible, 2 modéré, 3 élevé, 4 très élevé) :
- option A : niveau ≥ 3 sur tout le département ;
- option B : niveau ≥ 2 sur tout le département ;
- option C : niveau ≥ 2 dans une zone prioritaire (62 communes, 20 % de la surface, définie sur 2006-2020), niveau ≥ 3 ailleurs.
KPI de décision : C = couverture des départs par le dispositif = départs survenus un jour où le dispositif était déclenché sur leur commune ÷ départs de la période de publication de l'indice.
KPI de pilotage : P1 = part des départs dans la zone prioritaire ; P2 = couverture dans la zone ; P3 = couverture hors zone (C = P1 × P2 + (1 − P1) × P3).
Indicateurs compagnons, à toujours montrer à côté de C : jours-dispositif équivalents (coût) et jours déclenchés sans départ (fausses alertes).
Contexte : départs de la saison, jours annoncés ≥ seuil. Limites à écrire sur les pages : Météo des forêts disponible seulement pour les saisons 2024 et 2025 (BDIFF arrêtée fin 2025) ; 5 jours « élevé » en Gironde sur ces deux saisons ; la couverture mesure ce que chaque règle aurait couvert, pas un effet sur les feux.

DONNÉES
Le fichier powerbi/feux de forêt.pbip est déjà connecté à PostgreSQL (serveur localhost:5433, base feux, identifiants postgres / postgres, mode Importer) et contient ces tables du schéma bi :
- 'bi kpi_options' : une ligne par option (A, B, C) et par saison (2024, 2025). Colonnes : option, libelle, saison, departs_fenetre, departs_zone, departs_couverts, departs_couverts_zone, departs_couverts_hors_zone, jours_dispositif_equivalents, jours_declenches, jours_declenches_sans_depart, part_surface_zone.
- 'bi kpi_seuil' : département de Nouvelle-Aquitaine × saison (2024, 2025) × seuil (2, 3, 4). Colonnes : code_dep, departement, saison, seuil, seuil_libelle, jours_publies, jours_dispositif, jours_dispositif_sans_depart, departs_fenetre, departs_couverts.
- 'bi feu' : un feu (France 2006-2025). Colonnes : incendie_id, date, annee, mois, heure, code_dep, departement, code_insee_actuel, commune_actuelle, zone_prioritaire (booléen), cause, famille_cause, surface_parcourue_ha, classe_taille, niveau_annonce_veille, niveau_libelle, dans_fenetre_publication.
- 'bi commune' : commune actuelle. Colonnes : code_insee_actuel, commune, code_dep, departement, lat, lon, surface_ha, population, zone_prioritaire.
- 'bi zone_prioritaire' : communes de Gironde avec departs_2006_2020, densite_pour_1000_ha, en_zone.
- 'bi jour_departement' : département × jour (Nouvelle-Aquitaine, 2006-2025). Colonnes : date, annee, mois, code_dep, departement, nb_feux, feu (0/1), niveau_annonce_veille, niveau_libelle, variables météo, classe_jours_sans_pluie.
- 'bi sdis_activite', 'bi sdis_finances', 'bi detection' : contexte annuel du SDIS et détections satellite.

ÉTAPE 0 : CORRIGER LE MODÈLE (vue Modèle)
1. Supprimer la relation détectée automatiquement entre 'bi kpi_seuil'[departs_couverts] et 'bi kpi_options'[departs_couverts] : elle n'a aucun sens.
2. Créer la relation 'bi commune'[code_insee_actuel] (1) → 'bi feu'[code_insee_actuel] (plusieurs), filtre unique.
3. Catégorie de données : 'bi commune'[lat] = Latitude, [lon] = Longitude.
4. Créer une table vide « Mesures » et y mettre toutes les mesures, au format pourcentage avec 1 décimale pour les parts et couvertures :
   Couverture C = DIVIDE(SUM('bi kpi_options'[departs_couverts]), SUM('bi kpi_options'[departs_fenetre]))
   P1 Part des départs en zone = DIVIDE(SUM('bi kpi_options'[departs_zone]), SUM('bi kpi_options'[departs_fenetre]))
   P2 Couverture en zone = DIVIDE(SUM('bi kpi_options'[departs_couverts_zone]), SUM('bi kpi_options'[departs_zone]))
   P3 Couverture hors zone = DIVIDE(SUM('bi kpi_options'[departs_couverts_hors_zone]), SUM('bi kpi_options'[departs_fenetre]) - SUM('bi kpi_options'[departs_zone]))
   Jours-dispositif équivalents = SUM('bi kpi_options'[jours_dispositif_equivalents])
   Part des jours déclenchés sans départ = DIVIDE(SUM('bi kpi_options'[jours_declenches_sans_depart]), SUM('bi kpi_options'[jours_declenches]))
   Départs couverts par jour-dispositif = DIVIDE(SUM('bi kpi_options'[departs_couverts]), [Jours-dispositif équivalents])
   Couverture du seuil = DIVIDE(SUM('bi kpi_seuil'[departs_couverts]), SUM('bi kpi_seuil'[departs_fenetre]))
   Jours de dispositif = SUM('bi kpi_seuil'[jours_dispositif])
   Départs = COUNTROWS('bi feu')
   Surface brûlée (ha) = SUM('bi feu'[surface_parcourue_ha])
   Part des départs en zone prioritaire = DIVIDE(CALCULATE([Départs], 'bi feu'[zone_prioritaire] = TRUE()), [Départs])
   Départs pour 1 000 ha = DIVIDE([Départs], SUM('bi commune'[surface_ha])) * 1000
   Part des jours avec départ = AVERAGE('bi jour_departement'[feu])

PAGES À CONSTRUIRE (une question de décision par page, titre = la question)
Page 1 « D2 : quelle règle de déclenchement pour l'été 2027 ? » : segment en boutons sur 'bi kpi_options'[option] ; cartes Couverture C, Jours-dispositif équivalents, Part des jours déclenchés sans départ, Départs couverts par jour-dispositif ; nuage de points X = Jours-dispositif équivalents, Y = Couverture C, légende = libelle ; matrice options × saison avec C, P1, P2, P3. Valeurs attendues sur 2024-2025 : A 6,3 % pour 5 jours ; B 61,7 % pour 55 jours ; C 21,9 % pour 15,1 jours équivalents.
Page 2 « P1 : les départs se concentrent-ils dans la zone prioritaire ? » : carte (Azure Maps ou Carte) des communes de Gironde, taille = Départs, couleur = zone_prioritaire ; histogramme par 'bi feu'[annee] (2021-2025, Gironde) de Part des départs en zone prioritaire, avec une ligne de référence constante à 20 % (part de surface) ; top 15 des communes par Départs pour 1 000 ha. Valeur attendue : 33,5 % des départs 2021-2025 dans la zone, 52 % en 2021 et 26 % en 2025.
Page 3 « P2 / P3 : le niveau annoncé désigne-t-il les jours de feu ? » : histogramme de Couverture du seuil par 'bi kpi_seuil'[seuil_libelle] avec Jours de dispositif en info-bulle (filtre Gironde) ; histogramme groupé Part des jours avec départ par niveau_libelle, légende departement (Gironde, Landes, Dordogne) ; carte Part des départs hors fenêtre de publication. Valeurs attendues Gironde 2024-2025 : c(2) = 61,7 %, c(3) = 6,2 %.
Page 4 « Contexte » : départs et surface brûlée par année en Gironde (graphique combiné) ; départs par mois ; activité du SDIS ('bi sdis_activite', nb_feux_vegetation par annee, Gironde) et dépenses par habitant ('bi sdis_finances', agregat = Dépenses totales).

RÈGLES DE PRÉSENTATION
- Sur chaque page, une zone de texte en bas : source (BDIFF, Météo des forêts, geo.api, COG INSEE, Open-Meteo, OFGL, DGSCGC) et la limite principale.
- Ne jamais afficher la couverture C sans les jours-dispositif et les fausses alertes à côté.
- Couleurs des niveaux : faible vert, modéré jaune, élevé orange, très élevé rouge.
- À la fin, enregistrer (format .pbip conservé) et exporter en PDF.
```

Références : [guide-rapport-powerbi.md](guide-rapport-powerbi.md), [rendu KPI v3](../kpi/GXX_Atelier1_KPI_v3.md).
