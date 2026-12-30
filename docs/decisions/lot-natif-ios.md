# L'app native : « une app iOS, votre méthode de soin » (30/12/2026)

> L'auteur, après un mois d'essais : l'app native « ressemble à un portage amateur ». Choix sur carte : **une app iOS, qui
> garde la méthode de soin de la PWA**. Maquettes manipulables faites et reprises avec l'auteur le 30/12, puis : « OK oui
> parfait on intègre tout ». **Amende A1535 et A1536** (« mêmes écrans, couleurs et polices que la PWA ») : ce qui vient de la
> PWA est le contenu médical, les fonctions, l'ordre des gestes et les décisions ; la forme est celle d'iOS.

## A2037 — Le socle : la police du système, des cartes sans bord, une signature discrète

- **Police du système (SF)** : les trois familles de la PWA ne sont plus embarquées. Échelle d'iOS : 34 (titre d'un lieu), 22,
  20, 17, 15, 13, jamais sous 11 ; trois graisses (400, 600, 700) ; aucune capitale.
- **Couleurs et mesures** de `Theme+Contrat.swift` tenues à la main, plus projetées du contrat de la PWA (`theme-swift.mjs` et
  `polices.py` retirés) : les deux apps n'ont plus à se ressembler au pixel. Les REGISTRES restent (règle 8) : rouge ce qui tue,
  ambre là où l'on se trompe, vert fait, bleu l'action ; toujours un mot ou un signe avec la couleur.
- **Matières** : une carte est blanche, rayon 22, sans bord ni ombre, sur un fond gris ; ce qui flotte est en verre du système.
  Boutons en pilule de 52 pt ; un seul bouton plein par vue ; un bouton qui détruit n'est jamais le bouton plein.
- **La signature** vient du logo (un chronomètre traversé d'une coche) : l'anneau du bandeau de session se vide avec le temps
  qui reste, la coche d'une étape se trace en 240 ms, le compte rendu trace l'anneau puis la coche ; le logo à l'encre à côté du
  titre « Accueil ». Sous « Réduire les animations », rien ne se trace. Pas d'écran de lancement.

## A2038 — L'écran de session : un panneau sous le pouce, et tout le reste à sa place

- **Le panneau du bas** (`PanneauSession`) remplace la capsule du haut et le quai : une seule pièce de verre. Replié : ce que
  compte le temps, le temps en grand, ce qui presse (« Adrénaline : maintenant »), la jauge, puis TROIS touches qui ne bougent
  jamais (complication ou « Retour bloc n » en vert · Horodater · Vue d'ensemble). Tiré ou touché, il devient la Conduite SUR
  PLACE ; un voile le replie, sans jamais cocher ce qu'il recouvre. Le bloc ne réserve que la hauteur repliée.
- **Ce qui mène** (`Meneur`) : une alarme pas encore vue, sinon le cycle, sinon le minuteur qui finit le premier.
- **Les boutons du cycle viennent d'office** à l'échéance, dans les 15 dernières secondes, cycle arrêté ou en pause ; ils restent
  sourds 0,6 s à leur apparition (un doigt allait peut-être cocher une étape). « RACS » se maintient toujours (A1181) : le geste
  qui tire le panneau ne couvre pas ces boutons, un doigt qui bouge n'annule pas le maintien.
- **« Terminer » quitte le bas de l'écran** : menu ⋯ et bout de l'algorithme. **« Bloquer les appuis »** (gants, écran mouillé)
  au menu ⋯, levé en maintenant.
- **« Horodater »** note l'heure d'un toucher ; maintenu, il propose Intubation, Voie veineuse, Arrivée du renfort.
- **Le bloc** : titre hors de la carte (la question d'une décision en grand), une seule carte d'étapes à filets, réponses en
  cartes. Dessous, des rangées qui ouvrent une FEUILLE (« Ne pas oublier », « Causes réversibles 0/8 ») : rien ne se déplie dans
  la page. Une revue déjà ouverte par une étape du bloc n'a pas sa rangée.
- **Toute feuille ouverte en session garde le temps qui mène et « Vu »** à son pied (`BandeTemps`, `FeuilleSession`) ; la vue
  d'ensemble est une feuille, fermée par une croix.
- **iPad** : parcours · bloc · Conduite, sous une tête commune ; « Plein écran » (Cartes, Frise, « Lecture seule » qui retire tous
  les boutons), « Côte à côte » pour revenir. Au téléphone, plus de Conduite en plein écran : c'est le panneau. Couché, la même
  Conduite en colonne à droite.
- **Une alarme** passe en tête, en ambre, avec « Vu ». Les fonctions du noyau n'ont pas changé.

**Formes refusées par l'auteur** : « S'exercer » dans le menu ⋯, en second bouton pleine largeur, ou en lien sous « Démarrer » —
il est en haut à droite de l'aide ; une aide ouverte d'office quand on choisit une collection sur iPad ; les bibliothèques dans
la barre latérale de l'iPad (ce sont les collections).

## A2039 — En session : corriger une heure notée, ajouter un chronomètre, nommer ce qu'on ajoute

Demande de l'auteur (30/12) : pouvoir modifier les heures notées, ajouter des minuteurs et des chronomètres pendant la session.
Les minuteurs et les compteurs ajoutés existaient déjà ; la correction d'une heure (J118 de la PWA) n'avait pas été portée, et
la PWA n'ajoute pas de chronomètre.

- **Toucher une ligne du journal ouvre le repère** (`RepereFeuille`) : « −1, −2, −5 min » d'un toucher (le cas réel est un geste
  noté en retard), l'heure exacte au-dessous, le nom. Une seule porte au lieu de deux. Le journal montre « corrigée » sous une
  heure changée, garde l'heure d'origine (`Evenement.tOrigine`, écrite `origT` comme la PWA) et y revient.
- Autour de minuit, l'heure va au jour le plus proche (A661). **Une heure pas encore passée se refuse** (la PWA l'accepte).
- **Corriger une heure ne bouge aucun minuteur**, comme dans la PWA : le journal se range, « il y a … » suit.
- « Tout le journal · n » : le journal n'en montrait que quatre, un repère plus ancien n'était pas corrigeable.
- **« Ajouter pour cette session »** : Minuteur (la durée ensuite), Chronomètre (il démarre aussitôt, ne sonne jamais), Compteur.
  Maintenir l'un d'eux : « Nommer… », « Retirer ». Le nom reste sur l'appareil (règle 15).
- **Connu** : le chronomètre s'enregistre comme un minuteur de durée nulle ; la PWA, qui n'en connaît pas, affiche une session
  reprise de l'iPhone avec un minuteur de 5 min à sa place. À corriger dans la PWA à sa prochaine version.

Témoins : `chronometreAdHocNeSonnePas`, `heureCorrigee`, `heureAutourDeMinuit` (noyau, sous Linux) ; `testNommerUnRepere`,
`testMinuteurEtCompteurDeSession` (iPhone).
