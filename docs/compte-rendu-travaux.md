# Compte rendu des travaux : entrepôt de données et restitution feux de forêt

**Mis à jour le :** 07/12/2026 (première version : 18/11/2026) · **Projet :** `feux-de-foret-nouvelle-aquitaine` (HETIC, Modélisation et pipeline de données, Datavisualisation décisionnelle)
**Groupe :** Ahmed ABBADI, Amine ASBANE, Mathis TE · **Commanditaire :** direction du SDIS 33 (Gironde)

Ce document raconte **ce qui a été fait depuis le début, pourquoi, comment c'est vérifié, et ce qui reste à faire**. Les décisions qui changent le sens d'une donnée sont numérotées dans [journal-decisions.md](journal-decisions.md) (D001 à D015) ; les termes sont définis dans [glossaire.md](glossaire.md).

---

## 1. La commande

Après le feu de Saumos (juillet 2026), la direction du SDIS 33 doit prendre deux décisions pour l'été 2027 :
- **D1 : où concentrer les moyens** (communes et secteurs prioritaires) ;
- **D2 : à partir de quel niveau de la Météo des forêts déclencher le dispositif renforcé** (patrouilles, guet, pré-positionnement).

Elle demande aussi de situer la Gironde dans la région et en France. Échéances : étoile historisée (SCD2, tests, requêtes) le 9/12/2026, glossaire et livrable final le 11/12/2026.

## 2. Chronologie

### Phase 1 (18-19/11) : premier entrepôt, sur DuckDB

1. **Lecture et profilage** du sujet, des trois analyses de la commande, du notebook et de la notice BDIFF. Points qui conditionnent toute la suite : nomenclature des surfaces BDIFF changée en 2023 ; cause inconnue pour 61 % des feux de Gironde ; date de la Météo des forêts = date d'**émission** (à décaler d'un jour) ; pas de BDIFF pour le 64 en 2010-2011.
2. **Recherche de sources** (15 sources classées par rôle), puis **réduction à une source par rôle** : BDIFF (cible), Météo des forêts (indice à évaluer), geo.api.gouv.fr (référentiel), Open-Meteo (variables explicatives), NASA FIRMS (détection). Stations Météo-France, FWI Copernicus, Corine Land Cover et BD Forêt ont été écartés (redondants ou trop lourds pour un modèle département × jour).
3. **Cinq livrables** : graphe de connaissance (Mermaid et RDF/Turtle), architecture médaillon exécutable (DuckDB), inventaire des sources, modèle UML (classes + étoile), rapport `docs/rapport.md`.
4. **Licences** : la BDIFF n'est **pas** sous Licence Ouverte (usage non commercial, citation obligatoire). Toutes les licences sont dans `docs/sources.md`.
5. **Téléchargement** : `pipeline/telecharger_sources.py` récupère en une fois les sources accessibles par API (reprise sur erreur, journal avec empreinte SHA-256). La clé NASA est lue dans `.env`, jamais versionné.
6. **Décisions de sens** D001 à D008 (feu daté par sa première alerte, comparaison au niveau annoncé la veille, grain département × jour, saison juin-septembre, cause vide = « Inconnue », données sensibles jamais en gold, FIRMS écarté).

### Phase 2 (19/11) : atelier KPI

Rendu « de la décision au premier chiffre » (`kpi/`) : trois règles de renfort comparées (A « élevé » partout, B « modéré » partout, C « modéré » dans une zone prioritaire de 20 % de la surface, « élevé » ailleurs), arbre de KPI, fiches, test de sensibilité.

### Phase 3 (7/12) : passage à PostgreSQL et entrepôt complet

1. **PostgreSQL au lieu de DuckDB** (D009) : base partagée, lisible directement par Power BI. Connexion par les variables `PG*` du `.env` (modèle : `.env.example`).
2. **Pipeline réécrit** (`pipeline/pipeline_medaillon.py` + `sql/*.sql`) : bronze (brut, tout en texte, avec fichier et ligne d'origine), silver (typage, unités, codes harmonisés, dédoublonnage, contrôles qualité), gold (étoile), puis vues `bi` pour Power BI.
3. **Commune historisée (SCD2)** avec les mouvements de communes de l'INSEE (D010, D011) : chaque feu pointe vers la version de sa commune en vigueur le jour de l'alerte ; aucun feu n'est perdu (avant, 20 feux de Gironde l'étaient à cause de 6 communes fusionnées).
4. **Sources réintégrées ou ajoutées** : NASA FIRMS VIIRS 2012-2025 (D012), interventions des SIS (DGSCGC, 2008-2024) et comptes des SDIS (OFGL, 2012-2025) comme contexte des moyens (D013). Météo des forêts France entière, saisons 2024 à 2026.
5. **Quatre tests automatiques** (`gold.v_tests`) et **trois requêtes décisionnelles** R1-R3 (`sql/requetes_decisionnelles.sql`, résultats dans `docs/resultats-requetes.md`).
6. **Docker** : `docker-compose.yml` lance PostgreSQL 17 (publié sur `localhost:5433`) et un conteneur Python 3.12 avec JupyterLab (`localhost:8888`). Le dépôt est monté dans le conteneur. Mode d'emploi dans le README.
7. **Notebook refait** (`nouvelle_aquitaine.ipynb`) : partie 1 = statistiques des données brutes et bilan des données exploitées ou non ; partie 2 = réponses aux questions depuis PostgreSQL ; partie 3 = préparation du machine learning (cible `feu_lendemain`, corrélations, ACP, k-means des jours et des communes, plan de modélisation).
8. **KPI v3** (`kpi/G4_Atelier1_KPI_v3.md`, `G4_Atelier1_calcul.ipynb`) : KPI recalculés sur l'entrepôt.
9. **Rapport Power BI** (`powerbi/feux de forêt.pbip`), version « direction générale » : 6 pages dont le titre est la conclusion chiffrée, sans jargon (« feu », « renfort », « communes prioritaires ») :
   1. Quand renforcer ? (les 3 règles, été 2024 et 2025) ;
   2. Où renforcer ? (cartes, communes prioritaires) ;
   3. Le danger annoncé (feux par jour selon le niveau) ;
   4. Contexte (évolution 2006-2025, surfaces) ;
   5. Météo et feux (liens présentés comme des corrélations, jamais comme des causes) ;
   6. Causes et taille des feux (avec ce que les données ne permettent pas de dire).
10. **Bornes calculées à partir des données** (D015, voir §4) : plus aucune année n'est écrite en dur dans le calendrier, la table ML et les vues Power BI.

## 3. Où est quoi

| Fichier | Contenu |
|---|---|
| `docker-compose.yml`, `Dockerfile`, `requirements.txt` | Environnement : PostgreSQL 17 + Python 3.12 / JupyterLab |
| `pipeline/pipeline_medaillon.py` | Chargement bronze, exécution des scripts SQL, contrôles, tests |
| `pipeline/telecharger_sources.py` | Téléchargement des sources par API |
| `pipeline/requetes.py` | Exécute R1-R3 et les questions, écrit `docs/resultats-requetes.md` |
| `sql/silver.sql` | Nettoyage, dédoublonnage, communes historisées, contrôles qualité |
| `sql/gold_schema.sql`, `sql/gold_alimentation.sql` | Étoile gold, période calculée, table ML |
| `sql/tests.sql` | Tests T1-T4 (`gold.v_tests`) |
| `sql/kpi_powerbi.sql` | Vues `bi` lues par Power BI |
| `sql/requetes_decisionnelles.sql`, `sql/questions.sql` | Requêtes de décision et questions de l'analyse |
| `nouvelle_aquitaine.ipynb` | Exploration, réponses, préparation ML |
| `kpi/` | Rendu de l'atelier KPI (v2, v3) |
| `docs/entrepot/` | Graphe de connaissance, architecture médaillon, sources, modèle UML |
| `docs/powerbi/` | Guide du rapport Power BI |
| `powerbi/feux de forêt.pbip` | Rapport Power BI (modèle sémantique + 6 pages) |
| `docs/glossaire.md`, `docs/journal-decisions.md` | Définitions et décisions |

## 4. Choix techniques

| Choix | Raison |
|---|---|
| **PostgreSQL** (D009) | Base serveur partagée, lisible par Power BI, SQL standard. Remplace DuckDB (fichier local mono-utilisateur). |
| **Reconstruction complète à chaque exécution** | bronze, silver et gold sont recréés à l'identique : aucun doublon possible, aucune table orpheline. Seul `meta.journal_chargement` garde l'historique des lots. Environ 1 minute. |
| **Une seule transaction** | Si une étape échoue, rien n'est validé : la base garde la version précédente. |
| **Bronze tout en texte + provenance** | Copie fidèle : aucun typage ne peut perdre de donnée à l'ingestion ; chaque ligne garde son fichier et son numéro de ligne. |
| **Dédoublonnage explicite** | BDIFF par (année, numéro), Météo des forêts par (département, date), communes par code INSEE, FIRMS par (capteur, satellite, date, heure, position). En cas de doublon, la ligne la plus récemment ingérée gagne. |
| **Contrôles qualité en table** (`silver.controles_qualite`) | Une règle = un nombre de lignes en défaut, lisible et rejoué à chaque exécution. |
| **Commune historisée (SCD2)** | Un feu est compté sur la commune qui existait le jour de l'alerte, puis regroupé sur la commune d'aujourd'hui pour les cartes (D014). |
| **Jours sans feu conservés** dans `gold.ml_departement_jour` | Indispensable pour mesurer les fausses alertes et entraîner un classifieur. |
| **Cible manquante = NULL, pas 0** (64 en 2010-2011) | Un 0 ferait croire à des jours sans feu. |
| **Cause inconnue non imputée** (D006) | Toute imputation inventerait l'essentiel de l'information. |
| **Période calculée** (`gold.periode`, D015) | Les bornes viennent des données : quand une source reçoit une année, le calendrier, la table ML, les vues Power BI et les requêtes R1-R3 suivent sans modifier le code. |
| **Docker** | Même environnement pour les trois membres du groupe, base prête pour Power BI sur `localhost:5433`. |

### Ce que calcule `gold.periode`

| Borne | Règle | Valeur au 7/12/2026 |
|---|---|---|
| Calendrier (`dim_date`) | 1er janvier de la première date, 31 décembre de la dernière, toutes sources | 2006-01-01 → 2026-12-31 |
| Années BDIFF | Première et dernière année de feux | 2006 → 2025 |
| Table ML | Jours couverts à la fois par la BDIFF et la météo Open-Meteo | 2006-01-01 → 2025-12-31 |
| Saisons comparables | Années où existent à la fois la Météo des forêts et la BDIFF | 2024 → 2025 |

Deux bornes restent **fixes par choix de méthode** : la zone prioritaire est définie sur 2006-2020, avant la période évaluée, pour ne pas s'auto-valider (atelier KPI). La règle « 64 sans BDIFF en 2010-2011 » décrit un trou connu de la source.

## 5. Vérifications (7/12/2026)

| Vérification | Résultat |
|---|---|
| Pipeline sur les données réelles | OK, environ 1 minute. 52 811 feux, 71 232 prévisions, 87 660 jours de météo, 28 188 détections FIRMS (dont 17 703 rattachées à une commune de la région), 87 660 lignes d'apprentissage. |
| Deux exécutions successives | Résultats identiques (aucun doublon, mêmes chiffres). |
| Contrôles qualité | 0 défaut sur les surfaces, les dates, les niveaux, l'humidité et la pluie. Défauts documentés, qui sont des limites des sources : 25 620 causes inconnues sur 52 811, 396 lignes d'interventions sans feux de végétation (fichiers 2010-2013), 10 485 détections FIRMS hors région, 137 feux sur un code de commune disparu (rattrapés par l'historique). |
| Tests T1-T4 | T1, T2, T3 OK (dont la non-perte : même nombre de feux et même surface que le brut). T4 : alerte non bloquante sur 11 feux codés sur une commune déjà fusionnée à leur date, aucun en Gironde (D011). |
| Bornes calculées (D015) | Toutes les tables gold et vues `bi` identiques à la version précédente (aux arrondis de calcul près). |
| Ajout d'un feu fictif en 2027 | Avant : le pipeline échouait (clé de date absente du calendrier). Après : calendrier étendu à 2027, le feu est chargé, les tests passent. |
| Requêtes R1-R3 et questions | Toutes exécutées sans erreur. |
| Rapport Power BI | Données actualisées depuis la base Docker, 6 pages vérifiées à l'écran. |

## 6. Résultats clés

- **Quand renforcer (D2)** : sur les étés 2024 et 2025 en Gironde, renforcer dès le danger « modéré » aurait couvert 79 feux sur 128, contre 8 au niveau « élevé » ; la règle C en couvre 28 avec beaucoup moins de jours de renfort. Un jour annoncé « modéré » compte 5 fois plus de feux qu'un jour « faible ».
- **Où renforcer (D1)** : 62 communes, 20 % du territoire, concentrent 45 % des feux de Gironde (2006-2025). Leur part baisse ces dernières années (52 % en 2021, 26 % en 2025 dans l'atelier KPI).
- **Contexte** : moins de feux qu'il y a 20 ans, mais 2022 a brûlé à elle seule environ 28 700 ha.
- **Météo** : les feux partent surtout quand l'air est sec et qu'il fait chaud ; le vent seul compte peu. Ce sont des corrélations, pas des causes.
- **Causes** : les feux volontaires sont rares (1 sur 20) mais ont brûlé près de la moitié des hectares ; 61 % des causes sont inconnues.
- **Machine learning** (préparation) : cible rare (6,4 % des département × jour), un axe de sécheresse résume l'essentiel de la météo, un régime « chaud et sec » fait 22 % des jours et 60 % des feux.

## 7. Erreurs corrigées en cours de route

- **Licence BDIFF** annoncée à tort en Licence Ouverte : corrigé (non commerciale).
- **`feu_lendemain`** non annulé pour le 64 en 2010-2011 : corrigé.
- **Feux perdus à la jointure communes** (20 en Gironde) : corrigé par la commune historisée.
- **Dates écrites en dur** (calendrier jusqu'au 31/12/2026, table ML et vues jusqu'en 2025) : un feu de 2027 aurait fait échouer le pipeline. Remplacées par `gold.periode` (D015).
- **Power BI** : libellés techniques (« départ », « déclenché », « P1 ») remplacés par des mots compris hors métier ; cartes recalées sur la Gironde ; bouton « Filtrer » retiré des tableaux.

## 8. Limites et ce qui reste à faire

- **Données à demander au SDIS** : règle de déclenchement actuelle, coût d'une journée de dispositif renforcé, budget 2027 en jours, dates et secteurs de déploiement réel 2021-2025 (sans eux, impossible de dire si les feux partis sous renfort restent plus petits).
- **Météo des forêts** : seulement deux saisons comparables avec la BDIFF (2024 et 2025).
- **FIRMS** : VIIRS 2012-2025 ; 1 % seulement des feux de moins de 1 ha vus par le satellite (DET-1).
- **Ajout d'une année** : l'entrepôt suit tout seul, mais il faut ensuite actualiser Power BI et **réécrire les titres des pages**, qui sont des conclusions chiffrées fixes. Les axes « année » du rapport sont bornés à 2006-2025, et `sql/questions.sql` contient des colonnes par période (2006-10, …, 2021-25) à prolonger à la main.
- **BDIFF partielle** : `gold.periode` suppose que la dernière année de la BDIFF est complète.
- **Documents à rafraîchir** : `docs/rapport.md` (18/11) décrit encore l'entrepôt DuckDB ; les images `docs/entrepot/img/*.png` ne sont pas régénérées.
- **Machine learning** : la table et le plan sont prêts (`gold.ml_departement_jour`, partie 3 du notebook) ; aucun modèle n'est encore entraîné.

## 9. Reproduire

```bash
# Une fois : créer son .env à partir de .env.example (mot de passe de la base, clé FIRMS)
docker compose up -d --build                                   # base + JupyterLab
docker compose exec python python pipeline/pipeline_medaillon.py   # bronze -> silver -> gold -> bi, puis tests
docker compose exec python python pipeline/requetes.py             # R1-R3 et questions -> docs/resultats-requetes.md
```

Puis ouvrir `powerbi/feux de forêt.pbip` dans Power BI Desktop et cliquer sur **Actualiser**. Pour ajouter des données : déposer les nouveaux fichiers dans `data/` (ou remplacer `data/incendies.csv` par l'export BDIFF complet), relancer le pipeline, actualiser Power BI.
