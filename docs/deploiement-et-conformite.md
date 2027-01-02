# Déploiement en établissement & conformité

Document unique regroupant : le **kit de déploiement** d'une instance partagée (§ 1), le
**statut réglementaire** de l'application (§ 2), un **modèle de fiche de registre RGPD** (§ 3, dont
le **§ 3.1 détaille tout ce que le partage de session fait sortir de l'appareil**), un **modèle de
conditions d'utilisation** (§ 4) et l'**annexe** sur le calcul de doses, fonctionnalité
volontairement écartée (§ 5).

> Les § 2 à 4 sont des documents de travail internes, **non juridiques**. À faire relire par le
> référent qualité / affaires réglementaires / DPO de votre établissement avant tout déploiement.

---

## 1. Kit de déploiement

Guide pas-à-pas pour déployer une instance partagée (synchronisation multi-appareils et
bibliothèques d'équipe). L'usage **sans compte** (100 % local) ne nécessite rien de tout ceci.

### 1.0 Vue d'ensemble
- **Hébergement statique** en HTTPS (GitHub Pages, Netlify, Cloudflare Pages, ou intranet HTTPS).
- **Supabase** (gratuit) : base de données + authentification.
- **Brevo** (gratuit) : envoi des e-mails de code de connexion.

Durée : ~30 min. Aucune compétence serveur avancée requise.

### 1.1 Héberger les fichiers
1. Copier tout le dépôt (au minimum : `index.html`, `sw.js`, `manifest.webmanifest`, les icônes,
   `vendor/pdfjs/`). Les fichiers de développement (`scripts/`, `tests.html`, `.github/`,
   `package.json`) peuvent rester : ils ne sont pas servis à l'utilisateur final. Le dépôt est la
   **seule forme servie** (pas d'étape de build) : la racine se déploie telle quelle.
   **L'app native** : `.well-known/apple-app-site-association` associe le site à l'app d'Apple. Un lien de session
   partagée (`#j=`) ouvre l'app où elle est installée, la PWA sinon ; aucun autre lien n'est déclaré, et surtout pas
   `#lier=` (approuver un poste exige d'avoir visé son écran). Le fichier doit répondre en HTTPS, sans redirection ; il ne
   porte que l'identifiant public de l'app et n'a d'effet que si l'app signée déclare le domaine du site.
2. Publier en **HTTPS**. Attention : les protections diffèrent selon l'hébergeur, car le fichier
   `_headers` fourni (CSP, HSTS, anti-iframe, `no-cache` sur `sw.js`) est une convention
   **Netlify / Cloudflare** — **GitHub Pages l'ignore totalement**.

   > **DEPUIS LE 2026-08-26, LA PRODUCTION EST LA COLONNE DE DROITE** (Cloudflare) : `_headers`
   > est **appliqué**, et cette table cesse de décrire une perte acceptée pour décrire un écart
   > entre hébergeurs possibles. Elle reste normative pour tout déploiement en établissement, où
   > GitHub Pages et l'intranet restent des cibles légitimes.

   | | GitHub Pages | Netlify / Cloudflare |
   |---|---|---|
   | Mise en place | Settings → Pages → branche `main`, racine | connexion au dépôt Git, racine servie telle quelle |
   | CSP | balise `<meta>` d'`index.html` seulement | `<meta>` **et** en-tête HTTP (`_headers`) |
   | HSTS, `nosniff` | ✗ non appliqués | ✓ appliqués |
   | Anti-iframe (`X-Frame-Options`, `frame-ancestors`) | ✗ en-tête absent — **compensé dans le document** (v5.0.0) | ✓ en-tête appliqué |
   | `Cache-Control: no-cache` sur `sw.js` | ✗ (cache ~10 min par défaut) | ✓ appliqué |
   | `Cache-Control: no-cache` sur `/` et `/index.html` | ✗ non appliqué | ✓ appliqué |
   | `Referrer-Policy` | ✓ via la balise `<meta name="referrer">` | ✓ en-tête **et** balise |

   Les deux hébergent l'app correctement — l'essentiel de la sécurité (échappement du contenu,
   politiques RLS) est dans le code et côté serveur — mais **Netlify / Cloudflare Pages offrent la
   posture complète**. Sur GitHub Pages, accepter explicitement la perte des en-têtes HTTP
   ci-dessus (la mise à jour du service worker reste fonctionnelle : les navigateurs revérifient
   `sw.js` au plus tard toutes les 24 h).

   **L'anti-iframe fait exception depuis la v5.0.0, et c'est le seul en-tête récupéré.** Ce tableau
   se contentait de constater la perte ; or ce que `frame-ancestors` protège — l'encadrement de
   l'app dans un site tiers pour faire cliquer autre chose que ce qu'on croit (*clickjacking*) — se
   rattrape côté document, et l'app était encadrable **en production**, la production déclarée étant
   GitHub Pages. Un garde en tête d'`index.html` détecte l'encadrement, rend tout le document
   INERTE (aucun clic ne passe) et affiche la cause. Vérifié dans un vrai iframe de même origine —
   le pire cas — sur Chromium **et** WebKit. Les autres pertes (HSTS, `nosniff`, `no-cache`) n'ont
   pas d'équivalent côté document et restent acceptées telles quelles.

   **DÉCISION DATÉE (2026-07-27).** La production est **GitHub Pages**, et l'application doit
   **rester déployable ailleurs** (Netlify, Cloudflare Pages, intranet hospitalier HTTPS). Deux
   conséquences pratiques, à ne pas « simplifier » plus tard :

   - `_headers` est **maintenu à jour bien qu'inappliqué en production**. Il n'est pas décoratif :
     c'est la posture servie sur tout autre hébergeur, et le supprimer ferait perdre le seul
     endroit où elle est écrite. Il a reçu en v4.43.0 `Cross-Origin-Opener-Policy` et
     `Cross-Origin-Resource-Policy` (`same-origin` — sans risque, `window.open` étant absent du
     code) et une `Permissions-Policy` étendue à 21 capacités. **COEP `require-corp` est
     délibérément absent** : il n'apporte rien ici et casserait au premier ajout de ressource
     externe. Trois capacités restent **volontairement ouvertes** et ne doivent pas être fermées
     par zèle — `autoplay` (le bip d'alarme passe par WebAudio, le fermer rendrait l'alarme
     muette), `screen-wake-lock` (besoin plausible en réanimation) et `web-share` (chemin
     obligatoire du téléchargement PDF en PWA installée). Le détail est commenté dans `_headers`.
   - **`"id": "./"` du manifeste NE DOIT PAS ÊTRE MODIFIÉ.** Par spécification, `id` se résout
     par rapport à l'**origine**, pas au chemin du manifeste : l'identité de l'application vaut
     donc l'origine ENTIÈRE, quel que soit le chemin où elle est servie — hier un sous-répertoire
     (`<compte>.github.io/<dépôt>/`), aujourd'hui la racine d'un domaine dédié.
     C'est une **porte à sens unique** : changer `id` ferait apparaître l'app comme une NOUVELLE
     application chez tout utilisateur l'ayant déjà installée — donc un doublon sur l'écran
     d'accueil, l'ancienne installation restant figée sur son propre cache. Contrainte qui en
     découle, à respecter : **ne pas héberger une seconde PWA sur la même origine** — c'est la
     raison qui a fait choisir un SOUS-DOMAINE dédié plutôt que l'apex (décision du 2026-08-26
     ci-dessous) : l'apex d'un nom personnel est précisément l'endroit où un autre site viendra
     un jour. Un déploiement sur une autre origine (Netlify, intranet) est en revanche sans
     problème : l'identité y vaut cette origine-là.

   **DÉCISION DATÉE (2026-08-26) — NOM DE DOMAINE PROPRE.** La production est servie sur un
   **sous-domaine dédié d'un nom de domaine appartenant à l'auteur** (l'adresse elle-même n'est
   pas écrite ici : le dépôt est public et n'a pas à faire l'annuaire de son auteur — elle se lit
   dans la configuration de l'hébergeur, qui est sa seule source de vérité). Le montage : un
   `CNAME` du sous-domaine vers l'hébergeur, posé chez le bureau d'enregistrement, et le domaine
   déclaré côté hébergeur — **dans cet ordre pour GitHub Pages** (le fichier `CNAME` du dépôt est
   alors écrit par *Settings → Pages*, **jamais à la main** : l'écrire avant que le DNS ne pointe
   fait échouer la vérification et bloque l'émission du certificat), **dans l'ordre INVERSE pour
   Cloudflare** (associer le domaine au projet d'abord, créer l'enregistrement DNS ensuite).
   À la bascule, **l'hébergeur ne changeait pas** : c'était encore GitHub Pages, et la réponse ne
   portait ni HSTS, ni `nosniff`, ni `X-Frame-Options`, seulement `Cache-Control: max-age=600`.
   Ce qui changeait était l'**ORIGINE**, et c'était tout l'intérêt : elle nous appartient, donc un
   déménagement ultérieur ne coûtera plus rien.

   **DÉCISION DATÉE (2026-08-26, LE MÊME JOUR) — L'HÉBERGEUR DEVIENT CLOUDFLARE.** Le
   déménagement annoncé à la ligne précédente a été fait dans la foulée, précisément parce qu'il
   était devenu gratuit en données : l'origine ne bouge pas, donc **aucune bibliothèque locale
   n'est touchée**. Le gain est `_headers`, enfin appliqué — vérifié sur le domaine : CSP en
   en-tête, HSTS, `nosniff`, `X-Frame-Options`, COOP, CORP, `Permissions-Policy`,
   `Referrer-Policy`, et `no-cache` sur `/`, `/index.html` et `/sw.js`. Trois obligations en
   découlent, toutes payées le jour même :
   - **`.assetsignore` est OBLIGATOIRE.** L'ancien pipeline Pages excluait `node_modules`, `.git`
     et `.DS_Store` d'office ; **Workers Assets ne le fait pas**, et la chaîne de déploiement
     installe elle-même Wrangler dans le dépôt qu'elle s'apprête à publier (échec sur un binaire
     de 145 Mio contre une limite de 25 Mio). Sans ce fichier, l'historique Git entier serait
     publié à la racine du site.
   - **`wrangler.jsonc` ferme `workers_dev` et `preview_urls`.** Cloudflare ouvre par défaut une
     adresse `*.workers.dev` et une Preview URL par branche — donc autant d'**origines**
     supplémentaires servant la même PWA, chacune avec sa propre bibliothèque locale invisible
     depuis les autres. Le tableau de bord ne suffit pas : chaque publication réactive le réglage.
   - **L'ordre d'association est INVERSE de celui de GitHub Pages** (domaine déclaré côté
     Cloudflare d'abord, DNS ensuite) — écrit plus haut.
   ⚠ **`html_handling` n'est PAS touché**, et c'est une décision : Cloudflare redirige
   `/index.html` vers `/`, ce qui a cassé l'application entière sur WebKit (v5.17.3). Le
   correctif vit dans `sw.js`, pas ici — la valeur `"none"` supprimerait aussi le service de `/`,
   et l'application doit rester déployable là où un autre hébergeur normaliserait autrement.
   Conséquence assumée : `tests.html` ne fonctionne plus **depuis le site déployé**
   (`X-Frame-Options: DENY` interdit l'iframe dont il a besoin). Aucun effet sur `npm test`, qui
   sert les fichiers en local.

   **CE QU'UN CHANGEMENT D'ORIGINE COÛTE, ET IL NE SE PAIE QU'UNE FOIS.** Tout le local-first est
   indexé PAR ORIGINE : IndexedDB (`fiches`, `sessions`, `attachments`), `localStorage`, les caches
   du service worker. Un utilisateur déjà installé sur l'ancienne URL est donc redirigé (GitHub
   sert un `301` de `<compte>.github.io/<dépôt>/` vers le domaine) **vers une bibliothèque vide** :
   ce qui était synchronisé se retrouve à la connexion, ce qui était purement local demande un
   export depuis l'ancienne installation — encore accessible tant que son service worker sert son
   propre cache. D'où la règle : **le nom de domaine se choisit une fois pour toutes**, tant qu'il
   n'y a pas d'utilisateurs installés ; revenir en arrière re-scinderait les données au lieu de les
   réunir. Côté code, rien à changer, et ce n'est pas un hasard : tous les chemins de
   `manifest.webmanifest` et de `sw.js` sont relatifs (`./`), et l'authentification Supabase passe
   par un **code à 6 chiffres** (`/auth/v1/otp` + `/auth/v1/verify`) et non par un lien de retour —
   il n'y a donc aucune liste blanche de redirection à tenir à jour au changement d'origine.

   **Conséquence du `no-cache` manquant sur la PAGE.** Le service worker sert l'application
   « cache d'abord » et rafraîchit sa copie en arrière-plan ; ce rafraîchissement suppose que son
   `fetch` atteigne le SERVEUR. Servi depuis un cache HTTP intermédiaire, il peut ramener une
   copie périmée et la réécrire dans le cache hors-ligne — une nouvelle version met alors plus
   longtemps à arriver. Ce n'est pas une panne (la publication suivante corrige d'elle-même), mais
   c'est la raison pour laquelle `_headers` pose `no-cache` sur `/` et `/index.html` autant que
   sur `sw.js`.
3. Ouvrir l'URL : l'app doit se charger et proposer « Installer l'app ».

> **Risque résiduel assumé (défense en profondeur).** L'architecture monofichier impose une CSP
> avec `script-src 'unsafe-inline'` : la CSP ne peut donc PAS servir de second rempart contre le
> XSS — toute la protection repose sur l'échappement systématique (`esc()`) et l'assainissement
> des imports (`migrate` / `migrateProtocol` / `sanitizeCats`), maintenus par des tests. Comme les
> jetons de session Supabase (accès **et** rafraîchissement) vivent en `localStorage`, une faille
> XSS non couverte vaudrait un vol de session durable. Conséquences pratiques : (a) ne jamais
> relâcher la discipline `esc()` / garde-fous `safe*` lors d'une évolution ; (b) préférer un
> hébergeur qui applique `_headers` (les en-têtes HTTP durcissent le reste de la posture).
> **Durcissement en place (v4.1.1)** : `release.sh` calcule à chaque version les hashs SHA-256 des
> deux `<script>` inline (`scripts/csp-hashes.mjs`) et les injecte dans la CSP (`<meta>` **et**
> `_headers`). Un hash étant présent, les navigateurs CSP niveau 2+ **ignorent `'unsafe-inline'`**
> et n'exécutent QUE ces scripts : un `<script>` ou un handler `on*=` injecté est bloqué
> (`'unsafe-inline'` reste comme repli pour les très vieux navigateurs — dégradation douce).
> `style-src 'unsafe-inline'` demeure (attributs `style=` non hachables, portée moindre). Deux
> points RLS mineurs à connaître, sans impact en l'état :
> `is_approved()` considère un compte **authentifié** sans ligne `user_status` comme approuvé
> (choix délibéré, évite une panne de synchro silencieuse — mais elle refuse depuis la v4.49.0 le
> rôle `anon` **et** les JWT anonymes, pour qui ce laxisme n'a jamais été voulu), et la politique de
> LECTURE des pièces jointes partagées (`att_lib_read`) ne réapplique pas la regex de nom stricte de
> l'écriture.

### 1.2 Créer le projet Supabase
1. Créer un compte sur supabase.com, **New project**, région **UE (Francfort)** conseillée.
2. Page *Security* à la création : *Enable Data API* **ON**, *Auto-expose new tables* **OFF**,
   *Enable automatic RLS* **ON**.
   **Laisser *Anonymous sign-ins* sur OFF** (valeur par défaut) : l'application n'en a aucun besoin
   — un invité de session partagée passe par des fonctions `security definer`, sans compte ni
   jeton. Le schéma ferme de toute façon la porte depuis la v4.49.0 (`is_approved()` refuse un JWT
   anonyme, qui autrement portait un `auth.uid()` non nul et passait pour un compte approuvé), mais
   une garantie qui repose sur une case décochée ailleurs n'en est pas une : les deux valent mieux
   qu'une.
3. SQL Editor → coller le contenu de [`supabase/schema.sql`](../supabase/schema.sql) → **Run**.
4. (Recommandé) SQL Editor → exécuter [`supabase/rls-tests.sql`](../supabase/rls-tests.sql) :
   il doit afficher « ✅ TOUS LES TESTS RLS PASSENT » (il n'écrit rien de définitif).
5. (Pour la connexion d'un ordinateur par le téléphone, v5.111) Déployer la fonction serveur
   [`supabase/functions/link-claim`](../supabase/functions/link-claim/index.ts), avec la CLI
   Supabase : `supabase functions deploy link-claim --no-verify-jwt`, puis
   `supabase secrets set APP_ORIGIN=https://<adresse de l'app>` (CORS restreint à l'app).
   **Ce secret est OBLIGATOIRE depuis la v5.115 (A663)** : sans lui la fonction répond 503 et la connexion
   par le téléphone échoue — le poser AVANT de redéployer la fonction.
   **Servie sur plusieurs adresses** (le domaine ET un miroir GitHub Pages, A650) : lister CHAQUE
   origine, séparées par des virgules — schéma + hôte, sans chemin :
   `supabase secrets set APP_ORIGIN="https://<domaine>,https://<compte>.github.io"`, puis
   redéployer la fonction. Une origine absente de la liste voit la connexion par le téléphone
   échouer (« Impossible… ») : le navigateur bloque la réponse. Le code e-mail, lui, marche partout.
   `--no-verify-jwt` est nécessaire (le poste n'a pas encore de compte) et sans risque : la
   capacité est la clé du poste, vérifiée en SQL. C'est la SEULE pièce qui utilise la clé de
   service. Sans elle, la connexion par le téléphone échoue proprement et l'e-mail reste disponible
   (§ 3.3).
   **v5.116.1 (A691) — à redéployer, APRÈS avoir rejoué `schema.sql`** : la fonction ne rend plus de
   l'utilisateur que son identifiant et son adresse, et borne le corps de la requête ; le plafond de
   cinq réclamations par lien est dans le schéma. L'ordre n'est pas critique (ancienne fonction et
   nouveau schéma s'entendent, et l'inverse aussi) : schéma d'abord, fonction ensuite. La fonction ne
   peut pas limiter le NOMBRE d'appels qu'elle reçoit — une limite par adresse se règle, si besoin, à
   la passerelle du projet Supabase.
5septies. (v5.192) Pour fermer une bibliothèque à l'IA : **rejouer `supabase/schema.sql`, puis redéployer la fonction
   `ia`** (dans cet ordre). Le réglage est dans « Gérer la bibliothèque », pour son administrateur.
5sexies. (v5.191) Pour l'IA de l'établissement : **rejouer `supabase/schema.sql` d'abord, redéployer la fonction `ia`
   ensuite.** Puis, dans l'app, Administration › Règles › IA de l'établissement. Le rejeu accorde aussi nommément au
   rôle de service les fonctions que la fonction `ia` appelle (celles des versions 5.189 et 5.190 ne l'étaient que
   par les réglages par défaut du projet).
5quinquies. (v5.190 — facultatif) Pour la veille app fermée : rejouer `supabase/schema.sql`, redéployer la fonction
   `ia`, puis jouer **une fois, à la main**, [`supabase/veille-cron.sql`](../supabase/veille-cron.sql) en suivant les
   trois étapes écrites en tête du fichier (activer `pg_cron` et `pg_net`, poser `VEILLE_SECRET` sur la fonction,
   remplacer les trois valeurs entre chevrons). Vérifier après dix minutes : `select at from public.veille_tick;`
   doit rendre une heure récente. Pour arrêter : `select cron.unschedule('veille-app-fermee');`. NON VÉRIFIÉ sur un
   projet par l'auteur de ce lot : la planification est écrite d'après la documentation de Supabase.
5quater. (v5.189) Pour le plafond du jour choisi par le compte et le compte des tokens : **rejouer
   `supabase/schema.sql` d'abord, redéployer la fonction `ia` ensuite**. Dans l'intervalle rien ne s'arrête : devant
   un schéma d'avant, la fonction rejoue la demande sans plafond choisi et l'app tient le sien ; les tokens ne sont
   simplement pas comptés.
5ter. (v5.187) Pour le plafond de lecture d'office compté par le serveur : **rejouer `supabase/schema.sql` d'abord,
   redéployer la fonction `ia` ensuite**. Dans l'ordre inverse, la lecture d'office est refusée (sans rien dépenser)
   jusqu'au rejeu du schéma ; les demandes faites par un geste ne sont pas touchées.
5bis. (Pour brancher une IA, v5.178 — facultatif) Déployer la fonction serveur
   [`supabase/functions/ia`](../supabase/functions/ia/index.ts) : `supabase functions deploy ia` (avec ou sans
   `--no-verify-jwt` : les deux réglages marchent, mesuré le 30/11/2026 — la fonction vérifie le jeton elle-même),
   puis, UNE FOIS, `supabase secrets set IA_KEY_SECRET="$(openssl rand -base64 32)"`. `APP_ORIGIN` est celui de
   l'étape 5. Ce secret chiffre les clés d'IA des comptes et **n'est pas dans la base** : le garder comme un mot de
   passe d'administration. **Le changer rend toutes les clés illisibles** — chacun ressaisit la sienne (l'app le
   dit : « clé à ressaisir »). Sans la fonction ou sans le secret, rien ne casse : l'app dit que l'IA branchée n'est
   pas installée, et le copier-coller reste. Aucune clé d'IA n'est à poser ici : chaque compte saisit la sienne dans
   *Moi → Veille et IA → Brancher votre IA*.
6. **Aucun mot de passe** (v5.111.1, A648) — rien à faire : c'est dans `schema.sql`. L'app ne se
   connecte que par code e-mail (et par le téléphone) ; le déclencheur `forbid_passwords` sur
   `auth.users` interdit qu'un compte porte un mot de passe — sans lui, toute session valide (celle
   d'un poste partagé comprise) pourrait s'en définir un, durable, qui survivrait à la déconnexion à
   distance. *Le « Password Verification Attempt hook » de Supabase ferait moins (il refuse des
   tentatives de connexion) et exige un plan Team ou Enterprise.* Vérification après le rejeu :
   `select count(*) from auth.users where encrypted_password <> '';` doit rendre **0**. Ne touche
   pas la connexion au tableau de bord Supabase (compte supabase.com, séparé).
   **Si elle ne rend pas 0** : des comptes ont reçu un mot de passe AVANT le déclencheur (le plus
   souvent créés depuis le tableau de bord, *Add user*). Le déclencheur empêche d'en définir un
   nouveau, il ne retire pas ceux qui existent — ces comptes peuvent encore se connecter par mot de
   passe. Trois requêtes, dans l'ordre :
   - les identifier : `select email, created_at, last_sign_in_at from auth.users where encrypted_password <> '';`
     — si l'un d'eux sert à autre chose que l'app (script, autre outil sur ce projet avec e-mail et
     mot de passe), l'exclure de la troisième requête ;
   - vérifier qu'aucune session n'a été ouverte par mot de passe :
     `select u.email, c.created_at from auth.mfa_amr_claims c join auth.sessions s on s.id = c.session_id join auth.users u on u.id = s.user_id where c.authentication_method = 'password' order by c.created_at desc;`
     — une ligne inattendue se signale avant d'aller plus loin ;
   - retirer les mots de passe (le déclencheur laisse passer un mot de passe VIDE) :
     `update auth.users set encrypted_password = '' where encrypted_password <> '';`
     — ces comptes se connectent ensuite par code e-mail, comme les autres. Relancer la
     vérification : **0**. (Fait sur l'instance de production le 09/11/2026 : deux comptes.)
7. **Durée du jeton d'accès : 900 s** (15 min, au lieu de 3600 par défaut) — *Project Settings →
   JWT Keys* (selon la version du tableau de bord : *Authentication → Sessions*), champ « Access
   token expiry time ». **Réglé sur l'instance de production le 08/11/2026.** C'est la fenêtre
   pendant laquelle un poste partagé révoqué (ou arrivé à son heure de fin) garde l'accès à l'API :
   seule la reconduction du jeton est coupée par la suppression de sa session. Sans gêne pour l'app :
   elle renouvelle le jeton avant chaque synchro, et ne déconnecte jamais hors ligne. « Time-box
   user sessions » et « Inactivity timeout » (plans payants) ne sont pas nécessaires.

### 1.3 Configurer l'envoi d'e-mails (Brevo)
1. Compte gratuit sur brevo.com, **vérifier une adresse expéditrice**, générer une **clé SMTP**.
2. Supabase → *Authentication → Emails → SMTP Settings* → *Custom SMTP* :
   hôte `smtp-relay.brevo.com`, port `587`, login + clé Brevo, expéditeur vérifié.
3. *Authentication → Providers → Email* → **désactiver** « Confirm email ».
4. *Authentication → Emails* → modèles **Magic Link** ET **Confirm signup** → coller le contenu de
   [`supabase/email-code-connexion.html`](../supabase/email-code-connexion.html) (le même dans les
   deux). Ce modèle reprend les tokens de l'app (matières, encres, registre ambre), n'appelle
   **aucune ressource externe** — ni image, ni police, ni traceur — et n'interpole que
   `{{ .Token }}` et `{{ .Email }}`. Il ne contient **volontairement aucun lien** : l'app se
   connecte par SAISIE du code, et un e-mail de code sans lien est aussi la meilleure défense
   anti-hameçonnage. Il rappelle d'une phrase FIXE les deux connexions, **temporaire** ou
   **permanente** (v5.114) : il ne sait pas laquelle a été choisie — faire varier le modèle exigerait
   une adresse de retour par site et par mode, déclarée dans Supabase, trop fragile (cf. l'en-tête du
   fichier). **À recoller** dans les deux modèles après toute modification du fichier.
   Version minimale de secours si l'éditeur refuse le HTML complet :
   `<p>Votre code : {{ .Token }}</p>`.
   ⚠ Le modèle annonce « valable **dix minutes** » : c'est le réglage *Authentication → Sessions →
   **OTP expiry** = 600 s*. Les deux se changent ENSEMBLE — un délai annoncé faux se paie en
   support, et l'utilisateur n'a aucun moyen de savoir lequel des deux ment.
   **Sécurité (audit 12/2026) : régler AUSSI la longueur du code à 8 chiffres** (*Authentication →
   Email → Email OTP length*). Un code à 6 chiffres valable une heure n'offre que 10⁶ combinaisons,
   et GoTrue ne tient **aucun compteur de tentatives PAR COMPTE** (400 codes faux acceptés d'affilée
   sur banc, le vrai code ensuite toujours valide) : 8 chiffres + 10 min + la limite de débit
   ci-dessous sont la seule barrière contre un essai de force brute distribué. L'app accepte un code
   de n'importe quelle longueur — aucune modification du code n'est nécessaire.

Si vous utilisez un SMTP grand public (ex. **Gmail** : hôte `smtp.gmail.com`, port `587`,
« mot de passe d'application »), l'expéditeur doit être votre propre adresse — les services
type Brevo refusent d'envoyer « au nom » d'un domaine Gmail/Outlook sans domaine vérifié.

**Limiter les abus (OTP/inscriptions).** `handle_new_user()` (`supabase/schema.sql`) masque les
adresses non vérifiées de la liste d'attente admin, mais ce n'est **pas** une limite de débit :
une adresse peut redemander un code indéfiniment tant qu'elle n'est pas confirmée. La seule vraie
protection est côté GoTrue, hors de ce dépôt : Supabase → *Authentication → Rate Limits* (débit
d'envoi d'e-mails, tentatives par IP) — à vérifier/ajuster à chaque déploiement, en particulier si
le SMTP par défaut de Supabase (limité) est remplacé par Brevo. La limite par IP sur *Verify* ne
protège PAS d'un attaquant à plusieurs IP : la baisser, et activer un CAPTCHA
(*Authentication → Settings*) si disponible, complète la longueur et le délai du code (§ 1.3).

### 1.4 Relier l'app à Supabase
Dans `index.html`, la constante `SUPA` (`url` + `key` *publishable*) doit pointer vers votre projet
(Settings → API). La clé *publishable* est **publique par conception** (la sécurité vient des
politiques RLS, pas du secret de cette clé).

### 1.5 Se nommer administrateur
1. Ouvrir l'app, **Compte → Recevoir le code**, se connecter une première fois.
2. Supabase → SQL Editor :
   ```sql
   insert into public.app_admins(user_id)
   select id from auth.users where email = 'vous@etablissement.fr';
   ```
3. Rouvrir l'app : vous pouvez créer des bibliothèques partagées, et **Moi** porte la carte
   **Administration** — demandes à traiter, comptes, bibliothèques, règles et **état de l'instance**
   (nombre de comptes, aides, stockage consommé…).

### 1.6 Gouvernance (au choix)
- **Validation des comptes** : *Moi → Administration → Règles* → « Valider chaque nouveau compte ».
  Chaque nouveau compte reste « en attente » jusqu'à votre approbation.
  **Sécurité (audit 12/2026) : sur une instance réelle, ACTIVEZ cette validation, ou désactivez
  l'inscription publique** (*Authentication → Providers → Email → « Allow new users to sign up »*).
  Par défaut `require_approval` vaut `false` et le reste (une instance neuve a besoin d'un premier
  compte non bloqué pour se nommer admin, cf. § 1.5) : tant qu'elle est désactivée ET l'inscription
  ouverte, QUICONQUE connaît l'URL Supabase et la clé publiable (toutes deux publiques) peut se créer
  un compte aussitôt « approuvé » — avec le stockage, les partages, et surtout l'accès à la **clé IA
  de l'établissement** (`ia_take`, gardée par la seule `is_approved()`). À régler avant toute
  ouverture au-delà de l'équipe de test.
- **Rôles de bibliothèque** : lecteur (consultation), éditeur (rédaction), admin (gestion des
  membres). Le statut *brouillon* masque une fiche non validée aux lecteurs — et, depuis v5.149.0 (A796), c'est le
  SERVEUR qui l'applique : un brouillon (aide ou protocole) n'est pas envoyé à l'appareil d'un lecteur, ni ses images,
  vidéos et documents (lisibles par un lecteur seulement s'ils servent à un élément non brouillon de la bibliothèque).

### 1.7 Dépannage
- **Pas d'e-mail de code** : vérifier SMTP Brevo et le modèle *Confirm signup* (pas seulement
  *Magic Link*).
- **« en attente » inattendu** : la validation des comptes est active ; approuver le compte.
- **Le service worker ne s'installe pas** : l'hébergement doit être en HTTPS (ni `file://` ni HTTP).

### 1.8 Quotas (v5.116)
Quatre limites bornent le NOMBRE d'éléments qu'un espace peut contenir. Elles se règlent dans
*Moi → Administration → Règles → Quotas*, par un administrateur de l'instance, jamais depuis une
connexion temporaire. Le serveur les applique ; l'application ne fait que les afficher et les régler.

**Ce qu'est un espace.** L'espace personnel d'un compte, ou une bibliothèque. Chacun a sa propre
limite : une bibliothèque pleine ne ferme pas l'espace personnel de ses membres, ni l'inverse. Ce
qui est supprimé ne compte pas.

| Limite | Ce qui est compté | Par défaut | Plage |
|---|---|---|---|
| Aides | les aides non supprimées d'un même espace | 2 000 | 10 à 1 000 000 |
| Protocoles | les protocoles non supprimés d'un même espace | 2 000 | 10 à 1 000 000 |
| Sessions enregistrées | les sessions enregistrées et non supprimées d'un même compte | 5 000 | 10 à 1 000 000 |
| Documents PDF | les documents PDF joints aux aides et aux protocoles d'un même espace — **et les vidéos des protocoles** (A757, v5.134 : même stockage, même compte) ; les **images** (A766, v5.137), rangées dans le même stockage, ne comptent pas : elles sont bornées par élément (10 Mo, A759) | 1 000 | 10 à 1 000 000 |

**Quand une limite est atteinte.** Les nouveaux éléments sont refusés à la synchronisation. Ils
restent sur l'appareil de la personne, qui voit « Quota atteint » dans l'état de la synchronisation ;
rien n'est perdu, et rien de ce qui est déjà enregistré n'est supprimé ni bloqué (modifier ou
supprimer un élément existant reste possible). L'envoi reprend seul dès qu'une place se libère ou
que la limite est relevée. Baisser une limite sous l'usage actuel ne supprime rien non plus : cela
arrête seulement les ajouts dans les espaces concernés — l'écran le signale sous le champ, sans
l'empêcher.

**La durée de la corbeille (v6.15, A1170).** Sur la même page (« Quotas et corbeille »), un cinquième
réglage : le nombre de jours pendant lesquels une aide ou un protocole supprimé peut être restauré —
30 par défaut, de 1 à 365, pour tous les comptes et toutes les bibliothèques. Passé ce délai, les
appareils effacent leur copie et le serveur vide le contenu de la ligne. **Raccourcir la durée efface
pour de bon, dès la prochaine synchronisation, ce qui a été supprimé depuis plus longtemps que la
nouvelle durée** : l'écran le dit avant d'enregistrer. L'allonger ne fait pas revenir ce qui est déjà
sorti de la corbeille.

**Comment choisir.** Sous chaque champ, l'écran donne « le plus rempli aujourd'hui » : le nombre
d'éléments de l'espace le plus chargé de l'instance. Partez de ce nombre et laissez une large marge.
Ces limites arrêtent un compte qui s'emballe (import en boucle, client défaillant, abus) ; **elles ne
réservent pas de place**. Le vrai plafond est la taille de base de données et de stockage de votre
offre Supabase : une aide ou un protocole peut peser jusqu'à 20 Mo, une session 1 Mo, un document
PDF 15 Mo, une vidéo 30 Mo (A757). Deux mille aides au maximum de leur taille dépasseraient n'importe quelle offre : c'est
l'espace disque de l'offre qu'il faut surveiller (tableau de bord Supabase), pas ces quatre nombres.

**Sans l'application** (SQL Editor de Supabase) :

```sql
-- Les limites en vigueur (défauts compris)
select public.quotas();
-- L'espace le plus rempli, pour chaque limite (aides)
select coalesce(library_id, 'perso:' || owner::text) as espace, count(*) as aides
  from public.cognitive_aids where deleted_at is null group by 1 order by 2 desc limit 5;
-- Relever une limite (les quatre clés : aids, protocols, sessions, docs)
update public.app_settings set quotas = quotas || '{"aids": 5000}'::jsonb where id;
```

`select public.quota_usage();` rend le même résumé que l'écran, mais seulement pour un administrateur
connecté par l'application : dans le SQL Editor (sans compte), utilisez les requêtes ci-dessus.

---

## 2. Statut réglementaire — pourquoi l'application n'est pas un dispositif médical

> Grille de décision : toute évolution de l'application doit être évaluée au regard de ce paragraphe
> **avant** développement.

### Ce qu'est l'application
Un **support de contenu** : elle stocke, affiche et minute des aides cognitives (checklists,
arbres décisionnels) **rédigées et validées par l'utilisateur lui-même**. Elle n'apporte aucune
connaissance médicale propre : livrée sans contenu clinique (hors fiches d'exemple explicitement
« à relire »), elle est équivalente, sur le plan fonctionnel, à un classeur de protocoles papier
plastifié, augmenté de minuteurs et de cases à cocher.

### Pourquoi, en l'état, elle reste hors périmètre « dispositif médical »
Au sens du règlement (UE) 2017/745 (MDR), un logiciel est un dispositif médical s'il a une
**finalité médicale propre** (diagnostic, prévention, prédiction, pronostic, traitement) reposant
sur un traitement des données **au bénéfice d'un patient individuel**. Les éléments suivants
maintiennent l'application en dehors de cette qualification :

1. **Aucune sortie individualisée.** L'app ne calcule rien à partir de données d'un patient
   (pas de dose, pas de score, pas d'alerte conditionnée par des paramètres saisis). Les minuteurs
   et compteurs sont des chronomètres génériques, indépendants de tout patient.
2. **Aucune donnée patient.** L'app n'invite jamais à saisir de données patient et n'en stocke pas
   (aucun champ patient dans le modèle de données).
3. **Contenu sous responsabilité de l'utilisateur.** Le professionnel est l'auteur et le validateur
   du contenu ; l'app le lui rappelle (bandeau, date de validation, statut brouillon/validée).
4. **Fonction d'archivage, de consultation et de communication.** Consulter et cocher une
   checklist relève de la documentation et de l'aide-mémoire ; la transmettre à un collègue
   présent relève de la communication. Ni l'une ni l'autre n'est une aide à la décision
   individualisée.

> Analogie MDCG 2019-11 : un logiciel qui se contente de *stocker, archiver, communiquer ou
> effectuer une recherche simple* n'est pas un dispositif médical. C'est le cas ici.

#### Le cas du partage de session en direct (v4.46.0 → v4.49.0)

Fonctionnalité récente, et **première à faire sortir un état de session de l'appareil** : elle
mérite d'être passée à la grille explicitement plutôt que couverte par analogie.

- **Aucune sortie individualisée n'est créée.** Le partage ne calcule rien : il **recopie** un état
  (cases cochées, minuteurs, position dans l'algorithme, heures) d'un écran à l'autre. Aucune règle
  ne s'exécute sur le contenu, aucun seuil, aucune interprétation. Un évènement transmis est une
  référence — clé d'étape, identifiant de minuteur — et une heure.
- **Aucune donnée de patient n'est introduite.** Le format transmis ne comporte **aucun champ de
  texte** ; ce n'est pas un filtrage mais une propriété de structure, ce qui la rend vérifiable
  (tests unitaires sur `shareDiff`, liste blanche appliquée côté serveur). Le libellé qu'un
  utilisateur écrirait sur un repère de son journal n'est **pas** dans le format et reste sur son
  appareil.
- **Qualification MDCG 2019-11** : *communiquer* — au sens propre, un relais transitoire entre deux
  écrans de la même équipe, purgé après usage. Le logiciel ne traite pas les données au bénéfice
  d'un patient individuel ; il les transporte entre deux professionnels qui, eux, soignent.

**L'argument contraire, et pourquoi il ne prospère pas.** On pourrait soutenir qu'un dispositif qui
affiche à un second soignant « ce qui a été fait » influence sa conduite, donc participe à la
décision. L'objection prouve trop : elle vaudrait pour un tableau blanc, une feuille de surveillance
ou une transmission orale. Ce qui distingue le dispositif médical n'est pas l'influence, c'est le
**traitement** — l'application ne dérive, n'agrège ni n'interprète : elle montre à B ce que A a
coché. La ligne à ne pas franchir reste la même que partout ailleurs dans ce document : le jour où
le partage **calculerait** quelque chose (un score d'équipe, une alerte « étape omise depuis
n minutes », une recommandation de reprise), il faudrait rouvrir la qualification. Signaler qu'une
étape n'est pas cochée **parce que l'utilisateur l'a demandé** reste de l'affichage ; la déclencher
seule, sur un seuil temporel, serait autre chose.

**Précaution de rédaction, à conserver.** Ne jamais présenter le partage comme un outil de
*supervision* ou de *contrôle de qualité des soins* : ce vocabulaire suggère une évaluation par le
logiciel. Le vocabulaire retenu dans l'application — « suivre la session », « savoir qui a fait
quoi », « compte rendu », « débriefing » — décrit une trace, pas un jugement.

#### Le cas des jalons de boucle (v5.5.0)

Un jalon est une phrase **écrite par l'auteur de la fiche**, attachée à un bloc d'une boucle, avec
la condition — écrite elle aussi par l'auteur — de sa mise en avant : « à partir du 3ᵉ passage »
ou « quand le compteur *Chocs délivrés* atteint 3 ». Exemple canonique (ACR) : « après 3 CEE sans
RACS — envisager une FV réfractaire », qui existe mot pour mot dans les algorithmes papier. Passé
à la grille :

- **Aucune sortie individualisée n'est créée.** Le logiciel n'évalue aucune règle sur une donnée
  clinique : il affiche le texte de l'auteur quand le moment que l'auteur a défini arrive. C'est
  exactement la famille du champ `onDue` d'un minuteur (v4.70.0) — l'alarme annonce l'action
  écrite par l'auteur quand le délai que l'auteur a fixé échoit — et, avant lui, du minuteur
  lui-même.
- **Aucune donnée de patient n'entre dans la condition.** Le rang de passage et les compteurs
  comptent des **gestes de l'équipe** (analyses de rythme, chocs délivrés, doses injectées) que
  l'équipe incrémente elle-même — jamais un paramètre du patient saisi ou mesuré. Aucun poids,
  aucun âge, aucune constante.
- **Rien ne se déclenche.** Pas de son, pas de fenêtre, pas de navigation automatique : le jalon
  est visible dès le premier passage (estompé, avec sa condition en toutes lettres) et passe au
  registre ATTENTION quand le compte y est — un changement d'état d'un texte déjà affiché, comme
  une case qui passe au vert. Les vues de structure l'annoncent d'emblée.
- **Qualification MDCG 2019-11** : *afficher/archiver* — le même papier qu'un algorithme imprimé
  qui écrit « après le 3ᵉ choc : … » dans la case du 3ᵉ cycle, rendu saillant au moment où
  l'équipe, qui tient elle-même le compte, y arrive.

**La ligne à ne pas franchir, nommée.** Le jour où une condition de jalon lirait un **paramètre
patient** (poids, glycémie, constante saisie), où le logiciel **déduirait** lui-même le seuil ou
le franchissement (analyse du rythme, capteur, horloge sur l'état du patient), ou déclencherait
une conduite **de sa propre initiative** (navigation, alarme sonore autonome sur seuil), la
qualification serait à rouvrir. L'interdit existant sur le partage — « étape non cochée depuis
n minutes » — reste entier : un jalon n'observe pas l'inaction, il accompagne un compte que
l'équipe tient.

#### Le cas des minuteurs et compteurs liés aux étapes (v5.31.0)

L'auteur d'une fiche peut désormais lier une étape à un minuteur ou à un compteur **de la même
fiche** (« la coche de *Adrénaline 1 mg IV* lance *Adrénaline — prochaine dose* 4:00 », « la coche
de *Choc* compte + 1 »), et poser un minuteur sur un bloc (« *Tentative* 1:00, à chaque entrée »).
Sous l'étape, une légende d'une ligne montre l'état de l'objet lié — deux lignes quand le compteur
relance lui-même un minuteur (v5.40.0) : le compte, puis ce minuteur, avec le même dessin que
lorsque la coche le lance directement. Passé à la grille :

- **Aucune sortie individualisée n'est créée.** Le lien est écrit par l'auteur ; le déclencheur est
  un **geste de l'équipe** (cocher, avancer dans le parcours). Le logiciel exécute ce que l'équipe
  aurait fait à la main sur la tuile du minuteur ou le « + » du compteur — c'est la famille exacte du
  compteur qui relance un minuteur (v4.5), déjà en service.
- **Aucune donnée de patient.** Les durées sont celles de l'auteur, les comptes sont ceux des gestes.
- **Rien ne décide à la place de l'équipe.** À l'échéance d'un minuteur de bloc, **aucune réponse
  n'est choisie** et rien ne défile : la question attend. L'alarme reste celle, inchangée, de tout
  minuteur. L'unique automatisme — l'arrêt d'un minuteur de bloc quand le parcours quitte sa boucle —
  est **structurel** (le bloc n'est plus atteignable dans l'algorithme de l'auteur), jamais clinique.
- **Tout se défait.** Décocher retire le + 1 et barre le repère au journal ; décocher dans les
  10 s qui suivent une coche rend le minuteur à son état d'avant — y compris celui que relance le
  compteur (v5.40.0 : il restait relancé, et le délai de la dose précédente était perdu).
- **Qualification MDCG 2019-11** : *afficher/archiver*, comme un minuteur ou un compteur manuel.

**La ligne à ne pas franchir, nommée.** Le jour où un lien se déclencherait sur autre chose qu'un
geste de l'équipe (inaction, valeur saisie, paramètre patient), où l'échéance choisirait une
branche ou avancerait le parcours, ou où une légende mesurerait le temps écoulé depuis une étape
**non** cochée, la qualification serait à rouvrir. Une légende ne dit jamais « en attente depuis » :
elle date un geste fait, jamais une omission.

#### Le cas du « moment » d'une étape (v5.32.0)

L'auteur peut dire **quand** une étape se présente dans un bloc parcouru plusieurs fois :
*commence* dès le 1ᵉʳ passage ou à partir d'un compte (« après le 3ᵉ choc »), *puis revient* à
chaque passage, à l'échéance du minuteur que lance sa coche, une seule fois, ou au besoin. Tant que
son moment n'est pas venu, l'étape reste visible (en pointillé, sa règle écrite au-dessus, le compte
qui manque dessous) et ne retient pas « Continuer ». Passé à la grille :

- **Aucune sortie individualisée n'est créée.** La règle est celle de l'auteur, appliquée à un
  **compte saisi par l'équipe** (coche ou « + ») ou à un **minuteur lancé par une coche** — le régime
  exact des jalons de boucle (v5.5.0), déjà qualifié.
- **Rien n'est caché ni décidé.** L'étape en attente reste lue ; « Faire maintenant » la coche en un
  toucher, sans justification — l'équipe garde toujours la main (le compteur peut être mis à jour
  après coup). Une échéance rend la case à l'étape, elle ne relance rien et n'avance rien.
- **Repli sûr.** Si la règle ne peut plus s'appliquer (minuteur retiré de la fiche), l'étape
  redevient une étape « à chaque passage » : elle ne disparaît jamais.
- **Qualification MDCG 2019-11** : *afficher/archiver*.

**La ligne à ne pas franchir, nommée.** Une condition fondée sur autre chose qu'un compte ou un
minuteur de l'équipe (paramètre patient, inaction, heure écoulée depuis une étape non cochée), ou
une étape qui disparaîtrait sans trace, rouvrirait la qualification.

**« Un passage sur N » (v6.16.0, A1173-A1175) — écrit avant le code, demandé par l'auteur après un usage réel
(07/12/2026).** L'auteur peut dire qu'une étape *revient un passage sur N* (2 à 9) dans une boucle : « adrénaline un
cycle sur deux ». Passé à la grille :

- **La règle est celle de l'auteur, appliquée à un compte de passages faits par l'équipe** — le régime des jalons
  `au n-ième passage` (v5.5.0), déjà qualifié. Le compte part de la dernière coche de ce geste, lue dans le parcours ;
  aucune heure, aucun paramètre patient n'y entre.
- **L'étape ne retient jamais « Continuer » et se coche à tout passage.** Hors de son tour elle est estompée, sa règle
  écrite au-dessus ; à son tour elle revient pleine. Rien n'est caché, rien n'est décidé, rien n'est exigé.
- **La ligne « … au prochain passage »** au pied de la décision de la boucle redit cette même règle au même compte. Elle
  ne porte aucune heure et ne dit jamais qu'un geste est en retard ou a été omis ; elle disparaît dès qu'elle n'a rien
  à dire. Elle **amende A379** sur ce seul point (« l'application ne prédit pas la dose suivante ») : elle n'annonce pas
  une dose, elle lit la règle de passage que l'auteur a écrite.
- **« Pas encore » / « C'est le moment » / « dernière fois il y a mm:ss » (A1175).** Les deux premiers disent le même
  compte en mots. Le troisième redit, sur l'étape, le chronomètre que la coche de ce geste a lancé — une durée
  écoulée déjà affichée dans la capsule, jamais une heure de prochaine dose, jamais « en retard ».
- **Qualification MDCG 2019-11** inchangée : *afficher/archiver*. La ligne à ne pas franchir reste celle du paragraphe
  précédent.
- **La conduite (v6.17, A1176-A1177) — écrit avant le code.** Dans le volet du téléphone, la rangée d'un compteur redit
  l'état de l'étape qui le compte (« Pas encore » / « C'est le moment », même lecture du parcours et des coches qu'en
  A1173) ou, à défaut, l'état du minuteur d'auteur qu'il relance (« Pas encore » en marche, « Délai écoulé » échu — jamais « C'est le
  moment » : le minuteur d'une réévaluation n'ordonne pas une dose) : aucune donnée de patient, aucun
  seuil, aucune dose, aucune heure de prochain geste. « Retirer » défait une trace de l'équipe (compte rendu, repère
  barré et rétablissable) — il ne déduit rien. La ligne à ne pas franchir reste celle d'A1173 : le jour où l'écran
  proposerait un geste que l'auteur n'a pas écrit, ou un délai calculé, la qualification serait à rouvrir.
- **Le signal d'avant la fin et le métronome (v6.19, A1179) — écrit avant le commit.** L'auteur de l'aide peut écrire,
  sur un minuteur, un délai de signal (5 à 30 s avant la fin) et, sur le minuteur bouclé, une cadence de métronome
  (60 à 160 par minute). L'écran joue ce qui est écrit : deux notes avant l'échéance, un battement régulier quand
  l'équipe l'allume. Il ne mesure ni le patient ni le massage, ne compare aucune cadence à une cible, ne calcule aucun
  délai ; la carte du cycle redit en mots l'échéance que l'auteur a écrite (« Analyse du rythme dans »). Qualification
  inchangée (*afficher*). La ligne à ne pas franchir : un métronome qui s'ajusterait à une mesure, ou un retour sur la
  qualité du massage, serait une sortie individualisée.
- **L'arrêt du cycle et sa reprise (v6.20, A1180) — écrit avant le commit.** L'auteur peut nommer, sur le minuteur
  bouclé, ce qui arrête le cycle (« RACS ») et ce qui le reprend (« Nouvel arrêt »). Ce sont deux boutons : chacun
  note une heure et arrête ou relance ce minuteur. L'écran ne déduit jamais l'un de ces états d'une mesure, d'une
  durée ou d'une absence de geste, et n'en tire aucune consigne. Qualification inchangée (*afficher/archiver*).

#### Le cas des groupes de critères d'entrée (v6.46.0, A1305) — écrit avant le code, tranché par l'auteur le 16/12/2026
L'auteur peut ranger les critères d'entrée d'une aide en **groupes** (« Critère 1 », « Critère 2 »…), dire la **règle**
de chaque groupe dans un jeu fermé de mots (« Tous », « Un seul suffit », « Au moins n parmi m », « Selon la tranche »,
« Score · seuil écrit par l'auteur »), et accoler à un critère une **valeur** (un seuil, un nombre de points). Deux
groupes à la suite se lisent « ou ». Tout cela est du **texte recopié** : la règle est affichée en mots, jamais
évaluée. Les critères d'entrée ne se cochent pas ; l'application n'additionne aucun point, ne compte pas les critères
présents, ne dit jamais « critère rempli », « score atteint » ni « l'aide s'applique ». Aucune donnée patient n'est
saisie. Qualification inchangée (*afficher*), au même titre qu'un tableau de score imprimé.
**Ligne à ne pas franchir** : cocher ou saisir des critères pour en tirer un total, une tranche ou une conclusion
— c'est le « score clinique calculé » de la liste ci-dessous. Cette piste est **mise de côté** (A1305, à la
demande de l'auteur : « garde le calcul de score dans un coin de ta tête ») : sous le MDR (règle 11) et le
manuel des cas limites MDCG, un calculateur de score clinique est un dispositif médical, classe IIa au moins, même si
le médecin reste responsable de sa décision. La seule voie étudiée sans marquage CE est l'exemption « fabrication et
usage dans un même établissement de santé » (art. 5.5 du règlement 2017/745), avec ses conditions (système qualité,
justification qu'aucun équivalent marqué ne convient, déclaration publique) : à évaluer **avant** tout code.

### Ce qui ferait BASCULER l'app en dispositif médical (à éviter, ou à assumer)
Toute fonctionnalité produisant une **recommandation ou un calcul individualisé** :

- **Calcul de doses** à partir d'un poids/âge saisi (voir l'annexe § 5 : mis de côté précisément
  pour cette raison).
- Scores cliniques calculés (Glasgow, qSOFA…) avec interprétation.
- Alertes déclenchées par des valeurs patient saisies.
- Toute logique « si tel paramètre patient alors telle conduite » évaluée par le logiciel.
- **Sur le partage de session** : toute alerte que le logiciel déclencherait **de lui-même** à
  partir de l'état partagé — « étape non cochée depuis n minutes », score d'adhérence, suggestion
  de reprise. Recopier un état est de la communication ; en tirer une conclusion ne l'est plus.

Si l'une de ces fonctions devient souhaitable, elle doit faire l'objet d'une **évaluation
réglementaire dédiée** (classification, marquage CE, système qualité) **avant** développement.

### La revue « à tout moment » et la bande des repères (v5.37)
Une **revue** est une liste d'hypothèses écrite par l'auteur (causes réversibles 4H/4T…), cochable
pendant la session. Une coche est un **enregistrement** de ce que l'équipe a considéré, au même titre
qu'une étape cochée : le logiciel n'en déduit rien, ne calcule rien, n'alerte pas sur une hypothèse
non cochée ni sur une revue non faite. La **bande des repères** d'un bloc recopie les repères
posologiques que l'auteur a liés à ses étapes et leur accole un mot qui vient de la coche de l'étape
(« fait », « à faire », « à préparer ») — jamais d'un minuteur ni d'une donnée patient. Qualification
inchangée : support de contenu, communication d'un état. Ligne à ne pas franchir : un rappel que le
logiciel déclencherait de lui-même (« causes non revues depuis n minutes ») serait une inférence.

#### Le cas de la veille bibliographique (v5.172.0)
La veille liste des **références** parues depuis la validation d'une aide : titre, revue, date, type de publication,
tels que PubMed les donne. C'est une **recherche simple** au sens du MDCG 2019-11, sur le contenu de l'auteur et non
sur un patient. Le logiciel ne lit pas les articles, ne dit pas ce qu'ils changent, ne modifie aucune aide et ne
conseille aucune conduite : il range par type de publication et laisse l'auteur lire, classer ou créer une tâche.
Qualification inchangée. Lignes à ne pas franchir sans réévaluation : un texte **rédigé par le logiciel ou par une IA**
sur ce qu'une parution change (prévu au lot « lecture par l'IA » de la cible A850 : à évaluer AVANT ce lot), et toute
mise à jour d'une aide que l'auteur n'aurait pas écrite lui-même.

### Bonnes pratiques à conserver pour rester dans ce cadre
- Ne jamais introduire de saisie de données patient.
- Garder les minuteurs/compteurs génériques (non liés à un patient).
- Maintenir la mention de responsabilité et la date de validation par fiche.
- Documenter toute nouvelle fonctionnalité au regard de la grille ci-dessus (cf. `AGENTS.md`).

---

#### Le cas de la révision (v5.173.0)

« Apprendre » pose à l'utilisateur des exercices tirés du texte qu'il a lui-même rédigé et validé : une valeur masquée
à retrouver, des étapes à remettre dans l'ordre, une question ouverte. Passé à la grille : l'application **cite** et
**compare des chaînes de caractères** ; elle ne calcule rien, ne convertit aucune unité (un nombre juste dans une autre
unité est montré tel quel, « à vous de juger »), n'invente aucune question et ne s'adresse à aucun patient. Elle ne
tourne jamais pendant une session. Ce n'est pas non plus une évaluation : la question ouverte est jugée par
l'utilisateur lui-même, aucun score n'est montré à quelqu'un d'autre, et l'écran ne présente jamais la révision comme
un contrôle de compétence. (Depuis A2220, les résultats suivent le compte de la personne, d'un de ses appareils à
l'autre, § 3.16 : cela ne change pas le critère, puisque personne d'autre ne les lit et que rien ne s'en déduit. Les
montrer à un formateur, à une bibliothèque ou à un administrateur, ou les additionner, rouvrirait la question.) La ligne à ne pas franchir : le jour où la révision **produirait** une dose (conversion, calcul au
poids) ou **attesterait** d'un niveau auprès d'un tiers, la qualification serait à rouvrir.

#### Le cas de l'IA par copier-coller (v5.174.0)

L'application **n'appelle aucune IA** : elle rédige une demande que l'utilisateur copie lui-même dans le service de son
choix, puis elle lit la réponse qu'il colle. Passé à la grille : (1) rien de ce qui s'affiche ne concerne un patient —
la demande ne porte que le texte d'une aide ou d'un protocole et la référence d'une parution, et la fenêtre rappelle de
n'y ajouter aucune donnée de patient ; (2) l'application ne **déduit** rien : elle **filtre** — une remarque n'est
montrée que si sa citation est mot pour mot dans le texte de l'utilisateur, une note qui porte une valeur chiffrée
n'est jamais affichée, et sans accès déclaré à la parution rien n'est affiché ; (3) elle ne **modifie** rien : aucune
aide, aucun protocole n'est écrit par l'IA ; la lecture n'est gardée que sur un geste, en note de suivi étiquetée (v5.176) ; (4) rien n'est proposé pendant une
session. La relecture d'une réponse de révision ne produit ni note ni score. La ligne à ne pas franchir : le jour où
une sortie d'IA serait affichée **pendant un soin**, écrirait **dans une aide validée**, ou porterait une **dose**, la
qualification serait à rouvrir — et chacun de ces trois points est aujourd'hui fermé par le code, pas par la consigne.

**Le grade d'une recommandation (v5.177.0).** Quand l'IA dit avoir lu un grade dans la parution, l'application
l'affiche tel quel, dans l'échelle de la source, signé « selon l'IA » et suivi de « vérifiez-le dans la parution ». Elle
ne le déduit pas, ne le convertit pas et ne s'en sert pour rien classer : c'est une citation attribuée, pas une
évaluation par le logiciel.

**Le cas clinique fictif (v5.175.0).** La même fenêtre fait écrire à l'IA un **cas d'entraînement** d'après le texte
d'une aide : un récit étiqueté « Cas fictif écrit par une IA », sans patient réel (la consigne l'interdit, et rien
d'un patient n'entre dans la demande). L'application refuse en entier tout cas qui porte une dose ou un volume ; le
débriefing n'est pas écrit par l'IA : c'est le texte de l'utilisateur qui s'affiche. Un exercice de formation sur un
contenu de service, hors de tout soin — la qualification est inchangée.

#### Le cas des questions écrites par l'IA, et de la veille d'après le titre (v5.180.0)

**Les questions.** Par « Questions de votre IA » (le mode « Ouvertes · relues par votre IA » jusqu'à la v6.55, « Revue par l'IA » avant la v6.4), IA branchée, les questions d'une révision sont écrites par l'IA d'après
le texte de l'élément. Repassé à la grille : (1) aucune donnée de patient — la demande ne porte que le texte de
l'utilisateur ; (2) rien d'individualisé : une question de révision n'est pas une conduite à tenir pour un cas ;
(3) **l'IA n'écrit aucune valeur** : une question portant un chiffre n'est pas posée ; (4) **la réponse montrée est le
texte de l'utilisateur** : chaque question arrive avec des extraits, et n'est posée que si ces extraits sont retrouvés
à la lettre dans le texte — la « bonne réponse » n'est jamais une phrase de l'IA ; (5) rien pendant une session.
Qualification inchangée. Ligne à ne pas franchir : une question dont la correction serait rédigée par l'IA. (Déplacée en v6.9.0 pour le seul cas libre, par décision de l'auteur : voir « Le cas clinique ciblé sur son lieu, et le cas libre corrigé par une IA ».)

**La relecture.** La consigne demande désormais de juger le sens ; la rubrique « En partie » montre les mots de
l'utilisateur et le passage de son texte, tous deux retrouvés à la lettre. L'application continue de **filtrer** et de
ne rien conclure : le score reste celui que l'utilisateur se donne.

**La veille.** Chercher des termes d'après le titre reste une **recherche simple** sur le contenu de l'auteur : le
logiciel propose des mots-clés, affichés et corrigeables, et ne dit toujours rien de ce qu'une parution change.

#### Le cas de la lecture d'office par l'IA (v5.186.0)

Un compte peut demander à son IA branchée de lire, **sans geste**, les parutions nouvelles de sa veille. Repassé à
la grille avant le code : (1) **la sortie est la même** que celle de « Lire avec une IA » (ci-dessous et § « IA par
copier-coller ») : des extraits du texte de l'utilisateur et des phrases du résumé de la parution, retrouvés à la
lettre par le code, avec un mot de l'IA sur leur rapport (confirme, nuance, remet en question) — une lecture
documentaire, rien d'individualisé, aucune donnée de patient, aucune valeur chiffrée écrite par l'IA ; (2) **ce qui
change est l'absence de geste**, donc l'affichage d'un contenu que l'utilisateur n'a ni rédigé ni demandé à
l'instant : il est **étiqueté** partout où il paraît (« Lu d'office par votre IA », « Lecture par une IA, à
vérifier »), et placé SOUS la parution, jamais dans une aide ; (3) **l'IA ne décide rien** : elle ne marque rien
« lu », n'écarte rien, ne crée aucune tâche et n'écrit dans aucun contenu — la conséquence d'une lecture reste un
geste humain (les trois issues) ; (4) **jamais en session**, jamais dans l'écran d'une aide ; (5) éteinte par
défaut, plafonnée par l'utilisateur. **La ligne à ne pas franchir** : une lecture d'office qui modifierait une
aide, qui hiérarchiserait les aides « à risque », ou qui s'afficherait pendant un soin — la qualification serait à
rouvrir.

**Faite par le serveur, app fermée (v5.190.0).** Repassé avant le code : la sortie, son étiquette et son contrôle
sont les mêmes — la réponse de l'IA revient brute, l'app lui applique à l'ouverture le contrôle de toute lecture,
sur le texte d'aujourd'hui. Seul le lieu d'exécution change (le serveur, sans appareil ouvert). Le serveur ne
construit ni la recherche ni la demande, et n'interprète pas la réponse : il exécute ce que l'app a préparé. La
qualification ne bouge pas ; le registre, lui, change (§ 3.10).

#### Le cas de la création d'un protocole avec une IA, et du contrôle des valeurs (v5.193.0) — tranché par l'auteur le 02/12/2026 : option A

> L'analyse ci-dessous a été écrite AVANT tout code, comme la grille l'exige, et soumise à l'auteur le 01/12/2026.
> Il a choisi l'option A le 02/12/2026 : le lot entier, avec les six garde-fous. Elle est gardée telle qu'elle lui a
> été soumise ; ce qui a été construit, et ce qui s'en écarte, est dit à la fin (décision A900).

**Ce que ferait le lot** (maquettes « Réglages d'IA en entonnoir », lot 4, validées sur leur dessin).
1. *Créer › avec une IA* proposerait « Protocole » à côté de « Aide ». L'application rédige une demande que
   l'utilisateur porte lui-même à l'IA de son choix, avec le document source qu'il veut mettre en forme (une
   recommandation, un protocole de service) ; il rapporte la réponse, qui entre dans l'atelier d'import et devient
   un **brouillon** (A660) — jamais un élément validé. C'est, pour les protocoles, ce que « Créer avec une IA » fait
   déjà pour les aides depuis la v5.9.
2. *Le contrôle des valeurs.* Si le document source est joint au brouillon (un PDF de l'application), l'application
   cherche chaque valeur chiffrée du brouillon — le nombre et son unité, tels qu'ils sont écrits — dans le texte de ce
   document. Une valeur qu'elle n'y retrouve pas est marquée « à vérifier : absente du document ». Elle ne calcule
   rien, ne convertit rien (1 mg et 1000 µg sont deux écritures différentes : la seconde est « absente »), et ne
   corrige rien.

**Passé à la grille.**
- *Aucune donnée de patient, aucune sortie individualisée* : le contrôle porte sur un texte de service et un document
  de référence, hors de tout soin. Inchangé.
- *Contenu sous la responsabilité de l'utilisateur* : le brouillon n'est pas validé par l'application ; le valider
  reste un geste humain, daté. Inchangé — mais c'est ici que le lot pèse : **un texte écrit par une IA, portant des
  doses, entre dans l'application**. C'est déjà vrai pour une aide importée d'une IA ; c'est le premier écran où
  l'application elle-même se prononce sur ces doses.
- *Recherche simple* (MDCG 2019-11) : le contrôle est une recherche à l'identique d'une chaîne dans un texte. Il ne
  déduit rien.

**Le risque propre de ce lot : la fausse assurance.** Une valeur « retrouvée dans le document » n'est pas une valeur
juste : elle peut y figurer pour un autre médicament, une autre voie, un autre âge. Un contrôle qui cocherait en
vert les valeurs retrouvées dirait plus qu'il ne sait, et pourrait se lire comme une validation par le logiciel —
ce que la qualification ne supporte pas. À l'inverse, ne rien contrôler laisse passer sans un mot une dose inventée
par l'IA, qui est le défaut le plus connu de ces outils.

**Garde-fous proposés** (tous par le code, aucun par la consigne) :
1. le contrôle ne marque QUE l'absence (« à vérifier : absente du document ») ; une valeur retrouvée ne reçoit ni
   coche ni couleur — seulement un compte en tête (« 14 valeurs sur 17 retrouvées telles quelles dans le
   document ; cela ne dit pas qu'elles sont justes ») ;
2. aucune conversion, aucun calcul, aucune plage « plausible », aucune correction proposée ;
3. le résultat est un brouillon, étiqueté « Mis en forme par une IA, à relire » tant qu'il n'a pas été validé ; la
   validation reste le geste daté de l'utilisateur, et l'application ne la propose pas à la fin du contrôle ;
4. sans document source joint, pas de contrôle — et l'écran le dit, au lieu de se taire ;
5. jamais en session ; le contrôle n'existe que dans l'éditeur et l'atelier d'import ;
6. par copier-coller seulement dans ce lot : l'application n'envoie pas le document à une IA.

**Les lignes à ne pas franchir.** Convertir une unité ; comparer une dose à une référence qui ne soit pas le
document joint ; marquer une valeur « correcte » ; valider, ou proposer de valider, à l'issue du contrôle ; afficher
ce contrôle pendant un soin.

**Ce que l'auteur doit trancher.**
- (A) Faire le lot entier, avec les six garde-fous — la proposition de cette analyse : le contrôle réduit un risque
  réel (la dose inventée) et ne dit que ce qu'il sait.
- (B) Faire la création seule, sans contrôle des valeurs : même nature que pour les aides aujourd'hui ; aucune
  affirmation de l'application sur une dose, mais une dose inventée passe sans signal.
- (C) Ne pas faire le lot.

**Ce qui a été construit (v5.193.0, A900).** Les six garde-fous, par le code. Trois précisions par rapport à
l'analyse : (1) le contrôle n'existe que dans l'éditeur de protocole — pas dans l'atelier d'import, où le document
source n'est pas encore joint ; (2) il est offert à tout protocole qui a un PDF joint, qu'une IA l'ait mis en forme
ou non — c'est la même recherche à l'identique, et elle ne dit rien de plus ; (3) la maquette validée cochait les
valeurs retrouvées et écrivait, sous une valeur absente, la valeur voisine lue dans le document : les deux ont été
retirés, parce qu'ils franchissaient les lignes ci-dessus (marquer une valeur « correcte » ; rapprocher deux
nombres, qui est déjà une déduction). Sont tenus pour identiques les espaces, la virgule et le point décimal, la
casse et les deux caractères « µ » — rien d'autre : « µg », « ug » et « mcg » restent trois écritures.

**Ce qui rouvrirait la qualification.** Tout ce qui ferait dire au contrôle plus que « cette suite de caractères
n'est pas dans le document joint » : une tolérance d'unité, un intervalle, une valeur proposée, une pastille
« contrôlé » sur le protocole, le contrôle montré en lecture ou pendant un soin.

#### Le cas de l'atelier : une ligne et le passage d'où elle vient (v6.78.0, A1592)

> Écrite AVANT le code. Dessin validé par l'auteur avec la cible de l'atelier (planche « D'où vient ce texte »).

Une ligne de protocole garde le passage de PDF où elle a été prise (§ 3.14). Retouchée, elle peut porter une valeur que ce passage
n'écrit pas. L'application le dit : « 20 min » n'est pas dans ce passage. C'est la recherche d'A900, à l'identique (le nombre et son
unité, tels qu'ils sont écrits), dans un texte plus court : le passage que l'utilisateur a lui-même choisi.

Les lignes d'A900 tiennent toutes : aucun calcul, aucune conversion, aucune valeur proposée, aucune coche quand la valeur est retrouvée. **Les
deux nombres ne sont pas rapprochés** : la planche teintait « 30 min » dans le passage en face de « 20 min » dans la ligne ; c'est une
déduction, elle n'a pas été construite. Le passage est montré en entier, l'utilisateur lit. La phrase « L'application ne corrige rien, c'est à
vous de vérifier » l'accompagne. Un passage incomplet (coupé à 600 caractères) ne permet pas de dire qu'une valeur manque : rien n'est dit.
Le signal n'existe que dans l'éditeur, jamais en lecture ni pendant un soin. La qualification ne bouge pas.

**Les sources d'un protocole déjà écrit, et leur vue en lecture (v6.80.0, A1594-A1595).** L'application cherche, dans les PDF joints, les
lignes qui s'y lisent mot pour mot, et propose d'y noter le document et la page. C'est une recherche de texte : elle ne rapproche pas deux
formulations voisines, ne dit pas qu'une ligne est juste ni qu'une autre est fausse, et rien n'est noté sans le geste de l'utilisateur. En
lecture, la vue « Sources » s'affiche à la demande, jamais pendant une session : elle dit d'où vient chaque ligne, ou « sans source », sans
note, sans pourcentage et sans couleur d'alerte.

**Une nouvelle version d'un document (v6.81.0, A1596).** Quand une fiche est remplacée, l'application retrouve dans la nouvelle le passage que
chaque ligne citait. Écrit à l'identique, la ligne suit. Sinon elle montre les deux textes, avant et maintenant, et la ligne : les mots qui ont
changé sont marqués, comme dans toute comparaison de textes. Elle ne dit pas ce que le changement signifie, ne le classe pas par importance, ne
propose pas de garder ou de remplacer, et ne change aucune ligne sans le geste de l'utilisateur. Le rapprochement se fait par les mots communs ; il
peut se tromper de passage : l'écran le montre et laisse en choisir un autre.

**Les étapes d'une aide (v6.82.0, A1597-A1598).** Les mêmes règles valent pour une aide : une étape garde le passage d'où elle vient, ou la ligne
d'un protocole et, par elle, le passage du document. Prendre un passage écrit son texte dans l'étape, sans rien en déduire : l'importance, le
minuteur, le compteur et le rythme restent ceux que l'utilisateur a réglés. Rien de tout cela ne s'affiche pendant une session ni ne voyage
dans une session partagée.

**Prendre une zone d'une page (v6.83.0, A1599-A1600).** L'auteur trace un cadre sur une page d'un PDF joint et le met dans son protocole. En
image : la zone est recopiée telle quelle, l'application n'en lit rien. En tableau : les mots de la page sont recopiés à la lettre, leurs colonnes
sont déduites de leur place ; aucun mot, aucune valeur n'est corrigé, converti ni complété, et l'application demande de relire chaque case.
Aucune reconnaissance de caractères. Rien ne sort de l'appareil pour cela ; l'image suit ensuite le protocole comme toute autre image (§ 3).

#### Le cas de la création d'une aide avec l'IA, et de sa revue avant intégration (v6.41.0 → v6.43.0) — tranché par l'auteur le 15/12/2026

> Écrite AVANT le code, d'après les planches « Créer des aides avec l'IA » que l'auteur a validées le 15/12/2026
> (revue sur un écran à part, relecture par l'IA d'office quand elle est branchée, PDF envoyés entiers, protocole
> source suivi). Ce qui a été construit, et ce qui s'en écarte, est dit dans les décisions du lot (A1276 et suivantes).

**Ce que fait le lot.** Il étend aux AIDES ce que la v5.193.0 a fait pour les protocoles (sous-section précédente,
option A), en trois lots :
1. *Par copier-coller* (v6.41) : l'application rédige la demande (la consigne `AI_PROMPT`, la consigne libre de
   l'utilisateur et, depuis un protocole, le texte de ce protocole) ; l'utilisateur la porte à l'IA de son choix et
   colle la réponse. Une seconde demande, facultative, fait relire l'aide par une IA.
2. *Avec l'IA branchée* (v6.42) : les mêmes demandes partent depuis l'application (§ 3.7), avec les fichiers sources ;
   la relecture part d'office après l'écriture.
3. *Le protocole source suivi* (v6.43) : une aide écrite d'après un protocole retient lequel, et à quelle date ;
   quand il change, elle le dit.
4. *Le protocole avec l'IA branchée* (v6.44, A1288) : la mise en forme d'un protocole (option A de la sous-section
   précédente) part elle aussi depuis l'application, avec les fichiers sources ; le protocole arrive en ○ Brouillon,
   étiqueté « mis en forme par une IA », ses PDF joints pour le contrôle des valeurs d'A900. Rien d'autre ne change.
5. *Un dialogue avec l'IA* (v6.45, A1289) : quand la source est ambiguë, l'IA branchée peut poser ses questions avant
   d'écrire (c'est la consigne de toujours) ; l'application les montre, avec ce que l'IA propose, et l'utilisateur
   répond. Ses réponses repartent avec la demande suivante, comme la consigne. Ce que l'IA n'a pas pu trancher arrive
   en tête de la revue (« Doutes »). L'IA ne reçoit toujours aucune donnée de patient, et ne décide de rien : elle
   demande, l'utilisateur choisit.

Entre l'écriture et la bibliothèque, **une revue** : un écran à part montre l'aide écrite et trois listes —
les valeurs absentes des sources, les remarques de structure (celles de l'éditeur), les remarques de la relecture.
L'utilisateur choisit : intégrer en brouillon, corriger dans l'éditeur, ou jeter.

**Passé à la grille.**
- *Aucune donnée de patient, aucune sortie individualisée* : l'IA écrit un texte de service d'après un document de
  référence, hors de tout soin. Inchangé.
- *Contenu sous la responsabilité de l'utilisateur* : l'aide entre en **○ Brouillon**, étiquetée « mis en forme par une
  IA, à relire » ; la valider reste le geste daté de l'utilisateur, que la revue ne propose pas. Inchangé.
- *Recherche simple* (MDCG 2019-11) : le contrôle des valeurs est celui d'A900, à l'identique, sur le texte des
  sources. La relecture par l'IA ne produit que des REMARQUES de forme fermée (« manque », « ordre », « diffère »,
  « sous stress »), chacune citant mot pour mot l'aide ou la source — l'application écarte celle dont la citation
  n'est pas retrouvée. Elle ne propose aucune valeur, ne corrige rien, ne dit jamais « conforme ».

**Garde-fous** (par le code) : ceux de la sous-section précédente, tenus tels quels — seule l'absence est dite, sans
coche ni couleur pour une valeur retrouvée ; aucune conversion ; un brouillon, jamais une validation ; sans source,
pas de contrôle des valeurs, et l'écran le dit ; jamais en session, jamais depuis un appareil temporaire ; aucune
demande depuis une bibliothèque fermée à l'IA (A899). En plus : une remarque de relecture n'est jamais montrée sans
sa citation retrouvée ; la revue ne porte aucune pastille « relue » sur l'aide ; « le protocole a changé » ne dit
QUE la date — l'application ne compare pas les deux versions et ne réécrit rien.

**Les lignes à ne pas franchir.** Celles de la sous-section précédente, et : laisser l'IA modifier une aide existante
en place ; montrer la revue ou ses remarques pendant un soin ; résumer la revue par
un verdict (« aide sûre », « 0 problème »).

#### Le cas clinique ciblé sur son lieu, et le cas libre corrigé par une IA (v6.9.0) — tranché par l'auteur le 04/12/2026

> Écrit AVANT le code. L'auteur a choisi, le 04/12/2026, « les deux : ciblé + cas libre », après qu'on lui eut dit
> que le cas libre franchissait la ligne posée plus haut (« une question dont la correction serait rédigée par
> l'IA »). Cette sous-section la déplace, explicitement, pour ce seul usage (décisions A1048-A1049).

**Le constat.** Un cas « en régulation » tiré d'une aide écrite pour le SMUR était corrigé par l'aide ENTIÈRE
(monitorage, benzodiazépine, EEG) : le lieu ne changeait que le décor de l'énoncé. Et l'auteur avait demandé, dès la
cible A850, des cas « sur un sujet soit traité dans les protocoles, soit non traité » : une part de l'exercice, la
régulation surtout, n'est décrite par aucune aide du service.

**Le cas ciblé (A1048) — qualification inchangée.** L'IA rend, avec le cas, les passages du texte de l'utilisateur
qui répondent à la question DANS CE LIEU ; le code les retrouve à la lettre (comme les questions de la v5.180) et la
correction ne montre qu'eux. Si le texte ne dit rien de ce lieu, aucun cas n'est joué. La réponse montrée reste le
texte de l'utilisateur : rien ne change au regard de la grille.

**Le cas libre (A1049) — ce qui change.** L'IA écrit un cas sur un sujet qu'elle choisit, hors des aides, ET sa
correction : quelques lignes « ce qu'on attend ici ». Ce texte n'a été ni rédigé ni validé par l'utilisateur. Repassé
à la grille :

1. **Aucun patient.** Le cas est fictif ; la demande ne porte que le lieu et les sujets des derniers cas libres
   (écrits par l'IA elle-même). Rien de l'utilisateur, aucune aide, aucune donnée de patient.
2. **Rien d'individualisé.** Une correction d'exercice de formation, pour un patient inventé, n'est pas une conduite à
   tenir pour une personne réelle : c'est un contenu pédagogique (MDCG 2019-11 : un logiciel de formation n'a pas de
   finalité médicale individuelle).
3. **Aucune dose.** Un cas dont l'énoncé OU la correction porte une dose ou un volume (mg, µg, mL, UI, J, g) est
   refusé EN ENTIER, comme depuis la v5.175 ; on ne retire jamais une seule ligne (un texte amputé peut dire autre
   chose).
4. **Étiqueté partout.** « Cas libre · écrit et corrigé par une IA » au-dessus de l'énoncé ; « Correction écrite par
   une IA · non sourcée, à vérifier » au-dessus de la correction. Jamais présenté comme une référence, jamais rangé
   avec les aides, jamais enregistré dans une aide ni dans un protocole, aucune note de suivi créée d'office. Cette
   mention satisfait aussi l'obligation de transparence du règlement européen sur l'IA (contenu généré par une IA).
5. **Ni score, ni attestation.** On se juge soi-même ; rien ne quitte l'appareil ; un cas libre n'entre pas dans
   l'historique des séances.
6. **Jamais en session**, jamais dans l'écran d'une aide (règle 11) ; éteint tant que l'IA n'est pas activée.

**Le cas libre sourcé (v6.10.0, A1050) — demandé par l'auteur le 04/12/2026, « laisser le choix ».** Au moment de
lancer un cas libre, l'utilisateur choisit : sans source (ce qui précède), sur un DOCUMENT qu'il désigne (un PDF), ou
sur une RECOMMANDATION récente tirée de PubMed (son résumé). Sourcé, chaque ligne de la correction doit porter la
phrase du document qui la fonde, et le code la retrouve À LA LETTRE (le contrôle de la veille, v5.178 et v6.6) ; une
ligne dont la phrase n'est pas retrouvée n'est pas affichée, et c'est dit. L'écran montre chaque ligne avec sa phrase,
et nomme la source (« Correction écrite par une IA, chaque ligne retrouvée dans le document »). C'est plus strict que
le cas non sourcé, pas moins : la qualification ne change pas. Ce que ce contrôle ne prouve pas, et que l'écran ne
prétend pas : qu'une ligne résume FIDÈLEMENT sa phrase (la phrase est sous les yeux, pour qu'on en juge), ni que la
recommandation s'applique à son service. Une phrase recopiée du document peut porter une dose : c'est une citation
d'une source nommée, affichée telle quelle — jamais une valeur écrite par l'IA.

**La ligne, déplacée.** Ce qui reste interdit : une correction d'IA présentée comme validée, ou sans son étiquette ;
une correction d'IA portant une dose ; une correction d'IA rangée dans une aide, un protocole ou le suivi sans geste ;
une correction d'IA affichée pendant un soin ; un score tiré d'un cas libre. Chacun de ces points rouvrirait la
qualification.

#### Le cas de l'IA branchée (v5.178.0)

Ce qui change par rapport au copier-coller : ce n'est plus l'utilisateur qui porte la demande, c'est **l'application
qui la transmet**, par son serveur, au fournisseur que le compte a choisi et avec la clé que le compte a saisie.
Repassé à la grille : (1) rien de ce qui part ne concerne un patient — la demande est la même que celle du
copier-coller (le texte d'une aide ou d'un protocole, une réponse de révision, la référence d'une parution), et les
deux écrans où l'on branche et où l'on envoie le rappellent ; (2) l'application ne **déduit** toujours rien : elle
**filtre**, et plus étroitement — pour une parution, le serveur joint le résumé de PubMed, et un point n'est montré
que si son extrait est dans le texte de l'utilisateur **et** sa phrase dans le résumé, mot pour mot ; un grade n'est
affiché que s'il est écrit dans ce résumé ; (3) elle ne **modifie** rien : aucune aide, aucun protocole n'est écrit ;
(4) rien n'est envoyé ni affiché pendant une session, ni depuis un appareil temporaire ; (5) rien ne part sans un
geste : il n'y a pas, dans cette version, de lecture automatique ; (6) **rien ne part chez un fournisseur que
l'écran ne nomme pas** (v5.178.1) : la demande porte le fournisseur affiché, et le serveur refuse s'il ne sert plus. Le serveur ne choisit pas le modèle à la place de
l'utilisateur, ne garde ni la demande ni la réponse, et ne contrôle pas la réponse : le contrôle reste dans
l'application, identique par les deux voies.

**L'article joint (v6.6), repassé à la grille.** Une lecture peut porter l'article que l'utilisateur a (son texte
extrait sur l'appareil ; le PDF en plus chez les fournisseurs qui le lisent). Rien ne change au critère : c'est une
publication, sans donnée de patient ; l'application filtre de la même façon — un point n'est montré que si son
extrait est dans le texte de l'utilisateur **et** sa phrase dans le **texte de l'article**, mot pour mot (le PDF
éclaire l'IA, il ne fonde aucun point : une figure ou un tableau décrit avec les mots de l'IA ne passe pas) ; aucune
valeur chiffrée écrite par l'IA n'est affichée ; rien ne part sans le geste de joindre. Les termes MeSH proposés à
la veille (v6.6) sont des descripteurs d'articles, choisis par l'utilisateur : ni calcul, ni recommandation.

**Le périmètre d'un protocole (v6.7), repassé à la grille.** L'IA écrit un nom de descripteur MeSH par titre de
section, l'app le vérifie dans MeSH et règle avec lui une recherche bibliographique. C'est un mot-clé de recherche,
pas une information sur un patient ni une conduite à tenir : rien ne change au critère. La règle qui retire un terme
déjà suivi par un protocole voisin applique le découpage que l'utilisateur a fait lui-même ; tout se corrige.

**Le titre d'un élément (v6.12.1), repassé à la grille.** Même geste pour tout élément dont le titre ne donne pas de
terme sûr : l'IA écrit le nom d'un descripteur MeSH d'après le seul titre, l'app le vérifie dans MeSH. C'est encore un
mot-clé de recherche : rien ne change au critère.

**Les lignes à ne pas franchir** restent celles du copier-coller (une sortie d'IA pendant un soin, dans une aide
validée, ou portant une dose). **Une de plus est à surveiller** : le jour où l'application lirait des parutions
d'elle-même, en fond (cible A850), ce ne serait plus un geste de l'utilisateur — la qualification sera à repasser à
ce moment-là, avant le code. **À faire relire par l'auteur** : ce paragraphe, et la position de l'application au
regard du règlement européen sur l'intelligence artificielle (elle transmet à un modèle d'usage général choisi par
l'utilisateur ; elle n'en est pas le fournisseur).

## 3. Modèle — fiche de registre des activités de traitement (RGPD, art. 30)

> Modèle à adapter puis à intégrer au registre de votre établissement. À faire valider par votre
> DPO (délégué à la protection des données).

| Rubrique | Contenu proposé (à adapter) |
|---|---|
| **Nom du traitement** | Application « Aides cognitives » — support de checklists cliniques |
| **Responsable de traitement** | [Établissement / service], représenté par [nom, fonction] |
| **DPO** | [nom, e-mail] |
| **Finalité** | Mise à disposition et partage d'aides cognitives (checklists) rédigées par les professionnels ; synchronisation multi-appareils optionnelle |
| **Base légale** | Intérêt légitime de l'établissement (organisation des soins) / mission d'intérêt public |
| **Catégories de personnes** | Professionnels de santé utilisateurs (comptes) ; **participants d'une session partagée, avec ou sans compte** (cf. § 3.1). **Aucun patient.** |
| **Catégories de données** | Adresse e-mail professionnelle (compte) ; contenu des fiches rédigées (texte, images, documents PDF et, depuis v5.134 [A757], vidéos jointes à un protocole — stockées comme les PDF, dans le même espace de stockage privé, aux mêmes droits ; depuis v5.147 [A791], la fiche d'une vidéo porte aussi sa **première image** réduite (vignette, ~20 Ko) et sa durée, dans la ligne du protocole — une image déjà contenue dans la vidéo, aux mêmes droits ; depuis v5.137 [A766], les **images** aussi y sont rangées en fichiers, au lieu d'être recopiées dans la ligne de l'aide ou du protocole — même donnée, même espace, mêmes droits) ; préférences (thème, épingles, collections personnelles — noms, identifiants des aides rangées et choix « gardée en tête » —, vocabulaire personnel du journal) ; **suivi** (A613, v5.107) : notes et tâches de travail attachées à une aide ou à une référence — texte rédigé par l'utilisateur, type, priorité, échéance, date et adresse e-mail de qui l'a faite, adresse e-mail de l'auteur ; « pour moi » (synchronisé dans l'espace personnel) ou « pour l'équipe » (partagé avec les membres de la bibliothèque) ; **demandes de bibliothèque** (nom proposé, adresses e-mail des personnes à inviter et leur rôle — conservées jusqu'à la décision de l'administrateur : supprimées à l'acceptation, effacées au refus) ; droit de créer une bibliothèque accordé par l'administrateur (l'administrateur de l'instance voit la liste des comptes — e-mail, statut, bibliothèques et rôles — pour les administrer) ; horodatages de sessions. **Si l'option d'historique synchronisé est activée** : le compte rendu des sessions **terminées** (étapes cochées, minuteurs, compteurs, repères horodatés, libellés que l'utilisateur a lui-même écrits ; depuis la v6.28 [A1219], l'**heure d'entrée dans chaque bloc** du parcours — identifiant du bloc, numéro de passage et heure, recopiés tels quels, sans durée ni écart calculé ; dans une session partagée, l'heure à laquelle cet appareil a reçu le passage, jamais transmise aux autres participants) — **sauf la trace de vérification**, qui reste sur l'appareil d'origine, et jamais une session en cours. **Pour une session partagée** : identifiant opaque de participant, rôle déclaré, horodatages des gestes, références d'étapes / minuteurs / compteurs, projection de la fiche (cf. § 3.1). **Poste partagé connecté par le téléphone** (v5.111, § 3.3) : navigateur et système du poste (« Chrome · Windows »), heures de la demande, de l'approbation et de fin choisie, identifiant de la session de compte du poste ; les sessions faites sur ce poste rejoignent **toujours** l'historique du compte (terminées, et sauvegardes partielles d'une session en cours). **Aucune donnée identifiante de patient.** ; **invitation à une bibliothèque** (v5.116, A685) : tant qu'elle n'est pas acceptée, l'invité ne reçoit que le nom de la bibliothèque, le rôle proposé, la date et l'**adresse e-mail de la personne qui l'invite** — rien de son contenu ni de ses membres ; les administrateurs de la bibliothèque voient l'adresse de l'invité avec la mention « invitation en attente » ; **annotations des documents PDF et, depuis v6.72 [A1563], des images d'un protocole** (v6.58, A1492, § 3.12) : dessin (page, coordonnées, couleur, épaisseur), texte tapé dans l'outil « Texte », image, tampon ou signature posés (v6.60), dates, identifiant du compte qui l'a posée et, pour une annotation « pour la bibliothèque », son adresse e-mail ; « pour moi » (synchronisée entre ses seuls appareils) ou « pour la bibliothèque » (partagée avec les membres de la bibliothèque du document) ; **lectures de parutions par l'IA, résultats de révision, textes écrits par une IA et textes sources en attente** (A2220, § 3.16), pour le compte seul |
| **Données sensibles** | Aucune donnée identifiante de patient n'est saisie ni transmise. Nuance à porter au DPO plutôt qu'à taire : le déroulé d'une session décrit des **actes de soin** et peut être rapproché d'une prise en charge par ceux qui y étaient. C'est précisément pourquoi (a) aucun texte libre ne circule, (b) la notice affichée à tout participant demande de n'inscrire aucune information identifiante, (c) le serveur ne conserve rien (§ 3.1). **Suivi (notes et tâches)** : c'est un TEXTE LIBRE, rédigé à froid, sur l'aide et non sur un patient — la feuille de saisie rappelle de n'y inscrire aucune information sur un patient ; il n'apparaît jamais pendant une session. |
| **Destinataires** | Membres des bibliothèques partagées (contenu d'équipe, **notes et tâches « pour l'équipe »** et l'adresse de leur auteur, **annotations « pour la bibliothèque »** — notes et réponses à une note comprises — et l'adresse de leur auteur — § 3.12) ; **les autres participants d'une session partagée, pour la durée de cette session** ; sous-traitants techniques (ci-dessous) |
| **Sous-traitants** | Supabase (hébergement base + auth, **et relais des sessions partagées**) ; Brevo (envoi des e-mails de code) ; hébergeur statique [GitHub/Netlify/Cloudflare/intranet] |
| **Transferts hors UE** | À éviter : choisir la région UE (Francfort) pour Supabase. Vérifier la localisation de l'hébergeur statique. |
| **Durée de conservation** | Comptes : tant qu'actif ; suppression à la demande (fonction intégrée « Supprimer mon compte »). Fiches partagées : durée d'exploitation de la bibliothèque. **Aide ou protocole supprimé (corbeille, v6.15 [A1170])** : conservé **le temps de la corbeille — 30 jours par défaut, réglable de 1 à 365 par l'administrateur (§ 1.8)** — avec son contenu, ses images et ses documents — sur les appareils de ceux qui peuvent le modifier et sur le serveur — pour pouvoir être restauré ; passé ce délai, chaque appareil efface sa copie et le serveur vide le contenu de la ligne (il n'en garde que la marque de suppression, sans texte, pour la propager aux appareils restés hors ligne) ; « Supprimer définitivement » et « Vider la corbeille » font la même chose tout de suite. Avant la v6.15, la ligne supprimée gardait son contenu sur le serveur sans limite de durée. **Suivi** : « pour moi », jusqu'à suppression par l'utilisateur ou du compte ; « pour l'équipe », durée d'exploitation de la bibliothèque — l'historique est gardé (une tâche faite reste, avec qui l'a faite) et une suppression est conservée comme marque (pour être propagée aux autres appareils) jusqu'à la suppression de la bibliothèque. **Annotations des PDF et des images d'un protocole** (§ 3.12) : « pour moi », jusqu'à suppression par l'utilisateur ou du compte ; « pour la bibliothèque », durée d'exploitation de la bibliothèque (une suppression est gardée comme marque, sans le dessin ni le texte, pour être propagée). **Sessions : sur l'appareil, sans durée fixée par l'application** (l'utilisateur les supprime depuis l'historique) — et, **si l'utilisateur active l'option** (défaut fermé), les sessions **terminées** sont aussi conservées sur le serveur de synchronisation, sans durée fixée, jusqu'à suppression par l'utilisateur ou du compte. **Lectures de l'IA et révision** (§ 3.16) : tant que le compte existe ; **texte « À traiter »** : jusqu'à ce qu'il soit repris ou jeté, puis une marque sans contenu 60 jours. **Session partagée sur le serveur : purgée automatiquement 30 min après son expiration** (§ 3.1) — c'est un relais, pas un entrepôt. **Connexion d'un poste partagé** (§ 3.3) : demande non aboutie purgée 30 min après ses 120 s ; connexion conservée jusqu'à **7 jours après l'heure de fin** (droit de dépôt des sessions), puis purgée ; la session de compte du poste est supprimée à l'heure de fin ou à la déconnexion à distance. Sur le poste lui-même : les données du compte sont **effacées à l'heure de fin** (jamais pendant une session en cours, jamais avant que les sessions faites dessus aient rejoint l'historique). |
| **Droits des personnes** | Accès/rectification : via l'app. Effacement : « Supprimer mon compte » (efface aides et protocoles personnels, catégories personnelles, notes personnelles, historique de sessions synchronisé, **suivi « pour moi »**, **annotations « pour moi »** (§ 3.12) — le suivi et les annotations « pour la bibliothèque » restent à l'équipe, sans lien vers le compte supprimé hormis l'adresse e-mail écrite comme auteur —, **partages ouverts et leurs évènements**, puis le compte ; depuis la v5.115 (A663) un compte refusé supprimé par l'administrateur est effacé de la même façon). Contact DPO pour les autres droits. |
| **Mesures de sécurité** | HTTPS ; isolation des données par politiques RLS (serveur) ; authentification par code e-mail à usage unique ; CSP par hashs et en-têtes de sécurité ; aucune dépendance tierce chargée ; pas de traceur/analytics. **Partage** : secret propre à chaque participant tiré côté serveur (seul son SHA-256 est stocké), code d'appariement consommé à la première jointure, fenêtre d'admission de 120 s, liste blanche serveur des champs de fiche, plafonds de taille et de nombre, purge auto-exécutoire ; depuis la v5.115 (A663) les tables du partage ne s'écrivent plus en direct (l'hôte ne peut que couper un participant, changer son rôle ou terminer), si bien que liste blanche, plafonds et durée ne se contournent pas. **Connexion par le téléphone** (§ 3.3) : deux secrets de 128 bits tirés par le poste (seules leurs empreintes SHA-256 sont stockées) — celui du QR ne sert qu'au téléphone, la clé du poste n'est jamais affichée ; demande de 120 s à réclamation unique ; nombre de contrôle à toucher sur le téléphone ; session propre au poste créée et liée côté serveur (la clé de service ne quitte pas la fonction serveur) ; ce qu'une session de poste ne peut pas faire (approuver ou prolonger un poste, supprimer le compte, administrer, gérer bibliothèques et membres) est refusé au serveur, ainsi que ce que les **règles de la connexion temporaire** interdisent (v5.113, A654 : réglées par l'administrateur de l'instance, appliquées par des politiques RLS restrictives ; v5.115, A663 : les documents PDF suivent la règle « modifier », et inviter un membre ou demander une bibliothèque depuis un poste est refusé au serveur) ; révocable à distance — et révoqué, il ne lit ni n'écrit plus rien sur le serveur dès la requête suivante, sans attendre l'expiration de son jeton (v5.114, A655) ; l'appareil l'apprend en 15 s au plus s'il est en ligne ; heure de fin ≤ 28 h (ou moins, selon la durée maximale réglée : 12, 24 ou 28 h) ; revue de sécurité avant publication (`docs/decisions/lot-v5-111.md`). **Aucun compte ne peut porter de mot de passe** (déclencheur `forbid_passwords`, A648) ; jeton d'accès de **15 min** (900 s) sur l'instance de production. **App native (iPhone, iPad, Apple Watch), protection au repos** (A2052) : toutes les données gardées sur l'appareil sont chiffrées par le système tant qu'il n'a pas été déverrouillé une fois depuis son démarrage (classe « après le premier déverrouillage ») ; la session du compte est dans le trousseau, liée à l'appareil, à la même classe ; le Mac s'en remet au chiffrement du disque (FileVault). |
| **Analyse d'impact (AIPD)** | A priori non requise (pas de donnée identifiante de patient, pas de traitement à grande échelle de données sensibles). **À reconfirmer avec le DPO depuis l'ajout du partage de session**, qui fait sortir de l'appareil des données décrivant des actes de soin. |

**Notes.** Le point déterminant pour le RGPD : **l'application ne traite pas de données de
patients**. Les seules données personnelles sont celles des **professionnels utilisateurs**
(e-mail + contenu qu'ils produisent + trace de leur participation à une session) ; veiller à ce que
cela reste vrai. La fonction « Supprimer mon compte » couvre le droit à l'effacement pour l'espace
personnel ; les contributions à des bibliothèques partagées restent (contenu collectif) — à
mentionner dans l'information des utilisateurs.

### 3.1 Partage de session en direct — ce qui sort de l'appareil, précisément

> Cette sous-section existe parce qu'une affirmation générale ne suffit pas à un DPO. Tout ce qui
> suit est vérifiable dans [`supabase/schema.sql`](../supabase/schema.sql) (section « partage de
> session ») et dans les fonctions `shareSnap` / `shareDiff` d'`index.html`.

**Rappel de ce que c'est.** Un soignant ouvre le partage de la session qu'il déroule ; un collègue
**présent auprès de lui** rejoint avec un code à 8 caractères montré à l'écran, et voit la même
checklist se remplir. Ce n'est **pas** un partage d'aide cognitive (les bibliothèques partagées font
cela, avec adhésions et RLS) : la portée est **une** session, elle meurt avec elle, et l'invité ne
conserve rien.

**Trois catégories de données, et rien d'autre.**

| Ce qui part | Contenu exact | Pourquoi |
|---|---|---|
| **La projection de la fiche** | **11 champs, liste blanche appliquée par le serveur** : `id`, `title`, `discriminant`, `code`, `status`, `validatedAt`, `blocks` (images retirées), `start`, `timers`, `counters`, `items` | L'invité doit voir la checklist. Sont **retirés** : les images (jusqu'à plusieurs Mo de base64), les documents joints, les références, et surtout `localInfo` — pré-rempli « Tél renfort / Tél régulation ». Une fiche au statut **brouillon** ne peut pas être partagée. |
| **Les gestes, comme des références** | Clé d'étape (`visite:bloc:index`), identifiant de minuteur ou de compteur et sa valeur, position dans l'algorithme (dont, pendant une complication, l'identifiant du bloc où reprendre et son heure — `cxb`, v5.119.4), horodatage. Un repère du journal voyage comme **{identifiant, heure}** — son libellé, s'il en a un, **reste sur l'appareil de celui qui l'a écrit** | C'est le journal **référentiel** : chaque appareil rend le mot depuis **sa** copie de la fiche. **Aucun texte libre ne traverse le réseau** — non par filtrage, mais parce qu'aucun champ de texte n'entre dans le format transmis. |
| **L'identité d'un participant** | Un identifiant **opaque** tiré au hasard par le serveur, le **rôle déclaré** (choisi dans une liste fermée de neuf intitulés — « Médecin », « Interne », « IADE »… — le serveur le borne à 24 caractères), et pour un participant **connecté** son identifiant de compte | L'attribution *est* le contrôle demandé par l'hôte (« savoir ce que l'invité a modifié ») et elle alimente le compte rendu de débriefing. Un invité **sans compte** n'a ni compte ni adresse : rien de plus que le rôle qu'il a choisi. |

**Durées, mesurées et non déclaratives.**

| | Valeur |
|---|---|
| Fenêtre d'admission d'un code | **120 s**, armée par un geste de l'hôte ; le code est **consommé** à la première jointure |
| Durée de vie d'un partage | **3 h par défaut**, bornée à 10 min – 12 h ; « Terminer » ramène l'expiration à l'instant même |
| Purge du serveur | **30 min après l'expiration**, en cascade (partage → participants → évènements) |
| Déclenchement de la purge | **au début de chaque appel** au serveur — l'hébergement étant statique, une purge planifiée n'aurait personne pour la lancer, et une durée annoncée sans mécanisme serait fausse au registre |
| Plafonds | 5 partages vivants par compte ; 1 à 8 participants (3 par défaut) ; 2 Mio pour la fiche, 4 Kio par évènement |

**Deux précisions que le DPO doit avoir, et qu'une lecture rapide du schéma ne donne pas.**

1. **Le contrôle d'accès des invités ne repose pas sur la RLS**, mais sur la possession d'un secret.
   Les trois tables ont la sécurité au niveau ligne activée — et leurs politiques ne visent que
   l'hôte authentifié. Les invités n'ont **aucun privilège de table** ; ils passent exclusivement
   par trois fonctions `security definer` (`share_join`, `share_pull`, `share_push`), qui
   s'exécutent avec les droits de leur propriétaire et échappent donc, par construction, aux
   politiques. C'est la **seule surface non authentifiée** de toute l'installation, et c'est
   délibéré : un invité sans compte n'a pas de jeton. Les gardes internes de ces trois fonctions
   sont donc le contrôle d'accès réel, et toute modification de leur corps est une modification
   de sécurité.
2. **« Couper un participant » retire l'écriture, pas la lecture.** Le serveur refuse ses écritures
   et lui répond `status: revoked` ; c'est **son application** qui gèle alors son écran. Un client
   modifié pourrait continuer à lire les évènements jusqu'à l'expiration du partage. La formulation
   affichée à l'hôte est exacte sur ce point (« lui retire l'écriture immédiatement ») et ne doit
   pas être élargie. *Ce point est identifié comme à durcir côté serveur.*

**Ce qui ne sort jamais.** Le compte rendu de session reste **local**, sur l'appareil de chaque
participant. Un invité **sans compte** ne dépose **rien de durable** sur son appareil : le stockage
bascule en mémoire, aucun service worker n'est installé, aucun stockage permanent n'est demandé. Un
invité **connecté** ne voit ni sa bibliothèque, ni ses catégories, ni son historique modifiés.

**Une seule exception, et elle est bornée à l'onglet.** Depuis la v4.51.0, la jointure écrit un
**billet** dans le `sessionStorage` du navigateur : l'identifiant du partage et le secret de
participant — **aucune donnée clinique**, ni fiche, ni coche, ni horaire. Sa portée est *cet onglet,
cette navigation* : il n'est partagé avec aucun autre onglet et disparaît à la fermeture. Il existe
pour un cas banal et jusqu'ici terminal — un onglet mobile que le système recycle, ou un
rechargement involontaire : le code d'appariement étant consommé, l'invité ne pouvait plus revenir
du tout. Avec le billet, il reprend le fil ; sans billet valide, l'application démarre normalement.

**Ce que l'application dit aux participants.** Avant de rejoindre, tout invité lit une notice
(article 13) qui nomme le responsable (« le soignant qui vous a montré le code — lui, ou son
établissement »), ce qui est enregistré, la finalité, la base légale, la durée, les autres
destinataires, et le fait que **ce qui a déjà été relevé reste dans le compte rendu de l'hôte : un
enregistrement de soin ne s'efface pas rétroactivement**. Le registre de l'établissement doit rester
**cohérent avec ce texte** — s'il évolue, les deux évoluent ensemble.

**Le point à trancher avec le DPO.** L'application ne peut pas nommer le responsable de traitement
d'une session partagée : elle ne connaît ni le soignant ni son établissement, et le dit
explicitement à l'invité. Dans un déploiement d'établissement, **c'est l'établissement qui est
responsable** et il lui revient de porter cette information par ses propres voies (charte, note de
service). En usage individuel, le soignant l'est pour lui-même.

---

### 3.2 Modes sans serveur — « en direct » et « par l'écran » (v5.14)

Depuis la v5.14, le partage dispose de deux modes qui ne font transiter **aucune donnée par un
tiers** — il n'y a pas de serveur du tout :

- **En direct** : les deux appareils s'apparient par un code QR affiché/scanné dans la pièce,
  puis dialoguent directement sur le réseau local (canal WebRTC chiffré de bout en bout par
  DTLS, sans STUN ni relais). Le vocabulaire transmis est LE MÊME que le mode en ligne (liste
  blanche de la fiche, gestes comme références, jamais de texte libre) ; l'appareil de l'hôte
  tient le rôle d'autorité que le serveur tenait (numérotation, attribution par secret, rôles).
  Rien n'est conservé hors des appareils présents ; le secret d'un participant vit en mémoire et
  meurt avec le canal (un rechargement = ré-appariement).
- **Par l'écran** : un INSTANTANÉ daté (identité de session, projection de fiche en liste
  blanche, heure d'émission de l'hôte, état de session) passe par la lumière — une boucle de
  codes QR filmée par l'autre appareil. Aucune onde, aucun réseau. Le récepteur devient un
  MIROIR daté ; une émission qui n'est pas sa session vive est refusée sans rien écrire.

**Au registre** : pour ces deux modes, la ligne « destinataires/sous-traitants » est VIDE — le
relais Supabase n'intervient pas, et les durées serveur (fenêtre, TTL, purge) sont sans objet.
**Secours chaud (v5.14.5)** : pendant qu'un partage EN LIGNE fonctionne, les appareils préparent
le canal direct en silence — les descripteurs techniques du canal (dont des adresses IP LOCALES)
transitent alors par le relais, comme évènements `sig`, purgés avec le reste et invisibles au
compte-rendu ; si internet tombe, le partage bascule seul sur ce canal. **Depuis la v5.23.2**, si cette bascule a été causée par une panne, l'appareil de l'hôte revient seul en ligne dès que le serveur répond de nouveau (trois sondes de joignabilité consécutives et au moins soixante secondes passées en direct), par le même billet d'admission remis à chaque invité par le canal chiffré ; rien de nouveau ne sort de l'appareil, et un mode choisi à la main n'est jamais contredit. Les bascules CHOISIES
empruntent les mêmes chemins (v5.14.9) : vers le direct, un signal `sig` sans contenu part par le
relais ; vers le serveur, le **code d'admission** (huit caractères opaques, aucune donnée
personnelle) est remis à chaque invité par le canal direct chiffré — rien d'autre ne s'y ajoute.
La notice affichée à l'invité (`#joinScreen`) dit les deux régimes ; les deux textes évoluent
ensemble, ou aucun.

**Modèle de menace du canal direct** (v5.14.18, question d'audit : « un tiers malveillant sur le
réseau peut-il injecter une fausse session ? ») — non, et voici pourquoi, point par point :
1. **Le canal est chiffré de bout en bout** (DTLS, natif WebRTC) et son authentification repose
   sur l'**empreinte de certificat** (32 octets) échangée dans la signalisation : le navigateur
   REFUSE tout pair dont le certificat ne correspond pas. Un tiers sur le Wi-Fi ne peut donc
   s'interposer qu'en altérant la signalisation elle-même — or elle passe soit par les **QR
   écran-à-écran** (canal physique, hors de portée du réseau ; jeton anti-réponse-périmée), soit
   par le **relais authentifié** (HTTPS + secrets de participants + RLS) pour le secours chaud.
   Le relais était déjà l'autorité du partage en ligne : aucune confiance NOUVELLE n'est accordée.
2. **Rien n'écoute** : pas de port ouvert, pas de service de découverte. Un pair WebRTC ne répond
   qu'aux vérifications ICE portant les identifiants (`ufrag`/`pwd`) de la négociation en cours ;
   le hub de l'hôte ne parle qu'aux canaux déjà appariés, et l'admission n'est PAS un code — c'est
   la possession du canal apparié.
3. **Injecter des évènements** exige un secret de participant, remis à l'admission par le canal
   apparié — un tiers non admis ne peut rien pousser ; un participant coupé perd l'écriture au
   serveur du hub, pas seulement à l'écran.
4. **Le mode optique** exige d'être physiquement FILMÉ (geste délibéré) ; une fontaine d'une autre
   session ou d'une autre aide est refusée sans écriture ; tout contenu reçu passe par les points
   d'entrée de la règle 5 (`migrate`, `esc()`), et aucun texte libre ne traverse (règle 15).
Limites honnêtes : les noms mDNS des candidats révèlent la PRÉSENCE d'un appareil sur le réseau
local (pas son contenu) ; et un appareil physiquement compromis reste hors du modèle — comme pour
tout le reste de l'application.

**Limites connues, assumées et dites** (mesurées lors du spike d'août 2026) :
1. L'invité doit déjà avoir l'application sur son appareil (installée ou en cache) — hors
   ligne, personne ne peut la lui servir. Le flux « invité vierge par lien » reste en-ligne.
2. « En direct » exige un réseau local commun (un Wi-Fi même sans internet) ; les Wi-Fi à
   isolation client (invités/hospitaliers) peuvent le bloquer, un VPN/MDM actif aussi
   (symptôme : « bloqué à checking »), et iOS exige l'autorisation « Réseau local » de Safari.
3. Le verrouillage de l'écran suspend le canal en quelques secondes (iOS) : l'application
   maintient l'écran éveillé pendant le partage, et une coupure se répare par ré-appariement.
4. « Par l'écran » n'est pas du direct : c'est une synchro par geste, à refaire pour
   rafraîchir (ordre de grandeur mesuré : 20 Kio ≈ 4 s d'écran à caméra).

### 3.3 Poste partagé connecté par le téléphone (v5.111) — ce qui sort de l'appareil

> Vérifiable dans [`supabase/schema.sql`](../supabase/schema.sql) (section « 10. CONNEXION PAR LE
> TÉLÉPHONE »), [`supabase/functions/link-claim`](../supabase/functions/link-claim/index.ts) et le
> module `Link` d'`index.html`. Doctrine : `docs/decisions/lot-v5-111.md` (A643-A646).

**Rappel de ce que c'est.** Un soignant connecte un ordinateur de service à SON compte en visant,
avec l'application de son téléphone (déjà connectée), un QR affiché par l'ordinateur. L'ordinateur
devient un « poste partagé » jusqu'à l'heure de fin de garde choisie sur le téléphone, puis
s'efface.

**Ce qui part vers le serveur.**
- **Du poste, avant connexion (sans compte)** : les empreintes SHA-256 de deux secrets tirés au
  hasard — celui du QR et la clé du poste — (jamais les secrets eux-mêmes) ; le libellé
  « navigateur · système » du poste, pris dans une liste FERMÉE (« Chrome · Windows »… — pas de nom
  de machine) ; et une **empreinte** de l'adresse IP de la requête (jamais l'adresse elle-même),
  qui sert seulement à limiter le nombre de demandes par machine et part avec la demande.
- **Du téléphone** : l'approbation (compte authentifié) et l'heure de fin choisie.
- **Connexion temporaire PAR E-MAIL (v5.112, A651)** — sans appareil connecté sous la main : le code
  e-mail habituel, puis la session toute neuve se déclare poste (`link_self`) avec l'**empreinte**
  de la clé du poste, le même libellé fermé et l'heure de fin choisie à l'écran. Rien d'autre ne
  part : c'est exactement ce que le poste aurait reçu par le code à viser.
- **Du poste connecté** : l'identifiant de sa session de compte (pour pouvoir la supprimer à
  l'heure de fin ou à la déconnexion à distance) ; les **sessions** faites sur le poste — toujours,
  quel que soit le réglage « historique synchronisé » du compte, puisque le poste s'efface : les
  sessions terminées, et, pour une session en cours, une **sauvegarde** toutes les 2 minutes s'il y
  a eu un geste (compte rendu partiel, marqué comme tel, remplacé par la session terminée). Même
  contenu que l'historique synchronisé (§ 3) : sans la trace de vérification.
- **Du poste connecté, pendant qu'on s'en sert (v5.116.1, A693)** : un appel sans contenu
  (`link_touch`, au plus toutes les 30 s) qui dit seulement « ce poste est utilisé » — il prolonge la
  fenêtre pendant laquelle le serveur accepte ses modifications. Le serveur n'en garde qu'une heure
  d'échéance sur la ligne du poste (`unlocked_until`), effacée avec elle.

**Les règles de la connexion temporaire (v5.113, A654).** L'administrateur de l'instance règle,
pour toute l'application, ce qu'un appareil temporaire peut faire : créer ou modifier (libre, sous
verrou de 5 ou 15 min, en confirmant, ou interdit), supprimer et remplacer une bibliothèque (en
confirmant, ou interdit), exporter (permis ou interdit) et la durée maximale (12, 24 ou 28 h).
Stockées dans `app_settings.temp_rules` (un choix fermé par règle, aucune donnée personnelle) ;
les interdits et la durée sont appliqués par le serveur, à chaque écriture. L'administration et la
suppression du compte restent interdites sans réglage.

**Ce que le serveur applique depuis la v5.116.1 (A692-A693).**
- La règle « créer, modifier » couvre aussi les **catégories d'une bibliothèque**, les **notes
  personnelles** et le **suivi** (elle ne nommait que les aides et les protocoles). Le document
  personnel du compte (préférences, usage récent, épingles, collections, catégories personnelles)
  reste ouvert à un poste : l'application l'écrit seule, sans geste.
- Les **confirmations** ne sont plus seulement à l'écran. Hors d'une **fenêtre d'écriture** ouverte
  par l'accord d'un appareil connecté (à la connexion du poste, puis à chaque déverrouillage ou
  confirmation), le serveur refuse ce que la règle soumet à confirmation : 15 min sous « verrou
  15 min », 5 min sous « verrou 5 min » et « confirmer », prolongées tant qu'on se sert du poste ;
  5 min, jamais prolongées, pour supprimer.
- **Jamais retenus** : les sessions (sauvegarde d'une session en cours, session terminée) et leur
  dépôt. Un compte rendu de soin ne dépend d'aucun verrou.
- **Ce qui reste à l'application seule** : le verrou d'un onglet ROUVERT pendant que la fenêtre du
  serveur est encore ouverte (le serveur ne sait pas qu'un onglet a été rouvert), et le « à chaque
  fois » de « confirmer », que le serveur traduit par « dans les 5 minutes d'un accord ».
- **Hors ligne** : une modification faite sur un poste sans réseau part à son retour — si la fenêtre
  s'est refermée entre-temps, l'application la garde et demande un accord pour l'envoyer.

**Ce qui ne part jamais.** Les secrets eux-mêmes (le secret du QR ne quitte le poste que dans le
QR, à l'écran ; la clé du poste, que dans les appels qui la vérifient) ; l'historique du compte vers le poste (un
poste partagé ne le télécharge pas). **Rectifié en v5.116.1 (A691)** : ce paragraphe disait que
l'adresse e-mail du compte ne partait pas vers le poste — c'était inexact. Le poste la reçoit avec
sa session (il l'affiche : « connexion temporaire · ‹adresse› », et signe de cette adresse les
modifications qu'on y fait). Depuis la v5.116.1 la fonction serveur ne rend plus de l'utilisateur
que son identifiant et cette adresse, au lieu de l'objet de compte entier.

**Ce qui reste sur le poste, et combien de temps.** Les aides, protocoles, réglages et sessions du
compte, sur le disque du navigateur, jusqu'à l'heure de fin : c'est voulu (une fermeture, une
coupure ou un redémarrage ne font rien perdre, une session de crise se reprend). À l'heure de fin,
ou à la déconnexion à distance, ou au bouton « Se déconnecter et effacer » : tout est effacé, sauf
pendant une session en cours (l'effacement attend sa fin) et tant qu'une session n'a pas rejoint
l'historique. **Limite à porter au DPO** : si le navigateur n'est jamais rouvert (autre profil
Windows, poste éteint), ces données restent sur le disque jusqu'à la prochaine ouverture de ce
navigateur — ce sont des aides et des protocoles, jamais des données de patient, et la session de
compte, elle, est supprimée côté serveur. Un collègue qui rouvre le navigateur sur un compte
Windows commun peut consulter et reprendre une session en cours ; modifier ou gérer le compte lui
redemande le téléphone du titulaire.

**Durées serveur.** Demande : 120 s, purgée 30 min après si elle n'aboutit pas. Connexion :
jusqu'à l'heure de fin (≤ 28 h, prolongeable d'heure en heure depuis le téléphone dans cette
limite), puis conservée 7 jours (droit de dépôt des sessions), puis purgée 30 min après. Purge
auto-exécutoire en tête de chaque appel, comme le partage de session.

### 3.4 Veille bibliographique (v5.172) — ce qui sort de l'appareil

La veille interroge **PubMed** (National Library of Medicine, NIH, États-Unis) depuis l'appareil, pour les aides et
les protocoles validés que l'utilisateur peut modifier.

**Le cas libre sur une recommandation de PubMed (v6.10, A1050).** Hors de la veille, et seulement au geste
« Une recommandation de PubMed » d'un cas libre, l'appareil interroge PubMed : une requête FIXE par lieu (« guideline »,
« emergency department » ou « prehospital », les huit dernières années), puis le résumé de quelques articles tirés.
Aucun mot de l'utilisateur, aucun titre d'aide ne part. Les numéros des vingt dernières recommandations jouées restent
sur l'appareil (§ 3.5).

**Éteinte tant qu'elle n'est pas activée (v6.5, A1025).** À l'installation, la veille est éteinte : **aucune requête
ne part vers PubMed, la HAS ou Crossref** avant que l'utilisateur ait touché « Activer la veille », sur la page
« Veille », qui écrit d'abord ce qui partira (« L'app interroge PubMed avec les mots du titre de chaque aide (et, pour
un protocole à plusieurs sujets, ses titres de sections), et lit les listes de la HAS et de la revue de la SFMU. Le
texte de vos aides ne part pas. » — phrase complétée en v6.7) et « Rien n'est envoyé tant
que vous n'activez pas. ». La phrase de l'écran de bienvenue — « Vos aides restent sur cet appareil, sauf si vous vous
connectez » (v6.72.2, A1568) — ne dit rien d'une session rejointe sans compte, qui envoie le rôle choisi et les gestes
cochés (§ 3.1) ; l'ancienne, « Sans compte, rien ne quitte cet appareil », le niait. Tout ce qui suit dans ce paragraphe, ainsi que la lecture d'office
(§ 2) et la veille app fermée (§ 3.10), ne décrit que ce qui se passe **après** cette activation. L'activation est un
réglage : avec un compte, elle suit le compte (§ 3.8) — activée sur un appareil, la veille l'est sur les autres.
**Installations d'avant la v6.5** : là où la veille avait déjà servi (une recherche faite, une parution reçue ou lue,
un réglage touché), elle reste active — elle n'est pas coupée en silence ; là où elle n'avait jamais servi, elle est
éteinte. Elle s'arrête par la pause (« En pause »), qui suit aussi le compte.

**Ce qui part.** Pour chaque élément suivi : les **termes de recherche** (ceux que l'auteur a écrits, ou ceux tirés
des articles cités dans les sources), l'abréviation des revues suivies, la date de validation de l'élément, et le nom
de l'outil (« aides-cognitives »). Le fournisseur voit aussi l'**adresse IP** de l'appareil, comme tout site consulté.
Pour le réglage automatique : les **numéros d'article (PMID)** écrits dans les sources ; et, **depuis la v5.180, quand
aucune source n'en cite, des mots du titre de l'élément** (quatre au plus, de quatre lettres au moins ou un sigle en capitales, sans
accent, sans chiffre ni signe ; depuis la v5.181.2, rien ne part pour un titre dont le sigle est dans la table de
l'application) — PubMed les cherche dans les titres d'articles pour proposer les termes de veille.

**Ce qui ne part jamais.** Le contenu d'une aide ou d'un protocole (seuls les titres de sections d'un protocole à
plusieurs sujets, depuis la v6.7 : ci-dessous), le nom de l'utilisateur, son compte, ses notes.
Le titre ne part pas en entier, et pas du tout pour un élément réglé « À la main », réglé « Pas de veille », ou dont
une source cite un numéro d'article. **Un titre peut nommer un service ou un lieu** (« SAMU 49 ») : les chiffres en
sont retirés, les mots restent — à savoir avant de valider un élément dont le titre ne doit pas sortir. Aucun identifiant de compte ni cookie n'accompagne la requête (`credentials: omit`, sans référent).

**Ce qui est gardé, et où.** Sur l'appareil seulement (`ac-veille`, par espace) : les réglages de veille, le titre, la
revue, la date et le type des parutions trouvées, et l'état de lecture (lue, à confronter, écartée, mise en avant).
Avec un compte, les réglages, l'état de lecture, les termes trouvés et les parutions classées suivent le compte (§ 3.8) ; le
reste ne quitte pas l'appareil. « Se déconnecter et effacer » l'efface avec le reste. Une parution « à
confronter » devient une tâche du suivi (§ 3) : elle suit alors les règles du suivi.

**Cadence et arrêt.** Rien avant l'activation (ci-dessus). Ensuite, au plus une recherche par semaine et par élément (depuis la v5.181, deux requêtes : celle de
la portée choisie, puis les seules recommandations dans tout PubMed — les mêmes termes, rien de plus), jamais pendant une session, jamais sur un
poste partagé. La veille se met en pause (Veille › Réglages, « Veille des parutions ») ou se coupe par élément (même fenêtre, page « Réglages de veille »).

**Base légale et information.** Intérêt légitime de l'utilisateur à tenir sa documentation à jour, exercé par un geste
explicite (l'activation) ; la carte d'activation dit ce qui partira, et l'écran de veille, une fois active,
le rappelle (« La recherche envoie à PubMed […] les termes de veille, les numéros d'article cités dans vos sources (à
défaut, les mots du titre de l'élément) et l'adresse IP de cet appareil. La HAS et Crossref (revue de la SFMU) ne
reçoivent que cette adresse : leurs listes sont les mêmes pour tous »). Un établissement
qui interdit toute requête sortante hors de son hébergeur retire PubMed de la CSP : la veille affiche alors « PubMed
n'a pas répondu » et rien ne part.

**Sources lues hors de PubMed (v5.183).** Quand la veille est activée, que la HAS ou la SFMU est suivie et qu'au moins un élément l'est, l'app
lit, une fois par jour au plus, le flux « Recommandations et guides » de la **HAS** (`www.has-sante.fr`, France) et la
liste des articles des *Annales françaises de médecine d'urgence* chez **Crossref** (`api.crossref.org`, États-Unis).
**Ce qui part : rien de l'utilisateur.** L'adresse demandée est fixe et la même pour tous (aucun terme, aucun titre,
aucun identifiant, `credentials: omit`, sans référent) ; ces deux services voient l'**adresse IP** de l'appareil,
comme tout site consulté. Le rapprochement entre ces publications et les éléments se fait sur l'appareil. Ce qui est
gardé : le titre, la date et l'identifiant des publications reçues, avec le reste de la veille (`ac-veille`). Pour ne
rien demander : décocher la HAS et la SFMU dans Veille › Réglages › « Réglages de veille » ; un établissement peut aussi retirer ces
deux adresses de la CSP. Le site de la SFMU, qui refuse les lecteurs automatiques, n'est jamais lu.

**Termes proposés et recherche MeSH (v6.6).** Quand le titre ne donne pas de terme sûr, l'app **propose** les
descripteurs les plus fréquents des articles déjà trouvés : rien de plus ne part. Dans le réglage « À la main »,
« Chercher un terme MeSH » envoie à PubMed (base MeSH, même service, `credentials: omit`, sans référent) **le mot
que l'utilisateur a écrit** (60 caractères au plus), à chaque « Chercher » ou Entrée — jamais à chaque lettre, jamais
de lui-même. Rien d'autre : ni le titre de l'élément, ni son contenu. Les réponses ne sont pas gardées ; le terme
choisi rejoint les réglages de veille (ci-dessus, et § 3.8 avec un compte).

**Le périmètre d'un protocole (v6.7).** Un protocole d'au moins deux sujets — ses **titres de sections** « # » et
« ## », hors rubriques passe-partout (« Diagnostic », « Orientation »…) — est suivi sujet par sujet. **Ces titres de
sections partent** : chez PubMed (mêmes conditions que ci-dessus) quand l'app y cherche un terme d'après eux (quatre
mots au plus par titre, comme pour le titre de l'élément), et, dans tous les cas, le **nom du descripteur** retenu
part vers la base MeSH de PubMed pour y être vérifié. Si l'IA est branchée (§ 3.7), le titre de l'élément et ses
titres de sections partent aussi chez le fournisseur d'IA, une fois, quand les sections changent. **Le corps du
texte ne part jamais**, ni ses rubriques passe-partout. Les termes trouvés, avec leurs numéros d'arbre MeSH, restent
sur l'appareil avec le cache de la veille ; les corrections de l'utilisateur rejoignent les réglages de veille.

**Le titre d'un élément (v6.12.1).** Un élément dont le titre ne donne pas de terme sûr dans PubMed (« trop peu
d'articles », « sujets différents ») : si l'IA est branchée (§ 3.7), **son titre seul** part chez le fournisseur d'IA
pour qu'elle écrive le descripteur MeSH, qui part ensuite vers la base MeSH pour y être vérifié. Au plus une fois par
semaine et par élément, tant qu'aucun terme n'est trouvé ; mêmes conditions que pour les sujets d'un protocole. Sans
IA, le titre entier est aussi cherché dans PubMed comme une expression : ce sont les mêmes mots, déjà envoyés.

**Ajouter une revue (v5.177).** « ＋ Ajouter » envoie à PubMed le nom de la revue cherchée, rien d'autre. Les sources
ajoutées (nom, abréviation, adresse du site) restent sur l'appareil.

### 3.5 Révision (v5.173)

> **Amendé par A2220** (décision de l'auteur, 02/01/2027) : avec un compte, et une fois le serveur et l'application mis à
> jour, ce que décrit cette section suit aussi le compte. Ce qui part, pour qui et combien de temps : **§ 3.16**. Sans
> compte, et sur un appareil connecté temporairement, rien ne change : « sur l'appareil seulement » reste vrai.

Les résultats de la révision (dernier résultat par exercice, trente dernières séances : identifiant de l'élément,
date, nombre d'exercices réussis) sont enregistrés **sur l'appareil seulement** (`ac-appr`, par espace), effacés avec
l'espace. Aucun n'est envoyé au serveur ni partagé avec une bibliothèque ; la révision n'émet aucune requête.
Depuis la v5.184 s'y ajoutent, au même endroit et aux mêmes conditions : les éléments que l'utilisateur ne veut plus
se voir proposer, les identifiants des six derniers cas cliniques joués et, depuis la v5.188, ceux des cas de la
semaine déjà faits. **Depuis la v6.9**, s'y ajoutent encore : par élément, les lieux dont l'IA a dit que son texte
ne traite pas (identifiant et lieu), les douze derniers sujets de cas libres (quelques mots écrits par l'IA) et la
correction du cas libre de la semaine ; depuis la v6.10, la source choisie pour un cas libre (un mot) et les numéros
PubMed des vingt dernières recommandations jouées. Rien de tout cela ne quitte l'appareil, sauf ces sujets, joints à la demande
d'un nouveau cas libre (§ 3.6).

### 3.6 Aide par une IA, par copier-coller (v5.174)

L'application n'émet **aucune requête** vers un service d'IA et ne détient aucune clé. Quand l'utilisateur active
« Aide par une IA », c'est **lui** qui copie la demande — le texte d'une aide ou d'un protocole, une question de
révision et sa réponse, ou la référence publique d'une parution — vers le service de son choix, sous les conditions de
ce service et sous sa responsabilité. Le texte d'une aide est un contenu de service, sans donnée de patient ; la fenêtre
rappelle de n'en ajouter aucune. Les réglages (état, consignes personnelles) restent sur l'appareil (`ac-ia`, par
espace) ; la réponse collée n'est ni conservée ni transmise. **Depuis la v5.176**, l'utilisateur peut GARDER la lecture d'une
parution (« Garder en note », « À confronter ») : elle devient une note du suivi de l'élément, qui dit « Lecture par une
IA », ce que l'IA a déclaré avoir lu, et ne contient que ce qui a passé le contrôle (extraits du texte de l'utilisateur,
phrases de l'IA sans aucun chiffre). Cette note suit le régime des notes de suivi (§ 3) : privée, ou partagée avec la
bibliothèque de l'élément.

**Depuis la v6.9**, un **cas libre** (hors des aides) ne porte AUCUN texte de l'utilisateur : la demande contient la
consigne, le lieu du cas et les sujets des douze derniers cas libres, eux-mêmes écrits par l'IA. Par l'IA branchée
(§ 3.7), c'est cela qui part, et rien d'autre.

**Depuis la v6.10**, un cas libre peut être **sourcé**, au choix de l'utilisateur : sur un **document** (un PDF de ses
bibliothèques ou joint, dont le texte est extrait sur l'appareil par pdf.js), la demande porte alors le texte de ce
document, comme une lecture d'article (v6.6) — l'application ne peut pas savoir si l'utilisateur a le droit de le
transmettre, et ne garde rien du document ; ou sur une **recommandation de PubMed**, la demande porte alors son titre
et son résumé publics.

**Depuis la v6.1**, pour un cas clinique sur un protocole fait de chapitres (titres « # »), seule la partie choisie
est copiée dans la demande, pas le protocole entier.

**Depuis la v5.193**, « Créer › avec une IA » propose aussi un protocole : l'utilisateur copie une consigne, la
donne avec son document au service de son choix, et colle le texte rendu. Là encore l'application n'émet aucune
requête : ni la consigne, ni le document, ni le texte ne partent par elle. Le contrôle des valeurs lit le PDF joint
**sur l'appareil** (pdf.js) et ne transmet rien. Le protocole ainsi créé porte un indicateur (`ai`, vrai ou absent)
qui le suit là où il va déjà — synchronisation du compte, export — et rien d'autre de nouveau.

**Depuis la v6.41**, « Créer › avec une IA » écrit aussi une **aide**, par le même copier-coller, en étapes : la
demande copiée contient la consigne, la phrase facultative de l'utilisateur (« Dites ce que vous voulez », 600
caractères au plus) et, quand l'aide est faite **d'après un protocole** (menu ⋯ du protocole), le texte de ce
protocole — ou du seul chapitre choisi — sans ses images ni ses vidéos. La réponse collée passe par une **revue** avant
d'être écrite : les valeurs y sont cherchées dans le texte des sources sur l'appareil (pdf.js pour un PDF ajouté à la
revue), rien ne part. La **demande de relecture** copiée contient le texte de l'aide et, s'il y en a, celui des sources.
L'aide écrite porte le même indicateur `ai` que le protocole d'A900, qui la suit là où elle va déjà ; une revue jetée ne
laisse rien sur l'appareil.

### 3.7 IA branchée (v5.178) — ce qui sort de l'appareil

Facultatif et éteint au départ : rien ne part tant qu'un compte n'a pas enregistré une clé, puis
à chaque demande qu'il fait lui-même (« Faire relire », « Lire avec une IA », un cas clinique, et depuis la v5.180
une révision lancée par « Questions de votre IA » (depuis la v6.56 ; le mode « Ouvertes » avant), qui l'annonce : le texte de
l'élément part alors, sans réponse ni question de l'utilisateur). Jamais pendant une
session, jamais depuis un appareil temporaire. Sans compte ou sans clé, le § 3.6 (copier-coller) s'applique seul.

**Une seule demande peut partir sans geste : la lecture d'office (v5.186).** Elle est éteinte tant que le compte ne
l'a pas allumée (Veille et IA, « Sans que vous le demandiez »). Allumée, l'appareil envoie de lui-même, pour les
recommandations, méta-analyses et essais nouveaux de la veille, la même demande que « Lire avec une IA » : le texte de
l'élément concerné, le titre et le numéro de la parution — au plus 3, 5, 10 ou 20 fois par jour selon le réglage
(depuis la v5.187 ce nombre est tenu par le serveur pour le compte, tous appareils confondus, et la demande porte
le plafond réglé), jamais deux fois pour la même parution, jamais pendant une session. L'écran du réglage le dit
en ces termes.

| Ce qui part | De | Vers | Quand |
|---|---|---|---|
| La clé du fournisseur d'IA | l'appareil | le serveur de l'application (fonction `ia`) | une fois, à l'enregistrement |
| La même clé | le serveur | le fournisseur choisi (Anthropic, Mistral AI, Google ou OpenAI) | à chaque appel, pour l'authentifier |
| La demande : le fournisseur et le modèle affichés à l'écran (v5.178.1 : le serveur refuse s'ils ne servent plus), la consigne, les règles, le texte de l'aide ou du protocole (24 000 caractères au plus) et, selon l'usage, la question et **la réponse de révision écrite par l'utilisateur**, ou le titre, la revue, la date et le numéro PubMed d'une parution, ou le lieu d'un cas | l'appareil | le serveur, qui la transmet telle quelle au fournisseur | à chaque demande |
| **Les sujets d'un protocole (v6.7)** : son titre et ses titres de sections « # » et « ## » (douze au plus), pour que l'IA écrive le descripteur MeSH de chacun — rien d'autre du texte | l'appareil | le serveur, qui la transmet telle quelle au fournisseur | une fois par protocole, quand ses sections changent ; seulement si l'usage « Lire une parution » est allumé et la bibliothèque ouverte à l'IA ; comptée dans le plafond du jour |
| **Le titre d'un élément sans terme sûr (v6.12.1)** : son titre seul, pour que l'IA écrive le descripteur MeSH — rien du texte | l'appareil | le serveur, qui la transmet telle quelle au fournisseur | au plus une fois par semaine et par élément, tant que le titre ne donne pas de terme ; mêmes conditions que la ligne précédente ; comptée dans le plafond du jour |
| Le numéro PubMed de la parution | le serveur (pas l'appareil : PubMed ne voit pas son adresse) | PubMed (NCBI, États-Unis) | à chaque lecture d'une parution |
| Le résumé public de la parution | PubMed | le serveur, puis le fournisseur et l'appareil | idem |
| **L'article joint par l'utilisateur (v6.6)** : son texte, extrait SUR L'APPAREIL (pdf.js) ou collé, 90 000 caractères au plus ; et, si l'utilisateur le laisse coché, le PDF lui-même (10 Mo et 100 pages au plus) | l'appareil | le serveur, qui le transmet tel quel au fournisseur : le texte à tous ; le PDF à Anthropic, Google et OpenAI seulement (Mistral ne le reçoit jamais) | à chaque lecture où l'utilisateur a joint l'article ; alors le résumé n'est pas demandé à PubMed |
| **Les sources d'une aide à écrire (v6.42)** : le texte du protocole choisi et celui des fichiers ajoutés, lu SUR L'APPAREIL (120 000 caractères au plus) ; les fichiers eux-mêmes — PDF, PNG, JPEG, WebP, huit et 10 Mo au plus — chez un fournisseur qui les lit (Claude, Gemini, ChatGPT ; jamais Mistral) ; la consigne de l'utilisateur ; puis, pour la relecture d'office, l'aide écrite avec les mêmes sources | l'appareil | le serveur, qui la transmet telle quelle au fournisseur | à « Écrire l'aide », puis aussitôt pour la relecture : deux demandes, jamais sans geste ; depuis la v6.43, une demande de relecture (l'aide et le texte de ses sources : son protocole, ses protocoles liés ou ses PDF) à « Revoir l'aide » et à « Faire relire par l'IA » |
| **Les sources d'un protocole à écrire (v6.44)** : le texte des fichiers ajoutés, lu SUR L'APPAREIL (120 000 caractères au plus) ; les fichiers eux-mêmes — PDF, PNG, JPEG, WebP, huit et 10 Mo au plus — chez un fournisseur qui les lit (Claude, Gemini, ChatGPT ; jamais Mistral) ; la consigne de mise en forme d'A900 et celle de l'utilisateur | l'appareil | le serveur, qui la transmet telle quelle au fournisseur | à « Écrire le protocole » : une demande, jamais sans geste. Les PDF sont joints au brouillon sur l'appareil, comme un PDF qu'on joint à la main |
| **Nos échanges avec l'IA (v6.45)** : ses questions, ce qu'elle proposait, et les réponses écrites par l'utilisateur (600 caractères au plus par réponse) ; aucune donnée de patient n'y est attendue, comme dans la consigne | l'appareil | le serveur, qui les transmet tels quels au fournisseur | avec chaque nouvelle demande d'écriture qui suit une question de l'IA |
| Fournisseur, modèle choisi, 4 derniers caractères de la clé | le serveur | l'appareil | à l'ouverture de « Veille et IA » |
| Le plafond de demandes par jour choisi par le compte (15, 30 ou 60 — v5.189) | l'appareil | le serveur | avec chaque demande |
| Les nombres de tokens d'une réponse (v5.189) | le fournisseur | le serveur, qui les additionne au jour du compte | avec chaque réponse |

**Ce que le serveur conserve.** Par compte et par fournisseur : la clé **chiffrée** (AES-GCM ; le secret de
chiffrement n'est pas dans la base ; la ligne est liée au compte), ses 4 derniers caractères, le modèle, la date
(`ai_keys`). Par compte et par jour : un **nombre** d'envois, un nombre de vérifications de clé, depuis la v5.187 un nombre de lectures d'office et, depuis la v5.189, deux nombres de tokens (texte envoyé, texte reçu, tels que le fournisseur les rend avec sa réponse), effacés après 7 jours (`ai_usage`). L'appareil du compte relit ces nombres pour la page « Consommation » ; personne d'autre. **Il ne conserve ni
la demande, ni la réponse, ni le titre de l'élément**, et ses journaux n'en portent rien — **sauf pour la veille app
fermée, si le compte l'a choisie (v5.190, § 3.10)**. Aucun appareil ne peut
relire la clé, même chiffrée. « Retirer » efface la ligne ; la suppression du compte efface tout.

**Ce que l'appareil conserve.** Le fournisseur, le modèle et les 4 caractères (`ac-ia`, par espace), pour savoir sans
réseau s'il faut proposer l'envoi. La réponse d'une IA n'est gardée que sur un geste, en note de suivi (§ 3.6) —
sauf les lectures d'office (v5.186) : les 40 dernières sont gardées sur l'appareil qui les a faites (`ac-veille`),
et une marque par parution (l'élément, le verdict en un mot, l'heure) suit le compte avec l'état de lecture (§ 3.8),
pour qu'un autre appareil ne refasse pas la demande. Depuis la v6.42, une aide écrite par l'IA attend sa revue sur l'appareil qui l'a demandée (« À traiter », `ac-ia-atraiter`, six au plus, avec la relecture et la demande à recopier en cas d'échec) ; elle ne suit pas le compte, et « Intégrer » ou « Jeter » l'en retire. Depuis la v6.44, un protocole écrit par l'IA y attend de même, sans ses PDF (gardés en mémoire seulement), jusqu'à ce qu'on l'ouvre.

**Amendé par A2220-A2221** : avec un compte, les lectures gardées et les textes « À traiter » suivent le compte (§ 3.16). La
fonction `ia`, elle, ne garde toujours ni demande ni réponse : c'est l'appareil qui a reçu la réponse qui la range dans l'espace
de son compte. **Pour ne pas payer deux fois** (A2222), le serveur note qu'une demande est en cours : le compte, ce qui est demandé (le
numéro d'une parution, ou une semaine et un lieu, ou l'identifiant d'un texte) et une heure de fin, dix minutes plus tard ; effacé
ensuite à la demande suivante du compte. Ni la demande, ni la réponse, ni le titre de l'élément.

**Le fournisseur d'IA.** C'est le compte qui le choisit et qui fournit sa clé, donc son contrat avec lui : la durée
de conservation et l'usage des demandes chez le fournisseur dépendent des conditions de CE contrat, que
l'application ne connaît pas. **À arbitrer par l'établissement avant d'ouvrir cette fonction à une équipe** : quels
fournisseurs sont admis, le transfert hors de l'Union européenne (trois des quatre sont établis aux États-Unis), et
si une clé personnelle est acceptable pour un contenu de service. Le texte d'une aide ou d'un protocole est un
contenu de service, sans donnée de patient ; la réponse de révision est un texte libre de l'utilisateur — les écrans
rappellent de n'y mettre aucune donnée de patient, mais l'application ne peut pas le vérifier.

**Ce qui ne part jamais.** Une session, un compte-rendu, un repère, une note de suivi, l'adresse e-mail, le nom de
l'établissement, une image ou un document joint à une aide ou à un protocole.

**L'article joint à une lecture (v6.6).** C'est l'utilisateur qui le choisit, à chaque lecture : « Joindre le PDF… »
ou « Coller le texte… », sous « L'article, si vous l'avez » ; sans geste, rien de l'article ne part (la lecture d'office
et la veille app fermée lisent le résumé, jamais un article). Le PDF est lu **sur l'appareil** ; le serveur le transmet
sans le garder, ni lui ni son texte, et ses journaux n'en portent rien. L'app ne garde de la lecture que ce qu'elle
gardait déjà : la note de suivi qu'on décide d'écrire porte les phrases citées de l'article (§ 3.6). **Le droit de
transmettre l'article** (licence, abonnement de l'établissement, conditions de l'éditeur) **ne peut pas être vérifié
par l'application** : l'écran le rappelle en une phrase sous le choix (« Vérifiez que vous avez le droit de
transmettre cet article à une IA… »), et la responsabilité en reste à l'utilisateur et à son établissement. Un article
est un document publié, sans donnée de patient ; un établissement qui ne veut pas qu'un article sorte vers un
fournisseur d'IA ferme l'IA branchée, ou la bibliothèque à l'IA (§ 3.11, v5.192).

### 3.8 Veille et réglages d'IA synchronisés (v5.179) — ce qui sort de l'appareil

Seulement avec un compte, et jamais depuis un appareil connecté temporairement. Sans compte, rien de ce qui suit ne
quitte l'appareil.

| Ce qui part | Vers | Contenu |
|---|---|---|
| Les réglages de veille | le serveur de l'application (`user_state`, clé `veille`) | le fait qu'elle est activée (v6.5, § 3.4), le périmètre, les sociétés et revues suivies (dont celles ajoutées : nom, abréviation, adresse), la pause, et pour chaque aide ou protocole suivi son identifiant et ses termes de recherche |
| Les lectures | idem | pour chaque parution vue : son numéro PubMed, son état (lue, à confronter, écartée, remise à lire, mise en avant) et deux dates |
| Les termes trouvés et les parutions classées (v6.64.6) | idem | pour chaque aide ou protocole suivi : son identifiant, les mots de son titre qui servent à chercher ou les numéros d'article de ses sources, les titres de sections d'un protocole à plusieurs sujets, les termes de recherche trouvés et leurs dates ; pour chaque parution classée (500 au plus) : son titre, sa revue, sa date, son type, et les éléments qui la citent |
| Les réglages d'IA | idem (clé `ia`) | les usages allumés, l'interrupteur « Révision », la lecture d'office et son nombre par jour, le plafond de demandes par jour (v5.189), et les **consignes personnelles** (un texte libre de l'utilisateur, 2 000 caractères au plus par usage) |
| Les lectures à reprendre (v6.69) | idem (clé `repr`) | quatre au plus, sept jours : l'identifiant du protocole ou du document, l'endroit (ligne et titre de la section, ou page), la date et l'heure, une empreinte du texte ; et, pour quarante éléments au plus, la date à laquelle une lecture a été finie ou retirée. Aucun extrait |

**Qui les lit.** Le compte lui-même, sur ses appareils. Aucune fonction de l'application ne les montre à un autre
compte, à une bibliothèque ou à un administrateur de l'instance ; un appareil temporaire ne les lit ni ne les écrit.
**Durée.** Tant que le compte existe ; sa suppression les efface. Depuis A2220, le texte des lectures par l'IA et la révision
suivent aussi le compte : § 3.16. **Ce qui ne part pas** : les parutions trouvées mais non classées et la
date des recherches, la clé d'IA (§ 3.7), le texte des aides (sinon par la synchronisation ordinaire, § 3).
**Ce que cela dit d'une personne** : ce qu'elle a lu de la littérature de son métier, et quand. C'est une donnée
personnelle de l'utilisateur, tenue pour lui seul ; elle n'est ni agrégée ni comparée.

### 3.9 « Lu » partagé avec la bibliothèque (v5.185) — ce qui sort de l'appareil

Seulement avec un compte, pour un élément d'une **bibliothèque partagée** dont l'utilisateur est éditeur ou
administrateur, et jamais depuis un appareil connecté temporairement.

| Ce qui part | Vers | Contenu |
|---|---|---|
| L'état d'une parution | le serveur de l'application (`veille_lu`) | l'identifiant de la bibliothèque, la clé de la parution (numéro PubMed, identifiant de la HAS, DOI de la revue de la SFMU) et son état : lue, à confronter, écartée, remise à lire |

**Ce qui n'est pas enregistré : qui.** La table n'a pas de colonne pour un compte, un nom ou une adresse ; le
serveur date la ligne lui-même. Un éditeur apprend qu'une parution a été « lue dans » sa bibliothèque et quand,
jamais par qui. Les journaux techniques de l'hébergeur (adresse IP, heure des requêtes) restent ceux du § 3.
**Qui lit ces lignes** : les éditeurs et administrateurs de la bibliothèque. Ni ses lecteurs, ni un autre compte,
ni un appareil temporaire. **Durée** : trois ans au plus par ligne ; la suppression de la bibliothèque les efface.
**Ce que cela ne permet pas** : savoir qui lit, combien ont lu, ou comparer des personnes — l'application ne le
calcule pas et ne pourrait pas le reconstituer de cette table. La mise en avant d'une parution et les lectures
d'éléments personnels restent celles du § 3.8.

### 3.11 IA de l'établissement (v5.191) — qui reçoit, ce qui est gardé

Facultatif : rien de ce paragraphe n'existe tant que l'administrateur de l'application n'a pas branché de clé dans
Administration › Règles › IA de l'établissement.

**Ce qui change pour un compte.** Sans clé personnelle (ou si l'établissement ne la permet pas), ses demandes
partent chez le fournisseur de l'établissement, **avec la clé et sur le compte de l'établissement chez ce
fournisseur** : c'est l'établissement qui est alors client du fournisseur, et qui doit avoir vérifié ses conditions
(lieu de traitement, durée de conservation, entraînement). L'écran le dit avant toute demande : « Fournie par votre
établissement », le nom du fournisseur, et la fenêtre de chaque demande (« part chez … avec la clé de votre
établissement »). Le contenu d'une demande est celui du § 3.7 ; il n'y a toujours aucune donnée de patient.

| Ce qui part ou se garde | Où | Qui le voit |
|---|---|---|
| La clé de l'établissement, chiffrée (AES-GCM, secret hors de la base, liée à « etab » et au fournisseur) | le serveur (`ai_org_key`) | personne : aucun appareil ne la relit ; l'administrateur en voit 4 caractères |
| Les règles : niveau le plus haut, demandes par jour, clé personnelle permise, fournisseurs admis | le serveur (`app_settings.ia_rules`) | tous les comptes (elles bornent leur écran) |
| **La consigne de l'établissement** : un texte libre écrit par l'administrateur, 2 000 caractères par usage | le serveur, puis **le fournisseur d'IA**, à la fin de chaque demande de l'usage | tous les comptes, en lecture |
| Par compte et par jour : le nombre de demandes servies par la clé de l'établissement, et leurs tokens | le serveur (`ai_usage`, 7 jours) | l'administrateur de l'application, **en totaux tous comptes confondus**, avec le nombre de comptes du jour — jamais un nom ni un identifiant |

**Ce que l'écran ne montre pas, mais que la base contient.** Les nombres ci-dessus sont tenus par compte : seul
l'écran n'en rend que la somme. Qui administre la base peut lire la table. Elle ne contient ni demande, ni réponse,
ni usage, ni titre d'élément.

**Durées.** La clé et les règles : jusqu'à ce que l'administrateur les retire. Les nombres : 7 jours.

**Une bibliothèque peut être fermée à l'IA (v5.192).** Son administrateur éteint « L'IA peut lire cette
bibliothèque » : l'application ne construit alors plus aucune demande à une IA pour ses éléments, par aucune voie,
pour aucun de ses membres ; une demande déclare la bibliothèque de son élément (un identifiant) et le serveur
refuse celles d'une bibliothèque fermée. C'est une règle d'usage tenue par l'application et redite par le serveur,
pas une mesure technique contre l'extraction : un membre peut toujours copier un texte qu'il a le droit de lire.

### 3.10 Veille app fermée (v5.190) — ce que le serveur garde et ce qu'il envoie seul

Facultatif à deux titres : il faut que la tâche soit installée sur le serveur (`supabase/veille-cron.sql`), et que
le compte choisisse un palier (Veille et IA › Réglages détaillés › App fermée, ou un niveau « Normal » ou
« Soutenu »). Sinon rien de ce paragraphe n'existe. Jamais depuis un appareil temporaire, jamais sans compte, et
**jamais tant que la veille n'est pas activée** (v6.5, § 3.4) : sans activation, l'app n'écrit aucune demande préparée.

| Ce qui part | De | Vers | Quand |
|---|---|---|---|
| La demande préparée : pour chaque élément suivi (40 au plus) son identifiant, sa date de validation et ses deux requêtes PubMed (des termes de veille, des mots de son titre, des abréviations de revues) | l'appareil | le serveur (`veille_jobs.plan`) | à l'ouverture de l'app, quand elle a changé |
| Pour un palier qui lit seulement : la demande à l'IA de chaque élément (consigne, règles, **texte de l'élément**, 24 000 caractères au plus), le fournisseur et le modèle affichés, les plafonds choisis, et les numéros des parutions déjà traitées (lues, écartées, confrontées, ou lues par une IA) | l'appareil | le serveur | idem |
| Les deux requêtes de chaque élément | **le serveur, sans appareil ouvert** | PubMed (NCBI, États-Unis) | une fois par semaine |
| Pour un palier qui lit : la demande de l'app, la parution et son résumé | **le serveur, sans appareil ouvert** | le fournisseur d'IA du compte, avec sa clé | pour chaque parution nouvelle du type choisi, dans la limite des lectures d'office du jour |
| Le résultat : numéros, titres, revues, dates et types des parutions ; la réponse brute de l'IA et le résumé de PubMed | le serveur | les appareils du compte | à l'ouverture |

**Ce que le serveur conserve**, par compte, tant que le réglage est allumé : la demande préparée (donc, pour un
palier qui lit, **le texte des éléments suivis — une seconde fois**, à côté de la synchronisation ordinaire), les
numéros des parutions qu'il a lues (400 au plus), le dernier résultat et **les réponses de l'IA** (40 au plus). Il
n'en tire rien : pas de statistique, pas de rapprochement entre comptes. Ses journaux ne portent ni requête, ni
titre, ni réponse.

**Durées.** La ligne est supprimée quand le compte choisit « Ne rien faire », met la veille en pause ou supprime son
compte. La tâche cesse de servir un compte qu'aucun appareil n'a ouvert depuis 60 jours, ou qui n'est plus approuvé
(la ligne reste alors, inerte, jusqu'à l'un des trois cas précédents).

**Bornes.** Une lecture faite par le serveur compte comme une lecture d'office du compte (§ 3.7) : même plafond par
jour, même plafond de demandes, refus avant tout fournisseur au-delà. Une erreur arrête la série jusqu'à la semaine
suivante.

### 3.12 Annotations des documents PDF (v6.58, notes et réponses v6.59, images, tampons et signature v6.60) et des images d'un protocole (v6.72) — ce qui sort de l'appareil

Seulement avec un compte. Sans compte, les annotations restent sur l'appareil (lot 1, v6.57, A1487) : rien de ce qui
suit ne part. Chaque annotation est, au choix de celui qui la pose, **pour moi** ou **pour la bibliothèque** (A1492) ;
un document de Perso n'a pas ce choix (tout y est « pour moi »), et **un lecteur n'annote que pour lui** (décision de
l'auteur, 20/12/2026) — à une exception, prévue par la même décision : **il répond aux notes de la bibliothèque**
(v6.59, A1497).

**Les images d'un protocole (v6.72, A1563)** s'annotent comme un PDF, et tout ce paragraphe vaut pour elles : même table,
mêmes lignes, mêmes destinataires, mêmes durées. L'identifiant envoyé est alors celui de l'**image**, la page vaut toujours 0,
et il n'y a ni empreinte de fichier, ni passage de texte recopié. L'image elle-même n'est ni réécrite ni renvoyée.

| Ce qui part | Vers | Contenu |
|---|---|---|
| Une annotation | le serveur de l'application (`pdf_annotations`), une ligne par annotation | son identifiant, celui du document PDF ou de l'image du protocole, la bibliothèque (vide pour « moi »), sa nature (surlignage, soulignement, texte barré, trait, marqueur, texte, forme — rectangle, ellipse, ligne, flèche —, note, réponse à une note), la page, les coordonnées dans la page, la couleur, l'épaisseur, la date de création ; pour les outils « Texte » et « Note », et pour une réponse, **le texte tapé** (2 000 caractères au plus) ; pour une réponse, l'identifiant de la note à laquelle elle répond ; pour un surlignage, un soulignement ou un texte barré, **le passage du document** qu'il couvre (1 200 caractères au plus, recopié du PDF, pour la liste des annotations) ; pour une **image** (v6.60, A1499), l'image elle-même, réduite sur l'appareil (1 200 pixels de côté au plus, 180 Ko au plus) ; pour un **tampon**, son mot, pris dans une liste fermée (« Vu », « À revoir », « Validé le ‹date› ») ; pour une **signature** posée dans la page, son tracé (une annotation « trait » comme une autre) ; l'**empreinte du fichier** sur lequel l'annotation a été posée (identifiant calculé par pdf.js d'après le PDF, pour reconnaître un document remplacé — A1501) ; une ligne pèse 256 Ko au plus |
| Qui l'a posée | idem | l'identifiant du compte (colonne `owner`, posée par le serveur) et, pour une annotation « pour la bibliothèque », l'**adresse e-mail** du compte qui l'a créée (colonne `author`, posée par le serveur à la création, jamais par l'appareil — elle ne change plus ensuite) |

**Ce qui ne part pas** : le document lui-même (il suit déjà la synchronisation ordinaire des documents, § 3), l'histoire
des gestes (annuler, rétablir — elle reste sur l'appareil où les gestes ont été faits), le choix « Pour moi / Pour la
bibliothèque » retenu pour un document, le réglage du doigt et du stylet ; **la signature dessinée** elle-même, gardée sur l'appareil où on l'a tracée (effacée avec les données de l'espace) : seule une signature POSÉE dans un document part, comme annotation, selon la portée choisie ; un passage **sélectionné** puis copié (« Copier » de la bulle, v6.60, A1500) reste dans le presse-papiers de l'appareil.
**Quand ça part (v6.61, A1504).** Au passage de synchronisation ordinaire (ouverture de l'application, retour au
premier plan, après une modification) et, **tant qu'un document est ouvert à l'écran**, quelques secondes après un geste
fait dessus ; les annotations de ce document sont alors aussi **relevées** à l'ouverture puis toutes les 45 secondes,
application au premier plan seulement. Depuis la v6.72.1 (A1566), la ligne porte l'heure de son **envoi** (la date de création
de l'annotation reste dans son contenu), et chaque appareil relit une fois par semaine toutes les annotations auxquelles il a
droit. Ce sont les mêmes lignes, aux mêmes destinataires, sur le même serveur : seule la
fréquence change. Aucune connexion n'est tenue ouverte, rien n'est relevé quand l'application est en arrière-plan, et
l'application ne tire de ces relèves aucun renseignement sur qui lit quoi (le serveur ne garde pas trace des lectures).
**Qui les lit.** « Pour moi » : le compte seul, sur ses appareils. « Pour la bibliothèque » : les membres de la
bibliothèque du document (lecteurs compris), qui voient « de ‹ce qui précède l'arobase› » sur l'annotation d'un autre.
**Qui les écrit.** « Pour la bibliothèque » : les éditeurs et administrateurs de la bibliothèque, et **tout membre, lecteur compris, pour répondre à une note de la bibliothèque** (une réponse n'est pas un dessin : le serveur n'accepte d'un lecteur qu'une réponse, à une note existante du même document — A1497) ; chacun modifie et
supprime les siennes, l'administrateur de la bibliothèque peut supprimer celles des autres (jamais les modifier). Un
appareil connecté temporairement suit la règle « créer, modifier » de la connexion temporaire (§ 3.3).
**Durée.** « Pour moi » : jusqu'à sa suppression, ou celle du compte (« Supprimer mon compte » les efface).
« Pour la bibliothèque » : tant que la bibliothèque existe ; une annotation supprimée reste sur le serveur comme une
**marque** (identifiant, page, date, sans le dessin ni le texte) pour que les autres appareils l'apprennent ; la
suppression de la bibliothèque efface tout. Un compte supprimé ne retire pas les annotations qu'il a posées pour une
bibliothèque (elles appartiennent à l'équipe) : elles gardent l'adresse écrite comme auteur.
**Ce que cela dit d'une personne** : ce qu'elle a souligné ou noté dans un document de son métier, et quand ; une signature posée pour la bibliothèque montre son tracé aux membres (un geste volontaire : la barre dit à qui va ce qu'on pose) ; une image posée, comme tout contenu, ne porte aucune donnée de patient ; dans le fil d'une note de la bibliothèque, ce qu'elle a répondu à un collègue, et quand (un fil est une conversation d'équipe sur un document : les membres voient qui a écrit chaque message). Le texte
d'une annotation est un **texte libre** : comme pour le suivi, il porte sur le document, jamais sur un patient ; on
n'annote jamais pendant une session (règle 11), et l'application n'en tire rien (ni compte, ni comparaison entre
personnes).

### 3.13 « Reprendre » (v6.66, v6.69) — ce qui est gardé, et ce qui reste sur l'appareil

Pour ramener à une lecture laissée au milieu, l'application garde (`ac-repr`, par espace) quatre
entrées au plus : l'identifiant du protocole ou du document, l'endroit (numéro de ligne et titre de la section, ou numéro de
page), la date et l'heure, et une empreinte du texte qui dit s'il a changé. Aucun extrait. Une entrée est écartée après sept
jours, ou quand on la retire ; l'ensemble est effacé avec l'espace. **Avec un compte, ces entrées le suivent sur
ses autres appareils (v6.69, § 3.8)** ; sans compte, elles ne quittent pas l'appareil. Elles ne sont montrées à aucun autre compte, à
aucune bibliothèque ni à l'administrateur, et rien n'est écrit sur un appareil connecté temporairement ni pendant une session.

**Les textes commencés (v6.67).** Restent aussi **sur l'appareil seulement**, jusqu'à ce que l'utilisateur les envoie, les abandonne ou
efface l'espace (une exception : la mise à jour en cours d'un protocole publié suit le compte, § 3.14) : les aides et protocoles sans titre (avec leurs images et leurs documents), sans limite de durée ; le texte d'une
note ou d'une tâche de suivi, ou d'une réponse dans un document, commencé et non envoyé (`ac-eb`, vingt au plus) ; la liste des
brouillons écrits sur cet appareil, avec l'heure (`ac-bro`, vingt au plus, aucun texte). Rien de cela n'est envoyé au serveur. Sur un
appareil connecté temporairement, ces deux dernières ne sont pas écrites. La consigne « aucune information sur un patient » de la
fenêtre de note vaut dès la frappe.

**La séance d'« Apprendre » (v6.68).** Reste aussi **sur l'appareil seulement** (`ac-appr-run`, une seule) : l'identifiant de l'élément, les
exercices (ou les questions et le cas fictif écrits par une IA), les réponses données, la réponse en cours de frappe et l'heure. Elle est
effacée quand la séance se termine ou qu'on l'abandonne, écartée après sept jours, et n'est pas écrite sur un appareil connecté
temporairement.

### 3.14 L'atelier : d'où vient chaque ligne d'un protocole (v6.76, A1584-A1588)

Quand une ligne est prise dans un PDF joint, le protocole garde, dans **sa propre ligne** et aux mêmes droits : l'identifiant du document et
l'empreinte du fichier, la page et la place du passage, le **texte d'origine** (600 caractères au plus), le nom du document et la date. Un
membre de la bibliothèque qui reçoit le protocole les reçoit, comme il reçoit le document lui-même. Elles partent avec un export du protocole, et disparaissent avec lui. Aucune ne dit
**qui** a pris le passage. Elles ne sont **jamais** transmises dans une session partagée (le serveur les retire aussi, § 3.1).

**Le travail en cours (v6.77, A1589).** Pour chaque protocole retravaillé, l'application garde (`ac-atl`, effacé avec l'espace) le document
ouvert, la page, la ligne et l'heure ; et, pour un protocole publié, le texte de la mise à jour pas encore terminée. **Avec un compte, cela le
suit sur ses autres appareils** (table `atelier`, une ligne par protocole, 1 Mo au plus), avec les images et documents joints pendant ce
travail, rangés dans son espace Perso. Lisible par ce compte seul : ni la bibliothèque, ni ses administrateurs ne le voient avant « Terminer ».
« Terminer » ou l'abandon efface le texte du serveur ; il n'en reste que la date, 60 jours, puis rien ; la suppression du compte efface tout.
Sans compte, ou sur un appareil connecté temporairement, rien n'est envoyé.

**Le tableau de travail (A1590)**, document de préparation joint à un protocole, n'est pas envoyé aux lecteurs d'une bibliothèque, ni ses
annotations. Ce qui y est écrit ou dessiné suit les règles d'une annotation (§ 3.12) : « pour la bibliothèque » (ses éditeurs) ou « pour moi ». Une
photo posée dessus est réduite sur l'appareil, sans ses métadonnées. Il ne part ni dans une copie du protocole, ni dans un export.

Statut (§ 2) : l'application recopie un passage que l'utilisateur a choisi et dit d'où il vient. Elle ne lit pas le document à sa place, ne
propose aucune valeur et ne dit jamais qu'une ligne est juste.

### 3.15 L'app native et l'Apple Watch appairée (lot natif 12, A2021) — ce qui passe de l'iPhone à la montre

L'app native pour iPhone envoie à **l'Apple Watch appairée à cet iPhone**, et à elle seule, par WatchConnectivity (le lien chiffré
du système entre la montre et son iPhone ; **aucun serveur de l'application**) : pour chaque session en cours qui n'est pas un
exercice, l'aide telle qu'elle s'affiche **sans ses images ni ses documents**, et l'état de la session (bloc courant, étapes
cochées, réponses, minuteurs, compteurs, heures des repères). **Aucun texte libre** : le libellé donné à la main à un repère et le
texte d'un repère libre sont retirés avant l'envoi, comme les textes archivés des étapes. La montre garde la dernière copie reçue
jusqu'à la suivante ; elle n'en fait rien d'autre que l'afficher. En retour, la montre n'envoie à l'iPhone que des gestes (cocher,
continuer, répondre, lancer ou arrêter un minuteur, faire repartir ou arrêter un cycle, compter, ouvrir une complication ou en revenir,
noter l'heure), sans texte. Ce n'est pas un partage avec une autre personne :
la montre est celle de l'utilisateur, appairée à son iPhone.

### 3.16 Lectures de l'IA, révision et textes « À traiter » synchronisés (A2220-A2222) — ce qui sort de l'appareil

Décidé par l'auteur le 02/01/2027. **Effectif seulement quand le serveur a été mis à jour ET que l'application de l'appareil sait
le faire** ; jusque-là, ces trois contenus restent sur l'appareil. Seulement avec un compte ; jamais depuis un appareil
connecté temporairement ; jamais pendant une session.

| Ce qui part | Vers | Contenu |
|---|---|---|
| Les lectures de parutions par l'IA | le serveur de l'application (`user_state`, clé `lec`) | les 40 plus récentes : la parution (numéro, titre, revue et date), l'identifiant de l'aide ou du protocole comparé, l'heure, si elle a été demandée ou faite d'office, et le résultat : type d'étude, points qui confirment, nuancent ou contredisent, avec les phrases citées **du texte de l'élément** et du résumé ou de l'article (320 caractères au plus chacune). Jamais l'article ni son PDF |
| La révision | idem (clé `appr`) | le dernier résultat de chaque exercice (identifiant de l'élément et de l'exercice, réussi, en partie ou manqué, heure) ; les 30 dernières séances (élément, heure, nombre d'exercices, nombre de réussis) ; les réglages ; les éléments écartés des propositions ; les derniers cas joués, leurs sujets ; les chapitres choisis ; et, pour la semaine en cours, le **texte des cas cliniques fictifs** écrits par l'IA et leur correction. Jamais les réponses tapées par l'utilisateur, ni la séance interrompue (§ 3.13) |
| Les textes « À traiter » | idem (table `ia_textes`), une ligne par texte, 12 en attente par appareil, 40 au plus par compte | l'aide ou le protocole écrit par l'IA et sa relecture ; la consigne et les réponses de l'utilisateur aux questions de l'IA ; et le **texte des sources** : celui du protocole choisi, ou celui lu sur l'appareil dans les PDF ajoutés (120 000 caractères au plus). Jamais les PDF ni les images |

**Qui les lit.** Le compte lui-même, sur ses appareils. Aucune fonction ne les montre à un autre compte, à une bibliothèque ou à un
administrateur de l'application, et aucune ne les additionne. La personne qui administre la base de données peut, techniquement,
lire ce qu'elle contient, comme pour les aides et les protocoles personnels.
**Durée.** Les lectures et la révision : tant que le compte existe, dans la limite des nombres ci-dessus. Un texte « À traiter » :
jusqu'à ce qu'il soit repris dans une aide ou un protocole, ou jeté ; son contenu est alors effacé du serveur, et il ne reste que
son identifiant et une date, 60 jours au plus (effacés à l'arrivée d'un texte suivant). La suppression du compte efface tout.
**Ce que cela dit d'une personne.** Ce qu'elle sait et ce qu'elle manque : c'est la donnée la plus personnelle que l'application
range sur le serveur. Elle sert à lui reproposer ce qu'elle a manqué, et à rien d'autre. **Elle ne doit servir ni à évaluer un
professionnel, ni à suivre une équipe** ; l'établissement qui héberge l'instance le dit à ses utilisateurs.
**Un contenu d'autrui.** Le texte des sources peut être celui d'un article ou d'un document de service : il est désormais conservé,
pour le seul usage du compte, le temps que le texte écrit soit repris ou jeté. Comme pour les PDF joints, c'est à l'utilisateur
d'avoir le droit de s'en servir.
**Aucune donnée de patient** : les mêmes rappels qu'aujourd'hui accompagnent la consigne et les réponses, qui sont des textes libres.

**Sur la fiche de registre (§ 3).** Aux catégories de données : « résultats de révision, textes écrits par une IA et textes sources
en attente ». Aux durées : celles ci-dessus. Destinataires et sous-traitants : inchangés (Supabase héberge).

## 4. Modèle — conditions d'utilisation

> Modèle court à adapter et faire valider (référent qualité / juridique).

**4.1 Objet.** L'application « Aides cognitives » met à disposition des professionnels de santé un
outil de consultation et de rédaction d'**aides cognitives** (checklists, arbres décisionnels)
avec minuteurs et compteurs, utilisable hors ligne.

**4.2 Nature de l'outil — responsabilité du contenu.** L'application est un **support** : elle
n'apporte aucune recommandation médicale propre. Le contenu des fiches est **rédigé, vérifié et
validé par les utilisateurs eux-mêmes**. Chaque utilisateur reste **seul responsable** de
l'exactitude, de la mise à jour et de l'usage des fiches. L'outil ne remplace ni le jugement
clinique, ni les recommandations et protocoles en vigueur.

**4.3 Absence de données patient.** L'application ne doit **jamais** servir à saisir ou stocker
des données de patients. Les fiches sont des aides génériques. Les minuteurs et compteurs sont des
outils de chronométrage sans lien avec un patient identifié.

**4.4 Comptes et données personnelles.** La création d'un compte (facultative, pour la
synchronisation) nécessite une adresse e-mail professionnelle. Le traitement des données est décrit
dans la fiche de registre RGPD de l'établissement (§ 3). L'utilisateur peut supprimer son compte à
tout moment depuis l'application.

**4.5 Bibliothèques partagées.** Le contenu ajouté à une bibliothèque partagée constitue un
**contenu d'équipe** : il reste accessible aux membres même après le départ d'un contributeur. Les
rôles (lecteur, éditeur, admin) déterminent les droits ; le statut « brouillon » masque une fiche
non validée aux lecteurs, et le serveur ne la leur envoie pas (ni ses fichiers, A796).

**4.5 bis Partage de session en direct.** L'utilisateur qui ouvre un partage **décide de faire
sortir de son appareil** l'état de la session en cours (cases cochées, minuteurs, position,
horodatages) vers les participants qu'il admet. Il en reste **responsable** : c'est lui, ou son
établissement, que l'information de l'article 13 désigne aux invités. Le partage est **transitoire**
— il expire, puis le relais est purgé (§ 3.1) ; il ne donne accès **ni à la bibliothèque, ni aux
autres sessions, ni aux documents** de l'hôte. **Aucune information permettant d'identifier un
patient ne doit être inscrite**, ni dans la fiche, ni dans le journal d'actions. Ce que chaque
participant a relevé demeure dans les comptes rendus déjà constitués : un enregistrement de soin ne
s'efface pas rétroactivement.

**4.6 Disponibilité et limites.** L'application fonctionne hors ligne (les données sont d'abord
stockées sur l'appareil). La synchronisation dépend de services tiers (hébergeur, Supabase, Brevo)
et peut être temporairement indisponible sans que l'usage local en soit affecté.

**4.7 Sécurité.** L'accès aux données est protégé côté serveur (isolation par politiques de
sécurité). L'utilisateur s'engage à protéger l'accès à son compte et à son appareil.

**4.8 Évolutions.** Ces conditions peuvent être mises à jour ; la version en vigueur est celle
publiée avec l'application. Contact : [référent / e-mail].

---

## 5. Annexe — calcul de doses pédiatriques (proposition écartée)

> **Statut : NON développé, volontairement.** Cette annexe décrit une piste d'implémentation pour
> mémoire. Avant toute réalisation, relire le § 2 : un calcul de dose à partir de données d'un
> patient ferait très probablement basculer l'application dans la catégorie **dispositif médical**
> (MDR 2017/745), avec les obligations correspondantes (classification, marquage CE, système de
> management de la qualité, matériovigilance). C'est un choix stratégique, pas seulement technique.

### Besoin
En pédiatrie / SMUR, la source d'erreur la plus fréquente est le calcul de dose au poids, sous
stress. Un outil qui, à partir d'un poids, afficherait les doses/volumes des médicaments d'une
fiche aurait une forte valeur clinique.

### Esquisse fonctionnelle (si un jour assumé réglementairement)
- **Modèle de données** : ajouter à un bloc/étape un champ optionnel `dose` :
  `{ drug, mgPerKg, maxMg, concentration_mgPerMl, round }`. Rétrocompatible (facultatif, géré dans
  `migrate()` comme les autres champs 3.x).
- **Saisie** : un unique champ « Poids (kg) » dans le bandeau du mode crise (jamais d'autre donnée
  patient ; pas de nom, pas d'âge stocké — le poids reste en mémoire de session, non persisté).
- **Rendu** : à côté de l'étape, « Adrénaline 0,15 mg (1,5 mL à 0,1 mg/mL) » calculé et **arrondi
  à un palier sûr**, avec plafond (`maxMg`) et affichage de la formule (traçabilité, détrompage).
- **Sécurité clinique** (indispensable si réalisé) :
  - bornes de poids plausibles, refus hors bornes ;
  - double affichage dose **et** volume, jamais l'un sans l'autre ;
  - arrondis explicites et paliers ; mention « vérifier » systématique ;
  - aucune administration « automatique » : l'outil propose, l'humain vérifie et décide.

### Alternative NON réglementée (piste préférable à court terme)
Plutôt qu'un calcul individualisé, fournir des **tables de doses pré-calculées par tranches de
poids** que l'utilisateur rédige lui-même dans une fiche (texte/tableau). L'app reste un simple
support d'affichage → **hors périmètre dispositif médical**. Moins ergonomique qu'un calcul
dynamique, mais sans bascule réglementaire. C'est l'option compatible avec le positionnement actuel.

### Décision
Fonctionnalité **écartée** pour préserver le statut non-DM de l'application. À réévaluer seulement
si l'établissement décide d'assumer le parcours dispositif médical.
