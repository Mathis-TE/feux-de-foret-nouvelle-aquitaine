# Glossaire — Nouvelle-Aquitaine (feux de forêt, SDIS 33)

Dernière mise à jour : 2026-12-07

Ce glossaire fixe le sens de chaque terme employé dans les questions, les indicateurs, l'entrepôt et le tableau de bord. Il part des termes inconnus des trois analyses de la commande (`docs/analyse/`), puis des termes rencontrés en ouvrant les sources. Les règles renvoient au [journal des décisions](journal-decisions.md) (numéros Dxxx). Un terme n'est jamais supprimé : il passe au statut « obsolète », avec la raison et la date.

Les exemples sont des valeurs réelles lues dans l'entrepôt (`gold`) construit par `pipeline/pipeline_medaillon.py`.

---

## Bilan hydrique (30 jours)

- **Définition :** différence entre la pluie tombée et l'eau évaporée par le sol et les plantes sur les 30 derniers jours. Plus il est négatif, plus la végétation est sèche.
- **Sources et colonnes :** Open-Meteo, `precipitation_sum` et `et0_fao_evapotranspiration` ; entrepôt : `gold.ml_departement_jour.bilan_hydrique_30j_mm`.
- **Divergences :** aucune source ne le publie : c'est un calcul du groupe. La Météo des forêts intègre une notion voisine (sécheresse des combustibles) sans la publier.
- **Règle retenue :** somme glissante sur 30 jours (jour inclus) de la pluie moins l'évapotranspiration de référence (FAO), au point météo du département (D003).
- **Unité ou granularité :** millimètres ; un département × un jour.
- **Exemple :** en juin-septembre, le cinquième des jours le plus sec (bilan entre −191 et −102 mm) connaît un départ de feu 22,9 % des jours, contre 2,4 % pour le cinquième le plus humide (question MET-4).
- **Statut :** validé.
- **Origine de la définition :** décision du groupe, d'après la définition FAO de l'évapotranspiration de référence.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Cause (nature du feu)

- **Définition :** origine présumée du départ de feu : naturelle (foudre), accidentelle, involontaire (particulier ou travaux) ou malveillance.
- **Sources et colonnes :** BDIFF, colonne « Nature » ; entrepôt : `gold.dim_cause`.
- **Divergences :** la BDIFF laisse la case vide quand la cause n'est pas établie (61,5 % des feux de Gironde). Les interventions des SIS ne donnent aucune cause.
- **Règle retenue :** case vide = « Inconnue », jamais imputée ; famille Naturelle / Humaine / Inconnue (D006).
- **Unité ou granularité :** un feu.
- **Exemple :** en Gironde, 183 feux de malveillance représentent 5,1 % des départs mais 15 946 ha brûlés (question CAU-1).
- **Statut :** validé.
- **Origine de la définition :** notice BDIFF (`Définitions.pdf`).
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Code INSEE (commune)

- **Définition :** identifiant officiel à 5 caractères d'une commune, attribué par l'INSEE dans le Code officiel géographique (COG). C'est la clé de localisation de tout le projet.
- **Sources et colonnes :** BDIFF « Code INSEE » ; geo.api.gouv.fr `code_insee` ; mouvements de communes INSEE `com_av` / `com_ap` ; entrepôt : `gold.dim_commune.code_insee`.
- **Divergences :** la BDIFF garde le code en vigueur à la date du feu ; le référentiel geo.api.gouv.fr ne connaît que les codes d'aujourd'hui. Un code peut changer de nom ou disparaître (fusion).
- **Règle retenue :** jointure sur le code, jamais sur le libellé ; code complété à 5 caractères ; historique géré par la dimension commune historisée (D010).
- **Unité ou granularité :** une commune.
- **Exemple :** 33380 = Saint-Caprais-de-Blaye jusqu'au 31/12/2018, puis Val-de-Livenne.
- **Statut :** validé.
- **Origine de la définition :** INSEE, Code officiel géographique.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.
- **À ne pas confondre :** code postal.

## Commune fusionnée

- **Définition :** commune absorbée dans une commune nouvelle ; son code disparaît du référentiel d'aujourd'hui mais reste dans les données anciennes.
- **Sources et colonnes :** mouvements de communes INSEE (`data/referentiels/insee_mvt_communes_na.csv`) ; BDIFF « Code INSEE ».
- **Divergences :** 137 feux de Nouvelle-Aquitaine portent un code absent du référentiel actuel. 11 feux sont même codés sur une commune déjà fusionnée à leur date (retard de mise à jour dans la BDIFF).
- **Règle retenue :** chaque feu est rattaché à la version de sa commune en vigueur à sa date ; les 11 cas en retard sont rattachés à la dernière version du code et listés dans `gold.rejet_rattachement_commune` (D010, D011).
- **Unité ou granularité :** une commune, une période de validité.
- **Exemple :** Marcillac (33267) a fusionné le 01/01/2019 dans Val-de-Livenne (33380) ; ses feux antérieurs restent sur Marcillac et sont regroupés sur Val-de-Livenne pour la carte d'aujourd'hui.
- **Statut :** validé.
- **Origine de la définition :** INSEE (mouvements de communes, type 32 = création de commune nouvelle).
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.
- **Synonyme :** commune déléguée (quand elle garde ce statut dans la commune nouvelle).

## Couverture des départs

- **Définition :** part des départs de feu de la saison qui ont lieu un jour où le dispositif renforcé aurait été déclenché, pour un seuil donné.
- **Sources et colonnes :** BDIFF (feux) croisée avec la Météo des forêts (niveau J+1) ; requête R2 (`sql/requetes_decisionnelles.sql`).
- **Divergences :** dénominateur à préciser : départs de la saison de publication, ou départs de toute l'année (les feux hors saison ne peuvent jamais être couverts).
- **Règle retenue :** les deux sont publiés ; l'indicateur principal porte sur les départs de la saison (D002, D004).
- **Unité ou granularité :** pourcentage ; un seuil × une période.
- **Exemple :** Gironde 2024-2025 : seuil « modéré » = 61,7 % des départs de la saison pour 55 jours de dispositif ; seuil « élevé » = 6,3 % pour 5 jours.
- **Statut :** proposé (à valider avec le KPI de l'UE01.B).
- **Origine de la définition :** décision du groupe (atelier KPI).
- **Ajouté par :** groupe (atelier KPI), repris le 2026-12-07.

## Danger / risque

- **Définition :** le danger est la probabilité, due à la météo, qu'un feu parte et se propage. Le risque croise ce danger avec ce qui peut brûler (forêt, habitations, population).
- **Sources et colonnes :** Météo des forêts (danger) ; aucune source du projet ne mesure le risque.
- **Divergences :** l'énoncé et les chefs de centre parlent d'« indice » et de « risque » pour désigner le niveau de danger.
- **Règle retenue :** dans le projet, on parle de **niveau de danger** ; « risque » n'est employé que pour le croisement danger × enjeux.
- **Unité ou granularité :** un département × un jour.
- **Exemple :** un jour « élevé » en Deux-Sèvres (20 jours en 2025) correspond rarement à un feu (15 % des jours) : danger élevé, risque faible.
- **Statut :** validé.
- **Origine de la définition :** vocabulaire de la gestion des risques (Géorisques, ministère de la Transition écologique).
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Date de première alerte

- **Définition :** date et heure locales auxquelles l'information d'un départ de feu parvient au centre opérationnel des pompiers. C'est la date d'un feu dans tout le projet.
- **Sources et colonnes :** BDIFF « Date de première alerte » ; entrepôt : `fait_incendie.date_id` et `heure_alerte`.
- **Divergences :** différente de l'heure réelle d'éclosion (inconnue) et de l'heure de détection satellite (FIRMS, en temps universel).
- **Règle retenue :** un feu appartient au jour de son alerte (D001) ; l'heure satellite est convertie en heure de Paris avant comparaison (question DET-2).
- **Unité ou granularité :** un feu ; à la minute.
- **Exemple :** feu 2022-11421, Landiras, alerte le 12/07/2022 à 16 h 31.
- **Statut :** validé.
- **Origine de la définition :** notice BDIFF.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Département

- **Définition :** circonscription administrative identifiée par un code à 2 ou 3 caractères (33 = Gironde) ; c'est aussi le territoire d'un SDIS.
- **Sources et colonnes :** BDIFF « Département » ; Météo des forêts `num_dep` ; Open-Meteo `departement` ; interventions « Numéro » ; comptes OFGL « Code Département » ; entrepôt : `gold.dim_departement`.
- **Divergences :** la Météo des forêts écrit « 1 » jusqu'en 2025 puis « 01 » ; les interventions comptent à part la BSPP (Paris et petite couronne) et le BMPM (Marseille), qui ne sont pas des SDIS départementaux.
- **Règle retenue :** code sur 2 caractères (`01`, `2A`) ; BSPP rattachée à 75 et BMPM à 13 dans les faits d'activité, avec le service conservé à part.
- **Unité ou granularité :** un département.
- **Exemple :** la Gironde est 1re de France pour la surface brûlée 2006-2025 (35 456 ha) et 4e pour le nombre de départs (question TER-2).
- **Statut :** validé.
- **Origine de la définition :** INSEE (COG) ; décision du groupe pour BSPP et BMPM.
- **Ajouté par :** groupe (exercice 3), repris le 2026-12-07.

## Départ de feu

- **Définition :** début d'un incendie de forêt ; dans le projet, un départ = une fiche de la BDIFF.
- **Sources et colonnes :** BDIFF (une ligne = un feu, clé Année + Numéro) ; entrepôt : `gold.fait_incendie`.
- **Divergences :** les interventions des SIS comptent des sorties de pompiers pour « feux de végétation », qui incluent des feux hors forêt ; FIRMS compte des points chauds, dont beaucoup ne sont pas des feux de forêt.
- **Règle retenue :** seule la BDIFF compte les départs (D001).
- **Unité ou granularité :** un feu.
- **Exemple :** 3 555 départs en Gironde de 2006 à 2025, dont 129 en 2025.
- **Statut :** validé.
- **Origine de la définition :** notice BDIFF ; décision du groupe.
- **Ajouté par :** Mathis TE (analyse de la commande), repris le 2026-12-07.
- **Synonyme :** éclosion. **Antonyme :** extinction.

## Détection satellite (point chaud)

- **Définition :** pixel d'image satellite anormalement chaud, repéré par la NASA, qui signale un feu actif ou une autre source de chaleur.
- **Sources et colonnes :** NASA FIRMS (VIIRS) `latitude`, `longitude`, `acq_date`, `acq_time`, `confidence`, `frp`, `type` ; entrepôt : `gold.fait_detection_satellite`.
- **Divergences :** un point chaud n'est pas un départ de feu : il peut s'agir d'un brûlage agricole, d'une torchère industrielle (`type` = 2) ; un même feu donne plusieurs points ; un petit feu peut n'en donner aucun.
- **Règle retenue :** détection rattachée à la commune la plus proche à moins de 5 km, puis rapprochée d'un feu BDIFF de la même commune d'aujourd'hui, alerté entre la veille et le lendemain (D012).
- **Unité ou granularité :** une détection (pixel de 375 m), à la minute en temps universel.
- **Exemple :** le 20/04/2017 à 13 h 35 UTC, VIIRS détecte un point de 228 MW rapproché du feu de Cissac-Médoc (1 076 ha).
- **Statut :** validé ; couverture limitée à VIIRS 2012-2017 (à compléter).
- **Origine de la définition :** documentation NASA FIRMS.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Dispositif renforcé

- **Définition :** moyens supplémentaires que le SDIS active les jours de danger : patrouilles, guet, engins prépositionnés.
- **Sources et colonnes :** aucune source de données ; terme de la commande.
- **Divergences :** contenu, coût par jour et possibilité de déclenchement par secteur inconnus.
- **Règle retenue :** dans les calculs, un « jour de dispositif » = un jour où le niveau annoncé la veille atteint le seuil, sur tout le département.
- **Unité ou granularité :** un département × un jour.
- **Exemple :** au seuil « modéré », 55 jours de dispositif en Gironde sur les saisons 2024-2025 (requête R2).
- **Statut :** à vérifier (contenu et coût à demander au SDIS 33).
- **Origine de la définition :** commande de la direction.
- **Ajouté par :** Mathis TE (analyse de la commande), repris le 2026-12-07.

## Échéance J+1 / J+2 et date d'émission

- **Définition :** la Météo des forêts publiée un jour (date d'émission, vers 17 h) annonce un niveau pour le lendemain (J+1) et le surlendemain (J+2).
- **Sources et colonnes :** Météo des forêts `date`, `niveau_j1`, `niveau_j2` ; entrepôt : `gold.fait_prevision_danger` (`echeance_j`, `date_emission_id`).
- **Divergences :** le fichier date chaque ligne par sa date d'émission, pas par le jour concerné.
- **Règle retenue :** chaque niveau est rangé au jour qu'il concerne ; un feu est comparé au niveau J+1 (D002).
- **Unité ou granularité :** un département × un jour cible × une échéance.
- **Exemple :** en Nouvelle-Aquitaine, le niveau J+2 est identique au J+1 dans 93,6 % des cas (question IND-5).
- **Statut :** validé.
- **Origine de la définition :** documentation Météo-France des archives Météo des forêts.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Feu de forêt

- **Définition :** incendie qui démarre en forêt, ou qui atteint une forêt ou des terres boisées au cours de sa propagation.
- **Sources et colonnes :** BDIFF (tout le fichier, critère « Type de feu : F ») ; interventions des SIS (« Feux de végétations », plus large).
- **Divergences :** la direction parle de « départs de feu », la BDIFF de « feux de forêt », les statistiques des pompiers de « feux de végétation ».
- **Règle retenue :** le projet compte les feux de forêt de la BDIFF (D001).
- **Unité ou granularité :** un feu.
- **Exemple :** en 2024, la BDIFF compte 29 feux de forêt en Gironde, les pompiers 175 interventions pour feux de végétation.
- **Statut :** validé.
- **Origine de la définition :** notice BDIFF.
- **Ajouté par :** groupe (exercice 3), repris le 2026-12-07.
- **À ne pas confondre :** feu de végétation, point chaud.

## Feu de végétation

- **Définition :** catégorie d'intervention des pompiers qui regroupe tous les feux d'espaces naturels ou agricoles (forêt, broussailles, chaumes, herbes).
- **Sources et colonnes :** interventions DGSCGC, colonne « Feux de végétations » ; entrepôt : `fait_activite_sdis.nb_feux_vegetation`.
- **Divergences :** non publiée dans les fichiers 2010 à 2013 ; plus large que le feu de forêt de la BDIFF ; compte des interventions, pas des feux.
- **Règle retenue :** utilisée seulement comme contexte de l'activité du SDIS (D013), jamais additionnée aux feux de la BDIFF.
- **Unité ou granularité :** un service d'incendie × une année.
- **Exemple :** Gironde 2022 : 640 interventions pour feux de végétation, soit 0,44 % des 146 164 interventions.
- **Statut :** validé.
- **Origine de la définition :** DGSCGC, statistiques des services d'incendie et de secours.
- **Ajouté par :** groupe (exercice 3), 2026-12-07.

## Grand feu

- **Définition :** feu dont la surface parcourue atteint au moins 100 hectares.
- **Sources et colonnes :** BDIFF « Surface parcourue (m2) » ; entrepôt : `fait_incendie.surface_parcourue_ha`.
- **Divergences :** pas de seuil officiel commun ; certains rapports parlent de « feux de plus de 1 000 ha ».
- **Règle retenue :** seuil de 100 ha pour les questions AMP ; la classe ≥ 1 000 ha est montrée à part.
- **Unité ou granularité :** un feu.
- **Exemple :** en Gironde, 15 feux de 100 ha ou plus font 90,2 % de la surface brûlée 2006-2025 ; les 3 feux de juillet-août 2022 (La Teste-de-Buch, Landiras deux fois) en font à eux seuls 70 %.
- **Statut :** proposé.
- **Origine de la définition :** décision du groupe.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## IFM (indice forêt-météo, FWI)

- **Définition :** indice canadien calculé à partir de la température, de l'humidité, du vent et de la pluie, qui sert de base aux niveaux de la Météo des forêts.
- **Sources et colonnes :** Copernicus / EFFIS (non téléchargé) ; aucune colonne dans l'entrepôt.
- **Divergences :** la Météo des forêts publie des niveaux (1 à 4), pas la valeur de l'indice ; les bornes entre niveaux ne sont pas publiées.
- **Règle retenue :** source écartée (doublon de la météo Open-Meteo, compte et fichiers lourds) ; un score de danger recalculé sert de proxy dans l'atelier KPI.
- **Unité ou granularité :** sans unité ; un point de grille × un jour.
- **Exemple :** aucune valeur dans le projet.
- **Statut :** à vérifier (bornes des niveaux à demander à Météo-France).
- **Origine de la définition :** Météo-France, Copernicus EFFIS.
- **Ajouté par :** Mathis TE (analyse de la commande), repris le 2026-12-07.

## Intervention (SIS)

- **Définition :** sortie des pompiers pour une opération (incendie, secours à personne, accident, etc.), comptée par le ministère de l'Intérieur.
- **Sources et colonnes :** DGSCGC, `data/interventions/` (« Incendies », « Feux de végétations », « Total interventions ») ; entrepôt : `gold.fait_activite_sdis`.
- **Divergences :** les nombres sont écrits avec un séparateur de milliers illisible (« 1?786 ») ; les fichiers 2010-2013 n'ont que 16 colonnes.
- **Règle retenue :** seuls les chiffres sont gardés ; colonnes absentes = valeur inconnue, jamais 0 (D013).
- **Unité ou granularité :** un service d'incendie × une année.
- **Exemple :** SDIS 33, 2024 : 134 117 interventions, dont 5 453 pour incendie.
- **Statut :** validé.
- **Origine de la définition :** DGSCGC.
- **Ajouté par :** groupe, 2026-12-07.

## Jour avec départ

- **Définition :** jour où au moins un feu de forêt a été alerté dans le département.
- **Sources et colonnes :** BDIFF ; entrepôt : `gold.ml_departement_jour.feu`.
- **Divergences :** aucune.
- **Règle retenue :** grain département × jour (D003) ; Pyrénées-Atlantiques 2010-2011 = inconnu (pas de données BDIFF), pas 0.
- **Unité ou granularité :** un département × un jour.
- **Exemple :** en Gironde, 21,6 % des jours annoncés « faible » sont des jours avec départ en 2024-2025 (question IND-2).
- **Statut :** validé.
- **Origine de la définition :** décision du groupe.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Jours sans pluie

- **Définition :** nombre de jours consécutifs sans pluie notable (moins de 1 mm) avant le jour considéré.
- **Sources et colonnes :** Open-Meteo `precipitation_sum` ; entrepôt : `ml_departement_jour.jours_sans_pluie`.
- **Divergences :** seuil de « pluie » variable selon les sources (0,1 mm, 1 mm).
- **Règle retenue :** 1 mm ; 0 le jour de pluie.
- **Unité ou granularité :** jours ; un département × un jour.
- **Exemple :** après 15 à 30 jours secs, 18,5 % des jours ont un départ, contre 2,8 % un jour de pluie (question MET-2).
- **Statut :** validé.
- **Origine de la définition :** décision du groupe (convention climatologique de 1 mm).
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Météo des forêts

- **Définition :** carte publiée par Météo-France chaque jour de la saison, vers 17 h, qui donne un niveau de danger de feu par département pour le lendemain et le surlendemain.
- **Sources et colonnes :** archives Météo des forêts (data.gouv.fr), `data/meteo_foret_france.csv` ; entrepôt : `gold.fait_prevision_danger`.
- **Divergences :** trois saisons seulement en archive (2024, 2025, 2026) ; formats différents d'une saison à l'autre ; publication de début juin à fin septembre (fin mai à début octobre en 2026).
- **Règle retenue :** comparaison aux feux sur 2024-2025 (la BDIFF s'arrête fin 2025) ; formats harmonisés en silver.
- **Unité ou granularité :** un département × un jour.
- **Exemple :** saison 2025 en Gironde : 79 jours « faible », 37 « modéré », 4 « élevé », aucun « très élevé ».
- **Statut :** validé ; date de première publication (2023) à vérifier.
- **Origine de la définition :** Météo-France.
- **Ajouté par :** Mathis TE (analyse de la commande), repris le 2026-12-07.
- **À ne pas confondre :** vigilance météo.

## Moyens financiers du SDIS (agrégat financier)

- **Définition :** montants du budget annuel du SDIS, par grande rubrique (dépenses totales, personnel, véhicules, participations du département, etc.).
- **Sources et colonnes :** comptes des SDIS (OFGL d'après la DGFiP) « Agrégat », « Montant », « Montant en € par habitant » ; entrepôt : `gold.fait_finances_sdis`, `gold.dim_agregat_financier`.
- **Divergences :** un SDIS peut avoir un budget principal et des budgets annexes ; aucun agrégat n'isole la lutte contre les feux de forêt ni le dispositif renforcé.
- **Règle retenue :** budget principal seulement ; 9 agrégats gardés (minimisation) (D013).
- **Unité ou granularité :** euros ; un SDIS × une année × un agrégat.
- **Exemple :** SDIS 33, 2025 : 214,9 M€ de dépenses totales, 126 € par habitant (médiane des autres SDIS de la région : 101 €).
- **Statut :** validé.
- **Origine de la définition :** OFGL.
- **Ajouté par :** groupe, 2026-12-07.

## Niveau de danger

- **Définition :** échelle de la Météo des forêts : 1 faible (vert), 2 modéré (jaune), 3 élevé (orange), 4 très élevé (rouge).
- **En clair :** le niveau dit à quel point la météo (sécheresse, chaleur, vent) favorise un feu le lendemain dans le département. **Faible** : conditions peu favorables aux départs de feu. **Modéré** : un départ est possible, il faut redoubler d'attention. **Élevé** : les conditions favorisent un départ et une propagation rapide. **Très élevé** : le moindre départ peut devenir incontrôlable. Il n'existe pas de niveau « moyen » : c'est « modéré ».
- **Sources et colonnes :** Météo des forêts `niveau_j1`, `niveau_j2` ; entrepôt : `gold.dim_niveau_danger`.
- **Divergences :** quand un chef de centre dit « danger élevé », il peut parler du niveau 3 ou des niveaux 3 et 4 ; l'énoncé parle d'« indice ».
- **Règle retenue :** « élevé » = niveau 3 exactement ; « élevé ou plus » = niveaux 3 et 4.
- **Unité ou granularité :** un département × un jour.
- **Exemple :** la Gironde n'a jamais été au niveau 4 sur 2024-2026.
- **Statut :** validé.
- **Origine de la définition :** Météo-France ; descriptions des niveaux d'après le site public feuxdeforet.fr.
- **Ajouté par :** Mathis TE (analyse de la commande), repris le 2026-12-07.

## Précision des surfaces

- **Définition :** indique si la surface brûlée d'un feu a été estimée à vue ou mesurée (terrain ou cartographie).
- **Sources et colonnes :** BDIFF « Précision des surfaces » ; entrepôt : `fait_incendie.precision_surfaces`.
- **Divergences :** non renseignée pour 70 % des feux.
- **Règle retenue :** conservée comme filtre de qualité ; non utilisée pour exclure des feux.
- **Unité ou granularité :** un feu.
- **Exemple :** le feu de Landiras du 12/07/2022 (12 552 ha) : « Mesurées ».
- **Statut :** validé.
- **Origine de la définition :** notice BDIFF.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Saison feux

- **Définition :** dans le projet, la période de juin à septembre, pendant laquelle la Météo des forêts est publiée.
- **Sources et colonnes :** calendrier ; entrepôt : `gold.dim_date.est_saison_feux`.
- **Divergences :** les feux ne suivent pas cette saison : en Gironde, 35 % des départs ont lieu entre octobre et mai (pic secondaire en mars-avril) ; en 2026 la publication a commencé fin mai.
- **Règle retenue :** juin à septembre (D004) ; départs hors saison comptés à part (IND-6).
- **Unité ou granularité :** un jour.
- **Exemple :** en 2025, 26 des 129 départs girondins (20 %) ont eu lieu hors publication de l'indice.
- **Statut :** validé.
- **Origine de la définition :** décision du groupe.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## SDIS / SIS

- **Définition :** service départemental d'incendie et de secours, établissement public qui organise la prévention et la lutte contre les incendies dans un département. SIS désigne l'ensemble des services, y compris la BSPP et le BMPM.
- **Sources et colonnes :** interventions DGSCGC (« Numéro ») ; comptes OFGL (« Siren SDIS », « Libellé Budget »).
- **Divergences :** le territoire d'un SDIS est en général son département, sauf Paris (BSPP) et Marseille (BMPM).
- **Règle retenue :** un SDIS = un département dans l'entrepôt ; le service est conservé dans `fait_activite_sdis.service`.
- **Unité ou granularité :** un service d'incendie.
- **Exemple :** SDIS 33 = SDIS de la Gironde, commanditaire du projet.
- **Statut :** validé.
- **Origine de la définition :** Code général des collectivités territoriales.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.

## Seuil de déclenchement

- **Définition :** niveau de la Météo des forêts à partir duquel le SDIS active le dispositif renforcé.
- **Sources et colonnes :** aucune source ; décision D2 de la commande ; requête R2.
- **Divergences :** seuil actuel inconnu ; le groupe a supposé « élevé » dans l'atelier KPI.
- **Règle retenue :** chaque seuil possible (modéré, élevé, très élevé) est évalué sur le niveau annoncé la veille.
- **Unité ou granularité :** un niveau ; appliqué à un département × un jour.
- **Exemple :** voir « Couverture des départs ».
- **Statut :** à vérifier (seuil actuel à demander au SDIS 33).
- **Origine de la définition :** commande de la direction.
- **Ajouté par :** Mathis TE (analyse de la commande), repris le 2026-12-07.

## Surface parcourue

- **Définition :** surface totale touchée par un feu, quelle que soit la végétation.
- **Sources et colonnes :** BDIFF « Surface parcourue (m2) » ; entrepôt : `fait_incendie.surface_parcourue_ha`.
- **Divergences :** la BDIFF la donne en m² ; la surface de forêt n'en est qu'une partie ; la ventilation par type de surface a changé de nomenclature en 2023.
- **Règle retenue :** convertie en hectares ; mesure additive (D005).
- **Unité ou granularité :** hectare ; un feu.
- **Exemple :** feu de La Teste-de-Buch, 12/07/2022 : 5 709 ha.
- **Statut :** validé.
- **Origine de la définition :** notice BDIFF.
- **Ajouté par :** groupe (rapport sur les données), repris le 2026-12-07.
- **À ne pas confondre :** surface de forêt brûlée.

## Version de commune (territoire à date)

- **Définition :** état d'une commune (nom et territoire) pendant une période donnée, entre deux changements officiels (fusion, changement de nom).
- **Sources et colonnes :** mouvements de communes INSEE + référentiel geo.api.gouv.fr ; entrepôt : `gold.dim_commune` (`commune_sk`, `date_debut`, `date_fin`, `est_courante`, `code_insee_actuel`).
- **Divergences :** le référentiel d'aujourd'hui n'a qu'une version par commune ; la BDIFF parle de la commune de l'époque.
- **Règle retenue :** dimension historisée de type 2 (D010) ; les périodes d'un même code ne se chevauchent pas (test T1) ; regroupement sur la commune d'aujourd'hui pour la carte (D014).
- **Unité ou granularité :** une commune × une période de validité.
- **Exemple :** 33380 a deux versions : Saint-Caprais-de-Blaye (1943-2018) et Val-de-Livenne (depuis 2019) ; les 9 feux alertés sur Marcillac (33267) avant sa fusion restent sur Marcillac à leur date et sont regroupés sur Val-de-Livenne pour la carte d'aujourd'hui.
- **Statut :** validé.
- **Origine de la définition :** Kimball, dimension à évolution lente de type 2 ; INSEE.
- **Ajouté par :** groupe, 2026-12-07.

---

### Termes inconnus des analyses individuelles écartés

| Terme | Proposé par | Raison |
|---|---|---|
| Territoire national | Mathis TE | Fixé par le périmètre : France entière dans la BDIFF (outre-mer compris), Hexagone et Corse dans la Météo des forêts ; précisé dans « Département ». |
| Moyens humains | Mathis TE, Ahmed ABBADI | Aucune source ouverte ; à demander au SDIS 33. Le terme « Moyens financiers du SDIS » couvre la partie budgétaire. |
| Guet | Mathis TE | Contenu du dispositif renforcé, sans donnée ; décrit dans « Dispositif renforcé ». |
