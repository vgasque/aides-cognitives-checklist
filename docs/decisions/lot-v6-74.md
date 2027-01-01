# Lot v6.74 — Suivi et Apprendre : cinq ajouts, les mêmes que dans l'app native

**Origine.** Maquettes de Suivi, Veille et Apprendre pour l'app native (01/01/2027). Cinq choses y étaient et manquaient ici ; l'auteur
les garde et les veut des deux côtés. Rien à rejouer sur le serveur, rien ne change dans le modèle.

## A1578 — « ＋ Tâche » dans « À faire »
Il fallait ouvrir une aide ou un protocole pour y poser une tâche. Le bouton est en tête de la page (`suiviPlusHtml`, `[data-suplus]` :
dans la rangée collée au téléphone, au bout du titre en large). On choisit l'élément dans le menu de tout choix d'élément (A626,
`suiviChoixOpts`, partagé avec « À fusionner avec… »), puis la feuille de la tâche s'ouvre, la même que depuis l'élément. Sans aucun
élément, pas de bouton.

## A1579 — « Revalider » sur la rangée, en large (amende A698)
Une validation échue n'avait qu'un chemin : ouvrir, modifier, trouver la date. En large, la rangée porte « Revalider »
(`suiviRevalider`, `[data-sureval]`). **Le geste demande confirmation** et dit qu'il suppose une relecture : l'application n'en sait
rien. Il ne change que `validatedAt`, au mois courant ; l'état d'avant va dans « Versions précédentes » (A1005). L'élément est relu
après la question, une synchro ayant pu passer. Seulement ce qu'on peut modifier ; sur un appareil temporaire, la règle « créer,
modifier » s'applique (A692). Au téléphone (`zw700`), pas de bouton : il prendrait la place du titre, et la rangée ouvre l'élément.

## A1580 — « Rien à faire » propose une suite
Sous le message, la révision de la semaine et la veille (`suiviVideHtml`, `[data-suivers]`) — la veille seulement si elle a quelque chose
à lire ou si elle est éteinte. Chaque rangée mène à son onglet, aucune ne lance rien.

## A1581 — « Apprendre » dit quoi revoir, et montre les dernières séances
- **« À revoir »** : les éléments dont un point a été manqué, ou su en partie, à la dernière réponse (`apprARevoir`), trois au plus, le
  plus récent d'abord. Un exercice que le texte n'a plus ne compte pas ; un élément écarté (A891) non plus. La rangée lance la révision
  **du texte** quelle que soit la façon retenue (`apprStartTexte(e, true)`) : une question écrite par l'IA ne revient pas (A878), les
  points manqués si. La façon retenue n'est pas changée.
- **« Mes séances »** : les trois dernières sur la page, « Tout voir · n » au-delà ; la rangée « Mes séances » s'en va.
