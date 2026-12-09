# feux-de-foret-nouvelle-aquitaine
## Étudiants 
Ahmed ABBADI<br>
Amine ASBANE<br>
Mathis TE<br>

## Rendus 
# Data Visualisation
docs/rendus/Rendu Datavisualisation décisionnelle.md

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
| [nouvelle_aquitaine.ipynb](nouvelle_aquitaine.ipynb) | Partie 1 : statistiques descriptives des données brutes ; partie 2 : réponses aux questions depuis PostgreSQL |
| [docs/powerbi/guide-rapport-powerbi.md](docs/powerbi/guide-rapport-powerbi.md) | Construction du rapport Power BI (KPI) à partir du schéma `bi` |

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
