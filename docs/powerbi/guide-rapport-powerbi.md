# Rapport Power BI : KPI du SDIS 33

Ce guide explique comment construire le rapport Power BI à partir de l'entrepôt PostgreSQL. Toutes les données viennent du schéma **`bi`**, que le pipeline recrée à chaque exécution ([`sql/kpi_powerbi.sql`](../../sql/kpi_powerbi.sql)). Les KPI reprennent l'atelier KPI ([GXX_Atelier1_KPI_v2.pdf](../kpi/GXX_Atelier1_KPI_v2.pdf)).

Compter environ une heure pour construire le rapport. Une fois terminé, enregistrer au format **projet Power BI (.pbip)** dans `powerbi/` : ce format se versionne dans Git, contrairement au `.pbix`.

## 1. Préparer la base

1. Démarrer l'entrepôt : `docker compose up -d --build`, puis `docker compose exec python python pipeline/pipeline_medaillon.py` (voir le README).
2. Vérifier que la fin du pipeline affiche `== BI (vues Power BI)` et les tests T1 à T3 en OK.

## 2. Se connecter depuis Power BI Desktop

1. **Accueil > Obtenir les données > Base de données PostgreSQL**.
2. Serveur `localhost:5433` (base Docker ; c'est la valeur de `PG_PORT_HOTE`), base `feux`, mode **Importer**.
3. Identifiants : onglet **Base de données** (pas Windows), `postgres` / `postgres` ou les valeurs du `.env`.
4. Dans le navigateur, cocher les tables suivantes, puis **Charger** :

| Table | Grain | Sert aux pages |
|---|---|---|
| `bi.kpi_options` | option (A, B, C) × saison 2024-2025 | 1 Décision |
| `bi.kpi_seuil` | département × saison × seuil (2, 3, 4) | 1 Décision, 3 Indice |
| `bi.feu` | un feu (France, 2006-2025) | 2 Où, 3 Indice, 4 Quand |
| `bi.commune` | commune actuelle | 2 Où (carte) |
| `bi.zone_prioritaire` | commune de Gironde | 2 Où |
| `bi.jour_departement` | département × jour (NA, 2006-2025) | 3 Indice, 5 Météo |
| `gold.dim_departement` | département | filtres de toutes les pages |
| `bi.sdis_activite`, `bi.sdis_finances` | année × SDIS | 6 Contexte SDIS |

Si Power BI signale qu'un fournisseur Npgsql manque, mettre à jour Power BI Desktop : les versions récentes l'intègrent.

## 3. Relations (vue Modèle)

| De (1) | Vers (plusieurs) | Colonne |
|---|---|---|
| `dim_departement` | `feu`, `jour_departement`, `kpi_seuil`, `sdis_activite`, `sdis_finances` | `code_dep` |
| `commune` | `feu` | `code_insee_actuel` |
| `commune` | `zone_prioritaire` | `code_insee_actuel` (1 à 1) |

Garder le sens du filtre **unique**. Ne pas relier `commune` à `dim_departement`, sinon il y aurait deux chemins de filtre ambigus vers `feu`. `kpi_options` reste sans relation : elle ne concerne que la Gironde.

Dans `dim_departement`, renseigner la **catégorie de données** de `nom` à *Comté*. Faire de même pour `commune` : `lat` en *Latitude*, `lon` en *Longitude*.

## 4. Mesures DAX

Créer une table vide **Mesures** (*Accueil > Entrer des données*, la nommer `Mesures`), puis y ajouter :

```DAX
Départs = COUNTROWS ( feu )
Surface brûlée (ha) = SUM ( feu[surface_parcourue_ha] )
Surface moyenne par feu (ha) = DIVIDE ( [Surface brûlée (ha)], [Départs] )
Départs pour 1 000 ha = DIVIDE ( [Départs], SUM ( commune[surface_ha] ) ) * 1000
Part des départs en zone prioritaire = DIVIDE ( CALCULATE ( [Départs], feu[zone_prioritaire] = TRUE () ), [Départs] )
Part des causes inconnues = DIVIDE ( CALCULATE ( [Départs], feu[famille_cause] = "Inconnue" ), [Départs] )
Part hors fenêtre de publication = DIVIDE ( CALCULATE ( [Départs], feu[dans_fenetre_publication] = FALSE () ), [Départs] )

-- KPI de décision et de pilotage (atelier KPI), table kpi_options
Couverture C = DIVIDE ( SUM ( kpi_options[departs_couverts] ), SUM ( kpi_options[departs_fenetre] ) )
P1 Part des départs en zone = DIVIDE ( SUM ( kpi_options[departs_zone] ), SUM ( kpi_options[departs_fenetre] ) )
P2 Couverture en zone = DIVIDE ( SUM ( kpi_options[departs_couverts_zone] ), SUM ( kpi_options[departs_zone] ) )
P3 Couverture hors zone =
    DIVIDE ( SUM ( kpi_options[departs_couverts_hors_zone] ),
             SUM ( kpi_options[departs_fenetre] ) - SUM ( kpi_options[departs_zone] ) )
Jours-dispositif équivalents = SUM ( kpi_options[jours_dispositif_equivalents] )
Part des jours déclenchés sans départ = DIVIDE ( SUM ( kpi_options[jours_declenches_sans_depart] ), SUM ( kpi_options[jours_declenches] ) )
Départs couverts par jour-dispositif = DIVIDE ( SUM ( kpi_options[departs_couverts] ), [Jours-dispositif équivalents] )

-- Seuils uniques, table kpi_seuil
Couverture du seuil = DIVIDE ( SUM ( kpi_seuil[departs_couverts] ), SUM ( kpi_seuil[departs_fenetre] ) )
Jours de dispositif = SUM ( kpi_seuil[jours_dispositif] )

-- Jours × département, table jour_departement
Part des jours avec départ = AVERAGE ( jour_departement[feu] )
```

Mettre au format **Pourcentage** (1 décimale) les mesures qui commencent par *Part*, *Couverture*, *P1*, *P2* et *P3*.

## 5. Pages du rapport

Pour toutes les pages : un titre qui pose la question, un segment **Département** (`dim_departement[nom]`, Gironde par défaut) et un segment **Année** quand la page en a besoin. Écrire en note de bas de page la source et la limite principale.

### Page 1 : Décision D2, quelle règle pour l'été 2027 ?
- **3 cartes** : *Couverture C*, *Jours-dispositif équivalents*, *Part des jours déclenchés sans départ*. Ajouter un segment `kpi_options[option]` en boutons (A, B, C).
- **Graphique à nuages de points** : axe X = *Jours-dispositif équivalents*, axe Y = *Couverture C*, légende = `kpi_options[libelle]`. Il montre le compromis entre couverture et coût.
- **Matrice** : lignes = `kpi_options[libelle]`, valeurs = *Couverture C*, *P1*, *P2*, *P3*, *Départs couverts par jour-dispositif* ; colonnes = `saison`.
- **Histogramme groupé** : axe = `kpi_seuil[seuil_libelle]`, valeurs = *Couverture du seuil* et *Jours de dispositif*, avec le filtre `code_dep = 33`.
- Note : « Météo des forêts réelle, saisons 2024 et 2025 seulement ; 5 jours « élevé » en Gironde. Zone prioritaire = 20 % de la surface, définie sur 2006-2020. »

Valeurs attendues (pour vérifier le rapport) : A = 6,3 % pour 5 jours, B = 61,7 % pour 55 jours, C = 21,9 % pour 15,1 jours équivalents.

### Page 2 : Décision D1, où concentrer les moyens ? (LOC-1 à LOC-4, R1)
- **Carte** (visuel *Carte* ou *Azure Maps*) : latitude et longitude de `commune`, taille = *Départs*, couleur = `commune[zone_prioritaire]`. Filtre de page : `commune[code_dep] = 33`.
- **Graphique à barres** : top 20 des communes par *Départs* (`feu[commune_actuelle]`, filtre *N premiers*), avec un segment Année réglé sur 2016-2025 pour retrouver R1.
- **Graphique à barres** : top 15 par *Départs pour 1 000 ha* (LOC-4), en gardant les communes qui ont au moins 10 départs.
- **Cartes** : *Départs*, *Surface brûlée (ha)*, *Part des départs en zone prioritaire*.

### Page 3 : L'indice Météo des forêts (IND, TER-1, R3)
- **Histogramme groupé** : axe = `jour_departement[niveau_libelle]`, valeur = *Part des jours avec départ*, légende = `dim_departement[nom]` (sélectionner Gironde, Landes et Dordogne).
- **Histogramme empilé** : axe = `feu[niveau_libelle]`, valeur = *Départs*, filtre `annee` 2024-2025 et Gironde. Il montre la part des départs survenus un jour « faible » (IND-3).
- **Carte** : *Part hors fenêtre de publication* (IND-6).

### Page 4 : Quand partent les feux ? (TEMP-1 à TEMP-4, AMP, CAU)
- Histogramme des *Départs* par `feu[mois]`, puis par `feu[heure]`.
- Graphique combiné par `feu[annee]` : colonnes = *Surface brûlée (ha)*, ligne = *Départs*.
- Histogramme : *Départs* et *Surface brûlée (ha)* par `feu[classe_taille]` (AMP-1).
- Anneau : *Départs* par `feu[famille_cause]`, avec la carte *Part des causes inconnues* à côté (CAU-1).

### Page 5 : Météo et départs (MET-1 à MET-4)
- Histogramme : *Part des jours avec départ* par `jour_departement[classe_jours_sans_pluie]`. Trier l'axe dans l'ordre 0, 1-3, 4-7, 8-14, 15-30, > 30.
- Nuage de points : X = `bilan_hydrique_30j_mm` (moyenne), Y = *Part des jours avec départ*, détail = `mois`.

### Page 6 : Contexte SDIS (SDIS-1, SDIS-2)
- Courbe : `sdis_activite[nb_feux_vegetation]` par `annee`, pour la Gironde. Les années 2010-2013 sont vides dans la source.
- Courbe : `sdis_finances[montant_eur_par_hab]` (moyenne) par `annee`, filtre `agregat` = dépenses totales, en comparant la Gironde aux autres départements de la région.

## 6. Mettre à jour et versionner

- Après chaque exécution du pipeline : **Accueil > Actualiser**.
- **Fichier > Enregistrer sous > Projet Power BI (*.pbip)**, dans le dossier `powerbi/` du dépôt. Commiter `powerbi/*.pbip`, `powerbi/*.Report/` et `powerbi/*.SemanticModel/`, sauf `powerbi/**/.pbi/cache.abf` et `powerbi/**/.pbi/localSettings.json` (déjà ignorés par `.gitignore`).
- Pour le rendu, exporter en PDF : **Fichier > Exporter > PDF**.
