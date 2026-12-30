# Lot natif 3.3 — Les écarts relevés sur les captures, corrigés

## A1536 — L'app native rejoint la PWA écran par écran : polices chargées, dessous du bloc, Conduite complète, trois colonnes

**Contexte.** Les captures du nouveau dessin (A1535), posées à côté de la PWA sur les mêmes écrans
(`/mnt/project-files/natif-captures/2026-12-27/3-nouveau-dessin/`), montraient la bonne disposition mais huit
écarts. L'auteur : « Ok oui corrige poursuis ».

**Décision.**

1. **Les polices sont appelées par leur nom PostScript, une instance statique par graisse.** Les woff2 de la PWA
   se nomment « Manrope ExtraLight » (l'instance par défaut de la variable) et « IBM Plex Mono SemiBold » :
   `Font.custom("Manrope")` ne trouvait rien et tout s'affichait en police de secours. `natif/outils/polices.py`
   écrit `Manrope-Regular` à `-ExtraBold` (400 à 800), `IBMPlexMono-SemiBold`/`-Bold`, `SourceSerif4-SemiBold`,
   famille et nom posés à la main ; `Theme.swift` (`enum Police`) choisit le fichier d'après la graisse. Tout texte
   sans police dite hérite de Manrope (racine de l'app).
2. **Le quai dit « Tout voir »** dans le bloc (`allBtnSync`) ; « Bloc n » n'est que le retour vert. **Plus de
   touche « Conduite »** : la PWA l'ouvre par le chevron de la capsule, et le mot ne tenait pas sur iPhone.
3. **La capsule ne défile plus** : quand tout ne tient pas, les compteurs cèdent leur place en partant de la fin
   (`krRang`, A970) ; ce qui sonne passe toujours en tête.
4. **Sous le bloc**, comme `.conf-block.fold-card` : « Ne pas oublier », chaque revue avec son compte (« 0/8 »),
   « À vérifier · diagnostics · repères », le contexte local ; replié d'office. **« Relire à voix haute »** (Do-Verify,
   v4.11.0 de la PWA) dans le pied du bloc : la passe étape par étape, « Constaté ✓ » coche la même clé sans effet
   de lien (A711), « △ Écart » passe sans cocher et ne décoche jamais ; la trace (`verifiees`, `ecarts`) est gardée
   dans la session.
5. **L'écran d'entrée** : une carte ouverte d'office n'est plus un bouton désactivé (SwiftUI grisait sa tête) ;
   la validation s'écrit « 01/2025 » ; « Tout voir » en mots ; « Le tableau ne colle pas ? → n diagnostics
   différentiels » (A930) ouvre la carte des diagnostics.
6. **« Tout voir », la Bibliothèque, Moi, le compte rendu et « Terminer la session ? »** quittent le style d'iOS :
   couleurs du contrat, polices de la PWA, boutons `BoutonPWA` (plein, contour) au lieu du verre ; la fin de session
   au dessin de `#endSessModal` (« CRITIQUE » en mot dans sa boîte, « Poursuivre » en contour, « Terminer » à
   maintenir 1,2 s).
7. **La Conduite complète** : les autres minuteurs, « ＋ Minuteur » (durée au choix) et « ＋ Compteur » (créé à 1)
   ajoutés à la SESSION, jamais à l'aide (`AdHoc`, `Aide.avec(_:)`, `Bibliotheque.aideEnSession`), et les jalons
   avec où l'on en est (`jalonsSuivis` — un compte recopié, aucune déduction, § 2).
8. **Trois colonnes à partir de 1 000 pt de large** (iPad couché, Mac) : le parcours à gauche (la Liste de « Tout
   voir », toucher ouvre l'aperçu), le bloc au centre, la Conduite à droite ; la capsule ne dit alors que la session
   et ce qui sonne.

**Ce qui n'est pas fait ici.** L'écran d'entrée en trois colonnes de la tablette (« Prêts pour la session ») ; la
recherche du téléphone dans un onglet alors que la PWA la met en tête de l'accueil ; Suivi. Ce sont les écrans
suivants.

**Rectificatif (essai sur iPhone, Anaphylaxie).** La capsule qui ne défile plus cachait encore un compteur : la tuile
« Réévaluation après adrénaline », son nom sur une seule ligne, prenait toute la largeur et « Adrénaline IM » partait
sans rien qui le dise. Comme `#cbTimers` : le nom d'une tuile est borné (140 pt pour un minuteur, 110 pour un compteur,
`BorneLargeur`) et passe sur deux lignes ; un compteur qui ne tient pas laisse un « +n » qui n'est jamais sacrifié et
ouvre la Conduite.

**Rectificatif (relecture des essais, trois colonnes).** En trois colonnes la capsule n'a plus de chevron : la tête de
la colonne Conduite porte donc « Plein écran » (seule porte de « Cartes · Frise » et de « Lecture seule », A1204) et le
métronome (A1221). Un compteur ajouté en session se retire depuis sa carte de la Conduite (maintenir son nom), seul
lieu où il est toujours visible.

**Rectificatif (captures iPhone du nouveau dessin).** La capsule garde la session et range le reste dans l'ordre de
`krRang` (1ᵉʳ compteur, 1ᵉʳ minuteur — celui qui tourne d'abord —, 2ᵉ compteur, 2ᵉ minuteur) ; ce qui ne tient pas, minuteur
ou compteur, part dans le « +n » (plus de repli qui défile). Au quai, seule la complication s'étire et passe sur deux
lignes ; « Fin », « Tout voir », « Bloc n » et « Horodater » prennent la largeur de leur mot (A1103). L'entrée d'une aide
a son menu ⋯ (accès direct, collection, catégorie, supprimer — « Modifier » et « Exporter… » avec l'éditeur, lot 4) et
ses critères simples n'ont plus de trait à gauche. « à relire » en bas de casse sur les tuiles. « Tout voir › Liste »
écrit « Critique » et « Vigilance » aux teintes du contrat (`Niveau.teinte`), la montre garde celles du système.

**Rectificatif (captures iPad du nouveau dessin).** Les jalons rendent leur Markdown. La colonne Parcours ne porte que
les noms des blocs et leurs branches (`ListeAide(compacte:)`). La colonne Conduite met un geste par ligne, pleine
largeur (`RangeeGeste(enLigne:)`), et « Plein écran » tient sur une ligne. Un cycle prêt ou en pause a « Démarrer » /
« Relancer » plein sur toute la largeur ; le rond ne sert plus qu'à la pause. En trois colonnes la capsule n'est qu'une
petite carte SESSION, sans le fil (A1206), avec le compte des étapes. L'aperçu d'un bloc prend sa hauteur sur iPad.
L'entrée d'une aide en trois colonnes reste à faire.

**L'entrée d'une aide en trois colonnes (dès 1 000 pt).** Comme la PWA : à gauche le Parcours compact (« Aperçu — se
déroule après le démarrage », un toucher ouvre « Tout voir »), au milieu l'aide sans sa carte Parcours ni ses repères,
à droite « Prêts pour la session » (le chrono de session au démarrage, chaque minuteur à lancer) puis les repères
posologiques (`ColonnePrets`).

**Rectificatif (planches en trois colonnes).** La capsule garde d'abord les minuteurs (le cycle de RCP est vital), puis
les compteurs, dont le nom passe sur deux lignes à 12 pt dans 88 pt. Le bouton du cycle passe sur deux lignes plutôt
que d'être coupé. Dans la colonne de l'iPad, le métronome n'écrit que « ○ 110 » et le journal met « Retirer » en icône.
Le compte rendu écrit « Critique · » au lieu de l'emoji ⚠. Le pied de l'entrée s'aligne sur la colonne du milieu.
L'autorisation des notifications se demande au lancement de l'app, plus au démarrage d'une aide : sa feuille système
tombait par-dessus la session (règle 11).

**Rectificatif (essais iPhone complets).** Une alarme d'une session qui court s'annonce sur tout écran hors du mode
crise (entrée d'une aide, Bibliothèque, Moi, recherche) : une bande en haut de la racine, « △ » et son mot, l'aide, et
« Reprendre » qui rouvre la session (`BandeAlarmes`) — seul l'accueil la disait. Le minuteur prêt borne son nom à 96 pt
pour qu'un compteur garde sa place (A970). L'heure du journal de la colonne tient sur une ligne.
