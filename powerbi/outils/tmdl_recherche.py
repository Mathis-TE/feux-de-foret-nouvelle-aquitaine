"""Tables TMDL des questions de recherche et des objectifs SMART (sql/recherche.sql, sql/kpi_bruit.sql),
et colonne « objectif » de bi reco_action (sql/recommandations.sql).
Usage : python tmdl_recherche.py "<dossier SemanticModel/definition>" """
import os, sys, uuid, re
DEF = sys.argv[1]
NS = uuid.UUID("6f1c2b1e-0000-4000-8000-000000000002")
def tag(*p): return str(uuid.uuid5(NS, "|".join(p)))
PCT = '0.0" %"'
TRI = ("ordre", "ordre_variable", "rang", "annee")
TABLES = {
 "objectif": [("rang","int64","0",None),("code","string",None,"rang"),("objectif","string",None,"rang"),("question","string",None,None),
              ("indicateur","string",None,None),("situation_reference","string",None,None),("valeur_reference","double","#,0.0#",None),
              ("cible","double","#,0.0#",None),("unite","string",None,None),("echeance","string",None,None),
              ("formulation","string",None,None),("sources","string",None,None)],
 "qr_taille_departement": [("code_dep","string",None,None),("departement","string",None,None),("nb_feux","int64","#,0",None),
              ("part_feux_10ha_pct","double",PCT,None),("part_feux_10ha_sans_2022_pct","double",PCT,None),
              ("surface_mediane_ha","double","0.00",None),("surface_totale_ha","double","#,0",None)],
 "qr_taille_meteo": [("variable","string",None,"ordre_variable"),("ordre_variable","int64","0",None),("ordre","int64","0",None),
              ("classe","string",None,"ordre"),("nb_feux","int64","#,0",None),("part_feux_10ha_pct","double",PCT,None)],
 "qr_causes_periode": [("ordre","int64","0",None),("periode","string",None,"ordre"),("nb_feux","int64","#,0",None),
              ("cause_connue_pct","double",PCT,None),("accident_imprudence_pct_connues","double",PCT,None),
              ("malveillance_pct_connues","double",PCT,None),("naturelle_pct_connues","double",PCT,None)],
 "qr_distance_caserne": [("ordre","int64","0",None),("distance_caserne","string",None,"ordre"),("nb_communes","int64","#,0",None),
              ("nb_feux","int64","#,0",None),("part_feux_1ha_pct","double",PCT,None),("part_feux_10ha_pct","double",PCT,None),
              ("part_feux_10ha_sans_2022_pct","double",PCT,None)],
 "qr_jours_secs_annee": [("annee","int64","0",None),("jours_tres_secs","int64","0",None),("nb_feux","int64","#,0",None)],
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
# colonne objectif de bi reco_action
ra = os.path.join(DEF, "tables", "bi reco_action.tmdl")
txt = open(ra, encoding="utf-8").read().replace("\r\n", "\n")
if "\tcolumn objectif\n" not in txt:
    bloc = ("\tcolumn objectif\n\t\tdataType: string\n\t\tlineageTag: " + tag("bi reco_action", "objectif") +
            "\n\t\tsummarizeBy: none\n\t\tsourceColumn: objectif\n\n\t\tannotation SummarizationSetBy = Automatic\n\n")
    txt = txt.replace("\tpartition 'bi reco_action'", bloc + "\tpartition 'bi reco_action'", 1)
    with open(ra, "w", encoding="utf-8", newline="\r\n") as f:
        f.write(txt)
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
print("tables :", noms, "; colonne objectif ajoutée à bi reco_action")
