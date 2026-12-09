"""Pages 9, 10 et 11 du rapport : constats chiffrés de l'audit (vues bi.reco_jour_risque, reco_risque_meteo,
reco_plafond, reco_cible, reco_comparaison).
Usage : python powerbi/outils/pages_audit.py "<dossier definition/pages>"
Ajoute ou remplace les trois pages, sans toucher aux pages 1 à 8."""
import os, sys
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "head.py"), encoding="utf-8").read())
GRIS_CLAIR, VERT = "#BDBDBD", "#3B8A5A"
JR, RM, PL, CB, CO = "bi reco_jour_risque", "bi reco_risque_meteo", "bi reco_plafond", "bi reco_cible", "bi reco_comparaison"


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

pages = []
# ------------------------------------------------------------ 9. Quand le risque explose
p = Page("audit-risque", "9 · Quand le risque explose")
entete(p, "26 jours très secs par an font 92 % des hectares brûlés : c'est là qu'il faut renforcer",
       "Un jour très sec (air sous 35 % d'humidité) se repère la veille. Combien de feux et d'hectares ces jours-là ?",
       "Jour très sec : humidité minimale de l'air sous 35 %, une valeur connue la veille (règle choisie parmi 25 essais, notebook, piste 3.5). "
       "Gironde 2006-2025 : feux de la base nationale BDIFF, météo Open-Meteo (réanalyse ERA5). "
       "Ce sont des liens observés entre la météo et les feux, pas des causes prouvées.")
p.visuel("jours", "clusteredColumnChart", 20, 92, 620, 280,
         roles={"Category": [(col(JR, "type_jour"), "Type de jour")],
                "Y": [(s(JR, "part_des_jours_pct"), "Part des jours"), (s(JR, "part_des_feux_pct"), "Part des feux"),
                      (s(JR, "part_des_hectares_pct"), "Part des hectares brûlés")]},
         titre="7 % des jours, 28 % des feux, 92 % des hectares brûlés",
         sous_titre="Jours très secs face aux autres jours, Gironde 2006-2025",
         tri=(col(JR, "type_jour"), "Ascending"),
         objets={"labels": [{"properties": {"show": lit(True)}}], **LEGENDE})
p.visuel("jours-tab", "tableEx", 650, 92, 610, 280,
         roles={"Values": [(col(JR, "type_jour"), "Type de jour"), (s(JR, "jours_par_an"), "Jours par an"),
                           (s(JR, "jours_avec_feu_pct"), "Jours avec au moins un feu"),
                           (s(JR, "part_des_feux_pct"), "Part des feux"), (s(JR, "part_des_hectares_pct"), "Part des hectares")]},
         titre="Un jour très sec a 3,7 fois plus de risque d'avoir un feu", tri=(col(JR, "type_jour"), "Ascending"), objets=TABLEAU)
for i, (var, titre, st) in enumerate([
        ("Jours sans pluie", "Après 15 jours sans pluie : risque multiplié par 4,5", "Jours avec au moins un feu, selon les jours sans pluie"),
        ("Humidité de l'air (minimum du jour)", "Air très sec : un feu presque tous les jours", "Jours avec au moins un feu, selon l'humidité de l'air"),
        ("Température maximale", "À 30 °C ou plus : risque multiplié par 3,7", "Jours avec au moins un feu, selon la température")]):
    p.visuel(f"meteo{i}", "clusteredColumnChart", 20 + i * 417, 382, 406, 284,
             roles={"Category": [(col(RM, "classe"), "Classe")], "Y": [(s(RM, "jours_avec_feu_pct"), "Jours avec au moins un feu (%)")]},
             titre=titre, sous_titre=st, tri=(col(RM, "classe"), "Ascending"),
             filtres=[filtre_in(RM, "variable", [var], f"f{i}")], objets=lab(ORANGE))
pages.append(p)

# ------------------------------------------------------------ 10. Ce que visent les actions
p = Page("audit-scenarios", "10 · Ce que visent les actions")
entete(p, "Deux actions visent 80 % ou plus des hectares brûlés : renforcer les jours très secs et arrêter les feux avant 100 ha",
       "Pour chaque action, la part des feux et des hectares brûlés qu'elle concerne, mesurée sur 20 ans en Gironde.",
       "Chiffres mesurés : Gironde 2006-2025, base nationale des feux BDIFF et météo Open-Meteo (réanalyse ERA5). "
       "Ils disent ce que chaque action concerne, pas combien de feux elle éviterait : aucune donnée ne mesure encore l'effet de ces actions. "
       "Moyennes annuelles très marquées par 2022 (28 728 ha). Les actions se recoupent : ne pas additionner les lignes.")
p.visuel("cibles", "clusteredBarChart", 20, 92, 620, 330,
         roles={"Category": [(col(CB, "action"), "Action")],
                "Y": [(s(CB, "part_des_feux_pct"), "Part des feux"), (s(CB, "part_des_hectares_pct"), "Part des hectares brûlés")]},
         titre="Part des feux et des hectares brûlés concernés par chaque action",
         sous_titre="Gironde 2006-2025",
         tri=(col(CB, "action"), "Ascending"),
         objets={"labels": [{"properties": {"show": lit(True)}}], **LEGENDE})
p.visuel("plafond", "clusteredColumnChart", 650, 92, 610, 330,
         roles={"Category": [(col(PL, "libelle"), "Si chaque feu avait été")], "Y": [(s(PL, "surface_evitee_pct"), "Hectares brûlés au-delà de ce seuil (%)")]},
         titre="86 % des hectares ont brûlé au-delà des 100 premiers hectares de chaque feu",
         sous_titre="5 feux de plus de 1 000 ha font 83 % de la surface brûlée depuis 2006",
         tri=(col(PL, "libelle"), "Ascending"), objets=lab(VERT))
p.visuel("cibles-tab", "tableEx", 20, 432, 1240, 234,
         roles={"Values": [(col(CB, "action"), "Action"), (col(CB, "cible"), "Ce qu'elle concerne"),
                           (s(CB, "part_des_feux_pct"), "Part des feux"), (s(CB, "part_des_hectares_pct"), "Part des hectares brûlés"),
                           (s(CB, "feux_par_an"), "Feux par an"), (s(CB, "hectares_par_an"), "Hectares brûlés par an")]},
         titre="Ce que chaque action concerne, en moyenne chaque année",
         tri=(col(CB, "action"), "Ascending"), objets=TABLEAU)
pages.append(p)

# ------------------------------------------------------------ 11. Les constats en chiffres
p = Page("audit-constats", "11 · Les constats en chiffres")
entete(p, "Les constats en chiffres : chaque situation comparée à une autre",
       "Situation A face à situation B, ce qu'il faut en retenir et d'où vient le chiffre.",
       "Mesuré : calculé dans notre entrepôt (Gironde 2006-2025). Approximation : indicateur indirect (densité d'habitants pour la forêt proche des maisons, communes du littoral pour le tourisme). "
       "Borne haute : valeur maximale possible. Source externe : la source exacte (document, page) est dans la dernière colonne. "
       "La part des feux dus aux mégots et l'effet du débroussaillement sur le nombre de feux ne sont pas mesurables avec les données ouvertes.")
p.visuel("constats", "tableEx", 20, 92, 1240, 574,
         roles={"Values": [(col(CO, "comparaison"), "Comparaison"), (col(CO, "mesure"), "Mesure"),
                           (s(CO, "valeur_a"), "Situation A"), (s(CO, "valeur_b"), "Situation B"), (col(CO, "unite"), "Unité"),
                           (col(CO, "a_retenir"), "À retenir"), (col(CO, "statut"), "D'où vient le chiffre")]},
         titre="15 constats pour le SDIS 33", tri=(col(CO, "comparaison"), "Ascending"), objets=TABLEAU)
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
