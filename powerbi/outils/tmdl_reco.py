"""Écrit les tables TMDL des vues bi.reco_* et met à jour model.tmdl. Usage : python tmdl_reco.py <dossier SemanticModel/definition>"""
import os, sys, uuid, re
DEF = sys.argv[1]
NS = uuid.UUID("6f1c2b1e-0000-4000-8000-000000000001")
def tag(*p): return str(uuid.uuid5(NS, "|".join(p)))
PCT = '0.0" %"'
TABLES = {
 "reco_action": [("ordre","int64","0",None),("action","string",None,"ordre"),("ce_que_montrent_les_donnees","string",None,None),
                 ("part_des_feux_pct","double",PCT,None),("cout","string",None,"cout_ordre"),("cout_ordre","int64","0",None),("quand","string",None,None),("page","int64","0",None)],
 "reco_heure": [("heure","int64","0",None),("heure_libelle","string",None,"heure"),("creneau","string",None,None),("nb_feux","int64","#,0",None)],
 "reco_mois": [("mois","int64","0",None),("mois_libelle","string",None,"mois"),("periode","string",None,None),("nb_feux","int64","#,0",None)],
 "reco_interface": [("classe_densite","int64","0",None),("type_commune","string",None,"classe_densite"),("nb_communes","int64","#,0",None),("nb_feux","int64","#,0",None),
                    ("feux_pour_10_km2","double","0.00",None),("ha_brules_par_feu","double","0.0",None),("part_des_feux_pct","double",PCT,None)],
 "reco_littoral": [("groupe","string",None,None),("saison","string",None,"ordre_saison"),("ordre_saison","int64","0",None),("nb_feux","int64","#,0",None),("feux_par_mois_100_km2","double","0.00",None)],
 "reco_cout_annee": [("annee","int64","0",None),("hectares_brules","double","#,0",None),("reboisement_bas_meur","double","#,0.0",None),("reboisement_haut_meur","double","#,0.0",None),("depenses_sdis_meur","double","#,0.0",None)],
 "reco_cout_reference": [("ordre","int64","0",None),("poste","string",None,"ordre"),("valeur","double","#,0",None),("unite","string",None,None),("source","string",None,None)],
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
        L.append(f"\t\tsummarizeBy: {'sum' if typ != 'string' and c not in ('ordre','heure','mois','classe_densite','ordre_saison','annee','page','cout_ordre') else 'none'}")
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
txt = open(m, encoding="utf-8").read()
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
