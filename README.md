# feux-de-foret-nouvelle-aquitaine
## Étudiants 
Amine ASBANE<br>
Mathis TE<br>


## Le projet en bref

**La situation.** En juillet 2026, un feu parti de Saumos, près du bassin d'Arcachon, a parcouru environ 42 000 hectares et conduit à évacuer 220 000 personnes (préfecture de la Gironde, citée par le [document de cadrage](docs/sources/sujets/UE01.A%20%E2%80%94%20Document%20de%20cadrage%20du%20projet.md)).

**La commande.** La direction du SDIS 33 (les pompiers de la Gironde) doit préparer l'été 2027 avec un budget qui ne permet pas de renforcer partout et tout l'été. Elle doit trancher deux décisions :

- **D1, où concentrer les moyens** : quelles communes surveiller en priorité ;
- **D2, quand déclencher le dispositif renforcé** : à partir de quel niveau de danger annoncé la veille (Météo des forêts) ou de quelle météo.

**Ce que fait le projet.** Il rassemble 9 sources publiques (feux de forêt depuis 2006, danger Météo des forêts, météo quotidienne, détections satellite, communes et leur historique, activité, budget et casernes des pompiers) dans un entrepôt PostgreSQL. Il en tire des questions de recherche, des objectifs chiffrés et des recommandations, présentés dans un rapport Power BI. Chaque chiffre est **mesuré** sur l'entrepôt ou **sourcé** dans un document cité ; ce qui n'a pas été trouvé est écrit **[non trouvé]**, jamais deviné.

## Ce que le projet a abouti

### Les livrables du cadrage

| Livrable demandé | État | Où le trouver |
|---|---|---|
| Dossier de sources : fiches d'identité, matrice questions × sources, qualité, minimisation | Fait | [docs/sources.md](docs/sources.md), [docs/sources/](docs/sources/), [docs/entrepot/03-sources-de-donnees.md](docs/entrepot/03-sources-de-donnees.md), [docs/minimisation.md](docs/minimisation.md) |
| Pipeline en couches, rejouable sans doublon, avec journal de chargement | Fait | [pipeline/pipeline_medaillon.py](pipeline/pipeline_medaillon.py), [sql/](sql/) |
| Étoile historisée : faits, dimensions, commune historisée (SCD2), 4 tests, 3 requêtes de décision | Fait | [docs/entrepot/04-modele-uml.md](docs/entrepot/04-modele-uml.md), [sql/tests.sql](sql/tests.sql), [sql/requetes_decisionnelles.sql](sql/requetes_decisionnelles.sql) |
| Rapport de qualité, dictionnaire de données, lignage généré depuis le code | Fait (générés par [pipeline/generer_docs.py](pipeline/generer_docs.py)) | [docs/rapport-qualite.md](docs/rapport-qualite.md), [docs/dictionnaire-donnees.md](docs/dictionnaire-donnees.md), [docs/lignage.md](docs/lignage.md) |
| Généalogie des données expliquée, du fichier brut au rapport | Fait | [docs/genealogie-donnees.md](docs/genealogie-donnees.md) |
| README et journal des décisions | Fait (décisions D001 à D019) | ce fichier, [docs/journal-decisions.md](docs/journal-decisions.md) |
| Glossaire lisible par un non-initié | Fait | [docs/glossaire.md](docs/glossaire.md) |
| Dossier KPI (parties A à H) | Fait | [kpi/README.md](kpi/README.md) |
| Rapport Power BI | Fait : 14 pages, de « Quand renforcer ? » aux recommandations, plus la comparaison des territoires | `powerbi/feux de forêt.pbip` |

### L'entrepôt en chiffres

Résultat d'une exécution du pipeline sur les fichiers de `data/` (détail de chaque étape : [docs/genealogie-donnees.md](docs/genealogie-donnees.md)).

- 49 fichiers CSV, 295 489 lignes chargées en bronze (copie brute avec provenance de chaque ligne).
- 52 811 feux de forêt en France de 2006 à 2025 (BDIFF), dont 8 947 en Nouvelle-Aquitaine et 3 555 en Gironde.
- Un schéma en étoile de 6 tables de faits et 8 dimensions, dont une dimension commune historisée de 12 308 versions : un feu d'une commune fusionnée depuis est compté sur sa commune de l'époque, puis regroupé sur celle d'aujourd'hui.
- 4 tests : T1 à T3 sans défaut (aucun feu ni aucun hectare perdu entre le fichier et l'étoile) ; T4 signale 11 feux codés sur une commune déjà fusionnée à leur date, gardés et listés à part (D011).
- 41 vues `bi` qui calculent les indicateurs, dont 35 lues par Power BI.

### Les résultats principaux (Gironde)

| Question | Résultat | Calcul |
|---|---|---|
| D1 · Où ? | Les 62 communes prioritaires couvrent 20,2 % de la surface et concentrent 44,9 % des feux de 2006-2025 | [mesuré, `bi.concentration_zone`] |
| D2 · Quand ? | Les « jours très secs » (humidité de l'air sous 35 % au plus sec de la journée, connue la veille) sont 7,1 % des jours, environ 26 par an, mais portent 28,0 % des feux et 91,7 % des hectares brûlés | [mesuré, `bi.reco_jour_risque`, règle D019] |
| D2 · Le niveau annoncé | Sur les saisons comparables 2024-2025, « élevé » n'a été annoncé que 5 jours en Gironde : la Météo des forêts seule ne suffit pas encore à fixer un seuil | [mesuré, `bi.kpi_options`] |
| Objectifs | Cinq objectifs SMART chiffrés à partir d'un état des lieux, classés par impact et coût ; le rang 1 est O1, renforcer les jours très secs | [kpi/README.md](kpi/README.md) |
| Recommandations | Chaque recommandation est reliée à un objectif et à un chiffre mesuré ou sourcé | [docs/recommandations-sdis.md](docs/recommandations-sdis.md), pages 11 à 13 du Power BI |

## Ce qui n'a pas abouti, et pourquoi

| Point | Pourquoi | Ce qui est fait à la place |
|---|---|---|
| Comparer une nouvelle règle de renfort à la règle actuelle du SDIS 33 | Règle actuelle non publiée | Les règles A, B, C et « jours très secs » sont comparées entre elles ; demande au SDIS : [docs/demandes-sdis33.md](docs/demandes-sdis33.md) |
| Coût réel d'une journée de dispositif renforcé, donc ROI réel | Non publié | Deux coûts journaliers publiés par la chambre régionale des comptes (2023) encadrent le calcul : jour de guet 3,55 k€, jour de colonne de renfort du SDIS 33 4,5 à 7,0 k€, soit 92 à 181 k€ pour 26 jours ; le ROI donne l'efficacité minimale et le coût maximal d'un jour (26,6 k€) pour être rentable |
| Mesurer l'effet du renfort sur la taille des feux | Dates et secteurs du renfort réellement déployé non publiés | Les jours très secs remplacent les jours de renfort |
| Délai d'arrivée des secours, vitesse de propagation | La BDIFF n'a ni heure d'arrivée ni heure d'extinction | Distance à vol d'oiseau à la caserne la plus proche (BD TOPO) ; taille finale du feu |
| Débroussaillement réel et pression touristique par commune | Contrôles de débroussaillement non publiés (DDTM 33) ; capacité d'hébergement INSEE non chargée | Densité d'habitants et communes du littoral, présentées comme des approximations |
| Évaluer la Météo des forêts sur plus de deux saisons | Publiée seulement depuis 2024, et la BDIFF n'a pas encore 2026 | Seuils jugés sur 2024-2025, complétés par la règle météo |
| Modèle de machine learning (prévoir un feu le lendemain) | Pas entraîné dans le temps du module | Table d'apprentissage `gold.ml_departement_jour` prête ; corrélations, ACP et clustering dans la partie 5 du notebook |
| Transformations avec dbt | Pipeline construit d'abord en Python + SQL, pas migré avant le rendu (D016) | Même principes : couches, idempotence, tests, lignage et dictionnaire générés |
| Codes des départements d'outre-mer | `lpad(code, 2)` coupe 971 à 976 en « 97 » | Sans effet sur la Gironde et la région ; correctif décrit dans [docs/genealogie-donnees.md](docs/genealogie-donnees.md), § 11 |
| Fusion des deux exports BDIFF dans `data/incendies.csv` | Faite à la main, sans script | Vérifiée : 28 251 + 24 560 = 52 811 feux |
| Positions des détections satellite dans Power BI | Encore à 375 m près | À arrondir à environ 1 km avant toute diffusion publique ([docs/minimisation.md](docs/minimisation.md)) |

## Entrepôt de données (PostgreSQL)

Le pipeline construit un entrepôt en médaillon (bronze, silver, gold) dans PostgreSQL à partir des fichiers de `data/`.

### Lancer avec Docker (recommandé)

Docker fournit tout l'environnement : **PostgreSQL 17** et un conteneur **Python 3.12** avec les packages du projet (`psycopg`, `pandas`, `numpy`, `matplotlib`, `requests`, JupyterLab) et le client `psql`. Rien d'autre à installer que [Docker Desktop](https://www.docker.com/products/docker-desktop/).

```bash
# 1. Une fois : créer son .env (mot de passe de la base, clé FIRMS)
cp .env.example .env                # Windows PowerShell : Copy-Item .env.example .env

# 2. Construire l'image Python et démarrer la base + JupyterLab
docker compose up -d --build

# 3. Construire l'entrepôt (bronze -> silver -> gold, puis les 4 tests)
docker compose exec python python pipeline/pipeline_medaillon.py

# 4. Exécuter les requêtes de décision et les questions -> docs/resultats-requetes.md
docker compose exec python python pipeline/requetes.py
```

| Accès | Adresse |
|---|---|
| JupyterLab (notebooks) | http://localhost:8888 |
| PostgreSQL depuis ta machine (Power BI, DBeaver) | serveur `localhost`, port `5432`, base `feux`, utilisateur et mot de passe du `.env` |
| `psql` dans le conteneur | `docker compose exec python psql` |
| Terminal dans le conteneur | `docker compose exec python bash` |

Le dépôt est monté dans le conteneur (`/app`) : les modifications de code, de données ou de notebooks faites sur ta machine sont vues tout de suite, sans reconstruire l'image. Reconstruire (`--build`) seulement après un changement de `requirements.txt` ou du `Dockerfile`.

```bash
docker compose stop        # arrêter (les données de la base sont gardées)
docker compose down -v     # tout supprimer, y compris la base (elle se reconstruit avec l'étape 3)
```

Si un PostgreSQL tourne déjà sur ta machine, le port 5432 est pris : ajouter `PG_PORT_HOTE=5433` dans `.env`, puis se connecter sur le port 5433.

### Lancer sans Docker

Il faut un PostgreSQL installé et Python 3.12.

```bash
pip install -r requirements.txt
createdb feux                          # une fois
cp .env.example .env                   # puis renseigner le mot de passe PostgreSQL (et la clé FIRMS)
python pipeline/pipeline_medaillon.py  # bronze -> silver -> gold, puis les 4 tests
python pipeline/requetes.py            # requêtes de décision et questions -> docs/resultats-requetes.md
python pipeline/generer_docs.py        # dictionnaire, lignage, rapport qualité, schéma en étoile (générés depuis la base)
```

Le pipeline s'arrête en erreur si un test bloquant échoue.

### Documentation

| Document | Contenu |
|---|---|
| [docs/entrepot/02-architecture-medaillon.md](docs/entrepot/02-architecture-medaillon.md) | Couches, transformations, résultat de l'exécution |
| [docs/entrepot/04-modele-uml.md](docs/entrepot/04-modele-uml.md) | Diagramme de classes, étoile gold, matrice en bus, dimension historisée, tests |
| [docs/spec.md](docs/spec.md) | Fil conducteur : le raisonnement étape par étape et toutes les formules |
| [docs/glossaire.md](docs/glossaire.md) | Glossaire (métier, sources, technique), écrit pour un lecteur non initié |
| [docs/questions-recherche.md](docs/questions-recherche.md) | Questions de recherche (pourquoi un feu devient grand, distance des casernes, causes humaines, climat, habitat) |
| [kpi/README.md](kpi/README.md) | Dossier KPI : diagnostic, objectifs SMART, fiches d'indicateurs, bruit, attribution, classement, ROI, décisions et glossaire KPI |
| [docs/recommandations-sdis.md](docs/recommandations-sdis.md) | Recommandations au SDIS 33, chacune liée à un objectif SMART |
| [docs/demandes-sdis33.md](docs/demandes-sdis33.md) | Données à demander au SDIS 33 |
| [docs/dictionnaire-donnees.md](docs/dictionnaire-donnees.md) | Dictionnaire de données (généré) |
| [docs/lignage.md](docs/lignage.md) | Lignage, du fichier source au rapport (généré) |
| [docs/rapport-qualite.md](docs/rapport-qualite.md) | Rapport de qualité (généré) |
| [docs/minimisation.md](docs/minimisation.md) | Tableau de minimisation (RGPD) |
| [docs/sources.md](docs/sources.md) et [docs/sources/](docs/sources/) | Sources, licences et fiches d'identité |
| [docs/journal-decisions.md](docs/journal-decisions.md) | Journal des décisions |
| [docs/reponses-questions.md](docs/reponses-questions.md) | Réponses aux questions (hors machine learning) |
| [docs/resultats-requetes.md](docs/resultats-requetes.md) | Résultats bruts des requêtes (généré) |
| [docs/genealogie-donnees.md](docs/genealogie-donnees.md) | Généalogie des données : chaque transformation, du fichier brut au rapport Power BI, avec les volumes |
| [nouvelle_aquitaine.ipynb](nouvelle_aquitaine.ipynb) | 1 données brutes ; 2 entrepôt et qualité ; 3 pistes de recherche ; 4 le rapport Power BI page par page ; 5 pistes de machine learning |
| [docs/powerbi/guide-rapport-powerbi.md](docs/powerbi/guide-rapport-powerbi.md) | Construction du rapport Power BI (KPI) à partir du schéma `bi` |
| `powerbi/feux de forêt.pbip` | Rapport Power BI (14 pages). Il lit les vues `bi` sur `localhost:5433` : mettre `PG_PORT_HOTE=5433` dans `.env`, relancer le pipeline puis actualiser le rapport |

## Bases de Git / GitHub

### Git vs GitHub
- **Git** est l'outil local qui garde l'historique du code. Chaque **commit** est une version enregistrée.
- **GitHub** est le site qui héberge le dépôt en ligne pour que le groupe puisse le partager.

### Commandes de base
| Commande | Rôle |
|---|---|
| `git add <fichier>` | Prépare des modifications pour le prochain commit |
| `git commit -m "message"` | Enregistre une version |
| `git push` | Envoie ses commits sur GitHub |
| `git pull` | Récupère ce que les autres ont envoyé |

### Les branches
- Une **branche** est une ligne de travail parallèle. `main` est la branche principale et doit rester propre et stable.
- Chaque membre du groupe travaille sur **sa propre branche** (par exemple `model`). On peut ainsi modifier ce qu'on veut sans casser le travail des autres.
- `git checkout <nom>` : change de branche.
- `git checkout -b <nom>` : crée une nouvelle branche et s'y place.
- Quand le travail est prêt, on le **fusionne** dans `main`, en général via une **Pull Request** sur GitHub, pour que le groupe puisse relire avant d'intégrer.
- Pour récupérer les nouveautés de `main` dans sa branche : `git pull origin main`.

### Bonnes pratiques
- Faire des petits commits fréquents avec un message clair.
- Faire un `git pull` avant de commencer à travailler, pour limiter les conflits.

### Commande a ne JAMAIS faire
- `git push --force` cette commande détruit le travail déjà présente dans la branche


### Points d'attention
- Ne jamais push sans avoir résolu les conflits de merge
- Ne jamais travailler directement dans la branche main
- Toujours faire un `git pull origin main` pour avoir la dernière version de la main
