# Lot v6.48 — chantier « vert » : la fusion des huit chantiers, passe d'audit complète

**Origine.** Après la fusion des huit chantiers du lot v6.48 (A1314-A1456), la passe complète d'`audit-doctrine` et
d'`audit-survol` avait des rouges : deux chantiers qui se défont l'un l'autre (régressions de fusion), et des témoins qui
encodaient un dessin que le lot a changé. Ce fichier ne garde que ce qui est tranché de neuf ; le reste est consigné
dans le message de commit.

## A1460 — La nuit, le filet de « Démarrer » est celui de ce qui se vise (amende A1334 pour ce bouton)

**Constat** (`audit-doctrine`, « QUAI · le geste d'entrée se détache de sa barre », planche 18) : la nuit, le filet de
« Démarrer » ne tenait plus que 1,86:1 contre la page (3:1 exigé). Le bouton portait `--work-line`, que A1334 a ramené à
#39414c, filet DÉCORATIF des cartes (1,53:1 sur la carte, 1,86:1 sur la page) — A1334 laisse expressément le 3:1 à
`--ctl-line`, « ce qui se VISE ». Le geste d'entrée de la session, hors session, est posé sans matière sur la page : la
nuit, sans ombre (`--shadow-work: none`), son périmètre est sa seule limite.

**Décision.** `html[data-theme="dark"] .sd-key.sd-start{border-color:var(--ctl-line)}` — 4,05:1 sur la page (`--amb` #0d0f13). Le jour ne
change pas (l'ombre de carte le détache, témoin inchangé) ; « Exercice » garde son contour pointillé.

**Amende** **A1334** (un seul filet de carte la nuit) pour ce seul bouton : un contrôle qu'on vise n'est pas une carte.
