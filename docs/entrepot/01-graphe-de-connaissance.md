# 1. Graphe de connaissance

Le graphe de connaissance pose le vocabulaire commun du projet avant toute modélisation. Il relie les **concepts métier** de la commande du SDIS 33 (départ de feu, Météo des forêts, dispositif renforcé…) aux **entités de données** qui les décrivent et aux **sources** qui les fournissent. Il sert ensuite de base au modèle UML (§4) et à la matrice questions × sources (§3).

Version machine du graphe (RDF/Turtle, lisible dans Protégé ou GraphDB) : [`graphe/ontologie_feux.ttl`](graphe/ontologie_feux.ttl).

## 1.1 Vue d'ensemble

```mermaid
flowchart LR
    %% ---------- Décision ----------
    subgraph DEC["Décision SDIS 33"]
        Q1(["Où concentrer<br/>les moyens ?"])
        Q2(["À quel niveau déclencher<br/>le dispositif renforcé ?"])
        DR["Dispositif renforcé<br/>(patrouilles, guet)"]
        SEUIL["Seuil de déclenchement"]
        CIS["Centre d'incendie<br/>et de secours"]
    end

    %% ---------- Phénomène ----------
    subgraph PHE["Phénomène"]
        FEU["Incendie<br/>(départ de feu)"]
        CAUSE["Cause"]
        SURF["Surface parcourue<br/>(forêt, autres)"]
        DET["Détection satellite<br/>(point chaud)"]
    end

    %% ---------- Danger ----------
    subgraph DAN["Danger"]
        MDF["Niveau Météo des forêts<br/>(1 à 4, J+1 / J+2)"]
        IFM["Indice forêt météo<br/>(IFM / FWI)"]
        METEO["Observation météo<br/>(T°, pluie, vent, HR, ETP)"]
        SECH["Sécheresse cumulée<br/>(humidité du sol, jours sans pluie)"]
    end

    %% ---------- Territoire ----------
    subgraph TER["Territoire"]
        REG["Région<br/>Nouvelle-Aquitaine"]
        DEP["Département"]
        COM["Commune"]
        MAS["Type de peuplement<br/>touché"]
    end

    JOUR["Jour"]

    %% Relations décisionnelles
    Q1 -->|porte sur| COM
    Q1 -->|arbitre| CIS
    Q2 -->|fixe| SEUIL
    SEUIL -->|s'exprime en| MDF
    SEUIL -->|déclenche| DR
    DR -->|mobilise| CIS
    CIS -->|défend| COM

    %% Phénomène
    FEU -->|éclot dans| COM
    FEU -->|alerte le| JOUR
    FEU -->|a pour| CAUSE
    FEU -->|parcourt| SURF
    SURF -->|touche| MAS
    DET -->|signale| FEU

    %% Danger
    MDF -->|est prévu pour| DEP
    MDF -->|concerne| JOUR
    MDF -->|est dérivé de| IFM
    IFM -->|est calculé à partir de| METEO
    SECH -->|est dérivée de| METEO
    METEO -->|est relevée pour| DEP
    MDF -.->|annonce le risque de| FEU
    SECH -.->|favorise| FEU

    %% Territoire
    COM -->|appartient à| DEP
    DEP -->|appartient à| REG

    classDef dec fill:#fde2e1,stroke:#c0392b,color:#000
    classDef phe fill:#fff1d6,stroke:#d68910,color:#000
    classDef dan fill:#e3f1fb,stroke:#2471a3,color:#000
    classDef ter fill:#e5f5e0,stroke:#1e8449,color:#000
    class Q1,Q2,DR,SEUIL,CIS dec
    class FEU,CAUSE,SURF,DET phe
    class MDF,IFM,METEO,SECH dan
    class REG,DEP,COM,MAS ter
```

*Export image : [img/graphe-de-connaissance.png](img/graphe-de-connaissance.png)*

Les flèches pleines sont des faits établis (définitions, appartenance). Les flèches en pointillé sont les **hypothèses à tester** : c'est exactement ce que la commande demande de vérifier (« l'indice annonce-t-il vraiment les feux ? »).

## 1.2 Concepts, définitions et sources

| Concept | Définition retenue | Source de données | Entité du modèle |
|---|---|---|---|
| Incendie (départ de feu) | Feu qui démarre ou se propage en forêt ou terres boisées. Daté par l'**alerte**, c'est-à-dire l'heure où l'information parvient au CODIS. | BDIFF | `fait_incendie` |
| Surface parcourue | Surface totale touchée par le feu, ventilée par type de végétation. La nomenclature change en 2023. | BDIFF | `fait_incendie.surface_*` |
| Cause | Nature présumée du feu : naturelle, accidentelle, involontaire, malveillance ou inconnue. | BDIFF | `dim_cause` |
| Niveau Météo des forêts | Danger départemental de 1 (faible) à 4 (très élevé), publié vers 17 h pour J+1 et J+2, de juin à septembre. | Météo-France (archives MdF) | `fait_prevision_danger` |
| IFM / FWI | Indice forêt météo (méthode canadienne), calculé à partir de la température, de l'humidité, du vent et de la pluie. Il est la base de la Météo des forêts. | — (concept explicatif : pas de source retenue, la Météo des forêts en est la traduction publiée) | — |
| Observation météo | Variables quotidiennes modélisées en un point par département (centre moyen des communes). | Open-Meteo (réanalyse ERA5) | `fait_meteo_jour` |
| Sécheresse cumulée | Pluie sur 7 et 30 jours, jours consécutifs sans pluie, ETP cumulée, humidité du sol. | Calculée en gold | `ml_departement_jour` |
| Commune / département / région | Découpage administratif, avec le code INSEE comme clé. | geo.api.gouv.fr | `dim_commune`, `dim_departement` |
| Type de peuplement | Formation végétale principalement touchée par le feu (landes, taillis, futaies…). | BDIFF (vide en Nouvelle-Aquitaine) | non exploité |
| Détection satellite | Point chaud MODIS / VIIRS, avec date, position, confiance et puissance radiative. | NASA FIRMS | `fait_detection_satellite` |
| Dispositif renforcé, seuil, CIS | Moyens activés au-delà d'un niveau de danger. | **Interne SDIS 33, à obtenir** | hors périmètre open data |

## 1.3 Règles sémantiques à respecter dans l'entrepôt

1. **Le jour d'un feu est le jour de l'alerte**, pas celui de l'extinction. Un grand feu sur plusieurs jours ne compte qu'une fois.
2. **Le niveau Météo des forêts est une prévision.** La ligne publiée le jour *D* vaut pour *D+1* (J+1) et *D+2* (J+2). On compare un feu du jour *D* au niveau **annoncé la veille**, car c'est celui sur lequel le dispositif est déclenché.
3. **La commune est la maille la plus fine commune à toutes les sources.** Les communes fusionnées depuis le feu gardent leur ancien code et sont marquées `existe_referentiel = FALSE`.
4. **Le danger n'est pas le risque.** Le danger (aléa météo) est donné par la Météo des forêts. Le risque croise ce danger avec les enjeux : forêt, habitations, population.
