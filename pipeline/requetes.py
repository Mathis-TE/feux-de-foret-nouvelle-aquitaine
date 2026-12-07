"""
Exécute les requêtes décisionnelles (sql/requetes_decisionnelles.sql) et les requêtes des questions
atomiques (sql/questions.sql) sur l'entrepôt PostgreSQL, et écrit les résultats dans
docs/resultats-requetes.md (fichier généré : ne pas le modifier à la main).

Usage (après pipeline/pipeline_medaillon.py) :
    python pipeline/requetes.py
"""
import os
import re
import sys
from datetime import datetime

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pipeline_medaillon import RACINE, SQL, connecter  # noqa: E402

SORTIE = os.path.join(RACINE, "docs", "resultats-requetes.md")


def blocs(fichier):
    """Découpe un fichier SQL en blocs « -- @ CODE | titre »."""
    with open(os.path.join(SQL, fichier), encoding="utf-8") as f:
        texte = f.read()
    for morceau in re.split(r"^-- @ ", texte, flags=re.M)[1:]:
        entete, corps = morceau.split("\n", 1)
        code, titre = [x.strip() for x in entete.split("|", 1)]
        yield code, titre, corps.strip()


def cellule(v):
    if v is None:
        return ""
    if isinstance(v, float):
        return f"{v:,.2f}".replace(",", " ")
    if isinstance(v, int):
        return f"{v:,}".replace(",", " ") if abs(v) >= 10000 else str(v)
    return str(v).replace("|", "/")


def tableau(colonnes, lignes):
    sortie = ["| " + " | ".join(colonnes) + " |", "|" + "---|" * len(colonnes)]
    sortie += ["| " + " | ".join(cellule(v) for v in l) + " |" for l in lignes]
    return "\n".join(sortie)


def main():
    md = ["# Résultats des requêtes de l'entrepôt", "",
          f"*Fichier généré par `pipeline/requetes.py` le {datetime.now():%d/%m/%Y à %H:%M}, "
          "à partir de l'entrepôt PostgreSQL. Ne pas modifier à la main : relancer le script.*", "",
          "Les réponses rédigées sont dans [reponses-questions.md](reponses-questions.md).", ""]
    with connecter() as con:
        for fichier, partie in (("requetes_decisionnelles.sql", "Requêtes décisionnelles"),
                                ("questions.sql", "Questions atomiques")):
            md += [f"## {partie}", ""]
            for code, titre, requete in blocs(fichier):
                cur = con.execute(requete)
                colonnes = [d.name for d in cur.description]
                md += [f"### {code} — {titre}", "", tableau(colonnes, cur.fetchall()), "",
                       f"<details><summary>Requête SQL</summary>\n\n```sql\n{requete}\n```\n</details>", ""]
                print(f"  {code:7s} ok")
    with open(SORTIE, "w", encoding="utf-8") as f:
        f.write("\n".join(md))
    print(f"Résultats écrits dans {os.path.relpath(SORTIE, RACINE)}")


if __name__ == "__main__":
    main()
