# Lot v6.38 — Une puce se déplace, un texte entre dans une liste

**Origine.** Demande de l'auteur (14/12/2026) : « on ne peut pas encore déplacer une puce d'une liste au sein d'une
autre liste, ou un autre bloc de texte au sein d'une liste — comment le ferais-tu ? Reformaterais-tu les blocs n'étant
pas des listes en liste ? Couperais-tu la liste ? », puis « pareil pour déplacer un élément de liste hors de sa
liste », « n'oublie pas de gérer correctement les déplacements de blocs multiples », « et si une puce indentée se met
dans un bloc de texte ? Et inversement ». Planches « Déplacer une puce » montrées avant tout code ; l'auteur a retenu
les recommandations (« on part sur tes recommandations »).

## A1257 — Ce qu'on pose prend la forme du lieu, et la ligne le dit avant qu'on lâche

*Étend A1246 (le glisser pose sur une ligne), A1239 (la liste comme destination), A612 (plusieurs blocs). Le moteur
commun (`Gl`) et le geste ne changent pas.*

**Constat.** Une liste est UN bloc : on ne déplaçait que la liste entière, et « Poser ici » ne s'offrait qu'entre deux
blocs. Seul un média entrait dans une puce (A1239). Faire passer une puce d'une liste à l'autre, ou un paragraphe dans
une liste, demandait d'ouvrir les blocs et de couper-coller du texte.

**Décision.**
- **Prendre une puce.** Au pointeur fin, la puce survolée devient une poignée ⠿ (`.li-grab`, un vrai bouton : cliquer
  prend, glisser déplace) ; la poignée de marge reste celle de la liste entière. Au doigt, l'appui long sur une puce
  prend LA PUCE (`srcDe`, `liDe`) ; le bandeau la nomme et porte « Toute la liste » (`[data-mdbtoute]`), qui élargit
  la prise d'un toucher. La puce part avec ce qu'elle porte : ses suites à la ligne, ses médias, ses sous-puces
  (`mdLiSpan`). Sa liste n'est pas « prise » : elle reste une destination (`pu`, `li.li-pris`).
- **Les lignes de pose entre les puces.** Tant qu'on tient une puce, ou des blocs qui peuvent s'écrire en puces, chaque
  liste offre un repère avant chacun de ses éléments et un à la fin de chaque liste, à tous les niveaux (`liSlots`,
  `[data-lislot]`). La ligne se dessine au retrait de l'élément. Dans une liste, le moteur ne vise que ses repères ;
  hors des listes, ceux d'entre les blocs (`data-glhost`). Deux repères à la même hauteur (la fin d'une sous-liste) :
  le pointeur ou le doigt choisit le niveau, à gauche le moins retiré.
- **Le niveau se recalcule à l'arrivée.** C'est la ligne qui le donne, pas l'origine : une puce de niveau 2 posée entre
  deux blocs arrive au niveau 1 ; un paragraphe posé sur une ligne de niveau 2 devient une sous-puce.
- **L'étiquette dit ce que la pose écrira** (`data-gll`, lu par `glLabel`) : « en puce », « en sous-puce », « en 3
  puces », « dans la liste », « sous-puce », « nouvelle liste ».
- **Un texte entre dans une liste en devenant une puce** (`mdPuces`) : un paragraphe = une puce, ses lignes suivantes
  en suite (A1241) ; une liste prise = ses puces, sous-puces gardées ; un média pris avec eux passe sous la puce qui
  le précède. La puce prend le marqueur de la liste d'arrivée (points ou numéros) ; les listes numérotées touchées se
  renumérotent (`mdOlFix`).
- **Une puce sortie reste une puce** (`puSors`) : entre deux blocs, une liste d'un élément ; contre une liste, elle la
  rejoint. La liste quittée se referme ; vidée, elle disparaît sans laisser de bloc vide.
- **Plusieurs blocs** restent ensemble et dans leur ordre. Si un seul ne peut pas devenir une puce (titre, tableau,
  encadré, code, média en tête), AUCUN repère ne s'offre dans les listes et le bandeau dit pourquoi : la sélection ne
  se sépare jamais.
- Une écriture (`mdLiPose`), un seul ↶. Poser à sa place ou dans soi-même ne change rien.

**Formes refusées** (planches, options écartées par l'auteur).
- **Couper la liste** pour y loger un texte, un titre ou un tableau : dans une liste numérotée la seconde moitié
  repartirait à 1, et l'ordre d'un protocole serait faussé sans qu'on l'ait voulu.
- **Une puce sortie qui devient un paragraphe** : ses sous-puces n'auraient plus de parent, et la conversion ne serait
  pas demandée. Changer la forme reste un geste du bloc ouvert.
- **L'appui long qui prend la liste**, la puce derrière un bouton : c'est la puce qu'on a sous le doigt.

**Hors périmètre.** Une puce d'encadré, une liste dans une case de tableau (la case reste la cible, A847) ; prendre
plusieurs puces d'une même liste à la fois (on prend la puce, ou la liste) ; prendre une puce au clavier seul (la
poignée naît au survol ; une fois la puce prise, ↑ ↓ et Entrée valent comme pour un bloc).

**Témoins.** `tests.html` (neuf assertions A1257 sur `mdLiSpan`, `mdPuces`, `mdLiPose`) ; `audit-doctrine`, section
« Éditeur · A1257 » (bureau : poignée, bandeau, repères, choix du niveau, pose dans une liste numérotée et ↶, sous-puce
glissée hors liste, paragraphe en sous-puce, sélection mêlée ; téléphone : appui long, « Toute la liste », paragraphe
en fin de liste). Vérifiés capables d'échouer (départage des niveaux neutralisé ; repères non posés).
**Non vérifié** : WebKit (absent du poste, joué par la CI) ; un iPhone réel.
