# Journal des décisions

Chaque décision qui change le sens d'une donnée, le périmètre ou le modèle est consignée ici, avec sa raison. Le glossaire ([glossaire.md](glossaire.md)) renvoie à ces numéros. On ne supprime jamais une décision : une décision remplacée est marquée « remplacée par Dxxx ».

| N° | Date | Décision | Raison | Statut |
|---|---|---|---|---|
| D001 | 2026-11-18 | Un **départ de feu** = une fiche BDIFF, datée par sa **date de première alerte**. | C'est la seule source exhaustive des feux de forêt depuis 2006 ; l'heure réelle d'éclosion n'est connue nulle part. | validée |
| D002 | 2026-11-18 | Un feu est comparé au **niveau annoncé la veille** (échéance J+1). | C'est le niveau dont dispose le SDIS quand il décide de déclencher le dispositif pour le lendemain. | validée |
| D003 | 2026-11-18 | Grain commun de l'analyse et du modèle : **un département × un jour**. | C'est le grain le plus fin que partagent la Météo des forêts et la météo Open-Meteo. | validée |
| D004 | 2026-11-18 | **Saison feux** = juin à septembre. | Période de publication de la Météo des forêts. Les départs hors saison sont comptés à part (question IND-6). | validée |
| D005 | 2026-11-18 | Surfaces converties de m² en **hectares** ; les deux nomenclatures BDIFF (avant / depuis 2023) sont harmonisées en silver. | Comparabilité sur 2006-2025. | validée |
| D006 | 2026-11-18 | Cause vide dans la BDIFF = **« Inconnue »**, jamais imputée. | Une cause devinée fausserait la répartition des causes (CAU-1). | validée |
| D007 | 2026-11-18 | Champs sensibles (décès, bâtiments détruits) gardés en silver, **jamais exposés en gold**. | Minimisation (RGPD art. 5) : aucune question ne les utilise. | validée |
| D008 | 2026-11-19 | NASA FIRMS **écartée** du modèle. | Jugée non prioritaire pour les décisions D1 et D2. | remplacée par D012 |
| D009 | 2026-12-07 | Entrepôt sur **PostgreSQL** (au lieu de DuckDB). | Choix du groupe (rendu de datavisualisation) : base partagée, lisible par Power BI. Le pipeline Python + SQL reste rejouable en une commande. | validée |
| D010 | 2026-12-07 | **Dimension commune historisée (SCD2)** construite avec les mouvements de communes de l'INSEE (COG 2026, Nouvelle-Aquitaine, depuis 2006). Un feu pointe vers la version de sa commune en vigueur le jour de l'alerte. | Sans historique, un feu de 2013 serait compté sur le territoire d'aujourd'hui ; 137 feux de la région portent un code de commune disparu. | validée |
| D011 | 2026-12-07 | Feu codé sur une commune **déjà fusionnée** à sa date (11 cas) : rattaché à la dernière version de ce code et inscrit dans `gold.rejet_rattachement_commune` ; le test T4 lève une alerte, sans bloquer. | Retard de mise à jour du code dans la BDIFF ; perdre ces feux fausserait les totaux (test de non-perte T3). | validée |
| D012 | 2026-12-07 | NASA FIRMS **réintégrée** (fait_detection_satellite) pour les questions DET. Détection rattachée à la commune la plus proche à moins de 5 km ; rapprochée d'un feu BDIFF de la même commune d'aujourd'hui, alerté entre la veille et le lendemain. | Demande du groupe. Données disponibles : VIIRS 2012-2017 seulement ; les résultats DET portent sur cette période. | validée |
| D013 | 2026-12-07 | **Interventions des SIS** (DGSCGC) et **comptes des SDIS** (OFGL) intégrés comme contexte des moyens, au grain service × année et SDIS × année × agrégat. Comptes : budget principal seulement. | Ils situent l'activité et le budget du SDIS 33 ; ils ne permettent pas de chiffrer une journée de dispositif renforcé (donnée à demander au SDIS). | validée |
| D014 | 2026-12-07 | Pour la carte des priorités, les feux sont **regroupés sur la commune d'aujourd'hui** (`code_insee_actuel`) après rattachement à date. | La direction décide sur le territoire actuel ; le rattachement à date garantit qu'aucun feu n'est perdu ni compté deux fois. | validée |
