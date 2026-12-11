"""Tables TMDL des vues de comparaison des territoires (bi.territoire_departement, territoire_france, territoire_annee).
Usage : python powerbi/outils/tmdl_territoires.py "<dossier SemanticModel/definition>" """
import os, sys, uuid, re
DEF = sys.argv[1]
NS = uuid.UUID("6f1c2b1e-0000-4000-8000-000000000001")
def tag(*p): return str(uuid.uuid5(NS, "|".join(p)))
PCT = '0.0" %"'
TRI = ("rang", "rang_sans_2022", "annee")
TABLES = {
 "territoire_departement": [("code_dep","string",None,None),("departement","string",None,None),("est_gironde","boolean",None,None),
    ("groupe","string",None,None),("surface_km2","double","#,0",None),("feux_par_an","double","#,0.0",None),
    ("hectares_par_an","double","#,0",None),("feux_par_an_pour_100_km2","double","0.00",None),
    ("hectares_par_an_pour_100_km2","double","#,0.0",None),("feux_1ha_ou_plus_pct","double",PCT,None),
    ("hectares_de_2022_pct","double",PCT,None),("cause_connue_pct","double",PCT,None),
    ("jours_tres_secs_par_an","double","0.0",None),("feux_jours_tres_secs_pct","double",PCT,None),
    ("hectares_jours_tres_secs_pct","double",PCT,None),("depenses_sdis_eur_par_hab","double","#,0",None),("periode","string",None,None)],
 "territoire_france": [("rang","int64","0",None),("code_dep","string",None,None),("departement","string",None,None),
    ("groupe","string",None,None),("feux_par_an","double","#,0.0",None),("hectares_par_an","double","#,0",None),
    ("part_des_hectares_france_pct","double",PCT,None),("hectares_par_an_sans_2022","double","#,0",None),
    ("rang_sans_2022","int64","0",None),("hectares_de_2022_pct","double",PCT,None),("periode","string",None,None)],
 "territoire_annee": [("annee","int64","0",None),("territoire","string",None,None),("feux","int64","#,0",None),
    ("hectares","double","#,0",None)],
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
        L.append(f"\t\tsummarizeBy: {'sum' if typ not in ('string', 'boolean') and c not in TRI else 'none'}")
        L.append(f"\t\tsourceColumn: {c}")
        if tri: L.append(f"\t\tsortByColumn: {tri}")
        L += ["", "\t\tannotation SummarizationSetBy = Automatic", ""]
    L += [f"\tpartition '{nom}' = m", "\t\tmode: import", "\t\tsource =", "\t\t\t\tlet",
          '\t\t\t\t    Source = PostgreSQL.Database("localhost:5433", "feux"),',
          f'\t\t\t\t    bi_{t} = Source{{[Schema="bi",Item="{t}"]}}[Data]', "\t\t\t\tin", f"\t\t\t\t    bi_{t}", "",
          "\tannotation PBI_ResultType = Table", ""]
    with open(os.path.join(DEF, "tables", f"{nom}.tmdl"), "w", encoding="utf-8", newline="\r\n") as f:
        f.write("\n".join(L))
m = os.path.join(DEF, "model.tmdl")
txt = open(m, encoding="utf-8").read().replace("\r\n", "\n")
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
