"""
Pipeline médaillon (bronze -> silver -> gold) du projet feux de forêt Nouvelle-Aquitaine, sur PostgreSQL.

Entrepôt : une base PostgreSQL avec quatre schémas
  - meta   : journal des chargements (conservé d'une exécution à l'autre)
  - bronze : données brutes, telles que reçues, toutes colonnes en texte + provenance (fichier, ligne, lot)
  - silver : données typées, nettoyées, harmonisées, dédoublonnées ; référentiel des communes historisé
  - gold   : modèle en étoile (dimensions + faits), dimension commune historisée (SCD2), table ML

Correspondance avec le vocabulaire du cours : bronze = raw, silver = staging/intermédiaire, gold = marts.

Usage (depuis la racine du dépôt) :
    pip install "psycopg[binary]"
    python pipeline/pipeline_medaillon.py            # charge, transforme, teste
    python pipeline/requetes.py                      # requêtes décisionnelles et réponses aux questions

Connexion : variables PGHOST, PGPORT, PGDATABASE, PGUSER, PGPASSWORD, lues dans l'environnement ou dans
le fichier .env à la racine (voir .env.example). La base doit exister (CREATE DATABASE feux;).

Idempotence : chaque exécution remplace bronze, silver et gold à l'identique (aucun doublon possible) ;
seul meta.journal_chargement s'allonge, d'une ligne par source et par exécution.
"""
import csv
import glob
import os
import sys
import uuid
from datetime import datetime, timezone

import psycopg
from psycopg import sql

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(RACINE, "data")
SQL = os.path.join(RACINE, "sql")


# ---------------------------------------------------------------------------
# Connexion
# ---------------------------------------------------------------------------
def lire_env():
    """Charge les variables du fichier .env (sans écraser celles déjà définies)."""
    chemin_env = os.path.join(RACINE, ".env")
    if os.path.exists(chemin_env):
        with open(chemin_env, encoding="utf-8") as f:
            for ligne in f:
                ligne = ligne.strip()
                if ligne and not ligne.startswith("#") and "=" in ligne:
                    cle, valeur = ligne.split("=", 1)
                    os.environ.setdefault(cle.strip(), valeur.strip().strip('"').strip("'"))


def connecter():
    lire_env()
    return psycopg.connect(
        host=os.environ.get("PGHOST", "localhost"),
        port=os.environ.get("PGPORT", "5432"),
        dbname=os.environ.get("PGDATABASE", "feux"),
        user=os.environ.get("PGUSER", "postgres"),
        password=os.environ.get("PGPASSWORD", ""),
    )


def executer_fichier(con, nom):
    with open(os.path.join(SQL, nom), encoding="utf-8") as f:
        con.execute(f.read())


# ---------------------------------------------------------------------------
# BRONZE : copie fidèle des fichiers, toutes colonnes en texte, provenance tracée
# ---------------------------------------------------------------------------
# table bronze -> (motif de fichiers dans data/, séparateur, encodage)
SOURCES = {
    "bdiff_incendies":     ("incendies.csv", ";", "utf-8-sig"),
    "mdf_niveaux":         ("meteo_foret_france.csv", ",", "utf-8-sig"),
    "geo_communes":        ("communes_na.csv", ",", "utf-8-sig"),
    "insee_mvt_communes":  ("referentiels/insee_mvt_communes_na.csv", ";", "utf-8-sig"),
    "openmeteo_quotidien": ("meteo_quotidienne/*.csv", ",", "utf-8-sig"),
    "firms_detections":    ("firms/*.csv", ",", "utf-8-sig"),
    "sdis_interventions":  ("interventions/interventions*.csv", ";", "latin-1"),
    "sdis_comptes":        ("comptes_sdis/comptes_sdis_*.csv", ";", "utf-8-sig"),
    "bdtopo_casernes":     ("referentiels/casernes_bdtopo.csv", ",", "utf-8-sig"),
}


def lire_csv(fichier, sep, encodage):
    with open(fichier, encoding=encodage, newline="") as f:
        lignes = list(csv.reader(f, delimiter=sep))
    entete = [c.strip() for c in lignes[0]]
    return entete, [l for l in lignes[1:] if any(v.strip() for v in l)]


def bronze(con, lot):
    con.execute("CREATE SCHEMA IF NOT EXISTS meta")
    con.execute("""
        CREATE TABLE IF NOT EXISTS meta.journal_chargement (
            lot          UUID        NOT NULL,
            charge_le    TIMESTAMPTZ NOT NULL,
            table_bronze TEXT        NOT NULL,
            nb_fichiers  INTEGER     NOT NULL,
            nb_lignes    BIGINT      NOT NULL,
            PRIMARY KEY (lot, table_bronze))""")
    con.execute("DROP SCHEMA IF EXISTS bronze CASCADE")
    con.execute("CREATE SCHEMA bronze")
    maintenant = datetime.now(timezone.utc)

    for table, (motif, sep, encodage) in SOURCES.items():
        fichiers = sorted(glob.glob(os.path.join(DATA, motif)))
        contenus = [(f, *lire_csv(f, sep, encodage)) for f in fichiers]
        # union des colonnes de tous les fichiers d'une même source (les interventions 2010-2013
        # n'ont que 16 colonnes, contre 70 les autres années)
        colonnes = []
        for _, entete, _ in contenus:
            colonnes += [c for c in entete if c not in colonnes]
        if not colonnes:
            print(f"  ! bronze.{table} : aucun fichier {motif}, table vide")
        defs = [sql.SQL("{} TEXT").format(sql.Identifier(c)) for c in colonnes]
        defs += [sql.SQL("_fichier_source TEXT NOT NULL"), sql.SQL("_ligne INTEGER NOT NULL"),
                 sql.SQL("_lot UUID NOT NULL"), sql.SQL("_ingere_le TIMESTAMPTZ NOT NULL")]
        con.execute(sql.SQL("CREATE TABLE {} ({})").format(
            sql.Identifier("bronze", table), sql.SQL(", ").join(defs)))

        total = 0
        for fichier, entete, lignes in contenus:
            relatif = os.path.relpath(fichier, RACINE).replace(os.sep, "/")
            cibles = entete + ["_fichier_source", "_ligne", "_lot", "_ingere_le"]
            copie = sql.SQL("COPY {} ({}) FROM STDIN").format(
                sql.Identifier("bronze", table), sql.SQL(", ").join(map(sql.Identifier, cibles)))
            with con.cursor().copy(copie) as cp:
                for i, ligne in enumerate(lignes, start=2):
                    ligne = (ligne + [""] * len(entete))[:len(entete)]
                    cp.write_row([v if v != "" else None for v in ligne] + [relatif, i, lot, maintenant])
            total += len(lignes)
        con.execute("INSERT INTO meta.journal_chargement VALUES (%s, %s, %s, %s, %s)",
                    (lot, maintenant, table, len(fichiers), total))
        print(f"  bronze.{table:22s} {len(fichiers):3d} fichier(s) {total:>9,} lignes")


# ---------------------------------------------------------------------------
# Tests (sql/tests.sql) : chaque test renvoie un nombre de défauts et une action
# ---------------------------------------------------------------------------
def tester(con):
    echec = False
    print("\n== Tests de l'entrepôt (gold.v_tests)")
    for test, description, nb, action in con.execute("SELECT * FROM gold.v_tests ORDER BY test").fetchall():
        statut = "OK    " if nb == 0 else ("ÉCHEC " if action == "bloquer" else "ALERTE")
        echec |= nb > 0 and action == "bloquer"
        print(f"  [{statut}] {test} : {description} -> {nb} défaut(s), action si défaut : {action}")
    return not echec


def main():
    lot = str(uuid.uuid4())
    with connecter() as con:
        print("== Bronze")
        bronze(con, lot)
        print("== Silver")
        executer_fichier(con, "silver.sql")
        print("== Gold")
        executer_fichier(con, "gold_schema.sql")
        executer_fichier(con, "gold_alimentation.sql")
        executer_fichier(con, "tests.sql")
        print("== BI (vues Power BI)")
        executer_fichier(con, "kpi_powerbi.sql")
        executer_fichier(con, "recherche.sql")
        executer_fichier(con, "recommandations.sql")
        executer_fichier(con, "kpi_bruit.sql")
        executer_fichier(con, "territoires.sql")
        con.commit()

        print("\n== Contrôles qualité (silver.controles_qualite)")
        for regle, nb, total in con.execute("SELECT * FROM silver.controles_qualite").fetchall():
            print(f"  {nb:>7,} / {total:>9,}  {regle}")
        print("\n== Volumétrie gold")
        for (t,) in con.execute("SELECT table_name FROM information_schema.tables WHERE table_schema = 'gold' "
                                "AND table_type = 'BASE TABLE' ORDER BY 1").fetchall():
            n = con.execute(sql.SQL("SELECT count(*) FROM {}").format(sql.Identifier("gold", t))).fetchone()[0]
            print(f"  {t:30s} {n:>10,}")
        ok = tester(con)
    print(f"\nLot {lot} chargé.")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
