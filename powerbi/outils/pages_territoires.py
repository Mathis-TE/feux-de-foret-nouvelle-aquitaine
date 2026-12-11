"""Page « Comparer les territoires » du rapport : la Gironde face aux autres départements de Nouvelle-Aquitaine
et de France (vues bi.territoire_departement, territoire_france, territoire_annee, sql/territoires.sql).
Usage : python powerbi/outils/pages_territoires.py "<dossier definition/pages>"
Ajoute ou remplace la page, sans toucher aux autres ; renumeroter.py fixe ensuite l'ordre."""
import os, sys
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "head.py"), encoding="utf-8").read())
GRIS_CLAIR = "#BDBDBD"
TD, TF, TA = "bi territoire_departement", "bi territoire_france", "bi territoire_annee"


def s(t, c):
    return agg(t, c, 0)


def series(table, colonne, couleurs):
    return [{"properties": {"fill": couleur(c)},
             "selector": {"data": [{"scopeId": {"Comparison": {"ComparisonKind": 0, "Left": col(table, colonne),
                                                               "Right": {"Literal": {"Value": "'" + v.replace("'", "''") + "'"}}}}}]}}
            for v, c in couleurs.items()]


TABLEAU = {"total": [{"properties": {"totals": lit(False)}}],
           "columnHeaders": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}],
           "values": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}]}
LEGENDE = {"legend": [{"properties": {"show": lit(True), "position": lit("Top")}}]}
ETIQ = {"labels": [{"properties": {"show": lit(True)}}]}

p = Page("territoires", "14 · Comparer les territoires")
entete(p, "La Gironde a 3 fois plus de feux par km² que la région ; en hectares brûlés, elle est 1re de France avec 2022 et 8e sans",
       "Comment la Gironde se situe-t-elle face aux 11 autres départements de Nouvelle-Aquitaine et aux départements les plus touchés de France ?",
       "Années 2006-2025. Sources : feux BDIFF (bdiff.agriculture.gouv.fr) ; surface et population des communes geo.api.gouv.fr ; "
       "humidité de l'air Open-Meteo (réanalyse ERA5) ; dépenses des SDIS : OFGL, comptes 2025. Jour très sec : humidité minimale de l'air sous 35 %. "
       "81 % des hectares brûlés en Gironde depuis 2006 datent de 2022. Outre-mer exclu : ses départements sont confondus dans nos données (anomalie connue).")
p.visuel("na", "barChart", 20, 92, 406, 282,
         roles={"Category": [(col(TD, "departement"), "Département")],
                "Y": [(s(TD, "feux_par_an_pour_100_km2"), "Feux par an pour 100 km²")],
                "Series": [(col(TD, "groupe"), "Groupe")]},
         titre="Feux par an pour 100 km² : 1,7 en Gironde, 0,5 dans la région",
         sous_titre="12 départements de Nouvelle-Aquitaine, 2006-2025",
         tri=(s(TD, "feux_par_an_pour_100_km2"), "Descending"),
         filtres=[filtre_in(TD, "groupe", ["Gironde", "Autre département"], "f_dep")],
         objets={**ETIQ, "legend": [{"properties": {"show": lit(False)}}],
                 "dataPoint": series(TD, "groupe", {"Gironde": ORANGE, "Autre département": GRIS_CLAIR})})
p.visuel("france", "clusteredBarChart", 436, 92, 406, 282,
         roles={"Category": [(col(TF, "departement"), "Département")],
                "Y": [(s(TF, "hectares_par_an"), "Hectares par an, 2006-2025"),
                      (s(TF, "hectares_par_an_sans_2022"), "Hectares par an, sans 2022")]},
         titre="Hectares brûlés par an : 1re de France avec 2022, 8e sans",
         sous_titre="Les 10 départements de France métropolitaine qui brûlent le plus hors 2022",
         tri=(s(TF, "hectares_par_an_sans_2022"), "Descending"),
         filtres=[filtre_in(TF, "rang_sans_2022", list(range(1, 11)), "f_top")],
         objets={**ETIQ, **LEGENDE,
                 "dataPoint": [{"properties": {"fill": couleur(ORANGE)}, "selector": {"metadata": f"Sum({TF}.hectares_par_an)"}},
                               {"properties": {"fill": couleur(BLEU)}, "selector": {"metadata": f"Sum({TF}.hectares_par_an_sans_2022)"}}]})
p.visuel("annees", "lineChart", 852, 92, 408, 282,
         roles={"Category": [(col(TA, "annee"), "Année")], "Y": [(s(TA, "feux"), "Feux")],
                "Series": [(col(TA, "territoire"), "Territoire")]},
         titre="La Gironde a autant de feux que les 10 autres départements de la région hors Landes",
         sous_titre="Nombre de feux par an : 3 555 en Gironde contre 3 487 sur 20 ans",
         tri=(col(TA, "annee"), "Ascending"),
         objets={**LEGENDE, **AN,
                 "dataPoint": series(TA, "territoire", {"Gironde": ORANGE, "Landes": BLEU,
                                                        "Autres départements de la région": GRIS_CLAIR})})
p.visuel("tableau", "tableEx", 20, 384, 1240, 282,
         roles={"Values": [(col(TD, "departement"), "Département"), (s(TD, "feux_par_an"), "Feux par an"),
                           (s(TD, "hectares_par_an"), "Hectares brûlés par an"),
                           (s(TD, "feux_par_an_pour_100_km2"), "Feux par an pour 100 km²"),
                           (s(TD, "hectares_par_an_pour_100_km2"), "Hectares par an pour 100 km²"),
                           (s(TD, "hectares_de_2022_pct"), "Part des hectares brûlés en 2022"),
                           (s(TD, "feux_1ha_ou_plus_pct"), "Feux de 1 ha ou plus"),
                           (s(TD, "cause_connue_pct"), "Feux à cause connue"),
                           (s(TD, "jours_tres_secs_par_an"), "Jours très secs par an"),
                           (s(TD, "feux_jours_tres_secs_pct"), "Feux partis un jour très sec"),
                           (s(TD, "hectares_jours_tres_secs_pct"), "Hectares brûlés un jour très sec"),
                           (s(TD, "depenses_sdis_eur_par_hab"), "Dépenses du SDIS, € par habitant (2025)")]},
         titre="Les 12 départements de Nouvelle-Aquitaine, chiffre par chiffre",
         sous_titre="Les jours très secs portent 92 % des hectares brûlés en Gironde, 81 % dans la région",
         tri=(s(TD, "hectares_par_an"), "Descending"), objets=TABLEAU)

p.ecrire()
meta_f = os.path.join(SORTIE, "pages.json")
meta = json.load(open(meta_f, encoding="utf-8"))
if p.id not in meta["pageOrder"]:
    meta["pageOrder"].append(p.id)
with open(meta_f, "w", encoding="utf-8") as f:
    json.dump(meta, f, ensure_ascii=False, indent=2)
print("page :", p.id, p.nom, len(p.visuels))
