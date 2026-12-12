# Lot v6.26 — Une seule Conduite

**Origine.** Demande de l'auteur (décembre 2026) : « améliorer le mode moniteur avec le nouveau panneau
« réanimation » (minuteurs, RACS, compteurs), plus ou moins informatif selon la taille d'écran », puis, sur maquettes,
« comment l'intégrer au mieux par rapport à la conduite (doublon ? mode « étendu » de la conduite ?) ». L'auteur a
choisi **« Une seule Conduite (v4) »** sur carte de décision, après trois maquettes (téléphone, tablette couchée,
mode étendu Cartes · Frise · Lecture seule). Retours suivis en cours de lot : « beaucoup d'heures affichées ? »,
« je veux quand même les horaires pour les repères », « pour certains compteurs on peut prédire quand il sera le
moment d'en refaire », « trop chargé ? » (sur la capture des tuiles), et, pour plusieurs minuteurs, « Non, rôle
déduit ».

## A1204 — Une seule Conduite : au téléphone, dans la colonne, et en « Plein écran » ; le Moniteur est purgé

Le Moniteur (A509, A518, A533, J178) et la Conduite (A1176-A1203) disaient la même chose — le cycle, les gestes, le
temps — sous deux dessins, l'un à regarder, l'autre à toucher. Il n'en reste qu'un.

1. **Au téléphone** (et sous 700 px de mise en page), la Conduite plein écran d'A1178 garde sa place et prend le dessin
   v4 :
   - les gestes en cartes, deux par rangée (une carte seule prend la rangée) ; à 320 px et 130 % (`zw360`), une
     rangée par geste — le compte à gauche, le nom et l'état à droite, le bouton dessous ;
   - **une seule ligne d'état par carte**, allégée deux fois à la demande de l'auteur (« trop chargé ? », puis « est-ce
     qu'on a besoin de savoir dans combien de temps vu qu'on a déjà « Pas encore » / « C'est le moment » ? ») : l'état
     du geste (`gstTag`) et « il y a mm:ss ». Ni l'heure et le T+ du dernier repère (au journal, juste dessous, et sur
     la Frise), ni l'échéance chiffrée (dans la capsule et sur la Frise). `gstMark`, `.gst-mk`, `gstNxHtml`, `.gst-nx`,
     `[data-gstnx]` sont purgés ;
   - l'échéance chiffrée (`gstNext`) n'est qu'une règle écrite par l'auteur appliquée à l'horloge : « un passage sur
     N » → le cycle où le geste revient et son heure approchée (« vers » : un cycle peut s'allonger) ; « après un
     délai » → la fin du minuteur que le geste relance (exacte). Un geste « quand on veut » n'en a pas. Aucun
     paramètre du patient, aucune suggestion (périmètre réglementaire inchangé : une échéance de l'aide, pas une
     recommandation) ;
   - le minuteur qu'un geste relance se tait dans la liste des minuteurs tant qu'il n'a besoin de personne
     (`cdLieTu`) : échu (« ✓ Vu » sur sa carte) ou en pause, sa carte revient ;
   - **« Journal »** (ex-« Dernières actions », `lastActsHtml`) : les quatre repères vivants les plus récents, chacun
     avec son heure ET son T+ (convention du compte rendu), « RACS » et « Nouvel arrêt » en gras, « Retirer » sur
     chacun (A1177). Le titre reste « Dernières actions » pour une aide qui ne compte aucun geste. Il ne dit **pas**
     « à venir » : ce qui revient est sur la carte du geste, jamais deux fois ;
   - la tête dit « Nouvel arrêt à hh:mm:ss » quand l'arrêt a été repris (`cdSubTxt`).
2. **La capsule est une mini-Conduite** : le cycle, puis le geste dont l'échéance est la plus proche, « Adrénaline
   dans mm:ss » (`.seg.cnt.cnt-nx`, `data-cnnx`) ; un geste qui porte une échéance passe devant. Ce qui ne tient pas
   cède (A1152) : à 320 px et 130 %, le cycle seul.
3. **Sur tablette et au bureau** (`railOn`), une aide qui compte un geste a la **Conduite compacte dans la colonne**
   (`.cdv`) au lieu de la colonne d'état : tête « Conduite » et **« Plein écran »** (`data-cdfull`, icône `expand`,
   seulement session lancée), la carte du cycle, les gestes en rangées (compte · nom et état · bouton), le Journal,
   le métronome, puis les autres minuteurs, les jalons et « Pendant la session ». Une aide sans compteur garde la
   colonne d'avant.
4. **Le mode étendu** (`cdFull`, `.cdx`) : « Plein écran » ouvre la même Conduite sur tout l'écran.
   - Tête : « ‹ Côte à côte » (retour), le nom de l'aide et « Nouvel arrêt à … », le segmenté **Cartes · Frise**
     (`data-cdvue`), **« Lecture seule »** (`data-cdro`), la durée.
   - **Cartes** : deux colonnes — le cycle en grand (120 px), les gestes (compte à 72 px), les autres minuteurs ·
     le Journal, les jalons et la rangée du bas.
   - **Frise** (`cdFriseHtml`) : l'axe du temps depuis le début de la session, une ligne par chose qui tourne — le
     cycle (le segment en cours et deux cycles projetés, en tireté), chaque geste (ses repères en points, les trois
     derniers nommés à leur heure, l'échéance réglée par l'auteur en point creux, « dans mm:ss · vers hh:mm »), puis
     « Minuteurs · n » (une barre du lancement à maintenant, tiretée jusqu'à sa fin). L'arrêt et la reprise du cycle
     en bandes nommées. Seul ce qui est daté est tracé (A700) : pas les cycles passés.
   - **Lecture seule** : plus aucun geste ne se touche (boutons masqués, contenu inerte, quai masqué) ; le cycle
     grandit (160 px) ; une phrase le dit : « Lecture seule : plus aucun geste ne se touche. Le cadenas rend la
     main. » C'est un cadenas choisi, pas un voile (rien d'autre n'est bloqué, A68 — `PE_MAX` monte à 29).
   - Le retour système, « Côte à côte » et la rangée du bas (« Revenir à l'aide ») ferment le mode étendu
     (`_H_LAYERS`) ; il ne survit pas à la fin de la session ni au changement d'aide.
5. **Plusieurs minuteurs : le rôle est déduit, jamais désigné** (choix de l'auteur, « Non, rôle déduit ») :
   - le **cycle** est le premier minuteur bouclé de l'aide (`cdCycle`) — grande carte, capsule, Frise ;
   - un minuteur **relancé par un compteur** vit dans la carte de son geste (son échéance), jamais redit dans la liste ;
   - les **autres** (de l'aide ou ajoutés en session) en rangées compactes, par échéance (`tmLiveOrder`).
6. **Le Moniteur est purgé** (règle 14) : `#monMode`, `.mon-*`, `.mb-*`, `monOpen`, `monClose`, `monRender`,
   `monPick`, `monBandData`, `MON_NOW`, `conduiteRows`, la rangée « Moniteur » du menu ⋯ en session (trois rangées
   restent : Partager, Recommencer le parcours, Thème — amende A964), leurs témoins (`tests.html`, `audit-a11y`,
   `audit-exercice`, quatre sections d'`audit-doctrine`). L'appareil posé à distance a le mode étendu et son cadenas.

Amende A509, A518, A533 (purgés avec le Moniteur), A1184 (le nom du geste est l'étiquette au-dessus du compte), A535 (le « − n + » du rail n'a plus de lieu : un geste se compte au ＋ de sa carte, se retire au Journal), A571 (dans la Conduite de la colonne, les deux ajouts au pied de la liste « Minuteurs »), J178 (le plan de vol n'a plus de lieu propre : la Frise le
reprend), A964 (menu ⋯ en session), A1176-A1182 (dessin de la Conduite, « Dernières actions » → « Journal »), A981
(la colonne d'une aide qui compte un geste).

**Formes écartées.**
- Une fenêtre flottante (PiP) au téléphone, un bouton dédié dans le quai, un Moniteur côte à côte avec la Conduite :
  trois portes pour un même écran. « Détacher » (PiP de bureau) est **reporté**, pas refusé.
- Un **minuteur principal désigné par l'auteur** : écarté par l'auteur (« rôle déduit »).
- **Deux lignes par carte** (l'heure et le T+ du dernier repère sous l'état), puis **« dans mm:ss · vers hh:mm »
  sur la carte**, et la ligne « à venir » au Journal : retirées à la demande de l'auteur — l'état dit déjà s'il est
  temps ; l'heure vit au Journal et sur la Frise, l'échéance chiffrée dans la capsule et sur la Frise.

**Reste à faire.** `counterCard` et les règles `.cncard` du rail ne sont plus émis (toute aide qui compte un geste a la
Conduite) : purge au lot suivant, avec `[data-cndec]` et `[data-cnreset]` (règle 14).

**Témoins.** `audit-doctrine`, section « v6.26 · A1204 » ; `audit-exercice` (menu à trois rangées) ; captures
téléphone 390 et 320 à 130 %, tablette 1180 × 820 (colonne, Cartes, Frise, Lecture seule), clair et sombre.
