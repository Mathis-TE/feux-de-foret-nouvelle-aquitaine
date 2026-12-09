"""Pages 7 et 8 du rapport : recommandations chiffrées (vues bi.reco_*).
Usage : python powerbi/outils/pages_reco.py "<dossier definition/pages>"
Ajoute ou remplace les deux pages, sans toucher aux pages 1 à 6."""
import os, sys
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "head.py"), encoding="utf-8").read())
VERT, ROUGE_CLAIR, GRIS_CLAIR = "#3B8A5A", "#E8A07F", "#BDBDBD"
RA, RH, RM, RI, RL, RC, RR = ("bi reco_action", "bi reco_heure", "bi reco_mois", "bi reco_interface",
                              "bi reco_littoral", "bi reco_cout_annee", "bi reco_cout_reference")


def s(t, c):                      # somme d'une colonne
    return agg(t, c, 0)


def couleurs_series(table, colonne, couleurs):
    """Couleur fixe pour chaque valeur d'une série (légende)."""
    return [{"properties": {"fill": couleur(c)},
             "selector": {"data": [{"scopeId": {"Comparison": {"ComparisonKind": 0, "Left": col(table, colonne),
                                                               "Right": {"Literal": {"Value": "'" + v.replace("'", "''") + "'"}}}}}]}}
            for v, c in couleurs.items()]


def entete(p, titre, question, note):
    p.texte("titre", 20, 6, 1240, 78, [(titre, 18, True, ORANGE), (question, 10, False, GRIS)])
    p.texte("note", 20, 672, 1240, 46, [(note, 8, False, GRIS)])


pages = []
# ------------------------------------------------------------ 7. Que faire ?
p = Page("recommandations", "7 · Que faire ?")
entete(p, "8 actions pour le SDIS 33, chacune appuyée sur un chiffre",
       "Pour chaque action : la part des feux de Gironde qu'elle vise et quand la lancer.",
       "Gironde, 2006-2025 (base nationale des feux de forêt BDIFF). Actions 1 et 8 : étés 2024 et 2025 (danger annoncé par Météo-France). "
       "Le coût de chaque action n'est pas publié (coût d'une journée de renfort à demander au SDIS 33) : les coûts publiés sont page 8.")
p.visuel("tableau", "tableEx", 20, 92, 780, 300,
         roles={"Values": [(col(RA, "action"), "Action"), (col(RA, "ce_que_montrent_les_donnees"), "Ce que montrent les données"),
                           (s(RA, "part_des_feux_pct"), "Part des feux"),
                           (col(RA, "quand"), "Quand"), (s(RA, "page"), "Page")]},
         titre="Les actions et la part des feux qu'elles visent", tri=(col(RA, "action"), "Ascending"),
         objets={"total": [{"properties": {"totals": lit(False)}}],
                 "columnHeaders": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}],
                 "values": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}]})
p.visuel("barres", "clusteredBarChart", 810, 92, 450, 300,
         roles={"Category": [(col(RA, "action"), "Action")], "Y": [(s(RA, "part_des_feux_pct"), "Part des feux (%)")]},
         titre="Part des feux de Gironde visés par chaque action",
         sous_titre="Ex. : 4 feux sur 10 sont signalés entre 14 h et 18 h",
         tri=(col(RA, "action"), "Ascending"), objets=lab(ORANGE))
p.visuel("heures", "columnChart", 20, 402, 620, 264,
         roles={"Category": [(col(RH, "heure_libelle"), "Heure de l'alerte")], "Series": [(col(RH, "creneau"), "Créneau")],
                "Y": [(s(RH, "nb_feux"), "Nombre de feux")]},
         titre="Action 2 : 42 % des feux sont signalés entre 14 h et 18 h",
         sous_titre="Nombre de feux selon l'heure de l'alerte, Gironde 2006-2025",
         tri=(col(RH, "heure_libelle"), "Ascending"),
         objets={"dataPoint": couleurs_series(RH, "creneau", {"Créneau à surveiller (14 h - 18 h)": ORANGE, "Autres heures": GRIS_CLAIR}),
                 "legend": [{"properties": {"show": lit(True), "position": lit("Top")}}]})
p.visuel("mois", "columnChart", 650, 402, 610, 264,
         roles={"Category": [(col(RM, "mois_libelle"), "Mois")], "Series": [(col(RM, "periode"), "Période")],
                "Y": [(s(RM, "nb_feux"), "Nombre de feux")]},
         titre="Action 4 : 1 feu sur 5 part en mars-avril, sans danger annoncé",
         sous_titre="Nombre de feux par mois, Gironde 2006-2025",
         tri=(col(RM, "mois_libelle"), "Ascending"),
         objets={"dataPoint": couleurs_series(RM, "periode", {"Printemps : aucun danger annoncé": ORANGE,
                                                              "Été : danger annoncé chaque jour": BLEU, "Reste de l'année": GRIS_CLAIR}),
                 "legend": [{"properties": {"show": lit(True), "position": lit("Top")}}]})
pages.append(p)

# ------------------------------------------------------------ 8. Débroussaillement, tourisme, coûts
p = Page("pistes", "8 · Débroussaillement, tourisme, coûts")
entete(p, "Plus de feux près des maisons et sur le littoral ; replanter les hectares brûlés en 2022 coûterait 57 à 115 M€",
       "Trois questions : où contrôler le débroussaillement, le tourisme fait-il partir plus de feux, et combien coûtent les feux face à la prévention ?",
       "Approximations, en attendant d'autres données : densité d'habitants pour repérer la forêt proche des maisons (la carte des zones à débroussailler de l'IGN "
       "n'est pas encore chargée) ; 19 communes du littoral et du Bassin pour la pression touristique (capacité d'hébergement INSEE à charger). "
       "Reboisement : 2 000 à 4 000 € par hectare (DGPE, citée par le rapport du Sénat n° 856, 2022). Dépenses du SDIS 33 : comptes publiés par l'OFGL. Source de chaque coût publié : colonne Source du tableau.")
p.visuel("interface", "clusteredColumnChart", 20, 92, 410, 290,
         roles={"Category": [(col(RI, "type_commune"), "Communes")], "Y": [(s(RI, "feux_pour_10_km2"), "Feux pour 10 km² (20 ans)")]},
         titre="Débroussaillement : plus de feux près des maisons",
         sous_titre="Feux pour 10 km² en 20 ans : 4,4 en périurbain, 2,6 en zone très peu habitée",
         tri=(col(RI, "type_commune"), "Ascending"), objets=lab(ORANGE))
p.visuel("littoral", "clusteredColumnChart", 440, 92, 410, 290,
         roles={"Category": [(col(RL, "saison"), "Période")], "Series": [(col(RL, "groupe"), "Communes")],
                "Y": [(s(RL, "feux_par_mois_100_km2"), "Feux par mois pour 100 km²")]},
         titre="Tourisme : le littoral a 40 % de feux en plus, été comme hiver",
         sous_titre="L'été multiplie les feux par 3,5 partout : pas d'effet propre aux vacanciers visible",
         tri=(col(RL, "saison"), "Ascending"),
         objets={**lab(ORANGE), "dataPoint": couleurs_series(RL, "groupe", {"Communes du littoral (19)": ORANGE, "Reste de la Gironde": GRIS_CLAIR}),
                 "legend": [{"properties": {"show": lit(True), "position": lit("Top")}}]})
p.visuel("couts-ref", "tableEx", 860, 92, 400, 290,
         roles={"Values": [(col(RR, "poste"), "Poste"), (s(RR, "valeur"), "Montant"), (col(RR, "unite"), "Unité"), (col(RR, "source"), "Source")]},
         titre="Ce que coûtent les actions (chiffres publiés)", tri=(col(RR, "poste"), "Ascending"),
         objets={"total": [{"properties": {"totals": lit(False)}}],
                 "columnHeaders": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}],
                 "values": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}]})
p.visuel("couts-annee", "lineClusteredColumnComboChart", 20, 392, 1240, 274,
         roles={"Category": [(col(RC, "annee"), "Année")], "Y": [(s(RC, "reboisement_bas_meur"), "Replanter, bas (M€)"), (s(RC, "reboisement_haut_meur"), "Replanter, haut (M€)")],
                "Y2": [(s(RC, "depenses_sdis_meur"), "Dépenses totales du SDIS 33 (M€)")]},
         titre="Coût pour replanter les hectares brûlés chaque année, face aux dépenses du SDIS 33 (en millions d'euros)",
         sous_titre="2022 : 28 728 ha brûlés, soit 57 à 115 M€ pour replanter, face aux 214 M€ dépensés par le SDIS 33 cette année-là",
         tri=(col(RC, "annee"), "Ascending"),
         objets={**AN,
                 "labels": [{"properties": {"show": lit(False)}}]})
pages.append(p)

for pg in pages:
    pg.ecrire()
meta_f = os.path.join(SORTIE, "pages.json")
meta = json.load(open(meta_f, encoding="utf-8")) if os.path.exists(meta_f) else {"$schema": PAGES_META, "pageOrder": []}
for pg in pages:
    if pg.id not in meta["pageOrder"]:
        meta["pageOrder"].append(pg.id)
meta.setdefault("activePageName", meta["pageOrder"][0])
with open(meta_f, "w", encoding="utf-8") as f:
    json.dump(meta, f, ensure_ascii=False, indent=2)
print("pages :", [(pg.id, pg.nom, len(pg.visuels)) for pg in pages])
