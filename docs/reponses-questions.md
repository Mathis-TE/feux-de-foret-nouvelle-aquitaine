# Réponses aux questions (hors machine learning)

Dernière mise à jour : 2026-12-08

Chaque réponse vient d'une requête sur l'entrepôt PostgreSQL : le code SQL est dans [`sql/questions.sql`](../sql/questions.sql) et [`sql/requetes_decisionnelles.sql`](../sql/requetes_decisionnelles.sql), les tableaux complets dans [resultats-requetes.md](resultats-requetes.md) (régénéré par `python pipeline/requetes.py`). Les termes suivent le [glossaire](glossaire.md).

**Sources de tous les chiffres de ce document [mesuré].** Feux : BDIFF (bdiff.agriculture.gouv.fr, 2006-2025). Danger annoncé : Météo des forêts, Météo-France (data.gouv.fr, saisons 2024-2026). Météo : Open-Meteo, réanalyse ERA5 (2006-2025). Communes : geo.api.gouv.fr et COG INSEE 2026. Satellite : NASA FIRMS, VIIRS (2012-2025). Interventions : DGSCGC (2008-2024). Dépenses : OFGL, comptes des SDIS (2012-2025). Chaque code de question (LOC-1, IND-2…) renvoie à sa requête dans `sql/questions.sql`. Les questions en « pourquoi ? » sont dans [questions-recherche.md](questions-recherche.md).

**Rappel des deux décisions.** D1 : où concentrer les moyens du SDIS 33. D2 : à partir de quel niveau de la Météo des forêts déclencher le dispositif renforcé pour l'été 2027.

**Limites communes.** La BDIFF s'arrête fin 2025 : le feu de Saumos de juillet 2026 n'y figure pas. La Météo des forêts n'est comparable aux feux que sur deux saisons (2024 et 2025), et la Gironde n'y a connu que 5 jours « élevé ». FIRMS (VIIRS) couvre 2012-2025 : 28 188 détections dans le rectangle de téléchargement, dont 17 703 rattachées à une commune de Nouvelle-Aquitaine (à 5 km ou moins) [mesuré, `silver.detection`].

## Synthèse pour la direction

| Décision | Ce que disent les données | Fiabilité |
|---|---|---|
| D1 — où | Les départs sont **concentrés mais pas sur quelques communes** : 35 communes font la moitié des départs de Gironde, 99 en font 80 %. Le cœur est le massif landais et le Médoc (Bassin d'Arcachon, Lacanau, Cestas, Saint-Jean-d'Illac, Salles, Mios). La surface brûlée dépend de quelques grands feux (2022 : 81 % de la surface 2006-2025). | Bonne (20 ans de BDIFF à la commune). |
| D1 — quand | 65 % des départs entre juin et septembre, avec un **second pic en mars-avril** (20 %) hors publication de l'indice ; pic horaire 14 h-18 h. | Bonne. |
| D2 — seuil | Le seuil « élevé » ne couvre que **6 % des départs** de la saison (5 jours sur deux saisons) ; « modéré » en couvre **62 %** pour 55 jours. Les jours « modéré » ont un départ 64 % du temps en Gironde. | Moyenne : deux saisons seulement. |
| D2 — météo | La sécheresse (bilan hydrique, jours sans pluie, humidité) sépare nettement les jours avec et sans départ ; le vent moyen ne les sépare pas. | Bonne (20 ans, mais un seul point météo par département). |
| Contexte | Gironde : **1re de France pour la surface brûlée**, 4e pour le nombre de départs ; un même niveau y donne beaucoup plus de départs qu'ailleurs. Budget du SDIS 33 par habitant au-dessus de la médiane régionale. | Bonne. |

## Requêtes décisionnelles

### R1 — Où concentrer les moyens (D1)
Sur 2016-2025, les 20 premières communes de Gironde font 32,5 % des départs. En tête : Lacanau (38), Salles (30), Mios (30), Val-de-Livenne (28), Saint-Médard-en-Jalles (25), La Teste-de-Buch (24). Rapporté à la surface, Saint-Christoly-de-Blaye (8,2 départs pour 1 000 ha), Val-de-Livenne (7,5) et Saint-Aubin-de-Médoc (6,0) ressortent : le nord Gironde (Blayais) monte, comme l'avait montré l'atelier KPI. Les feux sont rattachés à la commune de leur date, puis regroupés sur la commune d'aujourd'hui.

### R2 — Quel seuil (D2), Gironde, saisons 2024-2025
| Seuil (niveau annoncé la veille) | Jours de dispositif | Départs couverts | Part des départs de la saison | Jours de dispositif sans départ |
|---|---:|---:|---:|---:|
| Modéré ou plus | 55 | 79 | 61,7 % | 19 |
| Élevé ou plus | 5 | 8 | 6,3 % | 1 |
| Très élevé | 0 | 0 | 0 % | 0 |

Passer de « élevé » à « modéré » multiplie par 11 les jours de dispositif et par 10 les départs couverts : l'efficacité par jour est la même (1,4 à 1,6 départ par jour). Le choix dépend donc du budget disponible en jours, à demander au SDIS. Sur l'année entière, même « modéré » ne couvre que 50 % des départs, à cause des feux hors saison.

### R3 — Le même niveau vaut-il la même chose partout ? (2024-2025)
| Part des jours avec départ | Faible | Modéré | Élevé | Très élevé |
|---|---:|---:|---:|---:|
| Gironde | 21,6 % | 64,0 % | 80,0 % (5 j) | — |
| Reste de la Nouvelle-Aquitaine | 4,7 % | 24,7 % | 40,5 % | — |
| Reste de la France | 2,6 % | 23,2 % | 48,2 % | 70,0 % |

Un jour « modéré » en Gironde ressemble, en nombre de départs, à un jour « élevé » ou « très élevé » ailleurs. Un seuil national ou régional unique ne convient donc pas à la Gironde (réponse à la question 3 de l'analyse de la commande).

## Questions atomiques

### Localisation (D1)
- **LOC-1 — Départs par commune et par année.** La Teste-de-Buch (93), Cestas (89) et Lacanau (89) sont en tête sur 2006-2025. Les départs baissent partout depuis 2006-2010, mais Lacanau (15), Mios (11), Hourtin (10), Captieux et Lanton (9 chacune) restent actives sur 2021-2025.
- **LOC-2 — Surface par commune.** Landiras (19 300 ha), La Teste-de-Buch (5 765 ha) et Saumos (3 267 ha) dominent ; pour ces trois communes, 99 à 100 % de la surface vient de 2022. Hors 2022, les surfaces se jouent sur des feux isolés (Cissac-Médoc 2017, Lacanau 2012, Saint-Jean-d'Illac 2015).
- **LOC-3 — Concentration.** 364 des 534 communes de Gironde ont eu au moins un départ ; 35 communes font 50 % des départs, 99 en font 80 %, les 10 premières 21 %.
- **LOC-4 — Départs rapportés à la surface.** La plus forte densité est à Pompéjac, dans le Sud-Gironde (19,7 départs pour 1 000 ha). Viennent ensuite surtout des communes de la périphérie bordelaise (Canéjan 18,2, Martignas-sur-Jalle 14,7, Le Pian-Médoc 12,9, Pessac 10,6), où la forêt touche les zones habitées.

### Temps (D1, D2)
- **TEMP-1 — Mois.** Juillet (20 %) et août (21 %) en tête ; mars-avril font 20 % des départs girondins, hors publication de l'indice.
- **TEMP-2 — Heure.** 42 % des alertes entre 14 h et 18 h (pic à 16 h, 11 %).
- **TEMP-3 — Jour de la semaine.** Pas d'effet net : de 0,45 (mardi) à 0,54 (jeudi) départ par jour en moyenne. Le week-end n'est pas plus touché.
- **TEMP-4 — Évolution.** Forte variabilité, tendance à la baisse du nombre de départs en Gironde (383 en 2006, 129 en 2025), mais pas de la surface (2022 : 28 728 ha). 2024 (29 départs) est anormalement bas, à faire confirmer par le SDIS.

### Météo (D2) — Nouvelle-Aquitaine, juin-septembre, 2006-2025
- **MET-1 — Pluie.** Les jours avec départ ont reçu deux fois moins de pluie sur 7 jours (7,2 mm contre 15,6 mm) et un tiers de moins sur 30 jours (44 mm contre 67 mm).
- **MET-2 — Jours sans pluie.** La part des jours avec départ passe de 2,8 % un jour de pluie à 9,7 % après 4-7 jours secs, 18,5 % après 15-30 jours et 34,5 % au-delà.
- **MET-3 — Température, vent, humidité.** Jours avec départ : 28,0 °C contre 23,9 °C, humidité minimale 40 % contre 50 % ; le vent moyen est le même (14,5 contre 14,8 km/h). Le vent joue sur la propagation, pas sur le départ.
- **MET-4 — Bilan hydrique.** Du cinquième des jours le plus humide au plus sec, la part des jours avec départ passe de 2,4 % à 22,9 % ; l'humidité du sol suit la même pente.

### Indice Météo des forêts (D2)
- **IND-1 — Niveau annoncé.** Publication de 120 jours par saison en 2024 et 2025 (4 juin - 1er octobre), 131 jours en 2026 (29 mai - 6 octobre), pour les 12 départements.
- **IND-2 — Part des jours avec départ par niveau (Gironde).** Faible 21,6 % (185 jours), modéré 64,0 % (50 jours), élevé 80,0 % (5 jours). La part monte bien avec le niveau, mais le niveau « élevé » repose sur 5 jours.
- **IND-3 — Départs des jours « faible » ou « modéré ».** 49 départs (38 %) un jour « faible », 71 (55 %) un jour « modéré », 8 (6 %) un jour « élevé ». Les deux groupes de chefs de centre ont raison : l'indice classe bien les jours, mais la plupart des départs partent par danger faible ou modéré.
- **IND-4 — Jours par niveau et par saison (Gironde).** 2024 : 106 / 13 / 1 / 0 (faible / modéré / élevé / très élevé) ; 2025 : 79 / 37 / 4 / 0 ; 2026 : 56 / 61 / 14 / 0. La saison 2026 a été bien plus sévère, mais ne peut pas encore être croisée avec les feux.
- **IND-5 — J+2 face à J+1.** Identiques dans 93,6 % des cas ; quand ils diffèrent, J+2 sous-estime surtout (5,5 %). 94 jours « élevé » en J+1 étaient annoncés plus bas en J+2 : déclencher sur J+2 ferait rater ces jours.
- **IND-6 — Départs hors publication.** 4 sur 29 en 2024 (14 %), 26 sur 129 en 2025 (20 %) : ces départs ne peuvent être couverts par aucun seuil.

### Comparaison territoriale
- **TER-1 — Départements de la région.** Gironde et Landes se détachent (21,6 % et 19,6 % des jours « faible » avec départ, 64 % et 70 % des jours « modéré »). Deux-Sèvres et Vienne ont beaucoup de jours « élevé » (20 et 13) avec peu de départs.
- **TER-2 — Départements français 2006-2025.** Gironde 1re pour la surface (35 456 ha, 10 ha par feu en moyenne) et 4e pour le nombre (3 555), derrière la Haute-Corse, la Corse-du-Sud et les Bouches-du-Rhône. Les Landes sont 9e en nombre.
- **TER-3 — Jours « élevé » ou plus par département.** Gironde : 1 (2024), 4 (2025), 14 (2026). L'Aude en compte 179 sur trois saisons, le Vaucluse 161 : le niveau « élevé » est fréquent dans le Sud-Est et rare en Gironde, alors que la Gironde brûle plus.

### Ampleur et causes
- **AMP-1 — Grands feux.** 81 % des feux de Gironde font moins de 1 ha (1,2 % de la surface) ; 15 feux de 100 ha ou plus font 90 % de la surface, dont 5 de plus de 1 000 ha (83 %).
- **AMP-2 — Conditions des grands feux.** Sur les 15 grands feux, chaleur (jusqu'à 36 °C) et air sec (humidité minimale 19 à 44 %) dominent ; 4 sont partis en avril (Cissac-Médoc 2017 après 18 jours sans pluie, Avensan 2021). Aucun n'a de niveau Météo des forêts (tous avant 2024).
- **CAU-1 — Causes.** Cause inconnue pour 61,5 % des feux. Parmi les causes connues : naturelle 36 %, accidentelle 26 %, involontaire (particulier) 14 %, malveillance 13 %, travaux 10 %. La malveillance pèse peu en nombre mais beaucoup en surface (15 946 ha).

### Détection satellite (D1, guet) — Nouvelle-Aquitaine, VIIRS 2012-2025
- **DET-1 — Feux détectés.** 1,0 % des feux de moins de 1 ha (41 sur 3 947), 7,3 % des 1-10 ha, 29,8 % des 10-100 ha et 57,1 % des feux de 100 ha ou plus (16 sur 28) [mesuré, BDIFF + FIRMS 2012-2025]. Le satellite ne remplace pas le guet pour les petits feux.
- **DET-2 — Délai satellite / alerte.** Pour les 206 feux rapprochés, la première détection arrive en médiane 0,2 h après l'alerte pour les feux de moins de 10 ha, 0,7 h pour les 10-100 ha et 6,0 h pour les feux de 100 ha ou plus ; 69 ont été vus avant l'alerte [mesuré]. Deux passages par jour seulement : le satellite confirme plus qu'il n'alerte.
- **DET-3 — Détections sans feu enregistré.** 94,3 % des 17 272 points « végétation » de la région ne correspondent à aucun feu de forêt BDIFF (brûlages agricoles, feux hors forêt) ; 428 points sont des sources industrielles fixes [mesuré].

### Moyens du SDIS (contexte D1)
- **SDIS-1 — Part des feux de végétation dans l'activité.** De 0,1 % à 0,9 % des interventions du SDIS 33 selon l'année (175 sur 134 117 en 2024). La lutte contre les feux de forêt est une part minime de l'activité annuelle, très concentrée sur quelques semaines.
- **SDIS-2 — Dépenses.** Le SDIS 33 dépense 215 M€ en 2025 (160 M€ en 2012), soit 126 € par habitant, au-dessus de la médiane des autres SDIS de la région (101 €). Aucune donnée ne chiffre une journée de dispositif renforcé : c'est à demander au SDIS.

## Questions sans réponse dans les données

| Question | Pourquoi | Que faire |
|---|---|---|
| Seuil actuel de déclenchement | Information interne au SDIS | Demander au SDIS 33 |
| Coût d'une journée de dispositif renforcé, budget 2027 | Les comptes OFGL ne l'isolent pas | Demander au SDIS 33 |
| Effet de la saison 2026 (dont le feu de Saumos) | BDIFF 2026 non publiée | Intégrer dès publication ; la Météo des forêts 2026 est déjà chargée |
