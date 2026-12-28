# Lot natif 11 — Moi, Administration, appareils, liens d'application

L'app native numérote à part, à partir de A2001 (cf. `lot-natif-0.md`). Ce lot se fait par passes ; ce fichier dit
ce qui est fait, et ce qui ne l'est pas encore.

## A2017 — Les liens d'application, par le schéma de l'app

**La règle.** Les fragments de la PWA (A464, A586, `deepLinkFromHash`) ouvrent l'app native par son schéma
`aidescognitives://` : `#a=<id>` une aide ou un protocole, `#chercher`, `#sessions`, `#creer`, `#acces-direct`,
`#bibliotheques`, `#bibliotheque=<id>` (« perso » pour son Perso), `#collection=<id>`, et `#j=<code>` (rejoindre une
session : la feuille s'ouvre le code déjà saisi, rejoindre reste un geste — le rôle et la notice d'abord). Un lien
copié dans la PWA se lit en changeant son début ; un raccourci de l'app Raccourcis vise l'un ou l'autre. La lecture
(`LienApp.lire`) est celle de la PWA, cas par cas (`LiensTests`) ; ce qui manque ici se dit en une phrase, celle de la
PWA. « Lien direct… » dans le menu ⋯ d'une aide (`copyDirectLink`) ; Moi › « Liens et raccourcis » partage les
adresses de l'app (`APP_LINK_ROWS`), son Perso, ses bibliothèques et ses collections.

**Ce qu'un lien ne fait jamais.** Il n'écrit rien, et il n'est pas suivi pendant qu'un écran de session est ouvert
(règle 11) — l'exercice compris, écart à la PWA qui le suit en exercice : l'app ne distingue pas encore les deux au
moment du lien.

**Pas de lien universel (https).** Il demanderait le domaine de l'installation (fichier `apple-app-site-association`
servi par elle) : chaque établissement a le sien, l'app n'en connaît aucun. Le schéma suffit à Raccourcis et aux liens
copiés ; un lien `https://…#a=` ouvre la PWA.

**Pas encore.** Le poste partagé et le QR d'un poste
(`#lier`, A643 — l'app n'a pas de poste partagé), Administration, appareils connectés, connexion temporaire.
