"""Segments de dates au jour près (demande de Mathis, 11/12/2026).
Usage : python powerbi/outils/segments_dates.py "powerbi"
- Modèle : table calculée Calendrier (une ligne par jour, marquée comme table de dates) reliée à
  'bi feu'[date], 'bi jour_departement'[date] et 'bi detection'[date] (1 → plusieurs, filtre simple).
- Rapport : un segment « plage de dates » sur Calendrier[Date], synchronisé (groupe « Dates »), sur les pages
  2 Où renforcer ?, 3 Le danger annoncé, 4 Contexte, 6 Causes et taille. Sur la page 2 il remplace le segment
  « Choisir les années ». Sur les pages 3, 4 et 6 le titre de la page est rétréci pour lui faire de la place.
Les autres pages lisent des vues déjà agrégées (par année, mois, classe ou période) : une date ne peut pas les filtrer.
Rejouable : ne duplique rien. À lancer Power BI fermé, puis ouvrir le .pbip et cliquer sur Actualiser."""
import json, os, re, sys, uuid

RACINE = sys.argv[1] if len(sys.argv) > 1 else "powerbi"
SM = os.path.join(RACINE, "feux de forêt.SemanticModel", "definition")
PAGES = os.path.join(RACINE, "feux de forêt.Report", "definition", "pages")
NS = uuid.UUID("6f1c2b1e-0000-4000-8000-0000000000da")


def tag(*p):
    return str(uuid.uuid5(NS, "|".join(p)))


def lire(chemin):
    with open(chemin, encoding="utf-8-sig", newline="") as f:
        return f.read()


def ecrire(chemin, texte, crlf):
    texte = texte.replace("\r\n", "\n")
    if crlf:
        texte = texte.replace("\n", "\r\n")
    with open(chemin, "w", encoding="utf-8", newline="") as f:
        f.write(texte)


# ---------- 1. Table Calendrier ----------
DEBUT = "MINX({MIN('bi feu'[date]), MIN('bi jour_departement'[date]), MIN('bi detection'[date])}, [Value])"
FIN = "MAXX({MAX('bi feu'[date]), MAX('bi jour_departement'[date]), MAX('bi detection'[date])}, [Value])"
COLONNES = [  # nom, expression (None = colonne de la table calculée), type, format, tri
    ("Date", None, "dateTime", "dd/mm/yyyy", None),
    ("Année", "YEAR([Date])", "int64", "0", None),
    ("N° mois", "MONTH([Date])", "int64", "0", None),
    ("Mois", 'FORMAT([Date], "mmmm")', "string", None, "N° mois"),
    ("Jour", "DAY([Date])", "int64", "0", None),
]


def q(nom):
    return f"'{nom}'" if re.search(r"[^A-Za-z0-9_]", nom) else nom


L = ["table Calendrier", f"\tlineageTag: {tag('Calendrier')}", "\tdataCategory: Time", ""]
for nom, expr, typ, fmt, tri in COLONNES:
    L.append(f"\tcolumn {q(nom)}" + (f" = {expr}" if expr else ""))
    L.append(f"\t\tdataType: {typ}")
    if nom == "Date":
        L.append("\t\tisKey")
    if fmt:
        L.append(f"\t\tformatString: {fmt}")
    L.append(f"\t\tlineageTag: {tag('Calendrier', nom)}")
    L.append("\t\tsummarizeBy: none")
    if expr is None:
        L += ["\t\tisNameInferred", f"\t\tsourceColumn: [{nom}]"]
    if tri:
        L.append(f"\t\tsortByColumn: {q(tri)}")
    L += ["", "\t\tannotation SummarizationSetBy = User", ""]
    if nom == "Date":
        L.insert(len(L) - 1, "\t\tannotation UnderlyingDateTimeDataType = Date")
        L.insert(len(L) - 1, "")
L += ["\tpartition Calendrier = calculated", "\t\tmode: import",
      f"\t\tsource = CALENDAR({DEBUT}, {FIN})", ""]
ecrire(os.path.join(SM, "tables", "Calendrier.tmdl"), "\n".join(L), crlf=False)

# model.tmdl : référence de la table
m = os.path.join(SM, "model.tmdl")
txt = lire(m)
crlf = "\r\n" in txt
txt = txt.replace("\r\n", "\n")
if "ref table Calendrier\n" not in txt:
    txt = txt.replace("\nref cultureInfo", "\nref table Calendrier\n\nref cultureInfo", 1) \
        if "\n\nref cultureInfo" not in txt else txt.replace("\n\nref cultureInfo", "\nref table Calendrier\n\nref cultureInfo", 1)
ecrire(m, txt, crlf)

# relationships.tmdl : Calendrier[Date] (1) → faits (plusieurs)
r = os.path.join(SM, "relationships.tmdl")
txt = lire(r)
crlf = "\r\n" in txt
txt = txt.replace("\r\n", "\n").rstrip("\n") + "\n"
for t in ("bi feu", "bi jour_departement", "bi detection"):
    if f"toColumn: Calendrier.Date" in txt and f"fromColumn: '{t}'.date\n\ttoColumn: Calendrier.Date" in txt:
        continue
    txt += f"\nrelationship {tag('relation', t)}\n\tfromColumn: '{t}'.date\n\ttoColumn: Calendrier.Date\n"
ecrire(r, txt, crlf)

# ---------- 2. Segments sur les pages ----------
def lit(v):
    return {"expr": {"Literal": {"Value": v}}}


def segment(nom, x, y, w, h, z):
    return {
        "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/2.4.0/schema.json",
        "name": nom,
        "position": {"x": x, "y": y, "z": z, "height": h, "width": w, "tabOrder": z},
        "visual": {
            "visualType": "slicer",
            "query": {"queryState": {"Values": {"projections": [{
                "field": {"Column": {"Expression": {"SourceRef": {"Entity": "Calendrier"}}, "Property": "Date"}},
                "queryRef": "Calendrier.Date", "nativeQueryRef": "Date", "active": True, "displayName": "Date"}]}}},
            "objects": {"data": [{"properties": {"mode": lit("'Between'")}}]},
            "visualContainerObjects": {
                "title": [{"properties": {"show": lit("true"), "text": lit("'Période (au jour près)'"), "fontSize": lit("12D")}}],
                "subTitle": [{"properties": {"show": lit("false")}}]},
            "syncGroup": {"groupName": "Dates", "fieldChanges": True, "filterChanges": True},
        },
    }


def ecrire_json(chemin, d):
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    with open(chemin, "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, ensure_ascii=False, indent=2)


def titre_retreci(page, largeur=930):
    """Rétrécit la zone de titre (textbox en haut, pleine largeur) pour laisser la place au segment."""
    for v in os.listdir(os.path.join(PAGES, page, "visuals")):
        c = os.path.join(PAGES, page, "visuals", v, "visual.json")
        d = json.loads(lire(c))
        pos = d["position"]
        if d.get("visual", {}).get("visualType") == "textbox" and pos["y"] < 20 and pos["width"] > largeur:
            pos["width"] = largeur
            ecrire_json(c, d)


# Page 2 : le segment « Choisir les années » devient le segment de dates (même place, même nom de visuel)
ecrire_json(os.path.join(PAGES, "a4f141a761c3adcaf54a", "visuals", "dd13b58c681497b8e8e4", "visual.json"),
            segment("dd13b58c681497b8e8e4", 20, 92, 300, 88, 3000))
# Pages 3, 4, 6 : segment en haut à droite
for page in ("86ff3f258b26d862f544", "f33e20ac482ca933e33e", "811728f8dc6d571eaa92"):
    titre_retreci(page)
    nom = uuid.uuid5(NS, "segment-dates|" + page).hex[:20]
    ecrire_json(os.path.join(PAGES, page, "visuals", nom, "visual.json"), segment(nom, 960, 6, 300, 80, 9000))
print("Calendrier, 3 relations et 4 segments de dates écrits.")
