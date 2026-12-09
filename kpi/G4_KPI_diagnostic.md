---
title: "Dossier KPI : A. Le diagnostic"
subtitle: "Groupe G4 · Ahmed ABBADI, Amine ASBANE, Mathis TE · MD5 HETIC 2026/2027 · version du 8 décembre 2026"
---

Partie **A** de la consigne. Le plan du dossier est dans le [README](README.md). Les statuts [mesuré], [sourcé], [estimé] et [non trouvé] sont définis dans le [glossaire du dossier KPI](G4_KPI_decisions_glossaire.md#h2-glossaire).

**Pièces citées**
- **[Commande]** : mail de commande de la direction du SDIS 33, résumé dans [`docs/analyse/`](../docs/analyse/) (analyses individuelles de la commande).
- **[Cadrage]** : *UE01.A, Document de cadrage du projet*, section 1 (`docs/sources/sujets/`).
- **[CRC 2023]**, **[Sénat 2022]** : voir les sources externes de [`G4_KPI_objectifs_classement_ROI.md`](G4_KPI_objectifs_classement_ROI.md).
- Résultats [mesuré] : entrepôt PostgreSQL, vues citées entre parenthèses.

# A.1 Les quatre niveaux

| Niveau | Question | Réponse pour le SDIS 33 | Établi ou supposé |
|---|---|---|---|
| **Stratégie** | Que veut faire l'organisation ? | Préparer l'été 2027, attendu au moins aussi actif que 2026, en plaçant ses moyens là et quand les feux partent. | **Établi** [Commande] : « saison feux 2027 », décisions D1 (où concentrer les moyens) et D2 (à partir de quel niveau de la Météo des forêts déclencher le dispositif renforcé). |
| **Enjeu** | Qu'est-ce qui bloque ? Qui s'oppose ? Qui contraint ? | **Bloque :** le budget ne permet pas de renforcer tout le département tout l'été [Commande]. **S'opposent :** deux groupes de chefs de centre, les uns voyant des fausses alertes, les autres des feux partis par danger faible [Commande]. **Contraint :** la Météo des forêts n'est publiée que de juin à septembre et à la maille du département [mesuré, IND-1] ; le feu de Saumos (juillet 2026, environ 42 000 ha) met la direction sous pression [Cadrage]. | **Établi** pour le budget, le désaccord et la contrainte de publication ; le montant du budget est [non trouvé]. |
| **Objectif** | Quel résultat vise-t-on ? | Que le renfort soit en place les jours et dans les communes où partent les feux, et que les feux restent petits. Les cinq objectifs SMART sont en [B.3](G4_KPI_objectifs_classement_ROI.md#b3-cinq-objectifs-retenus). | **Établi** comme formulation du groupe à partir de la commande ; les cibles chiffrées sont tirées de valeurs mesurées. |
| **Action** | Que décide-t-on ? Que fait-on ? | Choisir une règle de déclenchement (jours très secs, O1), une zone prioritaire (O5), des pré-positionnements dans les communes éloignées (O2), des enquêtes de cause (O3), des contrôles de débroussaillement (O4). | **Supposé** : aucune de ces actions n'est encore décidée par le SDIS ; leur effet sur les hectares n'est pas mesuré (Q3). |

# A.2 L'hypothèse stratégique

**Hypothèse.** *Les feux de Gironde partent surtout des jours repérables la veille par la météo : un renfort ciblé sur ces jours couvre une part des feux nettement plus grande que sa part des jours.*

| Morceau | Contenu |
|---|---|
| **La pièce qui la fonde** | La commande demande à quel niveau de danger déclencher le renfort, ce qui suppose que le danger annoncé désigne les jours de feu [Commande]. MET-1 à MET-4 montrent que les jours avec feu sont plus secs (deux fois moins de pluie sur 7 jours, 7,2 mm contre 15,6 mm) [mesuré, [`docs/reponses-questions.md`](../docs/reponses-questions.md)]. |
| **Ce qui la confirmerait** | Une règle connue la veille qui couvre au moins trois fois plus de feux que sa part des jours, sur vingt ans et pas seulement une année. |
| **Ce qui l'infirmerait** | Une couverture proche de la part des jours (rapport proche de 1), ou un effet porté par une seule année (2022). |

**Verdict : confirmée, avec une réserve.**
- Les *jours très secs* (humidité minimale sous 35 %) sont 7 % des jours mais portent 28 % des feux et 92 % des hectares de Gironde sur 2006-2025 (un feu 76 % de ces jours, contre 20 % les autres : rapport 3,7) [mesuré, `bi.reco_jour_risque`].
- L'effet n'est pas porté par 2022 : la règle couvre 28,1 % des feux d'été sur 2006-2015 et 30,3 % sur 2016-2025 [mesuré, fiche I1].
- **Réserve :** la règle utilise la météo observée le jour même (réanalyse ERA5), pas la prévision connue la veille. Avec la Météo des forêts réelle, le niveau « élevé » ne couvre que 6,3 % des feux de 2024-2025 [mesuré, `bi.kpi_options`]. Le passage de « repérable » à « repéré la veille » n'est pas démontré : les données ne permettent pas de trancher sur ce point.

# A.3 Les limites du diagnostic

- **Le seuil actuel du SDIS est [non trouvé]** : on ne peut pas dire de combien une nouvelle règle améliorerait la situation actuelle.
- **La Météo des forêts et la BDIFF ne se recoupent que sur deux saisons** (2024-2025), avec 5 jours « élevé » en Gironde [mesuré, IND-2].
- **Le feu de Saumos (2026) n'est pas dans la BDIFF**, qui s'arrête fin 2025.
- **61,5 % des feux de Gironde n'ont pas de cause connue** [mesuré, CAU-1] : toute conclusion sur les causes porte sur 4 feux sur 10.
- **Une année pèse 81 % des hectares** (2022) [mesuré] : les hectares sont toujours lus avec et sans 2022.
- **Le diagnostic ne mesure pas l'effet d'une action** : aucune date de renfort réel n'est publiée (Q3, [plan d'attribution](G4_KPI_attribution.md)).
