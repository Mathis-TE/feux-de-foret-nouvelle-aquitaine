"""Pages « Questions de recherche » et « Objectifs SMART » du rapport (vues bi.qr_* et bi.objectif).
Usage : python powerbi/outils/pages_recherche.py "<dossier definition/pages>"
Ajoute ou remplace les deux pages, sans toucher aux autres ; renumeroter.py fixe ensuite l'ordre."""
import os, sys
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "head.py"), encoding="utf-8").read())
VERT = "#3B8A5A"
TD, TM, CP, DC, JS, OB = ("bi qr_taille_departement", "bi qr_taille_meteo", "bi qr_causes_periode",
                          "bi qr_distance_caserne", "bi qr_jours_secs_annee", "bi objectif")


def s(t, c):
    return agg(t, c, 0)


TABLEAU = {"total": [{"properties": {"totals": lit(False)}}],
           "columnHeaders": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}],
           "values": [{"properties": {"fontSize": lit(9), "wordWrap": lit(True)}}]}
LEGENDE = {"legend": [{"properties": {"show": lit(True), "position": lit("Top")}}]}

pages = []
# ------------------------------------------------------------ Questions de recherche
p = Page("questions-recherche", "9 · Questions de recherche")
entete(p, "Loin d'une caserne, 1 feu sur 4 dépasse 1 hectare, contre 1 sur 7 près d'une caserne",
       "Quatre questions de la commande : pourquoi un feu devient grand, la distance des secours compte-t-elle, "
       "les feux d'origine humaine sont-ils évitables, les jours à risque deviennent-ils plus fréquents ?",
       "Sources : feux BDIFF (bdiff.agriculture.gouv.fr) 2006-2025 ; météo Open-Meteo (réanalyse ERA5) ; casernes BD TOPO de l'IGN (2026) ; "
       "centre des communes geo.api.gouv.fr. Distance à vol d'oiseau depuis le centre de la commune ; le délai d'arrivée des secours n'est pas publié. "
       "La vitesse de propagation n'est pas mesurable (la BDIFF ne donne pas la durée des feux). Liens observés, pas des causes prouvées.")
p.visuel("caserne", "clusteredColumnChart", 20, 92, 620, 282,
         roles={"Category": [(col(DC, "distance_caserne"), "Distance à la caserne la plus proche")],
                "Y": [(s(DC, "part_feux_1ha_pct"), "Feux de 1 ha ou plus"), (s(DC, "part_feux_10ha_pct"), "Feux de 10 ha ou plus")]},
         titre="Plus la caserne est loin, plus les feux dépassent 1 hectare",
         sous_titre="Gironde 2006-2025, selon la distance entre la commune et la caserne la plus proche",
         tri=(col(DC, "distance_caserne"), "Ascending"),
         objets={"labels": [{"properties": {"show": lit(True)}}], **LEGENDE})
p.visuel("meteo", "clusteredColumnChart", 650, 92, 610, 282,
         roles={"Category": [(col(TM, "classe"), "Conditions du jour du feu")], "Y": [(s(TM, "part_feux_10ha_pct"), "Feux de 10 ha ou plus (%)")]},
         titre="Avec des rafales de 60 km/h, 4 fois plus de feux deviennent grands",
         sous_titre="Part des feux de 10 ha ou plus selon les rafales du jour, 12 départements de Nouvelle-Aquitaine",
         tri=(col(TM, "classe"), "Ascending"),
         filtres=[filtre_in(TM, "variable", ["Rafales de vent"], "f_vent")], objets=lab(ORANGE))
p.visuel("causes", "lineChart", 20, 384, 620, 282,
         roles={"Category": [(col(CP, "periode"), "Période")],
                "Y": [(s(CP, "accident_imprudence_pct_connues"), "Accident, imprudence, travaux"),
                      (s(CP, "malveillance_pct_connues"), "Malveillance"), (s(CP, "cause_connue_pct"), "Feux dont la cause est connue")]},
         titre="Les feux volontaires passent de 6 % à 31 % des causes connues",
         sous_titre="Gironde, part des causes connues ; la cause n'est connue que pour 4 feux sur 10",
         tri=(col(CP, "periode"), "Ascending"),
         objets={"labels": [{"properties": {"show": lit(True)}}], **LEGENDE})
p.visuel("climat", "clusteredColumnChart", 650, 384, 610, 282,
         roles={"Category": [(col(JS, "annee"), "Année")], "Y": [(s(JS, "jours_tres_secs"), "Jours très secs")]},
         titre="Pas plus de jours très secs aujourd'hui qu'il y a 20 ans",
         sous_titre="Gironde, jours où l'air descend sous 35 % d'humidité ; de 4 à 56 jours selon l'année",
         tri=(col(JS, "annee"), "Ascending"), objets={**lab(BLEU), **AN})
pages.append(p)

# ------------------------------------------------------------ Objectifs SMART
p = Page("objectifs-smart", "10 · Objectifs SMART")
entete(p, "Cinq objectifs chiffrés, partis de la situation d'aujourd'hui, avant toute recommandation",
       "Pour chaque question : l'indicateur suivi, sa valeur aujourd'hui (situation de référence), la cible et l'échéance. "
       "Les recommandations des pages suivantes servent ces objectifs.",
       "Situation de référence et cible mesurées dans l'entrepôt, jamais supposées. Objectif 1 : la règle actuelle du SDIS n'est pas publiée ; "
       "la référence est la part des feux d'été partis un jour de danger « élevé » (étés 2024-2025) ; la cible est ce que la règle « jours très secs » aurait couvert sur 2006-2025. Détail, bruit et seuils d'alerte : dossier kpi/ du dépôt. "
       "Sources : feux BDIFF 2006-2025, météo Open-Meteo (ERA5), communes geo.api.gouv.fr et COG INSEE 2026, casernes BD TOPO (IGN).")
p.visuel("objectifs", "tableEx", 20, 92, 1240, 574,
         roles={"Values": [(col(OB, "code"), "N°"), (col(OB, "objectif"), "Objectif"), (col(OB, "question"), "Question"),
                           (col(OB, "indicateur"), "Indicateur suivi"), (s(OB, "valeur_reference"), "Aujourd'hui"),
                           (col(OB, "situation_reference"), "Mesuré sur"), (s(OB, "cible"), "Cible"), (col(OB, "unite"), "Unité"),
                           (col(OB, "echeance"), "Échéance"), (col(OB, "formulation"), "Objectif SMART"), (col(OB, "sources"), "Sources")]},
         titre="Les objectifs, classés par priorité", tri=(col(OB, "code"), "Ascending"), objets=TABLEAU)
pages.append(p)

for pg in pages:
    pg.ecrire()
meta_f = os.path.join(SORTIE, "pages.json")
meta = json.load(open(meta_f, encoding="utf-8"))
for pg in pages:
    if pg.id not in meta["pageOrder"]:
        meta["pageOrder"].append(pg.id)
with open(meta_f, "w", encoding="utf-8") as f:
    json.dump(meta, f, ensure_ascii=False, indent=2)
print("pages :", [(pg.id, pg.nom, len(pg.visuels)) for pg in pages])
