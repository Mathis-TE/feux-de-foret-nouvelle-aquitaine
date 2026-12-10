"""
Génère la documentation de l'entrepôt à partir de la base et du code SQL (rien n'est écrit à la main) :
  - docs/dictionnaire-donnees.md : chaque table et vue des schémas silver, gold et bi, ses colonnes, types,
    clés, nombre de lignes, et la question ou l'usage qu'elle sert ;
  - docs/lignage.md : le chemin de chaque donnée, du fichier source au schéma bi lu par Power BI
    (diagramme mermaid + tableau), tiré des fichiers sql/*.sql et des dépendances des vues dans PostgreSQL ;
  - docs/rapport-qualite.md : contrôles silver, tests gold, remplissage des colonnes clés, volumes par couche ;
  - le schéma en étoile (erDiagram) de docs/entrepot/04-modele-uml.md, entre les balises prévues, tiré des
    clés étrangères réelles de gold.

Usage (depuis la racine du dépôt, après le pipeline) : python pipeline/generer_docs.py
"""
import os
import re
import sys
from datetime import date

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pipeline_medaillon import RACINE, SOURCES, connecter  # noqa: E402

DOCS = os.path.join(RACINE, "docs")
SQL_DIR = os.path.join(RACINE, "sql")
FICHIERS_SQL = ["silver.sql", "gold_schema.sql", "gold_alimentation.sql", "tests.sql", "kpi_powerbi.sql",
                "recherche.sql", "recommandations.sql", "kpi_bruit.sql", "territoires.sql"]
SCHEMAS = ("silver", "gold", "bi")
AUJ = date.today().isoformat()
ENTETE = f"_Généré par `pipeline/generer_docs.py` le {AUJ}. Ne pas modifier à la main : relancer le script._\n\n"


def requete(con, q, *a):
    return con.execute(q, a).fetchall()


# --------------------------------------------------------------------------- lignage à partir du code SQL
def dependances_sql():
    """{cible: {sources}} : pour chaque instruction CREATE TABLE / VIEW / INSERT INTO des fichiers SQL,
    les objets schéma.table qu'elle lit."""
    dep = {}
    motif_obj = re.compile(r"\b(bronze|silver|gold|bi)\.([a-z_0-9]+)\b")
    for nom in FICHIERS_SQL:
        texte = open(os.path.join(SQL_DIR, nom), encoding="utf-8").read()
        texte = re.sub(r"--[^\n]*", "", texte)
        for instr in texte.split(";"):
            m = re.search(r"(?:CREATE\s+(?:OR\s+REPLACE\s+)?(?:TABLE|VIEW)|INSERT\s+INTO)\s+((?:bronze|silver|gold|bi)\.[a-z_0-9]+)",
                          instr, re.I)
            if not m:
                continue
            cible = m.group(1)
            sources = {f"{a}.{b}" for a, b in motif_obj.findall(instr[m.end():])} - {cible}
            dep.setdefault(cible, set()).update(sources)
    return dep


def lignage(con):
    dep = dependances_sql()
    # dépendances déclarées des vues (pg_depend) : complètent l'analyse du texte
    for vue, source in requete(con, """
        SELECT DISTINCT v.relnamespace::regnamespace || '.' || v.relname, s.relnamespace::regnamespace || '.' || s.relname
        FROM pg_depend d JOIN pg_rewrite r ON r.oid = d.objid JOIN pg_class v ON v.oid = r.ev_class
        JOIN pg_class s ON s.oid = d.refobjid
        WHERE v.relnamespace::regnamespace::text IN ('silver','gold','bi') AND s.oid <> v.oid
          AND s.relnamespace::regnamespace::text IN ('bronze','silver','gold','bi')"""):
        dep.setdefault(vue, set()).add(source)
    fichiers = {f"bronze.{t}": f"data/{m}" for t, (m, _, _) in SOURCES.items()}

    def nid(x):
        return re.sub(r"[^a-zA-Z0-9]", "_", x)

    L = ["# Lignage des données", "", ENTETE,
         "Le lignage montre d'où vient chaque table : fichier source → bronze (copie brute) → silver (nettoyé) → gold (étoile) → "
         "bi (vues lues par Power BI). Il est tiré du code SQL (instructions `CREATE` et `INSERT`) et des dépendances "
         "enregistrées par PostgreSQL pour les vues. Les définitions des termes sont dans le [glossaire](glossaire.md).", "",
         "## Des fichiers à l'étoile gold", "", "```mermaid", "flowchart LR"]
    for b, f in fichiers.items():
        L.append(f'    {nid(f)}["{f}"] --> {nid(b)}["{b}"]')
    aretes = set()
    for cible, sources in sorted(dep.items()):
        if cible.startswith("bi."):
            continue
        for s in sorted(sources):
            if s.split(".")[0] in ("bronze", "silver", "gold") and s != cible:
                aretes.add((s, cible))
    for s, c in sorted(aretes):
        L.append(f'    {nid(s)}["{s}"] --> {nid(c)}["{c}"]')
    L += ["```", "", "## Des tables gold aux vues bi (Power BI)", "",
          "Trop de liens pour un seul dessin lisible : le tableau donne, pour chaque vue `bi`, les objets qu'elle lit.", "",
          "| Vue bi | Lit | Fichier SQL |", "|---|---|---|"]
    ou = {}
    for nom in FICHIERS_SQL:
        for m in re.finditer(r"CREATE\s+(?:OR\s+REPLACE\s+)?VIEW\s+(bi\.[a-z_0-9]+)", open(os.path.join(SQL_DIR, nom), encoding="utf-8").read(), re.I):
            ou[m.group(1)] = nom
    for cible in sorted(c for c in dep if c.startswith("bi.")):
        L.append(f"| `{cible}` | {', '.join(f'`{s}`' for s in sorted(dep[cible]))} | `sql/{ou.get(cible, '?')}` |")
    L += ["", "## Des fichiers aux sources", "",
          "| Table bronze | Fichier(s) | Source (fiche) |", "|---|---|---|"]
    fiches = {"bdiff_incendies": "BDIFF ([fiche](sources/fiche-bdiff.md))",
              "mdf_niveaux": "Météo des forêts ([fiche](sources/fiche-meteo-des-forets.md))",
              "geo_communes": "geo.api.gouv.fr ([fiche](sources/fiche-geo-api-gouv.md))",
              "insee_mvt_communes": "COG INSEE ([fiche](sources/fiche-cog-insee.md))",
              "openmeteo_quotidien": "Open-Meteo, ERA5 ([fiche](sources/fiche-open-meteo.md))",
              "firms_detections": "NASA FIRMS ([fiche](sources/fiche-firms.md))",
              "sdis_interventions": "DGSCGC ([fiche](sources/fiche-dgscgc-interventions.md))",
              "sdis_comptes": "OFGL ([fiche](sources/fiche-ofgl-comptes-sdis.md))",
              "bdtopo_casernes": "IGN BD TOPO ([fiche](sources/fiche-bdtopo-casernes.md))"}
    for t, (m, _, _) in SOURCES.items():
        L.append(f"| `bronze.{t}` | `data/{m}` | {fiches.get(t, '')} |")
    open(os.path.join(DOCS, "lignage.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
    return dep


# --------------------------------------------------------------------------- dictionnaire
def dictionnaire(con, dep):
    objets = requete(con, """
        SELECT table_schema, table_name, table_type FROM information_schema.tables
        WHERE table_schema = ANY(%s) ORDER BY 1, 2""", list(SCHEMAS))
    cles = {}
    for sch, tab, col, typ, ref in requete(con, """
        SELECT tc.table_schema, tc.table_name, kcu.column_name, tc.constraint_type,
               ccu.table_schema || '.' || ccu.table_name || '.' || ccu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON kcu.constraint_name = tc.constraint_name AND kcu.table_schema = tc.table_schema
        LEFT JOIN information_schema.constraint_column_usage ccu
               ON ccu.constraint_name = tc.constraint_name AND tc.constraint_type = 'FOREIGN KEY'
        WHERE tc.table_schema = ANY(%s) AND tc.constraint_type IN ('PRIMARY KEY', 'FOREIGN KEY')""", list(SCHEMAS)):
        cles.setdefault((sch, tab, col), []).append("PK" if typ == "PRIMARY KEY" else f"FK → `{ref}`")
    L = ["# Dictionnaire de données", "", ENTETE,
         "Chaque table et chaque vue des couches silver, gold et bi, avec ses colonnes. "
         "Le sens métier des colonnes et les règles de calcul sont dans le [glossaire](glossaire.md) et le "
         "[glossaire du dossier KPI](../kpi/G4_KPI_decisions_glossaire.md#h2-glossaire) ; le chemin de chaque table dans le "
         "[lignage](lignage.md). La couche bronze est une copie brute des fichiers (toutes les colonnes en texte, plus "
         "`_fichier_source`, `_ligne`, `_lot`, `_ingere_le`) : elle n'est pas détaillée ici.", "",
         "| Couche | Objets | Rôle |", "|---|---:|---|"]
    roles = {"silver": "données typées, nettoyées, dédoublonnées", "gold": "étoile : faits, dimensions, table d'apprentissage",
             "bi": "vues lues par Power BI et par le dossier KPI"}
    for sch in SCHEMAS:
        L.append(f"| {sch} | {sum(1 for o in objets if o[0] == sch)} | {roles[sch]} |")
    for sch in SCHEMAS:
        L += ["", f"## Schéma `{sch}`"]
        for _, tab, typ in [o for o in objets if o[0] == sch]:
            nb = con.execute(f'SELECT count(*) FROM "{sch}"."{tab}"').fetchone()[0]
            genre = "vue" if typ == "VIEW" else "table"
            L += ["", f"### `{sch}.{tab}` ({genre}, {nb:,} lignes)".replace(",", " ")]
            com = con.execute("SELECT obj_description(%s::regclass)", (f"{sch}.{tab}",)).fetchone()[0]
            if com:
                L += ["", com]
            if f"{sch}.{tab}" in dep and dep[f"{sch}.{tab}"]:
                L += ["", "Lit : " + ", ".join(f"`{s}`" for s in sorted(dep[f"{sch}.{tab}"]))]
            L += ["", "| Colonne | Type | Vide autorisé | Clé |", "|---|---|---|---|"]
            for col, dtype, nul in requete(con, """
                SELECT column_name, data_type, is_nullable FROM information_schema.columns
                WHERE table_schema = %s AND table_name = %s ORDER BY ordinal_position""", sch, tab):
                L.append(f"| `{col}` | {dtype} | {'oui' if nul == 'YES' else 'non'} | {'; '.join(cles.get((sch, tab, col), []))} |")
    open(os.path.join(DOCS, "dictionnaire-donnees.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")


# --------------------------------------------------------------------------- erDiagram gold
def er_gold(con):
    tables = [t for (t,) in requete(con, """SELECT table_name FROM information_schema.tables
                                            WHERE table_schema = 'gold' AND table_type = 'BASE TABLE' ORDER BY 1""")]
    fk = requete(con, """
        SELECT cl.relname, a.attname, rf.relname
        FROM pg_constraint c JOIN pg_class cl ON cl.oid = c.conrelid JOIN pg_class rf ON rf.oid = c.confrelid
        JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
        WHERE c.contype = 'f' AND cl.relnamespace = 'gold'::regnamespace ORDER BY 1, 2""")
    pk = {(t, c) for t, c in requete(con, """
        SELECT cl.relname, a.attname FROM pg_constraint c JOIN pg_class cl ON cl.oid = c.conrelid
        JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
        WHERE c.contype = 'p' AND cl.relnamespace = 'gold'::regnamespace""")}
    fkc = {(t, c) for t, c, _ in fk}
    nullable = {(t, c): n == "YES" for t, c, n in requete(con, """
        SELECT table_name, column_name, is_nullable FROM information_schema.columns WHERE table_schema = 'gold'""")}
    L = ["```mermaid", "erDiagram"]
    for t, c, r in fk:
        L.append(f'    {r} {"|o" if nullable[(t, c)] else "||"}--o{{ {t} : "{c}"')
    for t in tables:
        L.append(f"    {t} {{")
        for c, typ in requete(con, """SELECT column_name, replace(data_type, ' ', '_') FROM information_schema.columns
                                       WHERE table_schema = 'gold' AND table_name = %s ORDER BY ordinal_position""", t):
            k = ",".join(x for x, ok in (("PK", (t, c) in pk), ("FK", (t, c) in fkc)) if ok)
            L.append(f"        {typ} {c}{(' ' + k) if k else ''}")
        L.append("    }")
    L.append("```")
    f = os.path.join(DOCS, "entrepot", "04-modele-uml.md")
    s = open(f, encoding="utf-8").read()
    debut, fin = "<!-- DEBUT erDiagram genere par pipeline/generer_docs.py -->", "<!-- FIN erDiagram -->"
    i, j = s.index(debut) + len(debut), s.index(fin)
    s = s[:i] + "\n" + ENTETE.strip() + "\n\n" + "\n".join(L) + "\n" + s[j:]
    open(f, "w", encoding="utf-8").write(s)


# --------------------------------------------------------------------------- rapport qualité
def qualite(con):
    L = ["# Rapport de qualité des données", "", ENTETE,
         "Ce rapport rassemble les contrôles faits à chaque exécution du pipeline. Une règle de qualité est un test, "
         "avec un seuil et une action : **bloquer** (le pipeline s'arrête), **alerter** (le chiffre est publié avec sa limite) "
         "ou **tolérer** (limite connue, sans effet sur les décisions). Les limites des sources sont détaillées dans les "
         "[fiches des sources](sources/).", ""]
    L += ["## 1. Volumes par couche", "", "| Table bronze | Lignes reçues | Table silver correspondante | Lignes gardées |", "|---|---:|---|---:|"]
    corr = {"bdiff_incendies": "incendie", "mdf_niveaux": "danger_mdf", "geo_communes": "commune",
            "insee_mvt_communes": "mouvement_commune", "openmeteo_quotidien": "meteo_jour", "firms_detections": "detection",
            "sdis_interventions": "sdis_activite", "sdis_comptes": "sdis_finances", "bdtopo_casernes": "caserne"}
    silver = {t for (t,) in requete(con, "SELECT table_name FROM information_schema.tables WHERE table_schema = 'silver'")}
    for t in SOURCES:
        nb = con.execute(f'SELECT count(*) FROM bronze."{t}"').fetchone()[0]
        s = corr.get(t)
        ns = con.execute(f'SELECT count(*) FROM silver."{s}"').fetchone()[0] if s in silver else None
        L.append(f"| `bronze.{t}` | {nb:,} | {('`silver.' + s + '`') if s in silver else '—'} | {'' if ns is None else f'{ns:,}'} |".replace(",", " "))
    L += ["", "Écarts attendus : la Météo des forêts a une ligne par jour avec deux échéances (J+1, J+2), dépliées en deux lignes en silver ; "
          "les comptes OFGL ne gardent que le budget principal et 9 agrégats (minimisation, D013) ; les détections FIRMS en double "
          "(même capteur, satellite, date, heure et position) sont retirées."]
    ctrl = [r for r in requete(con, """SELECT table_name FROM information_schema.tables
                                       WHERE table_schema = 'silver' AND table_name LIKE %s""", '%controle%')]
    if ctrl:
        t = ctrl[0][0]
        cols = [c for (c,) in requete(con, """SELECT column_name FROM information_schema.columns
                                              WHERE table_schema = 'silver' AND table_name = %s ORDER BY ordinal_position""", t)]
        L += ["", f"## 2. Contrôles de la couche silver (`silver.{t}`)", "", "| " + " | ".join(cols) + " |", "|" + "---|" * len(cols)]
        for r in requete(con, f'SELECT * FROM silver."{t}"'):
            L.append("| " + " | ".join("" if v is None else str(v) for v in r) + " |")
    L += ["", "## 3. Tests de l'étoile gold (`gold.v_tests`)", "", "| Test | Description | Défauts | Action si défaut |", "|---|---|---:|---|"]
    for r in requete(con, "SELECT * FROM gold.v_tests ORDER BY 1"):
        L.append("| " + " | ".join(str(v) for v in r) + " |")
    L += ["", "## 4. Remplissage des colonnes utilisées par les indicateurs (Gironde)", "",
          "| Colonne | Lignes | Renseignées | Part |", "|---|---:|---:|---:|"]
    for lib, q in [
        ("feu : commune", "SELECT count(*), count(code_insee_actuel) FROM bi.feu WHERE code_dep = '33'"),
        ("feu : date d'alerte", "SELECT count(*), count(date) FROM bi.feu WHERE code_dep = '33'"),
        ("feu : surface parcourue", "SELECT count(*), count(surface_parcourue_ha) FROM bi.feu WHERE code_dep = '33'"),
        ("feu : cause connue (hors « Inconnue »)", "SELECT count(*), count(*) FILTER (WHERE famille_cause <> 'Inconnue') FROM bi.feu WHERE code_dep = '33'"),
        ("jour : humidité minimale", "SELECT count(*), count(hr_min_pct) FROM gold.ml_departement_jour WHERE code_dep = '33'"),
        ("jour : jours sans pluie", "SELECT count(*), count(jours_sans_pluie) FROM gold.ml_departement_jour WHERE code_dep = '33'"),
        ("jour : niveau Météo des forêts J+1", "SELECT count(*), count(niveau_mdf_j1) FROM gold.ml_departement_jour WHERE code_dep = '33'"),
        ("commune : centre (lat, lon)", "SELECT count(*), count(lat) FROM gold.dim_commune WHERE est_courante AND code_dep = '33'"),
        ("caserne : type de centre", "SELECT count(*), count(*) FILTER (WHERE type_centre <> '?') FROM gold.dim_caserne WHERE code_dep = '33'"),
    ]:
        n, r = con.execute(q).fetchone()
        L.append(f"| {lib} | {n:,} | {r:,} | {100.0 * r / n if n else 0:.1f} % |".replace(",", " "))
    L += ["", "Le niveau Météo des forêts n'existe que pendant la saison de publication (juin-septembre, depuis 2024) : "
          "son faible remplissage est attendu et ne bloque rien.", "",
          "## 5. Limites connues, sans correction possible", "",
          "| Limite | Effet sur les décisions | Traitement |", "|---|---|---|",
          "| 61,5 % des feux de Gironde sans cause connue (BDIFF) | Les conclusions sur les causes portent sur 4 feux sur 10 | Publié avec la part connue ; objectif O3 |",
          "| 2024 : 29 feux seulement en Gironde (BDIFF) | Année sans doute incomplète | Signalée ; à confirmer par le SDIS 33 |",
          "| Nomenclature des surfaces changée en 2023 (BDIFF) | Comparaison des surfaces par type de végétation | Seule la surface parcourue totale est utilisée |",
          "| Un seul point météo par département (Open-Meteo) | Le vent local d'un feu n'est pas connu | Corrélations présentées comme telles |",
          "| Météo des forêts : 2 saisons comparables (2024-2025) | Seuil « élevé » jugé sur 5 jours | Règle « jours très secs » en complément |",
          "| Casernes : situation 2026 (BD TOPO) | Une caserne ouverte ou fermée entre 2006 et 2025 n'est pas vue | Liste figée au 8/12/2026 |",
          "| Pas de donnée 2010-2013 pour les interventions (DGSCGC) | Série d'activité incomplète | Années laissées vides |"]
    open(os.path.join(DOCS, "rapport-qualite.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")


def main():
    with connecter() as con:
        dep = lignage(con)
        dictionnaire(con, dep)
        er_gold(con)
        qualite(con)
    print("Écrits : docs/lignage.md, docs/dictionnaire-donnees.md, docs/rapport-qualite.md, erDiagram de docs/entrepot/04-modele-uml.md")


if __name__ == "__main__":
    main()
