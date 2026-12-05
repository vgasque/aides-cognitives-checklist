# Journal des modifications

## [6.13.0] — 2026-12-05
L'audit design mis en œuvre : chaque proposition comparée à sa planche (A1115-A1135, `docs/decisions/lot-v6-13.md`).
Une seule n'est pas faite, par décision de l'auteur : retirer la rangée des récents de l'accueil. Rien à faire sur le
serveur ; aucun changement du modèle.

- **Téléphone couché : le quai passe sur le côté (A1135).** Sur un petit téléphone tenu couché, les barres du haut et
  du bas prenaient jusqu'aux deux tiers de l'écran avec le texte à 130 %. Le quai devient une colonne à droite, la barre
  d'échelle de « Tout voir » monte dans l'en-tête : il reste environ quatre cinquièmes de la hauteur pour les étapes.
- **En session, ce qu'on consulte une fois tient en une carte (A1134).** Sous le bloc, les cartes repliées (critères,
  diagnostics différentiels, notes locales…) se regroupent en une seule, qui se déplie en rubriques.
- **« Modifier » ouvre l'éditeur sur le bloc qu'on lisait (A1133)**, au lieu du haut de l'aide.
- **Éditeur.** « ＋ Ajouter » ne couvre plus ce qu'on remplit : il est dans l'en-tête au bureau, en barre au bas de
  l'écran au téléphone (A1117). Une ligne de liste s'écrit sur plusieurs lignes au lieu d'être coupée (A1118). Les
  réglages d'une étape sont allégés, « Lier » se replie (A1122). En section, les remarques se réduisent à leur icône
  (A1119).
- **Listes et accueil.** Une rangée ne porte plus qu'un état, le plus utile (A1123). Les tuiles d'accès direct écrivent
  toujours leur ligne dans le même ordre, catégorie puis état, et la bibliothèque seulement si elle est partagée
  (A1128). L'écran de recherche s'intitule « Recherche » (A1132). « Bibliothèque » s'écrit au singulier quand il n'y
  en a qu'une (A1121), et créer une bibliothèque porte le même nom partout (A1124).
- **Session.** Un jalon de minuteur s'écrit en entier dans la colonne d'état (A1115). « Terminer la session ? » tient
  en une phrase (A1129).
- **Suivi et veille.** Dans « À faire », une revalidation est titrée par le nom de l'élément (A1116). La veille n'a plus
  qu'un état vide, qui dit pourquoi (A1131).
- **Moi et Administration.** Le menu ⋯ d'un protocole suit celui d'une aide (A1120). Deux réglages rares passent sous
  « Plus de réglages » (A1130). Administration part du même bord que les autres pages (A1125) ; au téléphone, un choix
  à cinq crans devient une liste à coche (A1126). « Gérer » les collections est plus facile à toucher (A1127). « Où
  sont enregistrées vos données ? » décrit les chemins actuels (A1124).
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.

## [6.12.9] — 2026-12-04
Troisième chasse aux bugs, par d'autres angles que les deux premières : clavier, lecteur d'écran, données mal formées,
contenus extrêmes, rotation, serveur dégradé, rechargement en session, impression, dates (demandée par l'auteur ; chaque
défaut reproduit et mesuré dans l'app en marche, A1109-A1114). Rien à faire sur le serveur ; aucun changement du modèle.

- **La Page imprimée nomme la catégorie (A1109).** « Tout voir › Page » et sa feuille imprimée écrivaient l'identifiant
  de la catégorie en sur-titre (« AIDE COGNITIVE · C-URGENCES », ou une suite de lettres pour une catégorie créée). Elles
  écrivent son nom.
- **Échap referme « Terminer la session ? » (A1110).** Au clavier, la touche ne faisait rien dans ce dialogue, le seul de
  l'application dans ce cas. Elle vaut maintenant « Poursuivre », comme toucher hors de la carte.
- **Une ligne mal formée ne bloque plus la synchro (A1113).** Une aide dont un champ avait une forme inattendue arrêtait
  la réception de tous les appareils qui la voyaient (« Serveur injoignable », à chaque essai) — dans une bibliothèque
  partagée, celle de tous ses membres. La même forme interrompait un import. L'application la neutralise à l'entrée.
- **« À revérifier » s'allume le bon jour (A1111).** Le signal apparaissait la veille de la date annoncée quand un
  29 février tombait dans le délai. Il suit maintenant le calendrier.
- Une aide d'une seule étape écrit « 0/1 étape » (A1112). Sur un téléphone de 320 px avec le texte à 130 %,
  « Affichage et alarmes » ne s'écrit plus « Affich… » dans Moi (A1114).
- Relevé pour arbitrage, non modifié : sur un petit téléphone couché avec le texte à 130 %, la tête de « Tout voir »
  occupe les deux tiers de l'écran (`docs/decisions/lot-v6-12-9.md`).

## [6.12.8] — 2026-12-04
Sur une tablette tenue debout avec le texte à 130 %, la session retrouve toute sa largeur (A1108, décision de l'auteur
sur planche). Rien à faire sur le serveur ; aucun changement du modèle.

- **La colonne des minuteurs et des compteurs se replie quand la place manque (A1108).** Sur un iPad debout, texte à
  130 %, elle gardait 280 px et ne laissait que 295 px aux étapes — la largeur d'un téléphone. Sous 700 px de place
  réelle, la lecture d'une aide est maintenant celle du téléphone : les étapes prennent toute la largeur (591 px), le
  minuteur prêt et les compteurs sont dans la capsule du haut, le reste à un toucher.
- Rien ne change à 100 et 115 %, en paysage, ni sur un iPad de 1 024 px. Changer la taille du texte ou tourner la
  tablette en pleine session replie ou rend la colonne sans rien perdre.

## [6.12.7] — 2026-12-04
Le dock du téléphone redessiné (demandé par l'auteur, sur capture d'iPhone ; A1102). Rien à faire sur le serveur ; aucun
changement du modèle.

- **Les mots du dock à égale distance.** « Accueil », « Bibliothèques », « Suivi » et « Moi » étaient dans des cases
  égales, si bien que les vides entre les mots variaient avec leur longueur (33, 40 puis 67 px à 402 px de large). Le
  même vide sépare désormais deux mots voisins, et le bord du premier et du dernier (40 · 43 · 43 · 43 · 40 px).
- **La pastille de l'onglet courant épouse son mot**, au lieu de couvrir toute sa case : elle ne vient plus toucher le
  mot voisin. Le glissé du doigt garde la même largeur.
- **Les onglets inactifs en gris, l'onglet courant en gras** : la barre se lit d'un coup d'œil, la pastille reste le
  seul aplat (piste choisie par l'auteur parmi trois aperçus).

## [6.12.6] — 2026-12-04
Deuxième chasse aux bugs, indépendante de la première (demandée par l'auteur ; chaque défaut reproduit et mesuré dans
l'app en marche, A1103-A1107). Rien à faire sur le serveur ; aucun changement du modèle.

- **Le quai de session ne coupe plus le nom d'une complication (A1103).** Sur tablette debout (iPad, 800 à 820 px) et
  au bureau à 1 200 px, avec le texte à 130 %, « Bronchospasme » s'affichait « Bronchospasm » : « Horodater » gardait
  une place taillée pour le grand texte alors que le quai avait réduit ses mots. Les touches se partagent maintenant la
  place au corps réel ; « Tout voir » revient sur une ligne.
- **Éditeurs : le champ « Date de validation » est à la hauteur du champ « Code » (A1104)** — il descendait de 21 à
  53 px quand son étiquette passait à la ligne.
- **Un export fait juste après minuit porte la bonne date (A1105)** — il prenait celle de la veille entre minuit et 1 h
  (2 h l'été).
- **Restaurer un export sur un appareil neuf ne demande plus « Fusionner ou REMPLACER » une bibliothèque vide
  (A1106).** L'import s'écrit directement ; la question reste quand la bibliothèque contient déjà quelque chose.
- **Veille : les deux cartes vides ne sont plus collées (A1107)** — « Rien à lire » et « Pas encore reçues » se
  touchaient.
- Passés au crible sans autre défaut : dix tailles d'écran en clair et en sombre, texte à 100, 115 et 130 % ; chaque
  contrôle de 18 écrans et des menus qu'ils ouvrent ; 50 parcours aléatoires de 40 gestes ; une session complète ;
  la rotation d'une tablette en session ; un export réimporté sur un appareil neuf, identique champ par champ.

## [6.12.4] — 2026-12-04
Chasse aux bugs (demandée par l'auteur ; chaque défaut reproduit et mesuré dans l'app en marche, A1099-A1101). Rien à
faire sur le serveur ; aucun changement du modèle.

- **« Apprendre » : la semaine commence le lundi (A1100).** Les cas de la semaine, leur « ✓ fait cette semaine » et le
  sujet de révision changeaient le samedi à minuit, et trois fois autour du Nouvel An (le 1ᵉʳ janvier formait une
  semaine d'un jour). La semaine suit désormais le calendrier (ISO 8601), changement d'heure compris.
- **Au téléphone, le champ de recherche garde toute sa largeur sous une catégorie (A1101).** Choisie par le titre
  « Afficher ▾ », une catégorie rétrécissait le champ (290 px au lieu de 346, texte coupé) et le glissait entre
  « 1 élément » et « Tout afficher ».
- **Les replis de la Veille répondent au survol (A1099)** — « Essais », « Autres études », « HAS, autres sujets »,
  « SFMU, autres sujets », « Voir la demande » : « Afficher » se souligne, comme tout ce qui se clique.
- Outillage : le banc du survol coupe le réseau et sème ses parutions — la section Veille était rouge une passe sur
  deux en CI, selon ce que PubMed et la HAS renvoyaient.

## [6.12.3] — 2026-12-04
Audit de sécurité (demandé par l'auteur, failles reproduites sur banc local) : deux prises de contrôle durables d'un
compte fermées, l'inscription réparée, la connexion durcie au tableau de bord (A1096-A1098). **Serveur à rejouer**
(`supabase/schema.sql`) ; aucun changement d'`index.html` (l'app ne change jamais d'adresse, de numéro ni de mot de
passe).
- Changement d'identité gelé en base (`forbid_identity_change`, déclencheur sur `auth.users`) : `PUT /auth/v1/user`
  ne peut plus changer l'adresse e-mail ni le numéro d'un compte. Fermait une prise de contrôle permanente — y compris
  depuis un poste partagé, qui porte un vrai jeton du compte — quand « Confirm email » est désactivé.
- Inscription réparée (`forbid_passwords`) : au signup par code, GoTrue pose un mot de passe provisoire aléatoire que
  le garde-fou rejetait, bloquant toute création de compte ; il est désormais vidé à l'inscription, et seule la pose
  d'un mot de passe par une session reste refusée.
- Déploiement (doc opposable + modèle d'e-mail) : code de connexion à 8 chiffres valable 10 minutes (au lieu de 6 et
  1 h), débit de vérification à abaisser, CAPTCHA conseillé ; sur une instance réelle, activer la validation des
  comptes ou fermer l'inscription publique (sinon un compte auto-inscrit atteint la clé IA de l'établissement).
- Vérifié sain, inchangé : isolation RLS (suite `rls-tests.sql` au vert), fonctions Edge, CSP, service worker,
  mini-Markdown, épinglage CI, aucun secret dans l'historique git.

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
