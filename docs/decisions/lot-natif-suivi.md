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
