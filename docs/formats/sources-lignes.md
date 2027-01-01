# Format commun : d'où vient une ligne (A1583)

Ce format est le même dans l'application web et dans l'application native. Il est tenu des deux côtés par les mêmes exemples de contrôle,
[`sources-lignes.json`](sources-lignes.json) : chaque exemple dit ce qui est **lu** et ce qui est **gardé**. Changer une règle d'un côté,
c'est changer ce fichier, ses exemples et l'autre côté.

Une source dit **d'où vient** une ligne. Elle ne dit jamais que la ligne est juste, et rien ne se calcule à partir d'elle.

## Où il s'écrit
- **Protocole** : `lines`, une liste d'au plus 600 lignes, dans la ligne du protocole elle-même. Le texte (`body`) ne change pas et ne
  porte aucune marque.
- **Aide** : `src`, une liste d'au plus 5 sources, sur une étape ou un repère du pool `items`, sur un bloc (`blocks`, donc une décision et
  ses réponses), un minuteur (`timers`) ou un compteur (`counters`). Un délai ou un critère vient d'un texte autant qu'une étape.
- Sans source, la clé est **absente**. Une version qui ne sait rien afficher garde tout.
- **Une liste vide veut dire « retirées exprès »**, et une clé absente (ou `null`) « je ne connais pas les sources ». L'application n'écrit
  `[]` que lorsqu'on vient de retirer la dernière source ; reçue, elle est gardée telle quelle. Voir « Un appareil ancien ».

## Une ligne de protocole
| Clé | Sens | Borne |
|---|---|---|
| `id` | identifiant de la ligne | obligatoire ; absent, refusé ou déjà pris : il est refait |
| `t` | la ligne telle qu'elle était écrite quand on a noté sa source, sans marque de mise en forme | obligatoire, 240 caractères |
| `h` | le titre de sa section, pour départager deux lignes de même texte | 120 caractères |
| `s` | ses sources | 1 à 5 |

Une ligne sans texte ou sans source valable n'est pas gardée. L'ensemble est borné à 400 000 caractères une fois écrit : au-delà, les
dernières lignes ne sont pas gardées.

### Retrouver une ligne (exemples `retrouver`)
Le texte d'une ligne se lit sans sa mise en forme, espaces réunis, 240 caractères ; sa section est le dernier titre (`#` à `###`) au-dessus.
Chaque ligne du texte ne sert qu'une fois. Dans l'ordre :
1. texte identique **dans la même section** ;
2. texte identique ailleurs ;
3. la plus ressemblante, à partir de **0,6** dans la même section et de **0,8** ailleurs.

La ressemblance est la part de paires de lettres communes (coefficient de Dice, avec leurs répétitions), accents, casse et espaces repliés.

### Suivre une ligne pendant qu'on écrit (exemples `suivre`)
On compare le texte d'avant et celui d'après. Les lignes avant et après la zone changée gardent leur source. Dans la zone, dans l'ordre :
identique ; à la même place si le nombre de lignes n'a pas changé, à partir de **0,3** ; la plus ressemblante à partir de **0,5** ; une ligne
déjà perdue dont le texte exact revient ; une ligne recollée au bout d'une autre (8 caractères au moins) lui donne ses sources.
`t` et `h` prennent alors le texte d'aujourd'hui, `id` et `s` ne changent pas. Une ligne introuvable garde son entrée jusqu'à la sortie de
l'éditeur, puis s'en va.

## Une source
| Clé | Sens | Borne |
|---|---|---|
| `k` | la sorte : `pdf`, `tab` (tableau de travail), `pub` (publication), `proto` (autre protocole), `note` | obligatoire |
| `d` | l'identifiant du document (PDF ou tableau) | identifiant sûr |
| `f` | l'empreinte du fichier, la même que celle des annotations (A1501) : elle dit si le document a changé | 8 à 64 caractères `[0-9A-Za-z]` |
| `p` | la page, **comptée de 0**, comme une annotation | entier, 0 à 9999 |
| `g` | la place du passage : 8 nombres par ligne de texte, dans le repère des annotations (`q` d'un surlignage) | 160 nombres |
| `a` | l'annotation d'où vient le passage | identifiant sûr |
| `q` | le texte d'origine, mot pour mot | 600 caractères |
| `n` | le nom du support, ou le texte de la note | 200 caractères |
| `u` | la publication, clé de la veille (`pm:12345678`, `fx:has:…`) | 80 caractères `[A-Za-z0-9:._-]` |
| `e`, `l` | l'élément d'où vient la ligne, et l'identifiant de sa ligne | identifiants sûrs |
| `at` | la date où la source a été notée, en millisecondes | entier positif |

**Ce qu'il faut au moins** : `pdf` et `tab` veulent `d`, `q` ou `n` ; `pub` veut `u` ou `n` ; `proto` veut `e` ou `q` ; `note` et une
sorte inconnue veulent un de `q`, `n`, `d`, `u`, `e`. Sinon la source n'est pas gardée.

**Une sorte inconnue survit** (`[a-z]{1,12}`), réduite aux champs ci-dessus : une version plus récente peut en ajouter une sans que les
autres l'effacent. **Un champ inconnu, lui, ne survit pas** : en ajouter un demande d'abord une version qui le garde, des deux côtés.

Un « identifiant sûr » suit la règle de toute l'application : `[A-Za-z0-9_-]{1,64}`, hors des noms hérités d'un objet (`__proto__`,
`constructor`, `toString`…). Un texte se coupe aux bornes en unités UTF-16, et perd ses espaces aux deux bouts.

## Ce qui suit quand un identifiant change
- **Un document prend un identifiant neuf** (copie vers un autre espace, import, versement) : `d` suit, comme les liens du texte.
- **Le document n'est pas venu** : la source perd `d` et garde son texte, son nom et sa page. Elle ne doit jamais s'accrocher à un
  document d'ici qui porterait le même identifiant (A669).
- **Un élément prend un identifiant neuf** : `e` suit, comme « Voir aussi » (A1557, A1575).
- **Un protocole versé dans un autre** : ses lignes s'ajoutent à celles de la cible.
- **Un document retiré à la main** : la source reste telle quelle. Elle **ne retient pas** le fichier : un document qu'on a retiré s'en va.
- Un `d` n'ouvre un document que si l'élément le porte encore dans `docs`.

## Mettre à jour un élément qui existe
Le format suffit à une mise à jour, sans champ de plus :
- **le support a changé** : son empreinte n'est plus `f`, ou l'auteur dit qu'un autre document le remplace ;
- **ce qui a changé** se voit en cherchant `q` dans le nouveau texte : retrouvé mot pour mot, retrouvé autrement, ou absent. L'ancien
  fichier n'est pas nécessaire, le texte d'origine est gardé ;
- **les lignes concernées** sont celles qui portent une source de ce document (`d`) ;
- **une fois la ligne revue**, sa source est **remplacée** (`d`, `f`, `p`, `g`, `q`, `at` du nouveau support), que la ligne ait changé ou
  non ; `t` et `h` prennent la ligne d'aujourd'hui, `id` ne change pas. Une ligne complétée par un second support **ajoute** une source ;
- **l'ancien état** reste dans « Versions précédentes », pas dans la source ;
- **où l'on en est** (lignes revues, passages écartés) n'est pas une source : cela appartient à la séance de travail.

## Un appareil ancien (A1588)
Une version qui ne connaît pas ces clés enregistre l'élément sans elles. Le serveur les remet (`src_garde`, `supabase/schema.sql`), sur
`lines` d'un protocole et, par identifiant, sur `src` des `items`, `blocks`, `timers` et `counters` d'une aide :
- absente ou `null` : l'ancienne valeur revient, et `updated_at` avance d'une milliseconde ;
- `[]` : retirée, la clé est rangée absente ;
- protocole sans `body`, aide sans `items` ni `blocks` (supprimés pour de bon) : rien ne revient.

Une version qui vient d'apprendre ce format **relit les éléments qui portent des sources avant d'en écrire** : reçus par la version d'avant,
ils ont la même date des deux côtés et ne reviendraient jamais d'eux-mêmes.

## Ce qui ne part pas
Une réponse d'IA n'apporte jamais de source : `lines` et `src` sont retirés à cette porte.

Une **session partagée** ne transmet jamais `src` : un texte d'origine et un nom de document n'ont rien à faire chez l'invité (règle 15).
