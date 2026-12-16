# Lot v6.7 — la veille suit le périmètre d'un protocole (A1044-A1045)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

Demande de l'auteur (04/12/2026) : « comment automatiser encore plus les termes de veille pour que je doive de moins en
moins entrer "à la main" (éventuellement corriger lorsque nécessaire) », puis, à la proposition d'adopter d'office le
terme dominant : « traumatisme du membre inférieur comporte les entorses de cheville, de genou, les fractures, les
ruptures ligamentaires… ça englobe, mais il ne faut pas deviner, il faut rester dans le périmètre du protocole. J'ai
séparé en deux protocoles, hanche-genou et cheville-pied : la veille ne doit pas proposer du fémur dans
cheville-pied. » Décisions A (les titres de sections sortent de l'appareil) et B (l'IA traduit, MeSH vérifie) :
« oui A et B ».

## A1044 — Un protocole à plusieurs sujets est suivi sujet par sujet, borné par ses voisins (complète A885, A1041)

**Constat.** Un titre large ne dit pas ce qu'un protocole couvre. La règle d'A885 (un terme pris d'office seulement
s'il est sûr) laissait ces protocoles « À régler » ; adopter d'office le descripteur dominant (proposé, puis retiré
par l'auteur) aurait pris « Leg Injuries », qui contient les fractures du fémur, pour le protocole cheville-pied.

**Décision.**
- **Le périmètre vient des sections** (`veilleSujets`) : les titres « # » et « ## » d'un protocole, sans numérotation,
  sans les rubriques passe-partout (`VEILLE_SUJ_GEN` : « Diagnostic », « Prise en charge… », « Orientation »,
  « Antalgie »…), douze au plus ; **deux au moins**, sinon rien ne change (le titre, comme avant). Une aide n'a pas de
  périmètre : ses blocs sont des étapes, pas des sujets. Ce qui n'est pas un titre du protocole n'est jamais proposé.
- **Un descripteur par sujet**, écrit par l'IA (A1045) ou, sans elle, trouvé par la règle du titre appliquée au
  sujet (A877, A885 ; un sigle connu d'abord). **Chaque nom est vérifié dans MeSH** (`veilleMeshVerif` :
  `esearch` puis `esummary`, base `mesh`) : un nom inconnu n'est pas suivi (« le terme trouvé n'existe pas dans
  MeSH ») ; un synonyme mène au descripteur (`veilleMeshDe`).
- **La recherche porte sur la RÉUNION des sujets** (`veilleQuery(…, ou)`, `veilleRecoQuery(…, ou)`, `veilleOu`) —
  revues suivies comme recommandations ; un terme saisi « À la main » garde le croisement (ET).
- **Deux bornes, prises dans l'arbre MeSH** (`tn`, numéros d'arbre ; `veilleTnSous`) :
  · un terme **plus large qu'un autre sujet du même protocole** s'efface devant le plus précis (« large ») ;
  · un terme **égal à un terme d'un protocole voisin** — même bibliothèque, Perso compris — **ou plus large que
    lui** est retiré (« voisin », `veilleVoisins`, `veilleSjClaims`). Le découpage de l'auteur devient la règle :
    « Leg Injuries » contient « Knee Injuries » de hanche-genou, il est retiré de cheville-pied.
    *Corrigé par A1304 (lot v6.45.10) : un terme ÉGAL n'est retiré qu'à l'élément qui le suit depuis le moins
    longtemps — appliquée dans les deux sens, la borne le retirait aux deux, et ajouter un élément faisait disparaître
    les parutions d'un autre.*
- **Tout se dit et se corrige sujet par sujet** dans le réglage de l'élément, sous « Automatique » : le sujet, son
  terme ou la raison de son retrait (glyphe △ et mots), la case qui ne dit « suivi » que de ce qui l'est ; la toucher
  fait le geste qui va avec (ne plus suivre, garder ici malgré la borne, choisir un terme) ; « Changer » ouvre la
  recherche MeSH d'A1042 pour ce seul sujet ; « Revenir aux termes trouvés ». Les corrections sont gardées dans
  `veille.els[id] = {m:'sj', d}` (`-` ne pas suivre, `+` garder ici, `T:terme` un autre terme), synchronisées avec
  les réglages ; l'élément reste « Automatique » et suit ses sections quand elles changent.
  *Amendé par A1047 (lot v6.8) : une correction suit sa section renommée et le dit ; ce qui ne trouve plus sa
  section est listé (« Corrections sans section », « Oublier ») ; seuls les sujets neufs sont cherchés.*
- **Le calcul est fait une fois par état des sections** (`c.sk`, `veilleSjDu`) ; les bornes, elles, se recalculent à
  chaque lecture (`veilleSjEff`, PURE) : un voisin qui change ses termes déplace la recherche sans nouvelle demande.
  Un protocole couvert par ses sujets ne passe plus par la règle du titre (`c.ap`), ni par « À régler ».
- Les états disent « Par sujets : … » (liste de la veille, Identité de l'éditeur).

**Formes écartées.** Adopter d'office le terme dominant (deviner — la demande de l'auteur) ; une table
français → MeSH embarquée (la forme refusée d'A877) ; borner par une liste de mots interdits (« fémur ») plutôt que
par le découpage de l'utilisateur ; une case « inclure » qui resterait cochée sur un sujet retiré (vu en capture :
elle disait « suivi » de ce qui ne l'était pas).

**Non vérifié.** La forme exacte de la réponse `esummary` de la base MeSH — en particulier les numéros d'arbre
(`ds_idxlinks[].treenum`) — est celle de la documentation des E-utilities : ni ce bac à sable ni l'agent de lecture
web n'atteignent PubMed. Sans numéros d'arbre, la borne du voisin tient par le nom seulement (égalité), et la borne
« plus large » ne joue pas : le témoin le vérifie. À confirmer sur un appareil.

## A1045 — L'IA écrit le descripteur de chaque sujet ; MeSH le vérifie (amende A877 pour les protocoles)

**Décision.**
- PubMed comprend mal le français : « entorse de cheville » ne mène pas seule à « Ankle Injuries ». Si l'IA est
  branchée (A871), que l'usage « Lire une parution » est allumé et que la bibliothèque est ouverte à l'IA (A899),
  l'app envoie **le titre et les titres de sections — rien d'autre du texte** (`iaMeshPrompt`, consigne
  `IA_MESH_CONS`, contrat `IA_CONTRAT_MESH` : le plus précis sans déborder ; une rubrique ou un sujet sans
  descripteur → chaîne vide ; JSON `{"t":[…]}`, un nom par sujet, `iaMeshParse`).
- **Une demande par protocole**, quand ses sections changent ; comptée dans le plafond du jour ; jamais en session
  (la veille n'y tourne pas) ; jamais d'office d'une parution, jamais avec un article. L'IA n'est qu'une source de
  noms : rien n'est suivi sans la vérification dans MeSH, et les bornes d'A1044 s'appliquent à ses termes comme aux
  autres.
- **Sans IA, ou si elle échoue** (serveur non redéployé : `bad_request`), la règle du titre, sujet par sujet ; l'IA
  est redemandée au plus une fois par semaine (`c.sa`).
- **Serveur** : la fonction `ia` admet la tâche `mesh` (sans numéro PubMed, sans article, jamais `auto`) — **à
  redéployer**. Aucun schéma à rejouer. L'usage `lire` dit désormais « et les termes MeSH des sujets d'un
  protocole » : pas d'usage nouveau à régler, ni de consigne d'établissement nouvelle (la tâche n'en a pas).
- Registre RGPD : § 3.4 (« Le périmètre d'un protocole »), § 3.7 (une ligne au tableau), § 2 (grille repassée) ;
  la phrase de la page « Veille » le dit.

**Non vérifié sur un projet Supabase**, comme A1043 : le banc `npm run test:fn` exécute la tâche.
