# L'app native — iPhone, iPad, Mac, Apple Watch

Réécriture complète de la PWA en **Swift 6 / SwiftUI**, avec le **design natif d'Apple**
(Liquid Glass, listes, barres et feuilles système), **iOS 27, iPadOS 27, macOS 27 et watchOS 27
au minimum**. Décision de l'auteur, 20/12/2026 : tout porter, de zéro, le plus proprement possible
(A1529, `docs/decisions/lot-natif-0.md`).

## Ce qui ne change pas

- **Le format de données.** L'app native lit et écrit le modèle v4 de la PWA, champ pour champ
  (`AidesKit/Sources/AidesModele`). Les deux clients partagent la même base Supabase, les mêmes
  exports `.json`/`.zip` et le même prompt IA. Un test le fige : les deux aides d'exemple, extraites
  de la PWA, ressortent de l'app native **octet pour octet**.
- **La doctrine.** Les seize règles d'`AGENTS.md` valent ici aussi. En particulier : toute donnée
  entrante passe par `Migration` (règle 5), le mode crise n'est jamais interrompu (règle 11), une
  couleur n'est jamais seule (règle 8), aucun texte libre ne traverse le réseau (règle 15), aucune
  dépendance tierce (règle 13 — pdf.js et jsQR deviennent inutiles : PDFKit et Vision les remplacent).
- **Le périmètre réglementaire.** Le moteur recopie la structure écrite par l'auteur ; il ne calcule
  ni ne recommande rien (`docs/deploiement-et-conformite.md` § 2).

## Ce qui change : le design

La PWA imitait l'iPhone ; l'app native l'est. On ne reproduit pas le dessin web, on prend les
composants du système, qui suivent d'eux-mêmes Dynamic Type, le mode sombre, VoiceOver, le
contraste renforcé et chaque plateforme :

| PWA | Natif |
|---|---|
| Accueil, colonne, onglets maison | `NavigationSplitView` (pile sur iPhone, colonnes sur iPad et Mac), `TabView` |
| Verre « clinique » dessiné en CSS | Liquid Glass (`glassEffect`, `GlassEffectContainer`, `.glass`/`.glassProminent`) |
| Feuilles du bas, menus ⋯ maison | `sheet`, `Menu`, `confirmationDialog`, `contextMenu` |
| Tokens `--crit` `--warn` `--ok` `--act` | Couleurs système `.red` `.orange` `.green` et la teinte de l'app, toujours avec symbole SF et mot |
| Échelle typographique A6 | Styles de texte du système (Dynamic Type) |
| Alarme par le service worker (A1295) | Notifications locales à heure fixe + Live Activity sur l'écran verrouillé et la Dynamic Island |
| pdf.js | PDFKit · jsQR → Vision · WebRTC → Network.framework / MultipeerConnectivity |

## Architecture

```
natif/
  project.yml                 projet Xcode décrit en texte (XcodeGen) → AidesCognitives.xcodeproj
  AidesKit/                   le NOYAU, sans interface — compile aussi sur Linux (tests en CI)
    AidesModele               modèle v4, garde-fous, migration, sérialisation, exemples
    AidesMoteur               la session : parcours, coches, compteurs, minuteurs, journal
  App/
    Commun/                   bibliothèque locale, registres, alarme (iPhone, iPad, Mac, montre)
    Apple/                    l'app iPhone · iPad · Mac (une seule cible multiplateforme)
    Montre/                   l'app Apple Watch
```

Le moteur est un **type valeur sans horloge** : chaque geste reçoit son heure. Il est donc
déterministe, testé à la milliseconde, et identique sur les quatre appareils ; l'interface ne fait
que l'appeler et le peindre.

## Les lots

Chaque lot se termine par une app qui marche, une PR, des tests. L'ordre suit ce qui sert en
premier en urgence vitale.

| Lot | Contenu | État |
|---|---|---|
| **0** | Fondations : noyau (modèle v4, migration, exemples, moteur de session), app iPhone · iPad · Mac et Watch qui ouvrent une aide et la déroulent (étapes, décisions, complications, jalons, minuteurs, compteurs, « RACS » maintenu) | **fait** |
| 1 | Bibliothèque locale complète : catégories, collections, Accès direct, recherche par pertinence (`qScore`), tris et filtres, sélection multiple, corbeille | **fait** (A1531 ; compilée par Xcode 27, pas encore lancée sur un appareil) |
| 2 | Mode crise complet : moment des étapes (`momentOf`, un passage sur N), revue « à tout moment », bande des repères, quai et capsule, Conduite (plein écran, Cartes, Frise), métronome, signal d'avant, sons (`AVAudioEngine`), alarmes en arrière-plan, Live Activity, écran gardé allumé, reprise, compte rendu et son PDF, exercice et exercice guidé | **fait** (A1532 ; compilé et archivé) ; l'exercice guidé au lot 3 |
| 3 | « Tout voir » : Liste, Page imprimable, Schéma (organigramme en couches, `Canvas`), le fil, l'aperçu, le pincer, l'exercice guidé | **fait** (A1533 ; noyau testé contre la PWA, interface pas encore compilée) |
| 4 | Éditeur d'aide : sommaire et sections, étapes au clavier, feuilles de l'étape, du minuteur et du compteur, critères en groupes, glisser-déposer, annuler, versions précédentes | **première passe** (A2001 ; noyau testé contre la PWA, interface pas encore compilée) ; jalons et « Comparer » faits (A2002), minuteur vital (A2003), images d'une aide et leur lecture (A2005), étape recollée, « Régler comme… », relecture et « Essayer » (A2006), compression des images au-delà de 10 Mo (A2008) |
| 5 | Protocoles en lecture : mini-Markdown (parseur porté), images, grilles, tableaux, vidéos (AVKit), PDF (PDFKit) avec sommaire, liens et recherche plein texte ; tableau de plus de 12 colonnes signalé (A1528) | Fait (A2009) : parseur comparé, lecture complète ; reste la liste dans une case, la colonne collée, « Reprendre » |
| 6 | Éditeur de protocole (blocs, Markdown, tableaux, médias, collage Notion/Word) | **première passe** (A2010) : Markdown et aperçu, gestes comparés à la PWA, tableau, médias, relecture, Modifier · Créer · Supprimer ; restent le direct par blocs, le glisser, le collage Word/Notion, les versions |
| 6 bis | Annoter un PDF (v6.57 à v6.64.5 ; A1487-A1505, A1508-A1509, A1512-A1522) : les outils de PencilKit et de PDFKit, mais le calque reste celui de la PWA (`'ann:'+id`, coordonnées de la page, portée « pour moi » ou « pour la bibliothèque », tombes, histoire gardée avec le document, tampons, signature, fils de réponses) et se synchronise par `pdf_annotations` ; rien pendant une session | Première passe faite (A2011) : calque porté et comparé, outils, liste, notes, copie aplatie ; signature, synchro et objets PDF pas encore |
| 7 | Import et export : `.json`, `.zip` avec documents, export Notion (Markdown et HTML), atelier d'import, export avec ou sans fichiers | **fait sauf Notion** (A2007 : aides et protocoles au fichier de la PWA, .zip aux mêmes octets avec PDF et vidéos, atelier) ; restent l'import Notion (lot 6), plusieurs fichiers d'un geste, verser dans un protocole existant |
| 7 bis | « Reprendre » sur l'accueil (PWA v6.66 à v6.69, A1539-A1553) : la lecture d'un protocole ou d'un PDF arrêtée au milieu, les brouillons, la séance interrompue ; puis d'un appareil à l'autre avec le compte (lot 8) | Lectures faites (A2012) : noyau comparé, accueil, protocole, PDF ; brouillons d'aide et de protocole faits (A2020) ; textes commencés (A1545) et séance pas encore |
| 8 | Compte et synchro Supabase (REST, sans SDK tiers) : connexion par code, bibliothèques partagées et rôles, invitations, quotas, fichiers, images, notes, suivi, état personnel (veille comprise, la même sur tous les appareils d'un compte, A1523), annotations des PDF, historique des sessions, réconciliation | **première passe** (A2013, A2016) : connexion par code, synchro des aides et des protocoles, rangement, suivi, « Reprendre », rôles et invitations lus, Moi › Compte, espace par compte ; puis invitations acceptées ou refusées, notes personnelles et annotations des PDF ; puis l’historique des sessions au format de la PWA et sa synchro au choix, la durée de la corbeille, la portée « pour la bibliothèque » des annotations et la relève du PDF ouvert (A2016) |
| 9 | Partage de session : relais en ligne, direct sur le réseau local, par l'écran (QR par Vision), rôles, passation de la main, « Continuer seul » | **première passe** (A2014-A2015) : noyau comparé à la PWA, relais en ligne (horloge du serveur, empreinte du flux, file hors ligne), « Partager la session… » avec code et QR, « Rejoindre une session », la lecture du QR, la passation de la main ; reste le partage sans serveur |
| 11 | Moi, Administration, appareils connectés et poste partagé, connexion temporaire, liens d'application (`#a=` → liens universels) | **en cours** (A2017-A2019, A2022) : les liens d'application par le schéma `aidescognitives://`, Moi › Affichage et alarmes, Administration (comptes, demandes, stockage, qui crée, quotas, corbeille, fichiers sans élément), « Connecter un appareil » et « Connexions temporaires » (A2121) ; lien universel pour les seules sessions partagées (A2122, variable `SITE_DOMAINES` d'Xcode Cloud) |
| 12 | Apple Watch complète : miroir de la session de l'iPhone (WatchConnectivity), minuteurs au poignet, complications et Smart Stack, retours haptiques | Fait (A2021, A2060-A2063) : miroir, gestes, haptique, Smart Stack, quatre pages dont le parcours, activité en direct à boutons ; complications du cadran pas encore (groupe d'apps à déclarer) |
| 13 | Finitions par plateforme : Mac (menus, raccourcis, plusieurs fenêtres), iPad (Stage Manager, clavier, glisser entre apps), Spotlight, Raccourcis (App Intents), widgets | **en cours** (A2023-A2025) : menus et raccourcis du Mac et de l'iPad, grisés en session ; une seule fenêtre (plusieurs écartées tant qu'une session n'appartient pas à une fenêtre) ; Spotlight et Raccourcis (ouvrir une aide), glisser entre apps (le lien en sortie, un export en entrée), widget « Accès direct » (iPhone, iPad) ; reste : widget du Mac |
| 14 | Parité : audit fonctionnalité par fonctionnalité contre la PWA, accessibilité, TestFlight, App Store | |
| 10 | Suivi, Veille (PubMed, HAS, SFMU), « Apprendre », IA branchée et cas cliniques (A2200-A2203), lieu « Travail » (A2204), écrire une aide ou un protocole avec l'IA (A2205), lectures, révision et textes de l'IA synchronisés (A2207). Reste : la veille app fermée. L'IA locale (sur l'appareil) : plus tard, à la demande de l'auteur | écrit, à compiler |

**Le dessin d'iOS (A2037-A2051, A2053-A2055), en cours** : la maquette validée le 30/12 s'intègre par lots. Faits : socle, session et vue
d'ensemble, navigation, accueil, recherche, bibliothèques, entrée d'une aide, Page A4 et
Schéma à zoom, protocole en lecture, éditeur de protocole par blocs, PDF et images annotés, éditeur d’aide, Suivi, Moi, partage, Administration, Créer et importer. Restent : les essais complets et la comparaison aux maquettes.

## Construire

Sur un Mac avec Xcode 27 :

```sh
brew install xcodegen          # une fois
cd natif && xcodegen generate  # régénère AidesCognitives.xcodeproj
open AidesCognitives.xcodeproj
```

Envoyer sur TestFlight, et le budget d'Xcode Cloud : [`XCODE-CLOUD.md`](XCODE-CLOUD.md).

L'identifiant d'équipe est renseigné (`DEVELOPMENT_TEAM` dans `project.yml`) : l'app s'installe sur un appareil.
Le noyau se teste seul, sur Mac ou Linux : `cd natif/AidesKit && swift test`.

Les deux aides d'exemple sont **extraites** de la PWA (`seed()`/`seed2()` passés par `migrate`), pas
recopiées : si elles changent côté web, on régénère `exemples.json`.
