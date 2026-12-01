# Journal des modifications

## [5.191.0] — 2026-12-01
L'IA de l'établissement (A898). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à redéployer.**
- Administration › Règles : « IA de l'établissement ». Une clé pour tous les comptes approuvés ; le niveau le plus
  haut, les demandes par jour et par compte, le droit de brancher sa propre clé et les fournisseurs admis ; une
  consigne par usage ; la consommation en totaux, sans nom.
- Un membre n'a rien à saisir : « Utiliser l'IA — Fournie par votre établissement ». Le niveau que l'établissement
  n'ouvre pas est grisé, avec sa raison.
- « Utiliser ma propre clé » n'apparaît que si l'établissement le permet. Sa propre clé sert alors avant celle de
  l'établissement.
- Les limites valent pour tous les comptes, quelle que soit leur clé. Elles sont tenues par le serveur.
- La consigne de l'établissement est ajoutée par le serveur à chaque demande. Chacun peut la lire ; personne ne peut
  la retirer.
- Corrigé : au téléphone, une fenêtre de l'IA ouverte depuis Administration s'ouvrait derrière elle.
- Corrigé : dans Administration › Règles, un menu de choix se refermait dans le geste qui l'ouvrait.
- Serveur : les fonctions appelées par la fonction `ia` sont accordées explicitement au rôle de service — celles
  des versions 5.189 et 5.190 ne l'étaient que par les réglages par défaut du projet.
- Non vérifié sur un projet Supabase ni avec une vraie clé d'établissement.

## [5.190.0] — 2026-12-01
La veille app fermée (A897). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à redéployer. Pour avoir
la tâche, jouer ensuite `supabase/veille-cron.sql` à la main, une fois** (ses trois étapes sont écrites en tête).
Sans cette dernière étape, tout marche comme en 5.189.
- Réglages détaillés : une section « App fermée ». Chaque semaine, le serveur peut ne rien faire, chercher les
  parutions (sans IA), chercher et lire les recommandations, ou chercher et lire tout ce qui compte.
- « Normal » lit les recommandations app fermée, « Soutenu » tout ce qui compte. « Limité » ne fait rien.
- À l'ouverture, la liste est déjà là. La page de veille dit « Préparée par le serveur le … ».
- Les lectures du serveur comptent dans vos lectures d'office du jour, sous vos plafonds. L'app contrôle chaque
  réponse en la relisant, comme toute lecture ; rien n'est marqué « lu ».
- Ce que le serveur garde pour cela : vos mots de recherche et, pour lire, le texte de chaque élément suivi et les
  réponses de votre IA (quarante au plus). « Ne rien faire » ou « Tout mettre en pause » efface tout.
- La tâche s'arrête si aucun de vos appareils n'ouvre l'app pendant 60 jours.
- Si la tâche n'est pas installée sur le serveur, la rangée le dit et rien ne part.
- Qui avait choisi « Normal » ou « Soutenu » en 5.189 garde son niveau, donc la lecture app fermée dès que la tâche
  est installée.
- Non vérifié sur un projet Supabase, planification comprise : le serveur est éprouvé ici par un banc d'essai et
  une base locale. Pas de notification dans ce lot.

## [5.189.0] — 2026-12-01
Le niveau d'usage de l'IA (A896). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à redéployer — dans
cet ordre.** En attendant, tout marche : le plafond est tenu par l'app, seule la semaine de « Consommation » manque.
- Veille et IA : un interrupteur « Utiliser l'IA », puis un niveau d'usage — Limité, Normal ou Soutenu. Une phrase
  dit ce que le niveau fait. Rien d'autre à régler.
- Limité : 15 demandes par jour, seulement quand vous le demandez. Normal : 30, et l'app lit d'elle-même les
  nouvelles recommandations (5 par jour). Soutenu : 60, et 20 lectures par jour.
- « Réglages détaillés » garde chaque usage, la lecture d'office, la limite du jour et les consignes. En changer un
  fait passer le niveau à « Personnalisé ».
- « Consommation » : les demandes du jour, les sept derniers jours, et le texte envoyé et reçu en tokens, comme
  votre fournisseur les compte. L'app ne calcule pas de prix.
- Le plafond du jour est le vôtre : au-delà, rien ne part, et le message dit qu'un niveau plus haut le relève.
- Qui n'a jamais allumé l'IA commence au niveau « Limité ». Qui l'utilisait garde ses réglages (60 demandes).
- Le refus au plafond dit « demandes » (plus « envois »).
- Non vérifié sur un projet Supabase ni avec une vraie réponse d'IA : le compte des tokens lit les champs que
  chaque fournisseur documente ; s'il en manquait un, la réponse arriverait quand même.

## [5.188.0] — 2026-12-01
Les cas de la semaine (A895). Ni schéma ni fonction à redéployer.
- Apprendre : une carte « Cas de la semaine » propose jusqu'à trois cas fictifs — Urgences, Régulation, SMUR — sur
  trois éléments différents. Un toucher lance le cas.
- D'une semaine à l'autre les éléments changent ; aucun ne revient avant que tous y soient passés.
- Un cas n'est écrit par votre IA que lorsque vous le touchez : rien n'est dépensé d'avance.
- « ✓ fait cette semaine » marque le cas joué jusqu'au bout.
- « Un autre cas clinique » garde le choix libre de l'élément.

## [5.187.0] — 2026-12-01
Le plafond de la lecture d'office est compté par le serveur, tous appareils confondus (A894). **Serveur à rejouer
(`supabase/schema.sql`), PUIS fonction `ia` à redéployer — dans cet ordre.**
- Lecture d'office : le nombre de lectures du jour est tenu par le serveur pour votre compte. Deux appareils allumés
  ne dépassent plus le plafond que vous avez réglé.
- Veille et IA : « N lectures aujourd'hui, tous appareils confondus ».
- Au plafond, le serveur refuse avant d'appeler votre IA : rien n'est dépensé.
- Tant que le serveur n'est pas mis à jour, le compte reste par appareil, comme en 5.186. Si la fonction est
  redéployée avant le schéma, la lecture d'office s'arrête (sans rien dépenser) jusqu'au rejeu du schéma.
- Le jour du serveur est en temps universel : le compte repart vers 1 h ou 2 h du matin en France.
- Non vérifié sur un projet Supabase : le schéma, ses tests et la fonction sont à jouer par vous ; le nouveau SQL a
  été éprouvé dans une base locale.

## [5.186.0] — 2026-12-01
La lecture d'office par votre IA, éteinte au départ (A893). Ni schéma ni fonction à redéployer (la fonction `ia`
de la v5.178 suffit).
- Veille et IA : un réglage « Lire d'office les nouvelles parutions », sous « Sans que vous le demandiez ». Il est
  éteint tant que vous ne l'allumez pas, et n'existe que si votre IA est branchée.
- Un plafond par jour : 3, 5, 10 ou 20 lectures. Chaque lecture est une demande comptée sur votre clé.
- Seules les recommandations, méta-analyses et essais « à lire » sont lus, dans cet ordre. Une publication n'est
  jamais lue deux fois, même depuis un autre appareil.
- L'IA ne décide rien : elle ne marque rien « lu », n'écarte rien, ne crée aucune tâche. Elle ajoute une ligne
  sous la publication (« Lu d'office par votre IA · … ») et « Voir la lecture ».
- Une erreur arrête la série ; rien ne tourne pendant une session.
- Le libellé de « Écrire un cas clinique » dit « sur l'élément que vous choisissez ».
- Non vérifié : avec une vraie clé chez un vrai fournisseur.

## [5.185.0] — 2026-12-01
« Lu » partagé avec la bibliothèque (A892). **Serveur à rejouer** (`supabase/schema.sql`) ; sans cela rien ne
casse, chaque « Lu » reste personnel.
- Veille : pour un élément d'une bibliothèque partagée, « Lu », « À confronter », « Écarter » et « Remettre »
  valent pour tous ses éditeurs. Une publication lue par un collègue quitte votre « À lire ».
- « Lues » et « Écartées » disent où la décision a été prise (« lue dans « SMUR 49 » le 30/11 »), jamais par qui :
  le serveur n'enregistre pas qui a lu.
- Le geste le plus récent l'emporte, le vôtre ou celui de l'équipe. La mise en avant (le drapeau) reste personnelle.
- Une publication qui concerne aussi un élément de « Perso » reste à lire pour vous.
- Les lecteurs d'une bibliothèque et les appareils connectés temporairement n'y ont pas accès.
- Non vérifié : deux appareils réels en production (le serveur y est à rejouer), Safari.

## [5.184.0] — 2026-12-01
Un cas clinique sur l'élément de votre choix (A891). Ni schéma ni fonction à redéployer.
- Apprendre, « Un cas clinique » : vous choisissez l'élément — celui que l'app propose, « Au hasard », ou un autre
  dans la liste — puis le lieu.
- L'élément proposé est pris parmi les plus riches (une aide à étapes et à embranchements d'abord) et n'est jamais
  l'un des deux derniers cas joués. Un texte trop court n'est pas proposé pour un cas.
- En fin de séance, « Ne plus me le proposer » écarte un élément des propositions (sujet de la semaine, cas proposé,
  hasard). Il reste dans les listes et se remet au même endroit.
- « Réviser une aide ou un protocole » offre aussi « Au hasard ».
- Ces choix restent sur l'appareil, comme les résultats de révision.

## [5.183.1] — 2026-12-01
Les deux nouvelles sources de la veille, vérifiées sur leurs vraies réponses (A890).
- Veille, HAS : une publication dont l'adresse sort du format habituel n'est plus écartée (une sur cinquante le
  1er décembre).
- Veille, onglet « Sociétés » : les publications qui rejoignent un de vos éléments sont en tête de chaque source ;
  les autres sont repliées sous « Autres sujets ».
- Non vérifié : la lecture depuis Safari.

## [5.183.0] — 2026-12-01
La HAS et la revue de la SFMU dans la veille ; la cause d'un « À régler » ; l'accueil plus tôt (A887-A889).
Ni schéma ni fonction à redéployer.
- Veille : les recommandations et guides de la HAS, et les articles des Annales françaises de médecine d'urgence
  (revue de la SFMU), sont lus une fois par jour. L'app demande la même liste pour tous : rien de vos éléments ne part.
- Veille : une publication dont le titre rejoint un de vos éléments arrive dans « À lire ». Un nouvel onglet
  « Sociétés » les montre toutes, par source.
- Veille : « Lu », « À confronter », « Écarter » et le drapeau valent pour ces publications. « Lire avec une IA »
  n'y est pas proposé (pas de résumé PubMed).
- Le site de la SFMU refuse les lecteurs automatiques : il reste un lien. Le site de la SFAR n'est pas lu (il
  faudrait un serveur) ; sa revue est suivie par PubMed, comme avant.
- Veille : un élément « À régler » dit pourquoi — titre sans mot à chercher, trop peu d'articles, ou articles de
  sujets différents — dans les réglages, dans son bloc « Suivi » et dans l'éditeur.
- Premier chargement d'un compte : l'accueil s'affiche dès que les aides et les protocoles sont arrivés, sans
  attendre la fin de la synchronisation.
- Non vérifié : les deux nouvelles sources depuis un vrai navigateur, et Safari.

## [5.182.0] — 2026-12-01
« Moi » rangé sur tablette et au bureau, comme au téléphone (A886).
- Tablette et bureau : « Moi » montre le compte, « Connecter un appareil », puis des rangées groupées (Rangement,
  Réglages, Cet appareil). Chaque rangée ouvre sa page, avec « ‹ Moi » pour revenir.
- À faire, Veille et Apprendre restent dans la colonne de gauche ; ils ne sont pas répétés dans la page.
- Sans compte, la connexion s'ouvre par « Se connecter », en tête de « Moi ».
- La fenêtre « Moi » ouverte depuis une aide ne change pas.

## [5.181.2] — 2026-12-01
La pastille choisie se voit de nouveau ; la veille automatique ne retient plus un terme douteux (A884-A885).
- Veille, « À faire », notes et tâches : la pastille choisie (« À lire », « Lues », « Moi », une priorité…) est de
  nouveau en bleu. Le défaut datait de la v5.166.0.
- Veille automatique : un terme tiré du titre n'est retenu que si la plupart des articles trouvés le portent. Sinon
  l'élément est « À régler » au lieu de recevoir des parutions sans rapport.
- Les sigles d'urgence écrits en capitales dans un titre ont leur terme (ACR, AVC, SCA, EME, OAP, EP, HPP, BPCO…).
- Les recommandations cherchées dans tout PubMed ne sont gardées que si le terme en est le sujet.
- Les termes et les parutions déjà trouvés sous l'ancienne règle se recalculent à la prochaine recherche.

## [5.181.1] — 2026-12-01
« Connecter un appareil » en un toucher depuis « Moi » (A883).
- Téléphone, onglet « Moi » : la rangée « Connecter un appareil » ouvre directement le viseur.
- Une rangée « Connexions temporaires » rappelle les appareils en cours et les fins de garde, et mène à leur page.
- Avec le texte agrandi sur un petit écran, un libellé de « Moi » passe sur deux lignes au lieu d'être coupé.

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
