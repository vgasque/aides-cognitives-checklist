# L'app native : Suivi, Apprendre, Veille et l'IA de la PWA (lot 10, 01/01/2027)

Demande de l'auteur : travailler « Apprendre / Veille / Suivi » pour la prochaine build, en harmonie avec la PWA, avec son
IA par API ; l'IA locale du téléphone est gardée pour plus tard. Dessin : les maquettes acceptées (iPhone, iPad, Mac).
Cinq ajouts y sont nés et sont partis aussi dans la PWA (v6.74.0, A1578-A1581) : mêmes mots, même contenu.

## A2200 — « À faire » : tout ce que la PWA y fait

- **Moi · Équipe · Tout** en tête, seulement quand une bibliothèque partagée existe ; **« Regrouper par élément »** en pied.
- **Les notes s'écrivent** (elles n'étaient que lues). Au pied d'une aide et d'un protocole, le bloc « Suivi » de la PWA :
  ＋ Note, ＋ Tâche, les tâches, celles d'un autre élément qui le visent (A624), les faites repliées, les notes. Sans rien à
  suivre, une ligne. L'auteur d'une tâche ou d'une note neuve est écrit, comme dans la PWA.
- **« Revalider » sur la rangée**, sur iPad et sur le Mac : même question et même règle que la PWA (A1579), l'état d'avant reste
  dans « Versions précédentes ». Au téléphone, on ouvre l'élément pour le relire.
- **Les collections qui ressemblent à une liste de travail** se convertissent en tâches. Écart voulu : une collection dont
  chaque élément a déjà sa tâche n'est plus proposée (la PWA la propose toujours, sans effet).
- Aucun format nouveau : les mêmes lignes `aid_followups`, la même synchro.
- **Pas encore** : les notes repliées pendant une session (`su-crise` de la PWA).
- Noyau : `SuiviPage.swift` (`Suivi.Qui`, `parElement`, `conversion`, `revalider`, `liees`, `notes`), testé.

## A2201 — « Apprendre », sans IA

- **Le même moteur que la PWA**, porté ligne à ligne et comparé (`natif/outils/vecteurs-apprendre.mjs`) : mêmes exercices, mêmes
  identifiants, même tirage, même sujet de la semaine, même comparaison à la lettre, jamais de conversion ni de calcul (§ 2).
- **« Suivi » a deux onglets**, À faire et Apprendre ; Veille viendra avec son lot. « Rien à faire » propose la révision de la
  semaine (A1580).
- **La page** : Reprendre, Cette semaine, À revoir, un autre élément, Mes séances (A1581). En large, deux colonnes.
- **La séance** : la question en titre, une action au pied. Remettre dans l'ordre est une vraie liste à poignées, qui se fait aussi
  avec VoiceOver (« Monter », « Descendre »). Après « Vérifier », chaque étape déplacée dit « △ vous : n° 3 ».
- **« Arrêter » interrompt**, chaque geste est gardé ; la séance se reprend depuis « Apprendre » ou l'accueil (A1552).
- **Rien pendant une session** (règle 11) : ni page, ni reprise. **Rien ne quitte l'appareil** : `apprendre.json`, hors synchro,
  comme la PWA.
- **Pas encore** : les cas cliniques et les questions écrites par l'IA (avec l'IA par API) ; « Voir sur la Page » sous une
  correction (« Ouvrir l'aide » y mène).
