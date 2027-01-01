# Lot v6.85 — le bandeau de session : une échéance reste visible hors de la session

Trouvé en comparant l'app web aux maquettes iOS validées par l'auteur, qui a choisi « Oui, par étapes » pour un dessin commun aux deux apps.
Serveur : rien à rejouer. Modèle : rien ne change.

## A1620 — Hors de son écran, une session garde une ligne au bas de la page (A1605-A1619 non attribués)
**Mesuré sur la v6.83.0** (Anaphylaxie, minuteur de réévaluation, 390 × 844) : échu pendant qu'on est sur l'accueil, le minuteur sonnait, sa
banderole restait 10 s, puis plus rien à l'écran ne le disait. Sur « Moi » ou un protocole, rien ne disait même qu'une session tournait.

- **Où** (`#sessBand`, `sessBandModel`) : partout hors de la session, éditeurs compris. Jamais dans la session, où la capsule porte déjà l'alarme
  (règle 11), sauf un document ouvert par-dessus, qui la cache (`bandPdf`).
- **Ce qu'il dit** : le nom de l'aide et la prochaine échéance (« Réévaluer dans 03:12 ») ; sans minuteur, « Session en cours » et sa durée ;
  « · 1 autre session » quand il y en a deux.
- **Échu** : la même ligne passe à l'ambre, le geste en premier, « △ Échu depuis 00:40 », et y reste jusqu'à **« Vu »**. « Vu » est celui de la
  session (`t.ack`) : rien ne se relance, le minuteur reste échu. Rien ne bouge à l'échéance, la ligne était déjà là.
- **Un cycle qui repart seul** n'a pas d'état échu : son annonce est retenue (`_bandAnn`) jusqu'à « Vu » ou au retour dans la session.
- **600 ms sourd** à l'apparition et au passage à l'ambre (`BAND_SOURD`) : un doigt déjà parti n'acquitte ni n'ouvre rien.
- **Sa place** est mesurée (`sessBandPose`) : au-dessus des onglets, de « Démarrer », d'« Ajouter », de la sélection ou des outils d'un document,
  centré sur la page et non sur la colonne. La page réserve 72 px à sa fin. Clavier ouvert, il s'efface. Il ne s'imprime pas.

**Inchangé** : le son, la banderole de 10 s, la notification en arrière-plan (A1295), la carte « En cours » de l'accueil.

**Accord avec l'app native** : `BandeauSession` (A2040), mêmes mots, même ambre, même « Vu ».

**Limites.** Clavier ouvert, seuls le son et la banderole préviennent. Une fenêtre modale autre qu'un document passe au-dessus du bandeau.
À 320 px et 130 %, l'anneau est retiré et la ligne du bas se coupe ; le geste et « Vu » restent entiers.

**Témoins.** `audit-doctrine`, section « A1620 » (390 et 1 194 px ; accueil, autre aide, document ouvert, cycle). **Non vérifié** : un vrai iPhone.
