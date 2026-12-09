"""Tables TMDL des vues de l'audit (bi.reco_jour_risque, reco_risque_meteo, reco_plafond, reco_comparaison, reco_cible).
Usage : python tmdl_audit.py <dossier SemanticModel/definition>"""
import os, sys, uuid, re
DEF = sys.argv[1]
NS = uuid.UUID("6f1c2b1e-0000-4000-8000-000000000001")
def tag(*p): return str(uuid.uuid5(NS, "|".join(p)))
PCT = '0.0" %"'
TRI = ("ordre", "ordre_variable")
TABLES = {
 "reco_jour_risque": [("type_jour","string",None,"ordre"),("ordre","int64","0",None),("jours_par_an","double","0",None),
                      ("part_des_jours_pct","double",PCT,None),("part_des_feux_pct","double",PCT,None),
                      ("part_des_hectares_pct","double",PCT,None),("jours_avec_feu_pct","double",PCT,None)],
 "reco_risque_meteo": [("variable","string",None,"ordre_variable"),("ordre_variable","int64","0",None),("ordre","int64","0",None),
                       ("classe","string",None,"ordre"),("nb_jours","int64","#,0",None),("jours_avec_feu_pct","double",PCT,None),
                       ("feux_par_jour","double","0.00",None)],
 "reco_plafond": [("ordre","int64","0",None),("libelle","string",None,"ordre"),("surface_evitee_pct","double",PCT,None),
                  ("feux_concernes_pct","double",PCT,None)],
 "reco_comparaison": [("ordre","int64","0",None),("comparaison","string",None,"ordre"),("mesure","string",None,None),
                      ("valeur_a","double","#,0.0#",None),("valeur_b","double","#,0.0#",None),("unite","string",None,None),
                      ("a_retenir","string",None,None),("statut","string",None,None)],
 "reco_cible": [("ordre","int64","0",None),("action","string",None,"ordre"),("cible","string",None,None),
                ("part_des_feux_pct","double",PCT,None),("part_des_hectares_pct","double",PCT,None),
                ("feux_par_an","double","#,0",None),("hectares_par_an","double","#,0",None)],
}
noms = []
for t, cols in TABLES.items():
    nom = f"bi {t}"; noms.append(nom)
    L = [f"table '{nom}'", f"\tlineageTag: {tag(nom)}", ""]
    for c, typ, fmt, tri in cols:
        L.append(f"\tcolumn {c}")
        L.append(f"\t\tdataType: {typ}")
        if fmt: L.append(f"\t\tformatString: {fmt}")
        L.append(f"\t\tlineageTag: {tag(nom, c)}")
        L.append(f"\t\tsummarizeBy: {'sum' if typ != 'string' and c not in TRI else 'none'}")
        L.append(f"\t\tsourceColumn: {c}")
        if tri: L.append(f"\t\tsortByColumn: {tri}")
        L += ["", "\t\tannotation SummarizationSetBy = Automatic", ""]
    L += [f"\tpartition '{nom}' = m", "\t\tmode: import", "\t\tsource =", "\t\t\t\tlet",
          '\t\t\t\t    Source = PostgreSQL.Database("localhost:5433", "feux"),',
          f'\t\t\t\t    bi_{t} = Source{{[Schema="bi",Item="{t}"]}}[Data]', "\t\t\t\tin", f"\t\t\t\t    bi_{t}", "",
          "\tannotation PBI_ResultType = Table", ""]
    with open(os.path.join(DEF, "tables", f"{nom}.tmdl"), "w", encoding="utf-8", newline="\r\n") as f:
        f.write("\n".join(L))
ancien = os.path.join(DEF, "tables", "bi reco_scenario.tmdl")
if os.path.exists(ancien):
    os.remove(ancien)
m = os.path.join(DEF, "model.tmdl")
txt = open(m, encoding="utf-8").read().replace("\r\n", "\n")
txt = txt.replace("ref table 'bi reco_scenario'\n", "").replace(',"bi reco_scenario"', "")
for n in noms:
    if f"ref table '{n}'" not in txt:
        txt = txt.replace("\nref cultureInfo", f"\nref table '{n}'\nref cultureInfo", 1)
mo = re.search(r'annotation PBI_QueryOrder = \[(.*)\]', txt)
if mo:
    q = mo.group(1)
    for n in noms:
        if f'"{n}"' not in q: q += f',"{n}"'
    txt = txt[:mo.start(1)] + q + txt[mo.end(1):]
with open(m, "w", encoding="utf-8", newline="\r\n") as f:
    f.write(txt)
print("tables :", noms)
