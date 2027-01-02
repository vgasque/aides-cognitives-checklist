# Xcode Cloud — envoyer l'app sur TestFlight, sous 25 heures par mois

Décision A1530 (`docs/decisions/lot-natif-xcode-cloud.md`). Sources Apple relevées le 26/12/2026.

## Le principe

| Travail | Où | Compté dans les 25 h ? |
|---|---|---|
| Compiler, archiver sans signer, tester le noyau, à **chaque** modification de `natif/` | GitHub Actions (`.github/workflows/natif.yml`, Xcode 27) | **Non** : gratuit, le dépôt est public |
| Signer et envoyer sur TestFlight, **quand on le décide** | Xcode Cloud | Oui |

Une modification de la PWA ne lance ni l'un ni l'autre.

## Comment Apple compte

- 25 heures de calcul par mois sont comprises dans l'Apple Developer Program ; elles ne se reportent pas d'un
  mois à l'autre ([Apple](https://developer.apple.com/xcode-cloud/get-started/)).
- Les temps de **chaque action s'additionnent**, même quand elles tournent en même temps : « 5 tests de 12 minutes
  font une heure ». Un envoi iPhone + Mac, c'est donc deux archives. La Watch est dans l'archive de l'iPhone.
- La durée affichée d'un build n'est pas le temps décompté
  ([Apple](https://developer.apple.com/documentation/xcode/reviewing-xcode-cloud-usage-data)) : seule la page d'usage fait foi.

## Le budget

**Mesuré sur le premier envoi réussi (27/12/2026) : environ 8 minutes** (3 min 30 pour l'archive iPhone, iPad et Watch,
4 min 30 pour l'archive Mac). Ce sont les durées d'action rapportées à GitHub : la page d'usage d'Apple reste à relever.
Le tableau garde exprès l'hypothèse prudente de départ, **30 minutes par envoi** : à 8 minutes, 25 heures en
permettraient environ 180.

| Rythme | Envois par mois | Heures |
|---|---|---|
| **Prévu : 2 par semaine** | 9 | 4 h 30 |
| Semaine chargée, tout le mois : 1 par jour | 30 | 15 h |
| Plafond qu'on se donne | 40 | 20 h |
| Réserve, pour les corrections urgentes | 10 | 5 h |

Si un envoi coûte en réalité une heure, le rythme prévu tient encore (9 h) ; le plafond passe à 20 envois.

- **À 15 h consommées** : un envoi par semaine jusqu'à la fin du mois.
- **À 20 h** : plus d'envoi, sauf correction urgente.
- Le réglage qu'Xcode propose d'office (un build à **chaque** modification de `main` et à chaque demande de fusion) est à
  retirer : `main` a reçu 50 modifications en un mois, presque toutes pour la PWA, soit 25 h à lui seul.

Où lire l'usage : App Store Connect › Utilisateurs et accès › Xcode Cloud, ou l'app **Apple Developer** sur iPhone › Compte
› Xcode Cloud.

## Mise en route (une seule fois, sur le Mac)

Il faut : un abonnement Apple Developer Program actif, Xcode 27, être administrateur du dépôt GitHub.

1. **Identifiants.** Sur [developer.apple.com › Identifiers](https://developer.apple.com/account/resources/identifiers/list),
   créer trois App ID explicites (type *App*) :

   | App ID | Pour | À cocher |
   |---|---|---|
   | `fr.aidescognitives.app` | l'app iPhone, iPad et Mac | **Time Sensitive Notifications** : les alarmes passent un mode Concentration ; **App Groups** → `group.fr.aidescognitives.app` (le widget « Accès direct ») ; **Associated Domains** : le lien d'une session partagée ouvre l'app (A2122) — préalable à la build qui le porte |
   | `fr.aidescognitives.app.watchkitapp` | l'app de la montre | rien |
   | `fr.aidescognitives.app.activite` | l'activité en direct et le widget « Accès direct » | **App Groups** → `group.fr.aidescognitives.app` |

   Apple demande de déclarer celui de la montre à la main, sinon le build peut échouer ; l'extension suit la même règle par
   prudence. L'activité en direct ne demande pas de capacité : elle se déclare dans l'app (`NSSupportsLiveActivities`) et
   rien ne lui est envoyé par un serveur. Une case oubliée se coche après coup, sur la page de l'App ID. Le groupe d'apps `group.fr.aidescognitives.app` se crée une
   fois (*Identifiers › App Groups*) puis se coche sur les deux App ID ; c'est un PRÉALABLE à la prochaine build signée : déclaré dans les droits de l'app et de l'extension,
   un groupe absent du profil fait échouer la signature de toute l'archive (alarmes comprises).
2. **Équipe.** Fait : l'identifiant d'équipe est dans `DEVELOPMENT_TEAM` de `project.yml`, rien à choisir dans Xcode. Il n'est
   pas secret : il est lisible dans toute app signée.
3. **Xcode.** Ouvrir `natif/AidesCognitives.xcodeproj`, puis *Integrate › Create Workflow*, choisir **AidesCognitives**.
4. **Avant de valider**, cliquer *Edit Workflow* et régler comme ci-dessous.
5. Autoriser l'accès au dépôt GitHub, puis laisser Xcode créer la fiche de l'app dans App Store Connect.
6. Lancer un premier build à la main, sur la branche qui contient `natif/`.
7. Dans App Store Connect › TestFlight, créer un groupe de testeurs **internes** et s'y ajouter.

### Le seul workflow

| Réglage | Valeur |
|---|---|
| Nom | `TestFlight` |
| Start Conditions | **Supprimer** « Branch Changes » et « Pull Request Changes ». Ajouter **Tag Changes** › *Custom Tags* › commençant par `natif-`, et **Manual Start** |
| Environment | Xcode 27 (version publiée), **Clean décoché** : sans cache, un build est nettement plus long |
| Actions | **Archive** iOS et **Archive** macOS, schéma `AidesCognitives`, *TestFlight (Internal Testing Only)* |
| À ne pas ajouter | Test, Analyze, Build : GitHub le fait déjà |
| Post-Actions | *TestFlight Internal Testing* vers le groupe interne, pour iOS et pour macOS |

Les étiquettes `vX.Y.Z` de la PWA ne commencent pas par `natif-` : elles ne déclenchent rien.

## Envoyer une version

1. Vérifier que « App native » est vert sur GitHub pour ce commit.
2. Poser l'étiquette : `git tag natif-0.1.0-1 && git push origin natif-0.1.0-1` (version, puis numéro d'envoi). Ou, depuis
   App Store Connect › Xcode Cloud, *Start Build*.
3. Xcode Cloud numérote seul les builds. `MARKETING_VERSION` (`project.yml`) change à chaque version annoncée.

## Les adresses du site (`SITE_DOMAINES`)

Le dépôt est public : aucune adresse n'y est écrite. Elles se règlent, et se changent, dans App Store Connect › l'app ›
Xcode Cloud › Manage Workflows › `TestFlight` › **Environment** › *Environment Variables* : nom `SITE_DOMAINES`, valeur
`premiere.fr, seconde.fr` (sans `https://`), case **Secret** cochée : Apple la masque dans ses journaux. La première est celle des
liens envoyés. `ci_scripts/ci_post_clone.sh` les inscrit avant la signature ; la valeur compte à partir de la build suivante.
**Associated Domains** doit être coché sur l'App ID avant. GitHub Actions n'essaie le script qu'avec des adresses inventées.

## Pourquoi pas de projet généré sur Xcode Cloud

Apple exige un projet Xcode **présent en permanence** dans le dépôt et prévient qu'un projet généré pendant le build peut
faire échouer la configuration et les builds
([Apple](https://developer.apple.com/documentation/xcode/setting-up-your-project-to-use-xcode-cloud)). Le `.xcodeproj` reste
donc committé, et XcodeGen ne tourne jamais sur Xcode Cloud. Après toute modification de `project.yml` ou tout fichier ajouté :
`xcodegen generate`, puis committer. GitHub signale un oubli (« Projet Xcode à jour »).

## Jouer la série en parallèle (préparé, pas activé)

La série entière, sans rien retirer, prend 104 min sur iPhone et 128 min sur iPad Pro 11 (Mac du 01/01/2027, hors
compilation). `natif/outils/quarts.py` la range en quatre plans de même durée, `Plans/Quart1` à `Quart4` ; GitHub vérifie à
chaque modification que chaque essai est dans un quart et un seul. Sur Xcode Cloud, une action de test compile une fois puis
joue ses appareils en même temps, et les durées de chaque appareil s'additionnent dans les 25 heures : quatre actions, chacune
sur iPhone et iPad, donnent huit lots. Le schéma `Mesure` (cinq essais de
sûreté, environ 3 minutes par appareil) sert d'abord à relever ce qu'Apple ne publie pas : le nombre d'appareils joués en même
temps, l'attente et les heures décomptées. Déjà relevé : quatre actions ont tourné ensemble le 27/12/2026. Aucune action de test ne s'ajoute sans l'accord de l'auteur.

Appris en le lançant (02/01/2027) :
- Un processus neuf part sur « Modifications de branche » : chaque envoi de code, sur n'importe quelle branche, le lance et
  consomme des heures. Le mettre en **démarrage manuel** avant de l'enregistrer.
- App Store Connect ne propose que les schémas qu'il connaît déjà : `Mesure`, ajouté sur une branche, n'y était pas.
- Les appareils de test n'ont pas le dépôt. Les tests du noyau qui lisent un fichier voisin (`vecteurs-*.json`) y échouent
  donc, sans défaut de l'app ; les essais d'écran, eux, n'en lisent aucun.

## Voir l'app sans Mac : les captures

`natif/Captures/` parcourt l'app dans le simulateur (iPhone et iPad, clair et sombre) et prend une image par écran.
Le travail GitHub « App native · captures » se lance quand on pose l'étiquette « version prête » sur la PR, comme les essais ; les images sortent en
artefact. Il ne passe jamais par Xcode Cloud et ne coûte rien sur les 25 heures.

## Prouver que les commandes marchent : l'essai

`natif/Essais/` touche les commandes dans le simulateur (iPhone et iPad) et constate leur effet à l'écran ; il échoue quand
l'une manque, est cachée ou ne fait rien, et quand une règle de sûreté du mode crise n'est pas tenue. Les captures, elles,
montrent l'app et ne prouvent rien. `natif/outils/commandes.py` signale une commande du code que l'essai a oubliée.
Un build TestFlight se lance après un essai vert. N'est pas couvert : le son, la montre, le Mac.
