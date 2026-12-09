"""Génère les pages PBIR du rapport feux de forêt (dossier definition/pages)."""
import json, os, sys, hashlib

SORTIE = sys.argv[1]
VC = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/2.4.0/schema.json"
PAGE = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/2.1.0/schema.json"
PAGES_META = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.1.0/schema.json"

NOMS = {'bi kpi_options.Feux tombés un jour de renfort': 'Feux tombés un jour de renfort', 'bi kpi_options.Feux couverts sur le total': 'Feux couverts', 'bi kpi_options.Jours de renfort, communes prioritaires': 'Jours de renfort, 62 communes prioritaires', 'bi kpi_options.Jours de renfort, reste du département': 'Jours de renfort, reste du département', 'bi kpi_options.Jours de renfort sans aucun feu': 'Jours de renfort sans aucun feu', 'bi kpi_options.Couverture C': 'Part des feux couverts', 'bi jour_departement.Nombre de jours': 'Nombre de jours', 'bi jour_departement.Feux par jour': 'Feux par jour (moyenne)', 'bi feu.Taille du feu': 'Surface brûlée par le feu', "bi feu.Mois de l'année": 'Mois', 'bi commune.Départs pour 1 000 ha': 'Feux pour 10 km²', 'bi meteo_decile.Type de jour': 'Type de jour','bi feu.Origine': 'Origine du feu', 'bi feu.Cause du feu': 'Cause', 'bi feu.Part des feux (cause)': 'Part des feux', 'bi feu.Part de la surface (cause)': 'Part de la surface brûlée', 'bi feu.classe_taille': 'Surface brûlée par le feu', 'bi pluie_taille.pluie_7_jours': 'Pluie des 7 jours avant le feu', 'bi pluie_taille.Part des feux de plus de 1 ha': 'Feux de plus de 1 ha (%)','bi meteo_decile.variable': 'Variable météo', 'bi meteo_decile.decile': 'Groupe de jours (1 = le moins favorable au feu, 10 = le plus)', 'bi meteo_decile.Taux de jours avec feu': 'Jours avec au moins un feu (%)', 'bi meteo_correlation.variable': 'Variable météo', 'bi meteo_correlation.Force du lien': 'Force du lien (0 à 1)', 'bi meteo_correlation.sens': 'Sens du lien', 'bi meteo_regime.type_jour': 'Type de jour', 'bi meteo_regime.Part des jours': 'Part des jours', 'bi meteo_regime.Part des feux': 'Part des feux', 'bi concentration_zone.groupe': 'Communes', 'bi concentration_zone.Part de la surface': 'Part de la surface', 'bi concentration_zone.Part des feux de Gironde': 'Part des feux','bi kpi_options.libelle': 'Règle', 'bi kpi_options.saison': 'Été', 'bi kpi_options.Couverture C': 'Feux couverts (%)', 'bi kpi_options.P1 Part des départs en zone': 'Feux en communes prioritaires (%)', 'bi kpi_options.P2 Couverture en zone': 'Couverts, communes prioritaires (%)', 'bi kpi_options.P3 Couverture hors zone': 'Couverts ailleurs (%)', 'bi kpi_options.Jours-dispositif équivalents': 'Jours de renfort', 'bi kpi_options.Part des jours déclenchés sans départ': 'Jours de renfort sans feu (%)', 'bi kpi_options.Départs couverts par jour-dispositif': 'Feux par jour de renfort', 'bi kpi_seuil.seuil_libelle': 'Renfort dès le niveau', 'bi kpi_seuil.departement': 'Département', 'bi kpi_seuil.Couverture du seuil': 'Feux couverts (%)', 'bi feu.Départs': 'Nombre de feux', 'bi feu.Surface brûlée (ha)': 'Surface brûlée (ha)', 'bi feu.Part des départs en zone prioritaire': 'Feux en communes prioritaires (%)', 'bi feu.Part hors fenêtre de publication': 'Feux hors été (%)', 'bi feu.annee': 'Année', 'bi feu.mois': 'Mois', 'bi feu.niveau_libelle': 'Danger annoncé la veille', 'bi feu.commune_actuelle': 'Commune', 'bi commune.commune': 'Commune', 'bi commune.zone_prioritaire': 'Commune prioritaire', 'bi commune.Départs pour 1 000 ha': 'Feux pour 1 000 ha', 'bi commune.lat': 'Latitude', 'bi commune.lon': 'Longitude', 'bi jour_departement.niveau_libelle': 'Danger annoncé la veille', 'bi jour_departement.departement': 'Département', 'bi jour_departement.Part des jours avec départ': 'Jours avec au moins un feu (%)', 'bi sdis_activite.annee': 'Année', 'Sum(bi sdis_activite.nb_feux_vegetation)': 'Feux de végétation', 'bi sdis_finances.annee': 'Année', 'Avg(bi sdis_finances.montant_eur_par_hab)': '€ par habitant', 'bi commune.Commune prioritaire': 'Commune prioritaire', 'bi jour_departement.Feux par jour': 'Feux par jour'}

NOMS.update({"bi kpi_options.Couverture C": "Part des feux couverts", "bi commune.Départs pour 1 000 ha": "Feux pour 10 km²", "bi jour_departement.Feux par jour": "Feux par jour (moyenne)", "bi feu.Part des départs en zone prioritaire": "Part des feux dans les communes prioritaires", "bi meteo_regime.type_jour": "Type de jour", "bi meteo_regime.Part des jours": "Part des jours", "bi meteo_regime.Part des feux": "Part des feux"})

ORANGE, BLEU, GRIS = "#C0582F", "#2A78D6", "#6B6B6B"


def nid(*parts):
    return hashlib.md5("|".join(parts).encode()).hexdigest()[:20]


def lit(v):
    if isinstance(v, bool):
        return {"expr": {"Literal": {"Value": "true" if v else "false"}}}
    if isinstance(v, (int, float)):
        return {"expr": {"Literal": {"Value": f"{v}D"}}}
    return {"expr": {"Literal": {"Value": "'" + str(v).replace("'", "''") + "'"}}}


def couleur(c):
    return {"solid": {"color": lit(c)}}


def col(table, colonne):
    return {"Column": {"Expression": {"SourceRef": {"Entity": table}}, "Property": colonne}}


def mes(table, mesure):
    return {"Measure": {"Expression": {"SourceRef": {"Entity": table}}, "Property": mesure}}


def agg(table, colonne, fonction):          # 0 somme, 1 moyenne
    return {"Aggregation": {"Expression": col(table, colonne), "Function": fonction}}


def proj(champ, nom=None):
    if "Column" in champ:
        t, p = champ["Column"]["Expression"]["SourceRef"]["Entity"], champ["Column"]["Property"]
        ref = f"{t}.{p}"
    elif "Measure" in champ:
        t, p = champ["Measure"]["Expression"]["SourceRef"]["Entity"], champ["Measure"]["Property"]
        ref = f"{t}.{p}"
    else:
        c = champ["Aggregation"]["Expression"]["Column"]
        t, p = c["Expression"]["SourceRef"]["Entity"], c["Property"]
        f = {0: "Sum", 1: "Avg"}[champ["Aggregation"]["Function"]]
        ref = f"{f}({t}.{p})"
    nom = nom or NOMS.get(ref)
    d = {"field": champ, "queryRef": ref, "nativeQueryRef": nom or p}
    if nom:
        d["displayName"] = nom
    return d


def filtre_in(table, colonne, valeurs, nom):
    def v(x):
        return {"Literal": {"Value": f"{x}L" if isinstance(x, int) else "'" + x.replace("'", "''") + "'"}}
    return {
        "name": nom,
        "field": col(table, colonne),
        "type": "Categorical",
        "filter": {
            "Version": 2,
            "From": [{"Name": "t", "Entity": table, "Type": 0}],
            "Where": [{"Condition": {"In": {
                "Expressions": [{"Column": {"Expression": {"SourceRef": {"Source": "t"}}, "Property": colonne}}],
                "Values": [[v(x)] for x in valeurs]}}}],
        },
    }


def conteneur(titre, sous_titre=None):
    o = {"title": [{"properties": {"show": lit(True), "text": lit(titre), "fontSize": lit(12)}}]}
    if sous_titre:
        o["subTitle"] = [{"properties": {"show": lit(True), "text": lit(sous_titre)}}]
    else:
        o["subTitle"] = [{"properties": {"show": lit(False)}}]
    return o


class Page:
    def __init__(self, cle, nom):
        self.nom, self.id, self.visuels, self.filtres, self.z = nom, nid("page", cle), [], [], 0

    def visuel(self, cle, type_, x, y, w, h, roles=None, titre=None, sous_titre=None, filtres=None,
               objets=None, tri=None):
        self.z += 1
        v = {"visualType": type_}
        if roles:
            v["query"] = {"queryState": {r: {"projections": [proj(*c) if isinstance(c, tuple) else proj(c) for c in cs]}
                                         for r, cs in roles.items()}}
            if tri:
                champ, sens = tri
                v["query"]["sortDefinition"] = {"sort": [{"field": champ, "direction": sens}], "isDefaultSort": False}
        if objets:
            v["objects"] = objets
        if titre:
            v["visualContainerObjects"] = conteneur(titre, sous_titre)
        if type_ in ("tableEx", "pivotTable"):
            v.setdefault("visualContainerObjects", {})["visualHeader"] = [{"properties": {"show": {"expr": {"Literal": {"Value": "false"}}}}}]
            v["visualContainerObjects"]["actionButtonSection"] = [{"properties": {"show": {"expr": {"Literal": {"Value": "false"}}}}}]
        d = {"$schema": VC, "name": nid(self.id, cle),
             "position": {"x": x, "y": y, "z": self.z * 1000, "width": w, "height": h, "tabOrder": self.z * 1000},
             "visual": v}
        if filtres:
            d["filterConfig"] = {"filters": filtres}
        self.visuels.append(d)

    def texte(self, cle, x, y, w, h, lignes):
        paras = []
        for texte, taille, gras, coul in lignes:
            style = {"fontSize": f"{taille}pt", "color": coul}
            if gras:
                style["fontWeight"] = "bold"
            paras.append({"textRuns": [{"value": texte, "textStyle": style}]})
        self.visuel(cle, "textbox", x, y, w, h, objets={"general": [{"properties": {"paragraphs": paras}}]})

    def ecrire(self):
        dossier = os.path.join(SORTIE, self.id)
        os.makedirs(os.path.join(dossier, "visuals"), exist_ok=True)
        page = {"$schema": PAGE, "name": self.id, "displayName": self.nom, "displayOption": "FitToPage",
                "height": 720, "width": 1280}
        if self.filtres:
            page["filterConfig"] = {"filters": self.filtres}
        json.dump(page, open(os.path.join(dossier, "page.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
        for v in self.visuels:
            d = os.path.join(dossier, "visuals", v["name"])
            os.makedirs(d, exist_ok=True)
            json.dump(v, open(os.path.join(d, "visual.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)


KO, KS, FEU, COM, JD = "bi kpi_options", "bi kpi_seuil", "bi feu", "bi commune", "bi jour_departement"
G33 = lambda t, n: filtre_in(t, "code_dep", ["33"], n)


def entete(p, titre, question, note):
    p.texte("titre", 20, 6, 1240, 78, [(titre, 18, True, ORANGE), (question, 10, False, GRIS)])
    p.texte("note", 20, 672, 1240, 46, [(note, 8, False, GRIS)])


def carte_mesure(p, cle, x, y, w, h, mesure, titre, filtres=None):
    p.visuel(cle, "card", x, y, w, h, roles={"Values": [mesure]}, titre=titre, filtres=filtres,
             objets={"categoryLabels": [{"properties": {"show": lit(False)}}], "labels": [{"properties": {"labelDisplayUnits": lit(1)}}]})


ETE = lambda t, n: filtre_in(t, "annee", [2024, 2025], n)
NIVEAUX = ["Faible", "Modéré", "Élevé", "Très élevé"]
CARTE = {"mapControls": [{"properties": {"autoZoom": lit(False), "zoom": lit(6.6),
                                         "centerLatitude": lit(44.83), "centerLongitude": lit(-0.62)}}]}


MD, MR, PT = "bi meteo_decile", "bi meteo_regime", "bi pluie_taille"
LAB = {"labels": [{"properties": {"show": lit(True), "labelDisplayUnits": lit(1)}}], "valueAxis": [{"properties": {"labelDisplayUnits": lit(1)}}]}
def lab(c):
    return {"labels": [{"properties": {"show": lit(True), "labelDisplayUnits": lit(1)}}], "valueAxis": [{"properties": {"labelDisplayUnits": lit(1)}}], "dataPoint": [{"properties": {"fill": couleur(c)}}]}
AN = {"categoryAxis": [{"properties": {"axisType": lit("Scalar"), "start": lit(2005.5), "end": lit(2025.5)}}]}
pages = []

