"""Ordre des pages du rapport : constats, questions de recherche, objectifs SMART, puis recommandations.
Renumérote les noms des pages, ajoute les sources en bas des pages 1, 2 et « Que faire ? »,
et la colonne « Objectif SMART » au tableau des actions. Idempotent.
Usage : python powerbi/outils/renumeroter.py "<dossier definition/pages>" """
import json, os, sys, glob, re
D = sys.argv[1]
ORDRE = ["Quand renforcer", "Où renforcer", "Le danger annoncé", "Contexte", "Météo et feux", "Causes",
         "Quand le risque explose", "Les constats en chiffres", "Questions de recherche", "Objectifs SMART",
         "Que faire", "Ce que visent les actions", "Débroussaillement", "Comparer les territoires"]
meta_f = os.path.join(D, "pages.json")
meta = json.load(open(meta_f, encoding="utf-8"))
pages = {}
for pid in meta["pageOrder"]:
    f = os.path.join(D, pid, "page.json")
    pages[pid] = (f, json.load(open(f, encoding="utf-8")))
def rang(pid):
    nom = pages[pid][1]["displayName"]
    for i, k in enumerate(ORDRE):
        if k in nom:
            return i
    print("page non reconnue, laissée à la fin :", nom)
    return 99
nouvel = sorted(meta["pageOrder"], key=lambda pid: (rang(pid), meta["pageOrder"].index(pid)))
for n, pid in enumerate(nouvel, 1):
    f, pg = pages[pid]
    pg["displayName"] = f"{n} · " + re.sub(r"^\d+ · ", "", pg["displayName"])
    json.dump(pg, open(f, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
meta["pageOrder"] = nouvel
meta["activePageName"] = nouvel[0]
json.dump(meta, open(meta_f, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("ordre :", [pages[p][1]["displayName"] for p in nouvel])

def page(mot):
    return next(pid for pid in nouvel if mot in pages[pid][1]["displayName"])

def note(pid):
    for f in glob.glob(os.path.join(D, pid, "visuals", "*", "visual.json")):
        v = json.load(open(f, encoding="utf-8"))
        if v["visual"]["visualType"] == "textbox" and v["position"]["y"] >= 660:
            return f, v
    return None, None

def corriger_note(pid, remplacements, ajout, marque):
    f, v = note(pid)
    if not f:
        print("note introuvable :", pages[pid][1]["displayName"]); return
    run = v["visual"]["objects"]["general"][0]["properties"]["paragraphs"][0]["textRuns"][0]
    t = run["value"]
    if marque in t:
        return
    for a, b in remplacements:
        t = t.replace(a, b)
    if ajout and ajout not in t:
        t = t.rstrip() + " " + ajout
    run["value"] = t
    json.dump(v, open(f, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("note corrigée :", pages[pid][1]["displayName"])

corriger_note(page("Quand renforcer"),
    [("Sources : feux BDIFF, danger annoncé Météo des forêts (Météo-France).",
      "Sources : feux BDIFF (bdiff.agriculture.gouv.fr, 2006-2025) ; danger annoncé : Météo des forêts, Météo-France (data.gouv.fr, étés 2024-2025).")],
    None, "bdiff.agriculture.gouv.fr")
corriger_note(page("Où renforcer"), [],
    "Sources : feux BDIFF (bdiff.agriculture.gouv.fr, 2006-2025) ; surface des communes geo.api.gouv.fr ; communes fusionnées : COG INSEE 2026.",
    "bdiff.agriculture.gouv.fr")
corriger_note(page("Que faire"), [("page 8.", "page 13.")],
    "Sources : feux BDIFF 2006-2025 ; danger Météo-France (étés 2024-2025) ; météo Open-Meteo (ERA5) ; population geo.api.gouv.fr ; casernes BD TOPO (IGN). "
    "Chaque action sert un objectif SMART (page 10).", "(page 10)")

# Titre et tableau de « Que faire ? » : 10 actions, colonne Objectif SMART
pid = page("Que faire")
for f in glob.glob(os.path.join(D, pid, "visuals", "*", "visual.json")):
    v = json.load(open(f, encoding="utf-8")); s0 = json.dumps(v, ensure_ascii=False)
    vis = v["visual"]
    if vis["visualType"] == "textbox":
        r = vis["objects"]["general"][0]["properties"]["paragraphs"][0]["textRuns"][0]
        r["value"] = r["value"].replace("8 actions pour le SDIS 33", "10 actions pour le SDIS 33, chacune liée à un objectif SMART")
    if vis["visualType"] == "tableEx" and "bi reco_action" in s0:
        pr = vis["query"]["queryState"]["Values"]["projections"]
        if not any(x["queryRef"] == "bi reco_action.objectif" for x in pr):
            pr.insert(0, {"field": {"Column": {"Expression": {"SourceRef": {"Entity": "bi reco_action"}}, "Property": "objectif"}},
                          "queryRef": "bi reco_action.objectif", "nativeQueryRef": "Objectif SMART", "displayName": "Objectif SMART"})
    if json.dumps(v, ensure_ascii=False) != s0:
        json.dump(v, open(f, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
        print("visuel mis à jour :", f)
