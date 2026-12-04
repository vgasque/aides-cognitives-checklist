# Journal des modifications

## [6.12.2] — 2026-12-04
Revenir à sa place, et quelques alignements (A1093-A1095). Rien à faire sur le serveur ; aucun changement du modèle.

- **« Modifier » puis « Retour » ne remonte plus en haut (A1093).** La lecture d'une aide revient à la hauteur
  qu'elle avait ; celle d'un protocole revient à la ligne où l'on écrivait dans l'éditeur, même si l'on y a défilé.
  Le retour système fait de même.
- **L'éditeur d'un protocole s'ouvre sur la partie lue (A1093).** « Modifier » sur un protocole défilé ouvre
  l'éditeur sur la même ligne, à la même hauteur, au lieu du début.
- **Bibliothèques, au bureau et sur tablette : la liste garde sa hauteur (A1093)** après « Sélectionner », ✕ et le
  retour d'une aide ouverte. Choisir une autre bibliothèque ou catégorie arrive toujours en haut.
- **Le titre d'une recherche est aligné sur ses filtres et ses résultats (A1094)**, au bureau ; le titre de l'accueil
  suit.
- **« Gérer » des collections, au bureau et sur tablette, ouvre un menu sous le bouton (A1095)**, comme les autres
  choix ; la feuille du bas reste au téléphone.

## [6.12.1] — 2026-12-04
La veille ne repart plus de zéro au lancement (A1092), et un élément au titre français trouve son terme (A1089-A1090).
Rien à faire sur le serveur : la tâche `mesh` de la fonction `ia` existe depuis la 6.7.

- **L'état de la veille survit au lancement (A1092).** Depuis la 6.7, dès qu'un protocole était suivi par sections,
  la relecture de l'état au démarrage échouait sans rien dire : la veille repartait éteinte, sans les « Pas de veille »
  ni les parutions écartées, et ce vide était enregistré par-dessus. Ce n'était pas la mise à jour mais chaque
  lancement à froid. Corrigé ; un état illisible est désormais mis de côté au lieu d'être écrasé. Les choix perdus
  avant cette version sont à refaire une fois.
- **Le titre aussi cherché en expression entière (A1089).** « État de mal tonico-clonique » perdait « mal » (trop
  court) et son trait d'union ; le titre entier est désormais cherché d'abord, puis ses mots comme avant.
- **L'IA branchée écrit le terme MeSH d'un titre (A1090).** Ce qui ne servait qu'aux protocoles à plusieurs sections
  vaut pour tout élément dont le titre ne donne pas de terme sûr : l'IA écrit le descripteur (« Status
  Epilepticus »), l'app le vérifie dans MeSH, et le réglage le dit (« terme écrit par l'IA »). Seul le titre part,
  au plus une fois par semaine et par élément, avec l'usage « Lire une parution » allumé et la bibliothèque ouverte à
  l'IA. Registre RGPD § 3.4 et § 3.7 mis à jour.

## [6.12.0] — 2026-12-04
Un protocole porte 20 Mo d'images (A1091). Rien à faire sur le serveur ; aucun changement du modèle. **Mettre à jour
tous ses appareils** avant d'y ouvrir un protocole de plus de 17 Mo d'images : une version antérieure en couperait
ce qui dépasse sa limite de lecture.

- **20 Mo par protocole, 10 par aide.** Le compteur, la compression proposée, l'ajout, le collage et l'import suivent
  le plafond de l'élément. L'aide garde 10 Mo : elle sert en session, et ses images de blocs comptent double.
- **Une image très lourde ne fait plus échouer la lecture.** Le contrôle d'une image cédait vers 5 M de caractères
  (≈ 3,9 Mo), avant sa propre limite de 6 M ; il est désormais linéaire.
- **Un protocole trop lourd attend ses images au lieu d'être refusé.** Si l'envoi des images échoue, un protocole qui
  les porte encore dépasserait la limite du serveur : il reste « à envoyer » sur l'appareil, la synchro le dit, et il
  repart allégé quand ses images sont parties.
- **La frappe reste fluide.** Le brouillon gardé toutes les 2,5 s ne recopie plus les images déjà enregistrées.
  Mesuré à 20 Mo sur un processeur ralenti ×4 : 1,3 s de blocages pour 20 frappes au lieu de 4,3 s.
- **Ce qui reste.** Chaque enregistrement automatique écrit encore l'élément entier : ≈ 0,4 s sur un téléphone modeste
  à 20 Mo, une fois par pause de frappe.

## [6.11.0] — 2026-12-04
Les corrections de l'audit design (A1071-A1088). Rien à faire sur le serveur ; aucun changement du modèle des aides
ni des protocoles.

- **Catalogue.** L'ombre des colonnes n'est plus coupée (un rectangle gris les entourait). Sur tablette debout, le
  catalogue se parcourt comme au téléphone : les bibliothèques, puis la liste en pleine largeur. Au bureau et sur
  tablette couchée, les volets restent.
- **Bureau.** Suivi, Moi et Sessions prennent le même bord gauche que l'Accueil. Le texte d'un protocole est centré
  dans la fenêtre, son sommaire reste à gauche.
- **Éditeur d'aide.** Le titre d'un bloc, une étape et sa réponse attendue passent à la ligne au lieu d'être coupés.
  Les pastilles de section passent à la ligne. L'aperçu du schéma s'ajuste à la largeur de son cadre.
- **Zoom.** Une seule barre partout : « − · % · + · Largeur ». Le schéma s'ouvre ajusté ; zoomer quitte
  l'ajustement, « Largeur » y revient.
- **Bibliothèques.** « Quitter » passe derrière « ⋯ » (plus de ligne rouge permanente). « Nouvelle bibliothèque »
  s'ouvre sur une seule action ; « Personne n'est invité » et « Créer plutôt une collection » n'apparaissent qu'en
  validant sans invité. Au téléphone, « Refuser » et « Rejoindre » passent sous le texte de l'invitation.
- **Moi.** Ouverte depuis une aide, la fenêtre montre la même racine à rangées que le lieu « Moi ».
- **Administration.** L'onglet qui déborde se voit (fondu). « Approuver » est en contour, plein au survol de sa rangée.
- **Partager.** La feuille dit « Préparation… » tant que le code n'est pas affiché. Un serveur injoignable se lit
  dans la ligne d'état, plus dans une notification posée sur les consignes.
- **Mots et états vides.** « Terminé » ferme les réglages d'une étape et d'un minuteur (« OK » disparaît).
  « Apprendre » ne dit plus « Indisponible pendant une session en cours ». L'accueil vide s'intitule « Accueil ».
  Le suivi d'un élément sans note le dit. « Accès direct · épinglés » au téléphone. Le numéro de version est lisible.
- **Deux échelles tenues.** Les transitions emploient trois durées et deux courbes (`check-motion`). Les boutons
  reviennent sur 32 · 40 · 44 · 56 (`check-controls`) : « Reprendre », « Continuer » en « Tout voir » et les actions
  de « Partager » passent de 48 à 44 px.
- **Non fait, et dit** (A1086) : « Essayer » garde son mot au téléphone (A520) ; les rangées de 48 px ne sont pas
  touchées.

## [6.10.3] — 2026-12-04
Un protocole illustré s'ouvre vite (A1070). Rien à faire sur le serveur ; aucun changement du modèle ; le plafond de
10 Mo d'images par aide ou par protocole ne change pas.

- **Les images ne sont plus recopiées dans la page.** Chaque photo y était écrite deux fois, pour l'affichage et pour
  l'agrandissement. Elle se montre désormais par une adresse locale, faite une fois et resservie. Mesuré avec un
  processeur ralenti six fois (un téléphone d'entrée de gamme) : ouvrir un protocole de 20 Mo d'images passe de 2,3 à
  2,8 s à 0,7 à 1 s la première fois, puis à environ 0,2 s.
- **Préparé à l'avance.** Les protocoles illustrés que vous ouvrez le plus, et ceux qu'une aide cite dès qu'on l'ouvre,
  sont préparés en fond, quand l'app est au calme : ils s'ouvrent en 0,2 s environ même la première fois.
- **L'éditeur d'un protocole illustré s'ouvre aussi plus vite** (10 Mo d'images : 3,7 s → 2,3 s, même téléphone).

## [6.10.2] — 2026-12-04
La veille ne s'éteint plus à la mise à jour, et un appareil n'efface plus les choix d'un autre (A1052-A1053). Rien à
faire sur le serveur ; aucun changement du modèle des aides ni des protocoles.

- **Une veille qui tournait le reste (A1052, amende A1025).** Avant la 6.5, la veille tournait toujours. Un état écrit
  par une version d'avant (sur l'appareil comme sur le compte) vaut donc « activée », même sans trace d'usage : une
  recherche en échec ne datait rien, et l'état du compte ne portait ni la dernière recherche ni les recherches gardées.
  Une installation neuve reste éteinte.
- **Les choix par élément se fusionnent un par un (A1053, amende A875).** « Pas de veille », « À la main » ou
  « Automatique » voyageaient dans le bloc des réglages, que l'appareil le plus récent recopiait en entier. Un appareil
  sans ces choix effaçait donc ceux des autres dès qu'il touchait un réglage, par exemple en activant la veille.
  Désormais chaque choix est daté et fusionné seul : le plus récent gagne, et un choix d'avant, non daté, est toujours
  gardé. Limite : un appareil resté sur une version d'avant peut encore recopier le bloc entier ; mettez-les à jour.
- **La carte « Activer la veille » prend la largeur de la page**, comme le sélecteur au-dessus.

## [6.10.1] — 2026-12-04
Un élément illustré s'édite sans à-coups (A1051). Rien à faire sur le serveur ; aucun changement du modèle ; le plafond
de 10 Mo d'images par aide ou par protocole ne change pas.

- **Taper ne recopie plus les images.** Chaque frappe faisait du brouillon une copie entière, images comprises, pour
  savoir s'il avait changé ; chaque pause deux de plus, et l'annulation (↶) en gardait jusqu'à vingt. Le brouillon se
  compare et se copie désormais sans recopier ses images, au même résultat. Mesuré avec un processeur ralenti quatre
  fois (un téléphone moyen) : une touche dans un protocole de 20 Mo d'images passe de 4 à 5 s à environ 0,1 s.
- **L'éditeur s'ouvre plus vite** (−35 à −45 %) et prend moins de mémoire (48 Mo au lieu de 70 pour 10 Mo d'images) :
  une image n'est plus revérifiée en entier à chaque rendu, une seule fois.

## [6.10.0] — 2026-12-04
Un cas libre se lance avec la source de votre choix (A1050). Rien à faire sur le serveur ; aucun changement du modèle
des aides ni des protocoles.

- **« Avec quelle source ? »** « Un sujet hors de vos aides » demande désormais un choix, retenu d'une fois sur
  l'autre : un document, une recommandation de PubMed, ou sans source (comme en 6.9).
- **Sur un document.** Un PDF de vos bibliothèques, ou joint. Son texte est lu sur l'appareil et part avec la
  demande ; le PDF lui-même ne part pas.
- **Sur une recommandation de PubMed.** Une recommandation récente du lieu, tirée au hasard et lue sur son résumé.
  La requête est fixe : aucun mot de vos aides ne part vers PubMed.
- **Chaque ligne vérifiée.** Sourcée, chaque ligne de la correction porte la phrase du document qui la fonde, et l'app
  la retrouve mot pour mot. Une ligne dont la phrase est introuvable n'est pas affichée, et c'est dit. La correction
  nomme sa source (nom du document, ou PMID, titre, revue et année).

## [6.9.0] — 2026-12-04
Les cas cliniques suivent leur lieu, et un cas peut porter sur un sujet hors de vos aides (A1048-A1049). Rien à faire
sur le serveur ; aucun changement du modèle des aides ni des protocoles. Le § 2 réglementaire a été réécrit avant le
code (« Le cas clinique ciblé sur son lieu, et le cas libre corrigé par une IA »).

- **La correction d'un cas s'arrête à son lieu.** Un cas « Régulation » n'est plus corrigé par toute une aide écrite
  pour le SMUR. L'IA cite ce que votre texte dit de faire dans ce lieu ; l'app retrouve chaque extrait mot pour mot.
  Sous « Votre texte, en régulation », seules ces lignes sont à l'écran ; le reste est replié (« + 1 rubrique non
  citée pour ce lieu »). La relecture juge contre ces seuls extraits.
- **Un texte qui ne dit rien d'un lieu.** Aucun cas n'est joué, un mot le dit, et l'élément n'est plus proposé pour
  ce lieu (il reste au choix dans la liste).
- **Le cas libre.** « Un sujet hors de vos aides », dans la feuille « Un cas clinique » : l'IA choisit le sujet et
  écrit la correction, étiquetée « Correction écrite par une IA · non sourcée, à vérifier ». Aucun texte de vos aides
  ne part ; une dose, dans l'énoncé ou la correction, refuse le cas entier. Le cas de la semaine d'un lieu que
  l'élément ne traite pas devient un cas libre (« Régulation · Sujet libre »).

## [6.8.0] — 2026-12-04
Une correction de veille suit sa section renommée (A1047). Rien à faire sur le serveur ; aucun changement du modèle
des aides ni des protocoles.

- **Renommer une section garde sa correction.** Une correction de périmètre (« ne pas suivre », « garder ici », un
  autre terme) passe à la section renommée : celle dont le titre partage la moitié de ses mots au moins, ou, à
  défaut, celle qui prend sa place et partage un mot avec elle. La rangée le dit : « reportée de « Fracture du
  pied » ».
- **Rien ne se perd en silence.** Une correction dont la section a été retirée, ou renommée trop loin, est listée
  sous « Corrections sans section », avec son nom d'alors et ce qu'elle disait ; « Oublier » la retire.
- **Seuls les sujets neufs sont cherchés** quand les sections changent : les autres gardent leur terme, sans
  nouvelle demande à l'IA.

## [6.7.1] — 2026-12-04
La recherche hebdomadaire du serveur se dit dans la carte d'état de la veille (A1046). Rien à faire sur le serveur.

- **« Cherchée aussi par le serveur, chaque semaine : dernier passage le … »** remplace la phrase isolée « Préparée par
  le serveur le … ». Elle est la seconde ligne, en petit et en gris, de la carte « Vérifiée le … · n éléments suivis ».
  Si la lecture par l'IA s'est arrêtée, la raison s'ajoute dans la même carte, avec son glyphe △.

## [6.7.0] — 2026-12-04
La veille suit le périmètre d'un protocole (A1044-A1045). **Serveur : la fonction `ia` est à redéployer**
(`supabase functions deploy ia`) ; aucun schéma à rejouer. Sans ce redéploiement, les termes se trouvent d'après
PubMed, sujet par sujet, sans l'IA ; tout le reste marche comme avant. Aucun changement du modèle des aides ni des
protocoles.

- **Un protocole à plusieurs sujets est suivi sujet par sujet.** Ses titres de sections (« # » et « ## », sans les
  rubriques comme « Diagnostic » ou « Orientation ») forment son périmètre ; chaque sujet reçoit un terme MeSH,
  vérifié dans MeSH, et la veille cherche leur réunion. Rien n'est deviné : ce qui n'est pas un titre du protocole
  n'est jamais proposé.
- **L'IA branchée écrit les termes** (le titre et les titres de sections partent chez elle, rien d'autre du texte),
  une fois par protocole, quand ses sections changent, dans le plafond du jour. Sans IA, chaque sujet est cherché
  dans PubMed comme un titre.
- **Les protocoles voisins se bornent** : dans une même bibliothèque, un terme déjà suivi par un autre protocole, ou
  plus large que lui, est retiré (« Leg Injuries » englobe le genou de « Trauma hanche-genou » : retiré de
  « Trauma cheville-pied ») ; un terme plus large qu'un autre sujet du même protocole s'efface devant lui.
- **Tout se corrige sujet par sujet**, sous « Automatique » : ne plus suivre un sujet, le garder malgré la borne,
  changer son terme par la recherche MeSH, revenir aux termes trouvés. L'élément suit ses sections quand elles
  changent. Les listes disent « Par sujets : … ».
- La page « Veille » et le registre RGPD (§ 2, 3.4, 3.7) disent que les titres de sections partent.

## [6.6.0] — 2026-12-04
La veille trouve ses termes, et une lecture peut porter l'article (A1041-A1043). **Serveur : la fonction `ia` est à
redéployer** (`supabase functions deploy ia`) ; aucun schéma à rejouer. Sans ce redéploiement, joindre un article
est refusé et l'écran dit que le serveur est à mettre à jour ; tout le reste marche comme avant. Aucun changement du
modèle des aides ni des protocoles.

- **Veille › termes proposés** : quand le titre d'un élément ne donne pas de terme sûr (« les articles trouvés
  d'après son titre parlent de sujets différents »), son réglage propose les descripteurs MeSH les plus fréquents de
  ces articles, avec leur compte (« ＋ Leg Injuries · 6 sur 14 »). Un toucher en choisit un : l'élément passe « À la
  main ». Rien de plus ne part de l'appareil.
- **Veille › « Chercher un terme MeSH »**, dans le réglage « À la main » : un mot anglais, « Chercher dans MeSH » (ou
  Entrée), et les descripteurs qui y répondent s'affichent ; un toucher les ajoute. Le mot cherché part chez PubMed,
  rien d'autre (registre § 3.4).
- **Veille › « Lire avec une IA » commence par un choix** : lire le résumé de PubMed, comme avant, ou l'article que
  vous avez — « Joindre le PDF… » (lu sur cet appareil) ou « Coller le texte… » (celui d'un convertisseur de PDF, par
  exemple). Le texte de l'article remplace le résumé, et chaque phrase citée par l'IA y est retrouvée mot pour mot.
  Chez Claude, Gemini et ChatGPT, le PDF part aussi (« Joindre aussi le PDF », coché d'office) : l'IA voit les tableaux
  et les figures, pour plus de tokens. Mistral reçoit le texte seul. Une note rappelle de vérifier qu'on a le droit de
  transmettre l'article à une IA ; ni l'application ni son serveur ne le gardent.
- **Les parutions de la HAS et de la revue de la SFMU** se lisent aussi, sur l'article joint. Après une lecture
  d'office, « Voir la lecture » propose de faire lire l'article.
- La lecture d'office et la veille app fermée lisent toujours le résumé, jamais un article.

## [6.5.3] — 2026-12-04
Trois corrections d'après les retours de l'auteur (A1038-A1040). Rien à faire sur le serveur ; aucun changement du
modèle des aides ni des protocoles.

- **Apprendre › les cas de la semaine** : un cas compte comme fait dès que la correction est montrée (plus seulement
  après « Alors, vous l'aviez ? ») et s'affiche « ✓ fait cette semaine · revoir le cas ». Le toucher de nouveau
  réaffiche le même cas **sans redemander à l'IA** : le texte écrit la première fois est gardé sur l'appareil pour la
  semaine. Un cas commencé puis arrêté dit « commencé · reprendre le cas », sans nouvelle demande non plus.
  « Changer de chapitre » reste un geste qui demande un nouveau cas.
- **Apprendre sans IA › textes à trous** : une ligne à compléter montre ce qui la précède dans sa liste (la phrase qui
  l'introduit, la ligne d'avant), en gris. Une ligne qui commence par « OU », « ET », « sauf »… sans rien au-dessus
  n'est plus proposée.
- **Import (Notion…) › images** : le plafond se dit comme un TOTAL — « 24 images · 11,4 Mo au total — 10 Mo au plus
  par protocole » ; aucune image seule n'a besoin de faire 10 Mo. L'exemple « à 100 % » de la feuille de compression est
  désormais la plus lourde des images les plus compressées, et la qualité se dit en plage (« 70 à 78 % »).

## [6.5.2] — 2026-12-04
Deux retours sur l'accueil du téléphone (A1036-A1037). Rien à faire sur le serveur ; aucun changement du modèle.

- **Le champ de recherche passe sous le bandeau du titre** quand on fait défiler l'accueil ou les Bibliothèques : il
  passait par-dessus « Accueil » et « ＋ Créer ».
- **Le petit titre en haut ne nomme plus que ce qu'on parcourt** : une collection repliée ne remplace plus « Accueil » ;
  une collection dépliée donne son nom tant qu'on est dans son contenu, puis « Accueil » revient — on ne voit plus le nom
  d'une autre collection qu'on ne fait que longer.

## [6.5.1] — 2026-12-04
Trois retours sur la v6.5.0 (A1033-A1035). Rien à faire sur le serveur ; aucun changement du modèle.

- **« Veille et IA » est une page de Moi**, comme « Affichage et alarmes » : « ‹ Moi », grand titre, cartes pleine
  largeur — ce n'est plus une fenêtre. « Réglages détaillés », « Consommation » et « Réglages de veille » s'y ouvrent
  comme des pages, avec « ‹ Veille et IA » ; le retour du système remonte d'une page à la fois. Depuis Suivi › Veille
  › « Réglages », la fenêtre reste.
- **Les onglets du téléphone** (Accueil, Bibliothèques, Suivi, Moi) se partagent la barre à parts égales : « Suivi »
  et « Moi » n'étaient plus serrés à droite. « Bibliothèques » garde la largeur de son mot.
- **En thème sombre, le sélecteur À faire · Veille · Apprendre** se détache de la page (fond de carte, bord, pastille
  plus claire) : on voit que c'est lui qui change la vue. Le thème clair ne change pas.

## [6.5.0] — 2026-12-03
L'audit d'interface mis en œuvre, en huit parties (A959-A1032) : toutes les propositions des 23 planches, variante A
quand il y avait un choix. Rien à faire sur le serveur ; aucun changement du modèle des aides ni des protocoles.
Non vérifié sur un vrai iPhone (WebKit absent du poste de publication) : en particulier le champ de recherche en tête
de l'accueil, clavier ouvert.

**Avant la session, le menu ⋯ d'une aide**
- Avant la session, l'écran d'une aide commence par « Quand l'utiliser » : le sur-titre « Avant la session » et
  la carte « Prendre en main cette aide » sont retirés.
- Les états « à relire », « brouillon », « à compléter » se lisent en texte gris dans la ligne d'information ; une
  aide d'exemple dit « exemple ».
- Le bouton de départ dit « Démarrer », sur une ligne.
- S'entraîner : une seule porte, la touche « ▲ Exercice ». Elle propose « Exercice libre » ou « Exercice guidé »
  et le choix démarre aussitôt ; il n'y a plus d'exercice « armé » à confirmer.
- Menu ⋯ d'une aide en session : Moniteur, Partager la session…, Recommencer le parcours, Thème — rien d'autre.
- Menu ⋯ avant la session : Modifier en premier, Partager la session…, Ajouter à une collection…, Exporter…
  (fichier ou PDF), Plus › (versions, dupliquer, lien direct, historique des sessions). « Thème » se règle dans
  Moi › Affichage.
- En lecture seule, le menu ne montre plus « Modifier » grisée : une ligne dit « Lecture seule dans « … » ».
- « Ma version écrasée » s'appelle « Versions ».

**La session au téléphone**
- En session au téléphone, la touche « Fin » du quai garde une zone touchable d'au moins 44 px de large, quel que soit
  le nom de la complication voisine (elle tombait à 32 px à côté de « Bronchospasme ») ; c'est le nom le plus long qui
  cède.
- L'en-tête de session tient sur une ligne : le titre, puis le discriminant (« · adulte »), qui n'est plus seul en tête
  de ligne. La catégorie n'est plus répétée dans la barre d'une aide.
- Dans la capsule, le nom du minuteur prêt s'écrit en entier quand le compteur voisin peut lui céder de la place
  (« ▸ CYCLE RCP », plus « CYCLE RC »).
- Sous un bloc, « Cochez les 4 restantes » devient un texte, « 4 étapes restantes » ; le bouton « Continuer — … → »
  n'apparaît que lorsque le bloc est coché, à la même place.
- Le bouton « Vérifier » d'un bloc s'appelle « Relire à voix haute » (le guide et le glossaire suivent).
- Sur l'accueil, « Terminer… » s'écrit « Terminer ». Au quai, la touche reste « Fin » : « Terminer » n'y tient pas
  sans réduire les autres mots.

**« Tout voir »**
- **« Tout voir » : un mot, une porte, trois vues.** Avant la session, l'en-tête porte un seul bouton « Tout voir »
  (à la place de « Page ») ; il ouvre une feuille à trois vues, Liste · Page · Schéma. En session, « Tout voir » au
  quai montre les mêmes trois vues. La Liste est l'ancienne feuille « Se repérer ». Le bouton « Schéma » de l'en-tête
  au bureau disparaît : le schéma est une vue de « Tout voir ».
- **La dernière vue choisie est retenue sur l'appareil** (Liste, Page ou Schéma) ; sans choix, « Tout voir » s'ouvre
  sur la Page, comme avant.
- **Tablette tenue debout :** en « Tout voir », la colonne des minuteurs se replie dans la capsule, comme au
  téléphone ; la feuille tient à 100 % sans défiler de côté (ACR d'exemple, 820 × 1180). Les minuteurs restent à un
  toucher (la capsule) et reviennent en colonne dès qu'on quitte « Tout voir » ou qu'on tourne la tablette.

**Navigation, « Suivi », « Moi »**
- **Navigation : les mêmes quatre lieux au téléphone et au bureau** — Accueil, Bibliothèques, Suivi, Moi. Le bureau
  passe de 7 entrées à 4.
- **« Suivi », un lieu neuf** : À faire, Veille et Apprendre y sont trois onglets, au téléphone comme au bureau. Ils
  quittent « Moi » (téléphone) et la colonne (bureau).
- **« Sessions » devient une rangée de l'accueil** (« historique, rejoindre ») ; la bande d'une session en cours
  reste en tête de l'accueil.
- **Au téléphone, la recherche est un champ en tête de l'accueil et des Bibliothèques**, à la place du bouton rond
  de la barre d'onglets.
- **« Moi » en cinq rangées d'une ligne** : le compte, « Affichage et alarmes », « Veille et IA », « Données »,
  « Prendre en main ». « Exporter mes données », « Un problème ? » et les étiquettes du journal sont dans
  « Données ».
- **« Mes collections » se gèrent aux Bibliothèques** (téléphone) et dans la colonne (bureau).
- **La page « Liens et raccourcis » disparaît** : les cinq adresses de l'application sont dans « Prendre en main ».
- **La version s'écrit une seule fois**, au pied de « Moi ».

**Éditeurs, protocoles, versions**
- Au téléphone et sur tablette en portrait, l'éditeur d'aide s'ouvre sur un sommaire d'un écran : une rangée par
  section (Identité, Quand l'utiliser, Ne pas oublier, le Parcours bloc par bloc, À tout moment, Minuteurs et
  compteurs, Repères, références, contexte) et la rangée des remarques. Toucher une rangée ouvre la section seule ;
  « ‹ » ramène au sommaire. Aucune saisie ne se perd en changeant de section. Au bureau, la page longue reste.
- Au téléphone, le bouton flottant « Ajouter » disparaît : chaque section porte son « ＋ Ajouter ». Les pastilles
  collantes et « Modifier ⌄ » de l'Identité disparaissent aussi.
- Dans l'éditeur d'aide, « Relecture · n » se lit « n remarque(s) ».
- Corrigé : « Ajouter › Bloc d'étapes » pouvait ouvrir une revue « à tout moment » au lieu du bloc ajouté.
- Protocole en lecture : « Brouillon » se dit une fois, sous le titre, avec sa conséquence (« pas encore validé pour
  l'usage clinique ») ; le bandeau et la pastille d'en-tête sont retirés.
- Protocole : « Modifier » dans l'en-tête pour qui peut modifier ; le bouton de thème quitte l'en-tête (il est dans
  le menu ⋯ et dans Moi › Affichage).
- Éditeurs : « Document (PDF) » ouvre directement le sélecteur de fichier tant qu'aucun PDF n'existe à proposer.
- « Versions précédentes » : chaque version dit d'où elle vient (« avant modification », « remplacée par un autre
  appareil ») ; « Ma version écrasée » devient « Versions ».
- Un protocole garde désormais une version avant chaque séance de modification, comme une aide. Ouvrir un éditeur
  puis le quitter sans rien changer ne crée plus de version.

**Import, Bibliothèques**
- **Importer plusieurs fichiers d'un geste ouvre un seul atelier** : une rangée par élément, avec son fichier
  d'origine en petit, sa bibliothèque et sa catégorie ; un seul « Importer n éléments ». Avant : un atelier par
  fichier, l'un après l'autre.
- Un fichier illisible parmi plusieurs n'arrête pas les autres : il est nommé dans l'atelier.
- Le même élément présent dans deux fichiers choisis ensemble (deux exports de la même bibliothèque) : les deux
  rangées se nomment, seule la plus récente part cochée.
- « Remplacer une bibliothèque » n'est proposé que pour un fichier importé seul ; à plusieurs fichiers, les éléments
  s'ajoutent toujours, et l'atelier le dit.
- Avec une seule rangée, l'atelier n'affiche plus « Tout cocher », le compte ni le bandeau « Ranger dans ».
- Dans « Créer », la porte s'appelle « Importer un fichier » (elle acceptait déjà les pages Markdown et les exports
  Notion).
- **Bibliothèques, avec une seule bibliothèque, sur tablette en paysage et ordinateur** : deux colonnes au lieu de
  trois ; le nom de la bibliothèque est écrit une fois, en tête de ses catégories ; « Tout » en tête de la liste des
  catégories ; « Gérer… » en bas.
- Le filtre « Catégorie » disparaît là où la colonne des catégories est à l'écran.
- « À relire » et « Avec des tâches » ne sont plus des « types » : ce sont deux pastilles à cocher, qui se combinent
  avec « Aides » ou « Protocoles ». La pastille du type dit ce qu'elle montre (« Aides et protocoles »).

**Bibliothèques partagées, Administration**
- Une invitation à rejoindre une bibliothèque est une carte en tête de l'accueil, avec « Refuser » et « Rejoindre » :
  elle reste tant qu'on n'a pas répondu. Le message de 8 secondes « à voir dans Moi » est retiré. Pour
  l'administrateur, une demande de bibliothèque en attente a la même carte (« Refuser » · « Créer »). Jamais pendant
  une session.
- « Gérer la bibliothèque » : la fenêtre porte le nom de son bouton ; le nom s'enregistre en quittant le champ
  (« Annuler · Enregistrer » sont partis) ; les invités en attente sont listés à part des membres ; la phrase sous
  « L'IA peut lire cette bibliothèque » décrit la position de l'interrupteur.
- Moi › Bibliothèques : pour un lecteur ou un éditeur, « Quitter « nom »… » est une rangée, au lieu d'un chevron.
- Administration › Règles : six rangées qui disent la règle en vigueur ; chacune ouvre sa page. Aucune règle ne change.
  Le chemin du fichier de la veille app fermée n'est plus affiché.
- Catalogue : le compte d'une bibliothèque dit « brouillon », « à relire », « à revérifier », comme ses rangées.
- En-tête d'une aide ou d'un protocole partagé : « modifiée par audit-admin » au lieu de l'adresse entière.
- Suivi : le type de tâche « À compléter » s'appelle « À enrichir » (les tâches existantes sont gardées).

**Ce qui sort de l'appareil, petits écrans**
- **La veille est éteinte à l'installation.** Aucune requête ne part vers PubMed, la HAS ou Crossref avant que vous
  ayez touché « Activer la veille », sur la page « Veille », qui écrit d'abord ce qui partira. « Sans compte, rien ne
  quitte cet appareil » est de nouveau vrai sans réserve. Là où la veille avait déjà servi, elle reste active ; avec un
  compte, l'activation suit vos appareils. La veille app fermée et la lecture d'office ne font rien sans activation.
- Tant qu'elle n'est pas activée, la page « Veille » est une seule carte ; « Veille et IA », « Moi » et l'identité des
  éditeurs écrivent « éteinte ».
- **Partager cette session** (en direct) : la feuille dessine tout de suite ses trois étapes et le cadre du code ;
  seul le code attend.
- **Compte-rendu** : plus de « Chronologie des actions » vide ; un minuteur écrit l'heure de son lancement (pour les
  sessions faites depuis cette version) ; un seul bouton, « Enregistrer… », qui propose le PDF ou le fichier.
- **Créer** : la note sur l'état des fichiers importés est dans l'atelier d'import.
- **Bienvenue** : plus de ✕ en double de « Partir de zéro ».
- Registre RGPD mis à jour (`docs/deploiement-et-conformite.md` § 3.4, 3.8, 3.10). Rien à rejouer sur le serveur.

## [6.4.0] — 2026-12-03
La revue d'usage validée, en six parties (A915-A958). Rien à faire sur le serveur ; aucun changement du modèle de
données.

**En session**
- Dans l'arrêt cardiaque d'exemple, cocher « RCP immédiate » lance le cycle de 2 minutes. Avant le premier lancement,
  la barre du haut montre le minuteur prêt (« ▸ Cycle 2:00 ») quand la place le permet : un toucher le lance, rien ne
  démarre tout seul.
- Dans une complication, la touche ⚡ reste active et à sa place : elle montre où l'on est (« ICI ») et propose
  « Reprendre » le bloc quitté, qu'il y ait une ou plusieurs complications.
- Dans « Tout voir », la barre verte de retour ne double plus la touche du bas ; ailleurs, elle dit « Revenir au bloc n ».
- « Tout voir » n'a plus qu'une rangée de zoom : Plein écran · Largeur · − 100 % ＋. Sur petit écran, les mots
  s'effacent et les boutons restent. « Ajusté » devient « Largeur », avec une flèche ↔, aussi dans la visionneuse PDF,
  dont la barre tient maintenant sur les plus petits téléphones. Quand la page dépasse l'écran, son bord s'estompe au
  lieu d'afficher un message.
- « Veille coupée / active » devient « Garder l'écran allumé », l'état dit en clair : « Écran toujours allumé » ou
  « L'écran peut s'éteindre ».
- Une heure notée avec « Horodater » s'appelle « heure notée » (« repère » reste réservé aux doses). La feuille
  « Horodater » ne répète plus l'alarme, et ses étiquettes ne sont plus coupées.
- Le mot « SESSION » n'est plus répété en haut de l'écran. La progression se compte partout en étapes (« 3 étapes
  cochées sur 12 »). « Vérifier » dit « lisez l'étape à voix haute ».
- Le menu ⋯ regroupe les entraînements sous « S'entraîner sur cette aide » (exercice libre ou guidé) ; la carte de
  l'écran d'entrée s'appelle « Prendre en main cette aide ».
- Sur la Page d'une aide agrandie, redimensionner la fenêtre garde l'endroit regardé.

**Accueil, recherche, bibliothèques**
- « à relire », « brouillon » et « à compléter » s'écrivent en gris, sans triangle, dans les listes, les catégories et
  les bibliothèques ; le triangle orange est réservé à ce qui doit être revérifié et aux doses. Une aide dont la date de
  vérification est passée le dit, même si elle est aussi « à relire ».
- La recherche fouille toujours toute l'application. Ce qui est dans la collection, la bibliothèque ou la catégorie
  ouverte vient en premier, le reste suit sous « Ailleurs ». Une pastille rappelle où l'on cherche, et sa croix la
  retire. Chercher depuis Bibliothèques ne renvoie plus à l'Accueil. L'écran porte le mot cherché et un seul compte ;
  quand rien n'est trouvé, une phrase le dit et propose un mot proche.
- Avec une seule bibliothèque, l'onglet Bibliothèques l'ouvre directement ; au bureau, la colonne ne répète plus
  « Tout » ni « Accès direct ». « Ouvertes récemment » ne répète plus les aides déjà en tuile.
- Dans Moi, « Sessions et journal » devient « Journal : étiquettes et synchro ».

**Éditeur et écran d'une aide**
- Chaque minuteur, compteur et complication tient sur une ligne qui dit ce qu'il fait (« 2 min · se relance · lancé
  par « RCP immédiate » ») ; un toucher ouvre ses réglages, qui disent aussi ce qui le lance. La section passe de deux
  écrans à un tiers d'écran au téléphone.
- Le « nom court » ne se demande plus que si le nom est trop long pour la capsule ou le quai, avec l'aperçu de la touche.
- Une complication n'apparaît plus deux fois dans l'éditeur ; le bloc qu'elle ouvre est marqué d'un éclair.
- « Condition d'entrée » devient « Quand l'utiliser », « Diagnostics à éliminer » devient « Diagnostics
  différentiels ». Le compteur de remarques s'appelle « Relecture » et n'est plus orange.
- Sous une aide, « Suivi · ＋ Note · ＋ Tâche » tient sur une ligne ; la veille se règle dans l'éditeur. Avant la
  session, la barre du haut ne répète plus la catégorie, le code ni le public.

**Veille**
- Tous les réglages de la veille sont réunis dans « Veille et IA ». Elle n'a plus qu'une pause : Active, Pause 7 jours
  ou En pause.
- Les trois issues d'une parution sont dans le même ordre partout : Lu, À confronter, Écarter.
- Les filtres ne disent que l'état d'une parution (À lire, En avant, Lues, Écartées) et chaque parution dit d'où elle
  vient. La HAS et la SFMU sont rangées dans « À lire » avec les autres ; ce qui ne rejoint aucun élément est replié en
  bas, par source. L'onglet « Sociétés » disparaît.
- La recherche hebdomadaire app fermée n'est plus montrée si le serveur ne l'a pas ; l'administrateur voit dans
  Administration › Règles si elle est installée. « À faire » n'affiche plus la porte « Veille » (elle est dans Moi).

**Apprendre**
- Le mode dit ce qu'il donnera : questions « tirées du texte, corrigées à la lettre » ou « ouvertes, relues par votre
  IA ». Une étape d'aide se révise comme elle s'écrit : « Appeler → ____ ».
- Lancer un cas clinique se fait dans une seule fenêtre : où (retenu), puis sur quoi ; pour un protocole, le chapitre
  avant que le cas soit écrit. Un toucher de moins, trois de moins pour un chapitre.
- Pour se juger : la réponse entière, la relecture en une ligne avec son « Détail », les parties sans remarque rangées
  en une ligne, « Alors, vous l'aviez ? » au bas de l'écran. Un cas se termine par « Cas terminé · vous l'aviez en
  partie », puis Un autre cas · Ouvrir l'aide · Terminé.

**Outillage**
- `check-lexique` refuse les mots retirés ; un garde-fou compte les touchers de chaque départ d'un cas clinique ;
  nouveaux témoins dans `audit-doctrine`, `audit-survol` et les harnais touchés.

## [6.3.1] — 2026-12-03
Le survol, partout et de la même façon (A913-A914). Rien à faire sur le serveur ; aucun changement du modèle.
- Une rangée dans une carte ou une feuille du bas se teinte au survol d'un bord à l'autre, sans toucher son texte :
  Moi et ses pages, Apprendre, Veille et IA, les tâches d'« À faire » et du suivi d'une aide, la relecture de
  l'éditeur, les menus en feuille du bas. Avant, la teinte commençait sur la première lettre et finissait sur le
  chevron. Les filets restent alignés sur le texte et se taisent autour de la rangée survolée.
- Tout ce qui se clique répond maintenant au survol. Vingt-cinq dessins de contrôle ne bougeaient pas, entre autres
  les rangées d'Apprendre et de Veille et IA, les pastilles et le drapeau de Veille, les portes, tâches et cases
  d'« À faire », la pastille « Suivi », les segments et les interrupteurs, « ‹ Moi », les tuiles de connexion,
  « Prendre en main », les filtres du catalogue, le sommaire et le schéma de l'éditeur.
- Une famille, une teinte : les rangées de Moi prennent le gris des autres listes de page (elles prenaient le bleu
  d'un menu) ; « ＋ Ajouter » ne prend plus au survol la teinte d'une sélection.
- Le Plan d'un protocole dans une feuille du bas garde ses retraits par niveau.
- Outillage : nouveau harnais `audit-survol`, dans la passe complète. Il survole chaque contrôle de vingt-quatre
  écrans, en quatre formats, et vérifie qu'il répond, que sa famille a sa teinte, et qu'il reste 4 px d'air entre
  la teinte et son contenu.

## [6.3.0] — 2026-12-02
Après une revue d'usage : une bienvenue sans bandeau, des menus plus courts, un seul accueil, l'éditeur dans l'ordre
de la lecture (A908-A912). Rien à faire sur le serveur ; aucun changement du modèle.
- La bienvenue propose « Découvrir avec 2 exemples », puis « Me connecter » (facultatif), puis en liens « Partir de
  zéro » et « Rejoindre une session ». La responsabilité du contenu y est dite une fois.
- L'accueil n'affiche plus de bandeau : ni « Vous êtes l'auteur… », ni « Besoin d'exemples ? », ni « 2 aides
  d'exemple ajoutées ». Une aide à valider le dit sur sa rangée (« △ À relire »). Les exemples restent dans Moi ›
  « Revoir l'accueil ».
- Un seul accueil, le lanceur, dès la première aide : Accès direct, collections, ouvertes récemment et « Toutes les
  aides et protocoles ». Les deux exemples arrivent épinglés à l'Accès direct ; un Accès direct vide dit comment le
  remplir. Le tri et les filtres sont dans « Toutes les aides et protocoles ».
- Menu ⋯ d'une aide : « Complication » n'y est plus avant la session (elle est au quai dès le démarrage) ; modifier,
  versions, collection, lien et export sont sous « L'aide › », avant comme pendant la session ; « Répéter en
  exercice » ne s'affiche plus, grisée, pendant une session réelle.
- « Tout voir » : Page et Schéma au sélecteur de l'app ; le contexte local et la liste des repères ne s'ajoutent plus
  sous la vue d'ensemble (ils restent en « Un bloc »). La bande des repères en pied de la Page reste, pour le papier.
- L'éditeur d'une aide suit l'ordre de l'écran de lecture : condition d'entrée, « Ne pas oublier », structure,
  complications, revues, « À vérifier », repères, références, contexte local, puis minuteurs et compteurs. Une rangée
  de pastilles, collée sous l'en-tête, amène à chaque section et suit le défilement ; clavier ouvert, elle défile
  avec la page.
