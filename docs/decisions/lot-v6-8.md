# Lot v6.8 — une correction suit sa section renommée (A1047)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

Demande de l'auteur (04/12/2026), sur la limite dite d'A1044 (« les corrections restent attachées au nom du sujet et
sont perdues si tu renommes une section ») : « peut-être essayer de garder une meilleure traçabilité ».

## A1047 — Une correction suit sa section renommée ; ce qui ne trouve plus sa section se montre (amende A1044)

**Constat.** Une correction de périmètre (`veille.els[id] = {m:'sj', d}`) est rangée sous la clé du titre de la section
(`veilleSujKey`). Renommer « Fracture du pied » en « Fractures du pied et des orteils » changeait la clé : la correction
ne s'appliquait plus, sans un mot, et le sujet renommé était recherché de nouveau comme s'il était neuf. Et chaque
changement de sections refaisait la demande de TOUS les sujets chez l'IA.

**Décision.**
- **Seuls les sujets neufs sont cherchés** (`veilleSjMap`) : un sujet dont le titre n'a pas changé garde son terme,
  sans demande. Exception : des termes trouvés sans IA (`so:'tt'`) quand l'IA est branchée sont tous redemandés à
  l'IA (c'est la montée d'A1044, à l'occasion d'un changement).
- **Une correction suit sa section renommée** (`veilleSjReport`, PURE) : quand une section corrigée disparaît et
  qu'une section apparaît, la correction passe à celle dont les mots du titre recoupent le mieux les siens (Jaccard sur
  les mots de trois lettres et plus, hors mots vides : la moitié au moins) ; à défaut, à la section neuve qui prend sa
  PLACE (même rang) et partage au moins un mot avec elle. Jamais deux corrections sur une même section, jamais sur une
  section qui a déjà la sienne. Ce n'est pas deviner un sujet : c'est reconnaître le même, renommé.
- **Le report se dit** : la rangée porte « · reportée de « Fracture du pied » » (`veille.els[id].r` : clé neuve → nom
  d'alors). Le nom de la section corrigée est gardé avec la correction (`veille.els[id].n`, posé au geste).
- **Ce qui ne trouve plus sa section n'est ni appliqué ni perdu en silence** : la fenêtre liste « Corrections sans
  section (section renommée ou retirée) », chacune avec son nom d'alors, ce qu'elle disait (« pas suivi », « gardé
  malgré la borne », « → terme ») et « plus appliquée » ; « Oublier » la retire. Rien n'est effacé sans geste.
- `n` et `r` sont nettoyés par `sanitizeVeille` (chaînes de 80 caractères au plus, clés par `veilleSujKey` et
  `badKey`, seulement pour une clé corrigée) et synchronisés avec les réglages, comme `d`.

**Formes écartées.** Une similarité plus lâche (un seul mot commun, partout) : « Fracture du pied » irait à « Fracture
de Maisonneuve » — une correction posée sur un autre sujet est pire qu'une correction montrée sans section.
Demander à l'IA de rapprocher les anciens et les nouveaux titres : une demande de plus pour ce qu'une règle simple
tient, et l'auteur voit le résultat. Un identifiant stable par section, écrit dans le texte : le Markdown est celui
de l'auteur, on n'y écrit rien.
