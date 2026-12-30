# Lot natif 7 ter — Les brouillons dans « Reprendre » (A2020)

## A2020 — L'aide ou le protocole sans titre gardé, le dernier brouillon sur l'accueil

**Ce qui est décidé** (port d'A1544 et A1546 de la PWA).

1. **Sans titre, rien n'entre dans la bibliothèque, mais rien n'est perdu.** Une aide ou un protocole neuf quitté sans
   titre est gardé sur l'appareil, données entières, un par élément (`brouillons.json`, `EtatBrouillons` dans
   `AidesBibliotheque/Brouillons.swift`). Un brouillon encore vierge (aucun mot, aucune image, aucun document, aucune
   vidéo) n'est pas gardé. Relu, il repasse par la migration (règle 5). AUCUN PLAFOND à l'écriture (relecture du
   79b2611) : jeter le plus ancien perdrait sans le dire un travail enregistré nulle part ailleurs, et la PWA n'en
   plafonne aucun ; seule la lecture borne (500) contre un fichier forgé.
2. **La question du départ change.** « Cette aide n'a pas de titre » propose « Garder en brouillon », « Quitter sans la
   garder » (le brouillon est effacé) et « Lui donner un titre ». Un brouillon rouvert repose la question à la sortie.
3. **Un brouillon titré est dans la bibliothèque** : on retient seulement quand il a été écrit ici (`ecrits`), pour
   que l'accueil montre le dernier qu'on écrivait. Sont comptés les éléments en Brouillon qu'on peut modifier, écrits
   ici ou de Perso.
4. **L'accueil n'en montre qu'un** (A1546) : une rangée de la carte « Reprendre » — ses premiers mots (`broTexte`), ou
   son titre, « Continuer à écrire », la nature et quand. Les autres sont derrière « n autres brouillons », qui ouvre
   leur liste (« Sans titre », puis « Dans la bibliothèque »). La croix tait tout ce qui est antérieur jusqu'à la
   prochaine écriture ; elle ne supprime rien. Rien n'est montré pendant une session.
5. **Rien ne quitte l'appareil** : ni le brouillon gardé, ni la liste des écritures.

**Pas encore (dit ici pour ne pas le croire fait).**

- Les notes, tâches et réponses de PDF commencées (A1545) : le suivi et les fils de l'app native ne gardent pas
  encore le texte d'un champ quitté.
- Les PDF joints à une aide sans titre restent sur le disque tant que le brouillon existe ; l'app native n'a pas
  encore de ménage des fichiers non cités, donc rien ne les efface par erreur.
- L'essai de l'interface (`testQuitterUneAideSansTitre`, étendu) ne tourne que sur un Mac : non joué à l'écriture.

## A2029 — Une tâche commencée est gardée (A1545, dans l'app native)

La feuille d'une tâche garde ce qu'on écrit à chaque changement (`Bibliotheque.garderEbauche`, `ebauches.json`, sur
l'appareil seulement, vingt au plus, relues par un jeu fermé comme `ebSan`). La clé dit l'endroit, comme `ebCle` :
l'élément modifié, ou la tâche neuve de son aide. Rouverte, la feuille dit « Tâche commencée à 6 h 31 » et
« Repartir de zéro » (neuve) ou « Revenir au texte enregistré » (modifiée). **« Annuler » est le seul geste qui jette** ;
tirer la feuille vers le bas, ou l'app quittée, garde. « Ajouter » ou « Enregistrer » la retire.

**Pas encore** : la note de suivi (l'app native n'a pas encore d'éditeur de note de suivi), la réponse commencée dans un
fil de PDF (`_ntEb`), et la ligne des textes commencés dans « Reprendre » (A1546).

**Essais** : `EbauchesTests` (trois), `testUneTacheCommenceeEstGardee` (l'app relancée en pleine frappe).

**Relecture de 813f41b (A2029, rectifié).** Reprendre une ébauche ne prend que les champs du formulaire (type,
« avec quoi », texte, priorité, échéance) ; l'état fait, l'auteur et la date viennent de la tâche actuelle, qu'un autre
appareil a pu cocher entre-temps.
