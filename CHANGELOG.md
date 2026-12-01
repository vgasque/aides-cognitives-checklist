# Journal des modifications

## [5.181.0] — 2026-12-01
« Moi » rangé au téléphone, la veille réglée depuis l'éditeur, les recommandations jamais coupées (A880-A882).
Ni schéma ni fonction à redéployer.
- Téléphone, onglet « Moi » : le compte est en tête, puis « À suivre » (À faire, Veille, Apprendre), puis des rangées
  groupées — Rangement, Réglages, Cet appareil. Chaque rangée ouvre sa page et dit son état. La page passe de 4,2
  écrans à 1,5.
- Pendant une connexion (saisie du code), la page ne montre que la connexion. Sans compte, « Se connecter » est la
  première rangée.
- Administrateur : la porte « Administration » est sous le compte.
- Au bureau, et dans la fenêtre « Moi » ouverte depuis une aide, rien ne change.
- Éditeurs d'aide et de protocole, « Identité » : une rangée « Veille » avec « Régler ». Elle vaut pour un brouillon ;
  la recherche commence à la validation.
- Veille : les recommandations sont cherchées à part, dans tout PubMed. Une recommandation parue dans une revue non
  suivie arrive, et aucune n'est écartée par la limite des 25 parutions les plus récentes.
- Veille : quand une recherche trouve plus de 25 parutions, « À lire » le dit et indique comment resserrer.
- Non vérifié : Safari sur iPhone (retour par glissement, clavier sur la page « Compte »).

## [5.180.0] — 2026-12-01
La veille sans réglage, des questions auxquelles on peut répondre, une relecture qui juge le sens (A877-A879).
**Fonction `ia` à redéployer** pour les questions écrites par l'IA ; sans cela rien ne casse (les questions viennent
du texte). Pas de schéma à rejouer.
- Veille : un élément validé sans numéro d'article (PMID) est suivi quand même. Ses termes sont cherchés par PubMed
  d'après les mots de son titre ; le réglage de l'élément les montre et permet de les corriger. Si PubMed ne trouve
  rien, l'élément le dit.
- Ce qui sort de l'appareil change : des mots du titre d'un élément validé partent vers PubMed quand aucune source ne
  cite de numéro d'article. L'écran de veille et le registre (§ 3.4) le disent.
- Apprendre, protocoles : une question porte sa section parente (« Orientation › Structures »), et une section d'une
  ligne courte ne fait plus une question.
- Apprendre, « Revue par l'IA » avec votre IA branchée : les questions sont écrites par l'IA d'après le texte. Une
  question n'est posée que si sa réponse attendue est faite d'extraits retrouvés dans votre texte ; aucune ne porte de
  chiffre. En cas de panne ou de plafond atteint, la séance part sur les questions du texte.
- « Un cas clinique » n'est plus proposé en mode « Sans IA ».
- Relecture par l'IA : la consigne demande de juger le sens, pas les mots. Nouvelle rubrique « En partie » : vos mots,
  puis le passage de votre texte.
- Les trois boutons « Alors, vous l'aviez ? » ne passent plus sur deux lignes à 360 px avec le texte agrandi.
- Non vérifié : une vraie réponse de fournisseur pour les questions écrites par l'IA ; Safari sur iPhone.

## [5.179.0] — 2026-11-30
La veille et les réglages d'IA suivent votre compte ; la relecture par l'IA en un geste (A875-A876). **Serveur à
rejouer** (`supabase/schema.sql`) pour la synchronisation ; sans cela rien ne casse, tout reste sur l'appareil.
- Avec un compte : vos réglages de veille, ce que vous avez lu, mis de côté, écarté ou mis en avant, et vos réglages
  d'IA (usages, consignes) se retrouvent sur vos autres appareils. Un « Lu » fait sur un appareil n'est jamais perdu
  par l'autre.
- Vos résultats de révision restent sur l'appareil. Sans compte, tout reste sur l'appareil, comme avant. Sur un
  appareil connecté temporairement, rien de tout cela n'est lu ni écrit.
- Apprendre, mode « Revue par l'IA » : le bouton principal d'une question ouverte est « Faire relire par l'IA ». La
  relecture part aussitôt et s'affiche avant le texte ; « Voir le texte » reste en second.
- Registre mis à jour (§ 3.8 : ce qui sort de l'appareil).
- Non vérifié : Safari sur iPhone.

## [5.178.3] — 2026-11-30
Fusion de la branche principale, et renumérotation. Aucun changement de fonction.
- La branche principale avait publié entre-temps les versions 5.166.0 à 5.170.0 (éditeur : images, tableaux, liens vers
  un PDF) et les décisions A844 à A849. Les mêmes numéros avaient servi ici pour la veille, « Apprendre » et l'IA.
- La branche principale fait foi. Ce travail-ci glisse : versions 5.166–5.173 → **5.171–5.178**, décisions A844–A868 →
  **A850–A874**. Ces numéros n'avaient jamais atteint la branche principale ; aucune adresse publiée ne change.
- Les deux travaux avaient corrigé le même défaut de l'éditeur (« ↵ À la ligne » qui s'éteignait à la frappe) : le
  correctif de la branche principale est gardé.

## [5.178.2] — 2026-11-30
Fenêtre « Demander à une IA » : deux défauts de mise en page, vus sur capture à 360 px et 130 % de taille de texte.
- Le guillemet ouvrant ne reste plus seul en fin de ligne devant le nom de l'élément (A621).
- La roue d'attente reste ronde quand le message passe sur deux lignes.

## [5.178.1] — 2026-11-30
L'IA branchée, après une relecture de sécurité indépendante (A874). Aucun défaut grave ; un défaut de transparence
corrigé. **Serveur à rejouer et fonction `ia` à redéployer** (un serveur resté en 5.178.0 refuserait les demandes).
- Rien ne part chez un fournisseur que l'écran ne nomme pas : si un autre de vos appareils a changé d'IA, la demande
  est refusée avant tout envoi, la fenêtre se redessine avec le bon nom, et vous choisissez de réessayer.
- La fenêtre d'envoi dit tout ce qui part : la consigne, le texte, et selon l'usage la question et la réponse, le
  titre et le numéro de la parution, ou le lieu du cas.
- « Annuler » coupe aussi l'appel chez le fournisseur. Vérifier une clé est compté (30 par jour).
- La clé est masquée sans champ « mot de passe » : le navigateur ne propose plus de l'enregistrer.
- Un serveur qui ne répond pas n'est plus dit « pas installé ». Le compte du jour suit aussi les envois refusés.
- Le résumé d'une parution garde ses exposants (« 10^9/L », plus « 109/L »).
- Laissé ouvert, à régler avec une vraie clé : la longueur de réponse demandée à Mistral, Gemini et ChatGPT, et le
  filtre de leurs listes de modèles.

## [5.178.0] — 2026-11-30
L'IA branchée : chaque compte peut brancher son IA, avec sa clé (A871-A873). **Serveur à rejouer, et une fonction à
déployer** : `supabase/schema.sql`, `supabase functions deploy ia --no-verify-jwt`, puis le secret `IA_KEY_SECRET`
(`docs/deploiement-et-conformite.md` § 1.2). Tant que ce n'est pas fait, l'app le dit et le copier-coller reste.
- Moi › Veille et IA › « Brancher votre IA » : Claude, Mistral, Gemini ou ChatGPT. La clé est vérifiée auprès du
  fournisseur, gardée chiffrée sur le serveur de l'application, et n'est plus jamais montrée (ses 4 derniers
  caractères seulement). Le modèle se choisit dans la liste que la clé ouvre.
- Une fois l'IA branchée, « Faire relire », « Lire avec une IA » et le cas clinique partent seuls ; la réponse revient
  dans la même fenêtre, par le même contrôle. À chaque refus : « Réessayer » ou « Par copier-coller ».
- Lire une parution : le serveur joint le résumé de PubMed. Chaque point montre la phrase du résumé qui le fonde,
  retrouvée mot pour mot ; un grade n'est affiché que s'il y est écrit.
- 60 envois par compte et par jour. Rien en session, rien sur un appareil temporaire. Le serveur ne garde ni la
  demande ni la réponse.
- Registre mis à jour : ce qui sort de l'appareil (§ 3.7), et le § 2 (« Le cas de l'IA branchée »), à faire relire.
- Non vérifié : la réponse réelle d'un fournisseur (aucune clé à l'essai), Safari sur iPhone.

## [5.177.1] — 2026-11-30
Veille : « Mettre en avant » redevient un bouton (A870).
- Un bouton rond à drapeau, en tête de chaque parution, à la place du lien en mots. La flèche « ↑ » ne revient pas.
- La rangée retrouve ses trois gestes : « Lu », « À confronter », « Écarter ».

## [5.177.0] — 2026-11-30
Veille, « Veille et IA », Apprendre et la lecture par une IA reprises au dessin des maquettes (A863-A869). Aucune mise
à jour du serveur.
- **« ＋ Ajouter » une revue ou une société**, dans « Réglages de veille » : vous donnez un nom et la revue, PubMed
  répond avec son abréviation et son nombre d'articles. Sans revue, une adresse : elle est suivie par lien.
- **La rangée d'une parution** : deux boutons, « Lu » et « À confronter ». « Mettre en avant » et « Écarter » sont
  écrits en mots ; la flèche « ↑ » est retirée. « Lues » et « Écartées » sont allégées.
- **« Veille et IA »** : des rangées à interrupteur, sans paragraphe. Les consignes sont à part, chacune sur son écran.
  « Révision » a son interrupteur.
- **Apprendre** : « Revue par l'IA · Sans IA » en tête, « Cette semaine », puis trois rangées.
- **Dans l'ordre** : une poignée à glisser par étape (flèches au clavier). La correction est l'ordre de l'aide, avec
  la place où vous aviez mis chaque étape.
- **« Alors, vous l'aviez ? »** : trois grands boutons, à la place du bouton principal.
- **Relecture par une IA** : une seule carte — Présent, Diffère, Manque, Hors de votre texte.
- **Lecture d'une parution** : où est le passage dans votre aide, le grade que l'IA dit avoir lu, et trois issues —
  Écarter, Lu, À confronter.

## [5.176.0] — 2026-11-29
Veille, Apprendre et IA rapprochées de leurs maquettes ; douze défauts corrigés après relecture (A856-A862). Aucune
mise à jour du serveur.
- **Veille.** La porte dit ce qui attend (« 12 à lire, dont 2 recommandations »). « Réglages » est en tête de la
  page. « En avant » dit son compte. Un filtre par élément. « Tout marquer lu » sous un groupe. « Lues » et
  « Écartées » se rangent par mois et se cherchent.
- **« Veille et IA » : une seule fenêtre** (dans Moi, et au pied de « Veille » et de « Apprendre ») avec « Tout mettre
  en pause » et un interrupteur par fonction.
- **Apprendre.** « Réviser un autre élément » ouvre un menu avec sa recherche. « Mes séances ». « Voir l'ordre de
  l'aide » après une erreur d'ordre. « Écrire une remarque dans son suivi » à la fin.
- **IA.** La relecture dit « Présent · Manque · Diffère », et ce qui est hors de votre texte, sans le juger. La
  lecture d'une parution se garde en note du suivi (« Garder en note », ou « À confronter »).
- **Corrigé.** « 1 000 mL » et « 10 000 UI » dans le texte à trous. « Remettre » sur un cas clinique écarté d'office.
  Les groupes repliés ne se referment plus à chaque geste. La veille ne cherche jamais pendant une session, même hors
  de l'écran. Une note de l'IA qui porte un chiffre n'est jamais affichée. La saisie en cours survit à une synchro.
  « Hb 9 g/dL » ne fait plus refuser un cas. La page « Apprendre » s'ouvre vite, même avec 300 protocoles.

## [5.175.0] — 2026-11-29
Un cas clinique sur l'élément de la semaine, écrit par l'IA de votre choix (A855). Aucune mise à jour du serveur.
- **Dans « Apprendre », quand l'aide par une IA est activée** : la carte « Un cas clinique sur cet élément » et
  trois lieux — Urgences, Régulation, SMUR. Vous copiez la demande, vous collez le cas.
- **Le cas est fictif et le dit** (« Cas fictif écrit par une IA »). Il est écrit d'après le texte de votre aide ou
  de votre protocole, sans nommer le diagnostic.
- **Un cas qui cite une dose ou un volume est refusé en entier.** Les constantes (pression, fréquence, saturation)
  sont permises.
- **Il se joue comme une question ouverte** : vous répondez de mémoire, « Voir le texte » montre votre texte,
  « Faire relire par une IA » en désigne des extraits, vous vous jugez vous-même. L'IA n'écrit pas de débriefing.
- La consigne du cas se modifie dans « Aide par une IA » (vos propres gabarits par lieu) ; ses règles non.

## [5.174.0] — 2026-11-29
L'aide par une IA, par copier-coller (A854). Éteinte au départ. Aucune mise à jour du serveur.
- **L'application n'appelle aucune IA.** Elle rédige une demande, que vous copiez dans l'IA de votre choix (Claude,
  Mistral, Gemini, ChatGPT ou une autre) ; vous collez sa réponse, et l'application la contrôle avant de l'afficher.
- **« Faire relire par une IA »** dans « Apprendre », après une question ouverte : ce que vous avez dit, ce que le
  texte dit aussi, ce qui est dit autrement — en extraits de votre texte.
- **« Lire avec une IA »** dans « Veille », sous chaque parution : les passages de votre aide que la parution
  confirme, nuance ou remet en question, et ce que l'IA dit avoir pu lire (texte entier, résumé, rien).
- **Ce qui est contrôlé** : une remarque dont la citation n'est pas mot pour mot dans votre texte est écartée, et
  comptée à l'écran ; l'IA n'affiche aucune valeur chiffrée ; sans accès à la parution, rien n'est affiché.
- **Réglages « Aide par une IA »** (au pied de « Apprendre » et de « Veille ») : tout ou chaque usage en pause,
  votre consigne modifiable, retour au texte par défaut ; les règles ajoutées par l'app se lisent, sans se modifier.
- Rien n'est proposé pendant une session. Vous copiez vous-même le texte de votre aide vers l'IA : n'y ajoutez
  jamais de donnée de patient (registre § 3.6).

## [5.173.0] — 2026-11-29
Apprendre : réviser une aide ou un protocole, sans IA et hors ligne (A853). Aucune mise à jour du serveur.
- **Une page « Apprendre »** (porte dans l'onglet Moi, rangée de la colonne au bureau) liste ce qui se révise, avec
  en tête l'élément de la semaine — le même pour toute l'équipe.
- **Trois formes d'exercice, tirées de votre texte** : le texte à trous (une dose, un débit, un délai à retrouver),
  les étapes d'un bloc à remettre dans l'ordre, la question ouverte (on écrit de mémoire, on relit le texte, on se
  juge soi-même). Pas de QCM : il souffle la réponse et affiche des valeurs fausses.
- **L'app compare à la lettre et ne convertit rien** : bon nombre mais autre unité, elle montre les deux et vous
  laisse juger.
- **Ce qui a été manqué revient en premier** à la révision suivante du même élément.
- Les résultats restent sur l'appareil ; rien n'est envoyé, ni au serveur ni à l'équipe. La révision ne démarre ni
  pendant une session, ni sur un poste partagé.

## [5.172.0] — 2026-11-29
La veille : ce qui est paru depuis la validation de vos aides et protocoles (A852). Aucune mise à jour du serveur.
- **Une page « Veille »** (porte dans « À faire » et dans l'onglet Moi, rangée de la colonne au bureau) liste les
  parutions de PubMed depuis la date de validation de chaque élément, rangées par importance : recommandations,
  méta-analyses et revues, essais, autres études. Les cas cliniques et les lettres sont écartés d'office.
- **Trois gestes par parution** : « Lu », « À confronter » (crée une tâche dans le suivi de l'aide), « Écarter ».
  « ↑ » la met en avant. Rien n'est supprimé : « Lues » et « Écartées » se consultent, « Remettre » défait.
- **Le réglage se fait par élément** : automatique quand ses sources portent un numéro d'article (PMID), à la main
  avec vos termes, ou « Pas de veille ». Une ligne « Veille » le rappelle dans le suivi de l'élément.
- **Dix sociétés au départ** : SFMU, SFAR, SRLF, SFC, HAS, ERC, ESC, AHA, EUSEM, ESICM. La SFMU et la HAS, absentes de
  PubMed, se suivent par un lien vers leur site.
- **La veille se met en pause** (une semaine, ou jusqu'à nouvel ordre) dans « Réglages de veille ».
- La recherche envoie à PubMed les termes de veille et l'adresse IP de l'appareil, jamais le contenu d'une aide
  (registre § 3.4). Elle ne tourne ni en session, ni sur un poste partagé. Réglages et états de lecture restent sur
  l'appareil pour l'instant.
- Corrigé au passage, dans l'éditeur de protocole : « ↵ À la ligne » ne s'éteint plus pendant la frappe (il
  disparaissait à chaque caractère jusqu'au relâchement, et restait éteint touche maintenue).
- À essayer sur appareil : PubMed n'a pas pu être joint depuis l'environnement de développement. S'il refuse l'appel
  du navigateur, l'écran affiche « PubMed n'a pas répondu ».

## [5.171.0] — 2026-11-29
« À faire » se range par urgence (A851), et la cible « veille, IA, apprendre » est écrite (A850). Aucune mise à jour du serveur.
- **Ce qui a dépassé sa date passe en tête** : les tâches en retard et les validations échues sont réunies dans
  « △ En retard ou échu », au lieu d'être cachées dans leur priorité ou tout en bas de la page.
- **Toucher une tâche ouvre son aide ou son protocole.** Un crayon, à droite, modifie la tâche.
- **Une seule rangée de filtres** (Moi · Équipe · Tout). « Regrouper par élément » est en bas de la liste.
- **« Plus tard » et « Fait » sont repliés**, avec « Afficher » à droite de leur titre.
- **Le compte de « À faire »** (onglet Moi et colonne de gauche) inclut les validations échues.
- Rien d'autre ne change pour l'instant : la veille, l'IA et « Apprendre » arriveront par lots (plan dans
  `docs/decisions/lot-v5-171.md`).

## [5.170.0] — 2026-11-29
Sortir une image d'un tableau (A848) ; glisser une image sans la recopier (A849). Aucune mise à jour du serveur.
- **Dans la grille, le ✕ d'une vignette propose « Sortir sous le tableau »** : l'image redevient un bloc juste après le
  tableau, avec sa légende. « Retirer de la case » reste dessous.
- **« Sortir les images du tableau »** dans le menu ⠿ du tableau (au téléphone, dans « ⋯ » de la grille) : toutes les
  images deviennent des blocs sous le tableau ; le texte des cases reste.
- **Au bureau, une vignette se glisse hors du tableau** : entre deux blocs, ou dans une case d'un autre tableau.
- Un seul ↶ annule le tout.
- **Corrigé : glisser une image d'un endroit à l'autre de la page la recopiait** (le navigateur la prenait pour un fichier
  déposé). Une image seule se déplace désormais comme son bloc ; une image dans une liste ne se glisse plus.

## [5.169.0] — 2026-11-28
Mettre une image du texte dans un tableau (A847). Aucune mise à jour du serveur.
- **« ＋ Image » d'une case déplace l'image choisie** : chaque image dit où elle est (« dans le texte · sous « Technique » »,
  « déjà dans ce tableau »…) ; choisie, elle quitte sa place au lieu de rester en double. « Copier plutôt que
  déplacer… » reste possible.
- **En déplaçant une image** (⠿ glissé au bureau, ou « Déplacer »), une case de tableau est une destination : le bandeau
  nomme la case visée, un clic ou un lâcher l'y pose.
- **« Mettre dans un tableau… »** dans la barre de sélection : on choisit le tableau, puis la case ; les images suivantes
  remplissent les cases vides, une ligne s'ajoute si besoin. Au téléphone, toucher choisit la case, « Mettre ici »
  confirme.
- Dans une case, l'image devient une vignette ; une case sans libellé prend sa légende. Un seul ↶ annule le tout.

## [5.168.0] — 2026-11-28
Trouver un PDF parmi des centaines pour le lier ou le joindre (A846). Aucune mise à jour du serveur.
- **Une recherche dans le choix d'un document** : par le nom du PDF, par l'aide ou le protocole qui le porte, et dans le
  texte des PDF déjà sur l'appareil — avec la page : choisir un résultat lie directement vers cette page. Une faute de
  frappe est corrigée, et c'est dit.
- **Sans rien taper** : « Joindre un PDF… » en tête, les documents de l'élément, les cinq derniers utilisés, puis une
  rangée par bibliothèque (et Perso) avec son nombre de documents, qui s'ouvre de A à Z.
- **Les PDF des autres bibliothèques sont proposés** (« sera copié ») : choisi, le document est copié dans la
  bibliothèque de l'élément.
- Le même choix sert à « Lien vers un document », à « Ajouter › Document (PDF) » et à « Joindre un document existant ».

## [5.167.0] — 2026-11-28
Lier un document PDF déjà présent dans la bibliothèque (A845). Aucune mise à jour du serveur.
- **« ＋ Insérer › Lien vers un document » propose tous les documents utiles** : ceux du protocole, ceux des autres
  aides et protocoles de la même bibliothèque (avec leur provenance), et « Joindre un PDF… » — même quand le protocole a
  déjà un document. Choisir un document d'ailleurs le joint au protocole et le lie, d'un geste.
- **« Ajouter › Document (PDF) » propose aussi les documents de la bibliothèque**, dans une aide comme dans un protocole.
- **Corrigé : en mise en forme en direct, joindre un PDF depuis le texte posait le lien au mauvais endroit**, au milieu
  d'un autre paragraphe. Le lien va désormais sur le mot sélectionné, et le bloc reste ouvert.
- **Corrigé : « ↵ À la ligne » disparaissait de la barre dès la première lettre tapée dans un paragraphe** (Chrome
  récent).

## [5.166.0] — 2026-11-27
Ouvrir un titre, une liste ou un encadré ne fait plus descendre la suite (A844). Aucune mise à jour du serveur.
- **Plus de boutons sous un titre, une liste ou un encadré ouverts** (niveau du titre ; « Dans l'élément : Image ·
  Vidéo » ; Alerte · Attention · Information · Confirmation). Ils ajoutaient 40 px sous le bloc ; la barre de mise en forme
  fait le même travail.
- **« Titre » et « Encadré » cochent l'état en cours** : le niveau du titre, le registre de l'encadré. Un menu de choix
  s'ouvre sur l'option cochée.
- **Corrigé : changer le registre d'un encadré par « Encadré » le remplace.** Avant, un second marqueur s'ajoutait sous le
  premier (« > [!WARNING] » puis « > [!NOTE] »), en mise en forme en direct comme en mode Texte.
- **« ＋ Insérer › Image › Dans l'élément » propose aussi les images déjà dans le protocole**, comme le bouton retiré.
- **« Sortir les images de la liste »** est dans « ⋯ » du bloc ouvert.
