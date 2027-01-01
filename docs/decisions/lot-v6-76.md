# Lot v6.76 — L'atelier : écrire un protocole à côté de son PDF

**Origine.** Demande de l'auteur (01/01/2027), conception validée sur maquettes pour les deux applications. Ce lot est le deuxième : le
premier (A1583) gardait le format sans rien montrer. Ordre décidé ensuite : surlignages et valeurs, tableau blanc, écran « Sources » et
aides, scans et tableaux.

## A1584 — La ligne se suit, le texte ne porte aucune marque
Une ligne sourcée se retrouve par son texte et sa section (`srcLoc`), et se suit pendant qu'on écrit en comparant l'avant et l'après
(`srcSuivre`) : hors de la zone changée rien ne bouge ; dans la zone, une ligne déplacée se retrouve à l'identique, une ligne retouchée
à sa place ou par ressemblance (`srcSim`, paires de lettres communes). Deux lignes recollées réunissent leurs sources.
- **Une ligne perdue garde son entrée tant que l'éditeur est ouvert** : ↶, couper puis coller la retrouvent. `srcPurge` la retire à la sortie.
- **Réécrire une ligne en entier n'efface pas sa source** : la comparaison part du texte à l'ouverture du bloc (`_srcBase`), pas de la
  touche d'avant. « Effacer, puis retaper » la perdait.
- Les règles et leurs exemples sont communs avec l'app native (`docs/formats/sources-lignes.md`, sections `retrouver` et `suivre`).

## A1585 — Le PDF à côté du protocole
- **Où.** À partir de 900 px de mise en page, le PDF tient la moitié gauche (`atl-pane`, `html.atl-w`) et l'éditeur l'autre ; en dessous, il
  est en plein écran et une carte en bas (`.atl-bas`) dit où arrive le prochain passage et ramène au protocole. C'est la visionneuse
  existante, avec ses annotations, pas une seconde.
- **Le volet n'est pas une fenêtre** : ni voile, ni verrou du défilement, ni piège de focus (`_openModals` l'écarte).
- **Les paliers suivent la demi-largeur** (`syncZoomWidth`) : l'éditeur se dessine comme sur un écran étroit, sans règle de plus.
- **On y entre** par le menu ⋯ (« Écrire à côté du PDF »), la carte des documents, ou « Partir d'un PDF… » d'un contenu vide.
- **Au téléphone, les commandes d'abord** : sous 360 px de mise en page le titre quitte la barre (il est dans la page), ⋯ reste à l'écran.
- **Jamais pendant une session** (règle 11), jamais sur un élément qu'on ne peut pas modifier.

## A1586 — Le travail est gardé à part jusqu'à « Terminer »
Un protocole **publié** ne change pas pendant qu'on le retravaille : la mise à jour est un brouillon gardé (A1544), la lecture montre
toujours la version publiée et dit « Une mise à jour est en cours, gardée à part. Reprendre ». « Terminer » enregistre, garde la version
d'avant dans « Versions », et demande seulement si le protocole a changé entre-temps (`v.b`, empreinte du contenu au départ).
- **Un brouillon**, lui, s'enregistre au fil de l'eau comme avant : il n'y a rien à protéger.
- **Ce qui est retenu** (`ac-atl`, par protocole, sur l'appareil) : le document, la page, la ligne, et si le travail est gardé à part.
- **Limite, dite à l'auteur** : la mise à jour en cours reste sur l'appareil où on l'a commencée, comme tout brouillon (A1553). La clé
  `atelier` de `user_state` est prête sur le serveur pour la faire suivre ; rien ne l'écrit encore.

## A1587 — Du passage à la ligne, et de la ligne au passage
- **Une sélection dans le PDF** propose « Titre · Texte · Puce · Attention » : le passage arrive sous la ligne courante, retours et césures
  du PDF effacés (`atlTexte`), plusieurs puces restent plusieurs puces (`atlPuces`).
- **Une ligne touchée d'abord** ajoute « Remplacer la ligne » et « Compléter » : c'est ce qui met à jour un protocole existant.
- **Le texte pris se modifie librement.** La ligne garde sa source : sa pastille dit « p. 1 · reformulée », et son infobulle donne le texte d'origine.
- **« p. 1 » au bout de la ligne** ramène au passage ; un crochet dans la marge du PDF marque ce qui est déjà pris et mène à la ligne.
  Ces marques ne sont que dans l'éditeur : ni en lecture, ni en session, ni dans un export imprimé.
- **Une réponse d'IA n'apporte aucune source** (`srcSans`, porte « avec une IA ») : elle affirmerait une origine que personne n'a regardée.
- **Ce que ça ne dit pas** : ni que la ligne est juste, ni combien de lignes sont sourcées (ligne d'A900).

## A1588 — Un appareil ancien n'efface pas les sources (serveur à rejouer)
Une version d'avant la v6.75.1 enregistre l'élément entier sans `lines` ni `src`. Règle convenue avec le projet natif, tenue par le serveur
(`src_garde`, sur `protocols` et `cognitive_aids`, UPDATE seulement) :
- clé **absente** ou `null` : « je ne sais pas » — l'ancienne valeur est remise, la date avance d'une milliseconde pour que l'appareil relise ;
- liste **vide** : « retirées exprès » — la clé est rangée absente ;
- élément **vidé** (suppression définitive) : rien ne revient.
- **Pourquoi pas sur INSERT** : un envoi groupé passe d'abord par les déclencheurs d'INSERT ; y retirer la liste vide la ferait prendre
  ensuite pour une clé absente.
- **Une relecture, une fois par appareil** (`_srcRelire`, `ac-src-relu`) : un protocole reçu par une version ancienne a la même date des deux
  côtés, donc n'est jamais re-tiré. Seules les lignes qui portent des sources sont demandées. Les aides suivront au lot qui écrit `src`.
- **`share_open` retire `src`** des étapes, blocs, minuteurs et compteurs : la règle 15 ne tient plus au seul client.

**Formes refusées.** Un protocole publié modifié au fil de la prise de notes ; un second lecteur de PDF ; une pastille de source en lecture.

**Reste ouvert.** « Travail » à la place de « Suivi » (décidé, pas dans ce lot) ; le travail en cours d'un appareil à l'autre ; un PDF scanné
n'a pas de texte à sélectionner (lot 5) ; un tableau du PDF arrive en texte (lot 5).

**Témoins.** `tests.html`, groupes « A1583 » et « A1584 » ; `audit-doctrine`, section « A1584-A1588 » (deux largeurs) ; `supabase/rls-tests.sql`
§ 14.11 et § 31, joués sur un PostgreSQL 16 local. **Non vérifié** : un iPhone et un iPad réels (sélection de texte au doigt).
