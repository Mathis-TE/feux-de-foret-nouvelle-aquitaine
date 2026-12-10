---
title: "Dossier KPI : objectifs SMART, classement et ROI"
subtitle: "Groupe G4 · Ahmed ABBADI, Amine ASBANE, Mathis TE · MD5 HETIC 2026/2027 · version du 8 décembre 2026"
---

Ce fichier couvre les parties **B** (objectifs), **F** (classement) et **G** (dossier de ROI de l'objectif de rang 1) de la consigne du dossier KPI. Le plan du dossier est dans le [README](README.md). Les fiches d'indicateurs sont dans [`G4_KPI_fiches_indicateurs.md`](G4_KPI_fiches_indicateurs.md), l'arbre de KPI et la couverture des départs dans [`G4_Atelier1_KPI_v3.md`](G4_Atelier1_KPI_v3.md). Ils ne sont pas recopiés ici. Les termes sont définis dans le [glossaire du dossier KPI](G4_KPI_decisions_glossaire.md#h2-glossaire).

**Règle du groupe pour ce fichier.** Aucun chiffre supposé. Chaque chiffre est soit mesuré sur nos données, soit repris d'une source externe citée, soit calculé à partir des deux selon une règle écrite. Quand une information n'existe pas ou n'a pas été trouvée, le fichier écrit **« non trouvé »** et ne la remplace pas par une estimation.

| Statut | Sens |
|---|---|
| **[mesuré]** | calculé sur l'entrepôt PostgreSQL (couche gold et vues `bi`) à partir de la BDIFF, d'Open-Meteo et de la Météo des forêts |
| **[sourcé]** | repris d'une source externe, citée en lien |
| **[estimé]** | calculé à partir de chiffres mesurés ou sourcés, avec la règle de calcul écrite à côté |
| **[non trouvé]** | information cherchée mais introuvable dans les sources publiques ; demandée au SDIS 33 |

**Où sont les calculs.** Les vues `bi.reco_jour_risque`, `bi.reco_plafond` et `bi.reco_comparaison` se trouvent dans [`sql/recommandations.sql`](../sql/recommandations.sql) ; la vue `bi.kpi_options` dans [`sql/kpi_powerbi.sql`](../sql/kpi_powerbi.sql). Les requêtes des autres valeurs sont en annexe. Périmètre : Gironde, 2006-2025, soit 3 555 feux et 35 456 ha [mesuré].

**Sources externes utilisées**

- **[CRC 2023]** Chambre régionale des comptes Nouvelle-Aquitaine, [rapport d'observations définitives sur le SDIS de la Gironde, volet forêt, délibéré le 29 août 2023](https://www.ccomptes.fr/sites/default/files/2024-01/NAR2024-003.pdf).
- **[BdT 2026]** Banque des Territoires, [« Sapeurs-pompiers volontaires : de nouveaux montants d'indemnités horaires »](https://www.banquedesterritoires.fr/sapeurs-pompiers-volontaires-de-nouveaux-montants-dindemnites-horaires), 2 octobre 2026 (arrêté du 29 septembre 2026).
- **[Sénat 2026]** Sénat, avis n° 162 (2026-2027), tome XIII « Sécurité civile », [synthèse](https://www.senat.fr/rap/a26-162-13/a26-162-13-syn.pdf) : 72 colonnes de renfort mobilisées en France en 2026, compensation par l'État estimée à 18 M€.
- **[DF 2022]** Départements de France (A. Accary, J.-L. Gleyze), [« Feux de forêt 2022 et évolution de la politique de sécurité civile »](https://www.gironde.fr/sites/default/files/2023-03/FEUX-FORET_Rapport_Flash_10-2022.pdf), octobre 2022.
- **[Sénat 2022]** Sénat, rapport d'information n° 856, [« Feux de forêt et de végétation : prévenir l'embrasement »](https://www.senat.fr/rap/r21-856/r21-856_mono.html), août 2022.
- **[DGPE / Sénat 2022]** Sénat, rapport n° 856, [chapitre sur la reconstitution forestière](https://www.senat.fr/rap/r21-856/r21-85610.html) : « le prix moyen de la reconstitution forestière serait de 2 à 4 000 euros l'hectare », chiffre de la Direction générale de la performance économique et environnementale des entreprises (DGPE, ministère de l'Agriculture), plants et entretien compris. C'est le même chiffre que la page 8 du rapport Power BI.

**Un fait qui pèse sur tout le dossier [mesuré].** L'année 2022 représente 28 728 des 35 456 ha brûlés en Gironde sur 2006-2025, soit 81 %. La moyenne est de 1 773 ha par an, mais de 354 ha sans 2022, et la médiane est de 257 ha. C'est pourquoi les objectifs portent sur des parts de feux, et les hectares sont toujours donnés avec et sans 2022.

---

# B. Les objectifs

## B.1 Les questions analytiques

Q1, Q2 et Q3 sont les questions de l'atelier KPI ([v3, section C.1](G4_Atelier1_KPI_v3.md)). Q4 à Q6 ont été ajoutées le 8/12 à partir des questions de l'analyse de la commande (codes de [`sql/questions.sql`](../sql/questions.sql)). Q7 à Q9 reprennent les questions de recherche de la commande, détaillées avec leurs résultats dans [`docs/questions-recherche.md`](../docs/questions-recherche.md) (codes QR, vues de [`sql/recherche.sql`](../sql/recherche.sql)).

| N° | Question | Questions d'origine |
|---|---|---|
| Q1 | Le danger connu la veille désigne-t-il les jours où les feux partent, et à quel coût en jours de renfort ? | IND-1 à IND-6, MET-1 à MET-4 |
| Q2 | Les départs se concentrent-ils sur une partie stable du territoire ? | LOC-1 à LOC-4 |
| Q3 | Les feux qui partent sous renfort restent-ils plus petits ? | sans donnée : les dates de déploiement réel ne sont pas publiées |
| Q4 | Quelle part des hectares vient des feux qui échappent à l'attaque initiale, et pourquoi deviennent-ils grands ? | AMP-1, AMP-2, QR1 |
| Q5 | Les feux d'origine humaine peuvent-ils être évités ? Quelle part a une cause connue, et laquelle ? | CAU-1, QR2 |
| Q6 | Les feux de printemps partent-ils des jours secs repérables la veille ? | TEMP-1, MET-2 |
| Q7 | La distance à la caserne la plus proche change-t-elle la taille des feux ? | QR3 |
| Q8 | Les jours à risque deviennent-ils plus fréquents (climat) ? | QR4 |
| Q9 | Les feux sont-ils plus fréquents là où vivent et passent les gens ? | QR5 |

## B.2 Le dispositif actuel, d'après les sources

- **Règle de déclenchement du renfort : [non trouvé].** Elle n'est pas publiée et a été demandée au SDIS 33. Les options A, B et C de l'atelier sont des règles comparées, pas la règle actuelle.
- **Guet [sourcé, CRC 2023] :** 21 tours de guet, armées du 1er mars au 30 avril et du 1er juin au 30 septembre, soit 168 jours d'armement par an en moyenne sur 2017-2022, pour un coût de 3 575 861 € sur ces six ans.
- **Surveillance aérienne [sourcé, CRC 2023] :** location d'un hélicoptère de surveillance, 1,9 M€ sur 2017-2022.
- **Casernes [sourcé, BD TOPO IGN, extraction du 8/12/2026] :** 74 casernes de pompiers en service en Gironde. Le centre de chaque commune est en moyenne à 5,1 km de la plus proche, au plus à 11,6 km [mesuré, `bi.qr_commune_caserne`].
- **Efficacité de l'attaque actuelle [sourcé] :** plus de 80 % des feux naissants sont éteints en Aquitaine et en zone méditerranéenne [Sénat 2022]. En Gironde en 2022, 5 départs sur 614 ont échappé au contrôle rapide [DF 2022].
- **Ce que nos données montrent [mesuré] :** 98,1 % des feux de Gironde de 2006-2025 restent sous 10 ha. Les 5 feux de 1 000 ha ou plus font à eux seuls 82,7 % des hectares (`bi.reco_plafond`, `bi.reco_comparaison`). Le gain possible porte donc sur les rares feux qui échappent à l'attaque initiale.

## B.3 Cinq objectifs retenus

Le groupe a formulé dix objectifs, un ou deux par question. Après fusion des doublons, il en retient cinq. Les fusions et les objectifs non retenus sont en B.4.

Chaque cible ci-dessous est tirée d'une valeur mesurée, jamais choisie librement. Les fiches des indicateurs (définition, formule, référence, bruit, seuil d'alerte) sont dans [`G4_KPI_fiches_indicateurs.md`](G4_KPI_fiches_indicateurs.md) : elles ne sont pas recopiées ici.

**Un seul horizon pour les cinq objectifs : les saisons 2027 à 2031** (décision K04). 2027 est le premier été où une nouvelle règle peut s'appliquer (commande). Cinq saisons, parce que O2 et O4 reposent sur peu de feux et ne se lisent que sur cinq ans, et parce que le ROI (G) est calculé sur cinq ans. Les objectifs lus chaque année (O1, O3, O5) ont un bilan d'étape fin 2029, après trois saisons. Les périodes de référence, elles, diffèrent pour une raison de méthode : O1 sur les étés 2024-2025 (seuls étés où le niveau de danger annoncé est connu ; la cible, elle, vient de 2006-2025), O5 sur 2022-2025 (années qui n'ont pas servi à tracer la zone élargie), O2, O3 et O4 sur 2021-2025 (cinq dernières années connues).

### O1. Concentrer le renfort sur les jours très secs, l'été comme au printemps (Q1, Q6, décision D2)

| Étape | Formulation |
|---|---|
| Action (pas un objectif) | Déclencher le dispositif renforcé les *jours très secs* : humidité minimale de l'air sous 35 % (`bi.reco_jour_risque`), règle choisie le 9/12/2026 parmi 25 combinaisons essayées (notebook, piste 3.5), y compris en mars-avril, quand la Météo des forêts n'est pas publiée. |
| Objectif (non SMART) | Que le renfort soit en place les jours où partent les feux. |
| Objectif SMART | **Sur les saisons 2027 à 2031, au moins 32 % des feux de juin à septembre en Gironde partent un jour où le renfort est en place, avec au plus 26 jours de renfort par an en moyenne. Bilan chaque octobre, sur la BDIFF validée ; bilan d'étape sur 2027-2029, verdict sur 2027-2031.** |

- **Décision éclairée :** choisir la règle de déclenchement de l'été 2027, demandée par la commande.
- **Situation de référence : 6,3 %** [mesuré, `bi.kpi_options`, `bi.objectif`]. La règle actuelle du SDIS est [non trouvé] ; on prend donc le renfort au niveau « élevé » de la Météo des forêts (option A) : 8 des 128 feux des étés 2024-2025 couverts, avec 5 jours de renfort. Autres repères : 21,9 % avec C (15,1 jours-équivalents), 61,7 % avec B (55 jours).
- **D'où viennent 32 % et 26 jours [mesuré] :** sur 2006-2025, la règle « jours très secs » aurait couvert 752 des 2 323 feux d'été (32,4 %), avec 26 jours très secs par an en moyenne. Sur les étés 2024-2025, elle couvre 66 feux sur 127 (52 %).
- **Pourquoi cette règle [mesuré, notebook piste 3.5] :** sur 25 combinaisons d'humidité (30 à 50 %) et de jours sans pluie (0 à 10), « humidité sous 35 % » retient 7,1 % des jours pour 28,0 % des feux et 91,7 % des hectares (57,9 % sans 2022). L'ancienne règle (« sous 40 % et au moins 5 jours sans pluie ») retenait plus de jours (8,0 %) pour moins d'hectares (80,0 %, 47,6 % sans 2022).
- **Volet printemps (ancien O4, fusionné) [mesuré] :** 719 feux sont partis en mars-avril de 2006 à 2025, alors qu'aucun niveau de danger n'est publié à cette période. La même règle en aurait couvert 166, soit 23,1 % (l'ancienne règle : 31,0 %). Le printemps est le point faible de la nouvelle règle : à suivre avec I4. Indicateur secondaire I4.
- **L'écart visé dépasse-t-il le bruit ?** Non pour une saison seule (de 6 % à 51 % selon les années) ; c'est pourquoi l'objectif se lit en moyenne sur trois saisons au moins (fiche I1) : un bilan d'étape fin 2029, puis chaque année jusqu'en 2031.
- **Limite :** cet objectif dit que le renfort est au bon endroit au bon moment. Il ne dit pas qu'il réduit les hectares brûlés. C'est la question Q3, sans donnée aujourd'hui (voir G et E).

### O2. Rapprocher les secours des communes éloignées pour que les feux y restent petits (Q4, Q7, décision D1)

| Étape | Formulation |
|---|---|
| Action | Les jours très secs, pré-positionner un engin dans les 22 communes dont le centre est à 9 km ou plus d'une caserne (liste : `bi.qr_commune_caserne`, `distance_km >= 9`). |
| Objectif | Que les feux de ces communes ne deviennent pas plus grands qu'ailleurs. |
| Objectif SMART | **Sur 2027-2031, la part des feux qui dépassent 1 ha dans les 22 communes à 9 km ou plus d'une caserne revient au niveau du reste de la Gironde : de 31,6 % (2021-2025) à 23,8 %. Bilan sur cinq ans, BDIFF validée.** |

- **Décision éclairée :** où placer des moyens supplémentaires (D1).
- **Situation de référence [mesuré, `bi.qr_distance_caserne`] :** sur 2021-2025, 12 feux sur 38 (31,6 %) dépassent 1 ha dans ces 22 communes, contre 127 sur 533 (23,8 %) dans le reste de la Gironde. Sur 2006-2025 : 25,5 % au-delà de 9 km, 15,0 % à moins de 3 km.
- **Plafond du bénéfice [mesuré] :** les hectares brûlés au-delà du premier hectare dans ces communes représentent 21 ha par an sans 2022, et 985 ha par an avec 2022 (Landiras).
- **D'où vient la cible :** c'est la valeur mesurée du reste de la Gironde sur la même période, pas un chiffre choisi.
- **L'écart visé dépasse-t-il le bruit ?** De peu : environ 8 feux par an dans ces communes, donc une part annuelle qui varie de 0 % à 50 %. Sur cinq ans, la part a varié de 20,3 % à 31,6 % (fiche I5). L'écart visé (7,8 points) est de l'ordre de ce bruit : le verdict ne sera possible qu'en 2031, et peut rester « ne permet pas de trancher ».
- **Limite :** le délai d'arrivée des secours est [non trouvé] ; la distance est à vol d'oiseau depuis le centre de la commune.
- **Ancien O2 (part des feux de 10 ha ou plus en Gironde, cible 1,6 %) :** gardé comme indicateur de contexte I6, car l'écart visé (0,6 point) était plus petit que le bruit (de 0 % à 4,9 % selon les années).

### O3. Connaître la cause des feux (Q5)

| Étape | Formulation |
|---|---|
| Action | Faire une enquête de cause sur chaque feu. |
| Objectif | Savoir pourquoi les feux partent. |
| Objectif SMART | **Dès 2027, et chaque année jusqu'en 2031 (bilan d'étape fin 2029), la cause est connue pour au moins 65 % des feux de Gironde inscrits dans la BDIFF.** |

- **Décision éclairée :** savoir quelles actions de prévention viser (Q5 : les feux d'origine humaine peuvent-ils être évités ?).
- **Situation de référence [mesuré, `bi.qr_causes_periode`] :** cause connue pour 45,0 % des feux de 2021-2025.
- **D'où vient 65 % [mesuré] :** c'est la meilleure année observée, 2023.
- **L'écart visé dépasse-t-il le bruit ?** Oui : +20 points, pour un écart-type de 9 points d'une année à l'autre (fiche I7).

### O4. Garder les feux près des habitations au niveau des zones rurales (Q5, Q9)

| Étape | Formulation |
|---|---|
| Action | Contrôler les *obligations légales de débroussaillement* dans les communes périurbaines et faire de la prévention contre les imprudences (mégots, barbecues, travaux). |
| Objectif | Qu'il ne parte pas plus de feux là où la forêt touche les maisons. |
| Objectif SMART | **Sur 2027-2031, les communes périurbaines de Gironde (100 à 500 habitants par km²) n'ont pas plus de feux par km² que les communes rurales (25 à 100 habitants par km²) : rapport des deux densités au plus égal à 1,0. Bilan sur cinq ans.** |

- **Décision éclairée :** où contrôler le débroussaillement.
- **Situation de référence [mesuré, `bi.reco_interface`] :** sur 2006-2025, 4,40 feux pour 10 km² en périurbain contre 3,29 en rural (rapport 1,34). Sur 2021-2025, 0,58 contre 0,61 (rapport 0,95) : l'écart a disparu.
- **D'où vient la cible :** l'égalité, déjà atteinte sur 2021-2025. L'objectif est de la maintenir ; il protège contre un retour à l'écart de 2006-2020.
- **L'écart visé dépasse-t-il le bruit ?** Le rapport annuel varie de 0,49 à 2,17 (fiche I8) : il ne se lit que sur cinq ans.
- **Fusion :** « réduire les feux d'imprudence » (ancien O5, sans cible faute de causes connues) et « prévenir sur le littoral » sont rangés dans cette action.

### O5. Garder une zone prioritaire qui capte la moitié des feux (Q2, décision D1)

| Étape | Formulation |
|---|---|
| Action | Pour la saison 2027, élargir la zone prioritaire aux 121 communes qui avaient le plus de feux par km² sur 2012-2021 (35 % de la surface), au lieu des 62 communes définies sur 2006-2020 (20 %). |
| Objectif | Que la zone où l'on concentre les moyens reste celle où partent les feux. |
| Objectif SMART | **Sur 2027-2031, au moins 47 % des feux de Gironde partent dans la zone prioritaire, en moyenne sur les cinq ans (bilan d'étape sur 2027-2029).** |

- **Décision éclairée :** où concentrer les moyens (D1).
- **Situation de référence [mesuré, `bi.feu.zone_prioritaire`] :** la zone actuelle captait 47 % des feux jusqu'en 2021, et 31 % sur 2022-2025 (20,7 % en 2024). Les feux se dispersent : une zone recalculée chaque année sur les dix années précédentes ne fait pas mieux (de 27,6 % à 34,7 % sur 2022-2025).
- **D'où viennent 47 % et 121 communes [mesuré] :** 47 % est la part captée sur 2006-2021. Une zone faite des communes les plus touchées de 2012-2021, ajoutées jusqu'à 35 % de la surface (même méthode que la zone actuelle, `bi.qr_zone_elargie`), capte 48,2 % des feux de 2022-2025.
- **L'écart visé dépasse-t-il le bruit ?** +16 points ; écart-type de 8,6 points, mais avec une tendance à la baisse (pente −0,9 point par an) : la référence est la valeur récente, pas la moyenne (fiche I9).
- **Limite :** une zone plus grande dilue les moyens : 35 % de la surface au lieu de 20 %.

## B.4 Fusions et objectifs non retenus

| Objectif formulé | Question | Devenu | Pourquoi |
|---|---|---|---|
| Couvrir les feux de printemps (23 % des feux de mars-avril) | Q6 | Fusionné dans O1 | Même levier (renfort les jours très secs), mêmes jours |
| Faire revenir les feux de 10 ha ou plus à 1,6 % par an | Q4 | Indicateur de contexte I6 | Écart visé (0,6 point) plus petit que le bruit (0 à 4,9 %) |
| Réduire les feux d'imprudence | Q5 | Fusionné dans O4 | Sans cible possible : 55 % des causes inconnues sur 2021-2025 ; même action que O4 |
| Mesurer l'effet du renfort sur la taille des feux | Q3 | Décision de collecte (H) | Dates de renfort réel [non trouvé] : objectif de collecte, pas de résultat |
| Suivre chaque année les jours très secs et revoir le budget si la moyenne sur trois ans dépasse 45 jours | Q8 | Seuil d'alerte de l'indicateur I2 (fiche C.2) | Pas d'action du SDIS sur le climat : c'est une veille. Aucune tendance sur 2006-2025 (29,4 jours par an en moyenne, corrélation avec l'année 0,05) ; 45 jours est au-delà de la plus haute moyenne sur trois ans observée (44,3) [mesuré, `bi.kpi_bruit`] |
| L'IA améliore-t-elle la prévision ? (analyse d'Amine) | — | Écarté du dossier KPI | Le modèle n'est pas entraîné ; préparation dans le notebook, partie 3 |

---

# F. Le classement

## F.1 Méthode

1. Les objectifs dont la donnée manque sont d'abord reportés.
2. Les autres sont placés dans une matrice impact × coût, lue sans faire de division.
3. **Impact** = le plafond du bénéfice [mesuré] : les hectares que l'action vise, c'est-à-dire ceux qui seraient évités si elle réussissait totalement, avec et sans 2022. L'efficacité réelle de chaque action est [non trouvé], donc aucun pourcentage d'efficacité n'est appliqué.
4. **Coût** = coût annuel quand une source permet de le calculer, sinon [non trouvé].

## F.2 Objectifs reportés faute de données

Aucun des cinq objectifs retenus n'est reporté : chacun a une situation de référence mesurée. Les deux objectifs écartés faute de données (imprudences, effet du renfort) sont en B.4, et ce que leur report coûte est en H.

## F.3 Matrice impact × coût

| Objectif | Impact : hectares visés par an [mesuré] | Coût annuel | Statut du coût |
|---|---|---|---|
| **O1** renfort les jours très secs | 205 ha sans 2022 ; 1 625 ha avec 2022 (hectares brûlés les jours très secs, `bi.reco_jour_risque`) | 92 à 181 k€ pour 26 jours, selon le coût journalier publié retenu | Le coût d'un jour de renfort du SDIS 33 est [non trouvé] : le SDIS ne suit pas ce coût (CRC 2023, partie 3.5). Deux coûts journaliers publiés par la CRC l'encadrent : 3,55 k€ par jour de guet, 4,5 à 7,0 k€ par jour de colonne de renfort du SDIS 33 (voir G.3) |
| **O5** zone prioritaire élargie | 201 ha sans 2022 ; 492 ha avec 2022 (hectares des 121 communes) | Pas de moyen ajouté : les moyens existants sont répartis autrement | Coût de la dilution des moyens [non trouvé] |
| **O4** feux près des habitations | 67 ha sans 2022 ; 356 ha avec 2022 (communes périurbaines, `bi.reco_interface`) | [non trouvé] | Coût d'un contrôle de débroussaillement non publié |
| **O2** communes éloignées des casernes | 21 ha sans 2022 ; 985 ha avec 2022 (hectares au-delà du premier, `bi.qr_distance_caserne`) | [non trouvé] | Coût d'un engin pré-positionné à la journée non publié |
| **O3** causes connues | aucun hectare directement ; condition de mesure de O4 et de Q3 | [non trouvé] | Coût d'une enquête de cause non publié |

Les plafonds se recouvrent : un feu d'un jour très sec dans une commune éloignée compte dans O1 et dans O2. Ils ne s'additionnent pas.

## F.4 Rang

| Rang | Objectif | Question | Pourquoi ce rang |
|---|---|---|---|
| 1 | **O1** renfort les jours très secs | Q1, Q6 | Plus grand impact, avec et sans 2022 ; seul objectif dont le coût peut être approché par une source (CRC 2023) ; décision demandée par la commande. **Réserve : son effet réel sur les hectares n'est pas mesuré (Q3).** |
| 2 | **O5** zone prioritaire élargie | Q2 | Deuxième impact sans 2022, presque égal à O1, et aucun moyen ajouté. Passe après O1 parce qu'il répartit les moyens sans dire quand les engager, et que la dilution sur 35 % de la surface n'est pas chiffrée. **Réserve : bénéfice non mesuré.** |
| 3 | **O3** causes connues | Q5 | Aucun hectare direct, mais sans lui O4 ne peut pas viser les imprudences et Q3 reste sans réponse. **Réserve : coût non trouvé.** |
| 4 | **O4** feux près des habitations | Q5, Q9 | Impact moyen ; l'écart à corriger a déjà disparu sur 2021-2025 : c'est un objectif de maintien. **Réserve : coût et effet non mesurés.** |
| 5 | **O2** communes éloignées | Q4, Q7 | Petit impact hors 2022 ; l'écart visé est de l'ordre du bruit (B.3). Mais c'est là qu'est parti le feu de Landiras en 2022 (19 300 ha, LOC-2). **Réserve : délai d'arrivée des secours [non trouvé].** |

**Ce que coûte de ne pas mettre les autres en tête [mesuré] :**
- **O5 au rang 2 :** tant que la zone n'est pas élargie, elle ne capte qu'environ 31 % des feux (2022-2025) au lieu de 47 %.
- **O3 au rang 3 :** la cause reste inconnue pour environ un feu sur deux une année de plus, et O4 ne peut pas cibler les imprudences.
- **O4 au rang 4 :** 67 ha par an brûlés en périurbain (sans 2022) ne sont pas visés par une action propre.
- **O2 au rang 5 :** 21 ha par an (sans 2022) au-delà du premier hectare dans les 22 communes éloignées ; 985 ha par an si une année comme 2022 se reproduit.

---

# G. Dossier de ROI de l'objectif de rang 1 (O1)

## G.1 Ce qui manque, et comment le dossier le traite

Un ROI demande deux chiffres que personne ne publie :

1. **le coût d'un jour de dispositif renforcé** [non trouvé] : ni le SDIS 33, ni la chambre régionale des comptes, ni les rapports du Sénat, de Départements de France et de la mission parlementaire de 2026 ne le donnent. La chambre régionale des comptes écrit que le SDIS 33 « ne suit pas précisément chaque année le coût global » de ses interventions sur les feux de forêt (CRC 2023, partie 3.5) ;
2. **l'efficacité du renfort**, c'est-à-dire la part des hectares qu'il évite [non trouvé] : c'est la question Q3, et les dates de déploiement réel ne sont pas publiées.

Le dossier ne les invente pas. Il calcule :

- les coûts avec les deux coûts journaliers publiés qui s'en approchent : un jour de guet et un jour de colonne de renfort du SDIS 33 (CRC 2023) ;
- le **bénéfice plafond**, si le renfort évitait tous les hectares des jours très secs ;
- l'**efficacité minimale** à partir de laquelle l'action est rentable.

Ce seuil est la question à poser aux données du SDIS.

## G.2 L'action et la baseline

- **L'action :** déclencher le renfort les 26 jours très secs de l'année en moyenne [mesuré, `bi.reco_jour_risque`].
- **La baseline (ne rien faire) :** le dispositif actuel, guet compris, dont le coût est déjà payé et n'entre pas dans le ROI. La règle de renfort actuelle est [non trouvé] : on compte donc les 26 jours comme ajoutés. Cela majore le coût.
- **Horizon :** 5 ans (2027-2031).

## G.3 Les coûts

| Famille | Poste | Montant | Statut |
|---|---|---:|---|
| Initial | Procédure, formation, outil | [non trouvé] | — |
| Récurrent | 26 jours de renfort | **coût réel [non trouvé] ; 92 k€ à 181 k€ par an** selon le coût journalier publié appliqué aux 26 jours | estimé à partir de deux coûts sourcés (tableau ci-dessous). Aucun des deux n'est le coût du renfort : ce sont les deux coûts journaliers de moyens du SDIS 33 que publie la CRC |
| Récurrent | Mesurer l'indicateur | [non trouvé] | Le pipeline existe déjà (déjà payé) ; le temps d'analyse n'est pas chiffré |
| Caché | Jours de renfort sans aucun feu | 24 % des jours très secs | mesuré (`bi.reco_jour_risque` : un feu 76,0 % de ces jours) ; coût en euros [non trouvé] |
| Caché | Fatigue des volontaires, moindre disponibilité pour les autres secours | [non trouvé] | — |

**Les coûts journaliers publiés [sourcé, CRC 2023].**

| Coût publié | Montant | Calcul par jour | Pour 26 jours |
|---|---:|---:|---:|
| Guet : 21 tours, 2017-2022 (tableau n° 1) | 3 575 861 € sur 6 ans, 168 jours d'armement par an | 3 547 € | 92 k€ |
| Colonne de renfort du SDIS 33 dans l'Aude, 24 au 27/07/2021 (tableau n° 9) | 18 117 € remboursés par l'État, 4 jours | 4 529 € | 118 k€ |
| Colonne de renfort du SDIS 33 dans le Var, 25 au 31/07/2017 (tableau n° 9) | 48 464 €, 7 jours | 6 923 € | 180 k€ |
| Colonne de renfort du SDIS 33 dans le Gard, 8 au 11/07/2022 (tableau n° 9) | 27 857 €, 4 jours | 6 964 € | 181 k€ |

Une colonne de renfort est un groupe d'engins envoyé sur un feu hors du département ; son montant remboursé couvre ses frais réels. C'est le seul coût journalier publié d'engins de lutte du SDIS 33 mobilisés contre les feux de forêt. Sa composition (nombre d'engins et de pompiers) n'est pas publiée. Le renfort actuel du SDIS 33, lui, est décrit sans son coût : depuis 2023, sept groupes d'intervention feux de forêt (quatre engins et un véhicule de commandement chacun), dédiés aux feux de forêt et doublés à partir du risque « sévère » (CRC 2023, partie 3.6).

**Repère sur les salaires [sourcé, BdT 2026] :** un volontaire est indemnisé de 8,77 € (sapeur) à 13,21 € (officier) de l'heure depuis le 1er novembre 2026. Le nombre de volontaires mobilisés un jour de renfort est [non trouvé], donc ce taux ne permet pas de calculer un coût journalier.

## G.4 Les bénéfices

Il n'y a pas de recette : le bénéfice est un **coût évité**.

| Famille | Bénéfice | Valeur | Statut | Indicateur qui le mesurera |
|---|---|---:|---|---|
| Évité | Reboisement des hectares non brûlés | 2 000 à 4 000 € par ha | sourcé [DGPE / Sénat 2022] | Hectares brûlés les jours de renfort |
| Évité | Lutte du SDIS évitée | 376 € par ha | estimé : 10,8 M€ de coût direct des feux de 2022 pour le SDIS ÷ 28 728 ha (CRC 2023) | Hectares brûlés les jours de renfort |
| Non monétaire | Maisons et vies protégées, paysage, tourisme, carbone | — | non chiffré | Feux touchant des bâtiments (champ gardé en silver, D007) |

**Les trois scénarios** : trois lectures des hectares mesurés et de la fourchette de prix sourcée, sans aucune efficacité supposée. Bénéfice plafond par an = hectares brûlés les jours très secs × (prix du reboisement + 376 €).

| | Prudent | Central | Optimiste |
|---|---:|---:|---:|
| Hectares brûlés les jours très secs, par an [mesuré] | 112 (médiane 2006-2025) | 205 (moyenne sans 2022) | 1 625 (moyenne avec 2022) |
| Prix du reboisement [sourcé] | 2 000 € | 3 000 € (milieu de la fourchette) | 4 000 € |
| **Bénéfice plafond par an** [estimé] | **0,27 M€** | **0,69 M€** | **7,1 M€** |
| Coût par an, au coût d'un jour de guet [estimé] | 92 k€ | 92 k€ | 92 k€ |
| Coût par an, au coût d'un jour de colonne de renfort [estimé] | 118 à 181 k€ | 118 à 181 k€ | 118 à 181 k€ |
| **Efficacité minimale pour être rentable** (coût ÷ plafond), coût du guet | **34,7 %** | **13,3 %** | **1,3 %** |
| **Efficacité minimale**, coût d'une colonne de renfort | **44,2 à 68,0 %** | **17,0 à 26,1 %** | **1,7 à 2,5 %** |
| ROI au plafond sur 5 ans, (bénéfices − coûts) / coûts, coût du guet | +189 % | +651 % | +7 609 % |
| ROI au plafond sur 5 ans, coût d'une colonne de renfort | +47 à +126 % | +283 à +488 % | +3 827 à +5 938 % |
| **Coût maximal d'un jour de renfort** pour être rentable, même avec une efficacité de 100 % (plafond ÷ 26) | **10,2 k€** | **26,6 k€** | **273 k€** |

**Comment lire ce tableau.** Le ROI au plafond est un maximum : il suppose que le renfort évite tous les hectares de ces jours, ce que personne ne sait. Le chiffre utile est l'**efficacité minimale**. Dans la lecture centrale, le renfort est rentable s'il évite au moins 13,3 % des hectares brûlés les jours très secs au coût du guet, et 17,0 à 26,1 % au coût d'une colonne de renfort. Dans une année ordinaire (lecture prudente), il faut 34,7 % à 68,0 %. Au-delà de 26,6 k€ par jour (10,2 k€ en année ordinaire), le renfort ne peut pas être rentable, même s'il évitait tous les hectares.

## G.5 Échéancier

Le bénéfice réel de chaque année est [non trouvé], car il dépend de l'efficacité. L'échéancier ne donne donc que des données certaines (coûts) et des bornes (bénéfices).

| Année | Coûts initiaux | Coûts récurrents | Bénéfice plafond (central) | Bénéfice réel | Flux net |
|---|---|---:|---:|---|---|
| 2027 | [non trouvé] | 92 à 181 k€ | 693 k€ | [non trouvé] | 693 k€ × efficacité − coût |
| 2028 à 2031 | — | 92 à 181 k€ par an | 693 k€ par an | [non trouvé] | idem chaque année |

**Délai de retour.** Le cumul net passe à zéro dès la première année si l'efficacité dépasse 13,3 % (lecture centrale, coût du guet), ou 17,0 à 26,1 % au coût d'une colonne de renfort. Ce délai n'est pas crédible tant que l'efficacité n'est pas mesurée. Il faut au moins une saison pour la mesurer (G.7).

## G.6 Sensibilité : un paramètre à la fois

Le paramètre lu est l'efficacité minimale, celle qui fait basculer la décision.

| Paramètre (valeur centrale) | Variation | Efficacité minimale |
|---|---|---:|
| Référence centrale | — | 13,3 % |
| Coût d'un jour (guet, 3,55 k€) | colonne de renfort, Aude 2021 (4,53 k€) | 17,0 % |
| Coût d'un jour | colonne de renfort, Gard 2022 (6,96 k€) | 26,1 % |
| Coût d'un jour | coût maximal pour être rentable à 100 % d'efficacité | 26,6 k€ |
| Hectares par an (205, sans 2022) | médiane (112) | 24,4 % |
| Hectares par an | avec 2022 (1 625) | 1,7 % |
| Prix du reboisement (3 000 €) | 2 000 € | 18,9 % |
| Prix du reboisement | 4 000 € | 10,3 % |

**Hypothèse critique : l'efficacité du renfort.** C'est le seul paramètre du calcul qui n'a aucune valeur, ni mesurée, ni sourcée. Tous les autres sont mesurés ou sourcés. Le calcul montre qu'en année moyenne sans grand feu, le renfort doit éviter environ un hectare sur sept des jours très secs pour être rentable, et environ un sur trois en année ordinaire. Au coût publié d'un jour de colonne de renfort, il faut éviter entre un hectare sur six et un sur quatre en année moyenne, et la moitié à deux tiers en année ordinaire. Un jour de renfort qui coûterait plus de 26,6 k€ ne serait jamais rentable en année moyenne sans grand feu. Le coût réel d'un jour est donc la première donnée à obtenir du SDIS, et l'efficacité la seconde.

## G.7 Lien avec l'attribution

Le ROI est confirmé si, sur les saisons 2027-2031 (premier contrôle sur 2027-2029), **les hectares brûlés par jour très sec avec renfort sont au moins 13,3 % plus bas que ceux des jours très secs de 2016-2025** (26,1 % si un jour de renfort coûte autant qu'un jour de colonne de renfort), et si cet écart dépasse la variation habituelle d'une année à l'autre. Le seuil passe à 34,7 % (68,0 %) dans la lecture prudente.

- **Point de comparaison :** les jours très secs de 2016-2025 sans renfort, et les départements voisins (Landes, Lot-et-Garonne) qui n'appliqueraient pas la règle, si leurs historiques suivent celui de la Gironde.
- **Ce qui peut fausser la lecture :** une saison sans grand feu ferait croire à un effet. C'est pourquoi l'effet se lit en hectares par jour très sec, et non en hectares par an.
- Le plan d'attribution complet est dans [`G4_KPI_attribution.md`](G4_KPI_attribution.md).

## G.8 Limites

- **Qui paie, qui gagne.** Le SDIS paie le renfort, mais le reboisement évité profite aux propriétaires forestiers, à l'ONF et à l'État. Le ROI est celui de la collectivité, pas du budget du SDIS.
- **Information connue la veille.** La règle utilise l'humidité observée le jour même, alors que le SDIS décide la veille sur une prévision. Il reste à vérifier, avec les archives de prévision de Météo-France, si la prévision à J+1 désigne les mêmes jours.
- **Prix du reboisement :** la fourchette officielle (2 000 à 4 000 € par ha, DGPE) est une moyenne nationale de 2022, pas un prix girondin. Elle compte les plants et l'entretien.
- **Coût de lutte à l'hectare :** il vient d'une seule année (2022), exceptionnelle.

---

# Annexe : requêtes des valeurs de départ

```sql
-- Couverture par la règle « jours très secs », par année (feux de juin-septembre et de mars-avril)
SELECT extract(year FROM date)::int AS annee,
       sum(nb_feux) FILTER (WHERE mois BETWEEN 6 AND 9) AS feux_ete,
       sum(nb_feux) FILTER (WHERE mois BETWEEN 6 AND 9 AND hr_min_pct < 35) AS couverts_ete,
       sum(nb_feux) FILTER (WHERE mois IN (3, 4)) AS feux_printemps,
       sum(nb_feux) FILTER (WHERE mois IN (3, 4) AND hr_min_pct < 35) AS couverts_printemps,
       sum(surface_brulee_ha) FILTER (WHERE hr_min_pct < 35) AS ha_jours_tres_secs
FROM gold.ml_departement_jour WHERE code_dep = '33' GROUP BY 1 ORDER BY 1;

-- Part des feux de 10 ha ou plus et part des causes inconnues, par année
SELECT annee, round(100.0 * count(*) FILTER (WHERE surface_parcourue_ha >= 10) / count(*), 1) AS pct_10_ha_ou_plus,
       round(100.0 * count(*) FILTER (WHERE famille_cause = 'Inconnue') / count(*), 1) AS pct_cause_inconnue
FROM bi.feu WHERE code_dep = '33' GROUP BY 1 ORDER BY 1;

-- Hectares par an : médiane, moyenne, moyenne sans 2022
SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY ha), avg(ha), avg(ha) FILTER (WHERE annee <> 2022)
FROM (SELECT annee, sum(surface_parcourue_ha) AS ha FROM bi.feu WHERE code_dep = '33' GROUP BY 1) x;

-- Hectares au-delà de 100 ha par feu, par an, sans 2022
SELECT (sum(surface_parcourue_ha) - sum(least(surface_parcourue_ha, 100))) / 19
FROM bi.feu WHERE code_dep = '33' AND annee <> 2022;
```
