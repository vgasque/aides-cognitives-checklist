# Lot v6.83 — Prendre une zone d'une page : PDF scannés, schémas, tableaux

Suite de l'atelier (A1584). Un scan n'a pas de texte à sélectionner ; un schéma ou un tableau pris en texte se perd. Serveur : rien à rejouer.

## A1599 — Une zone devient une image du protocole
Bouton « Zone » (`#pdfZone`) dans la barre du document, seulement dans l'atelier d'un protocole, jamais sur le tableau de travail ni pendant
qu'on annote. On trace un cadre (souris, doigt, stylet), ou « Page entière ». Échap ou « Annuler » quitte la zone, pas le document.
- **« En image »** : la zone est redessinée depuis le PDF (`zoneCanvas`, 1 600 px au plus avant la réduction commune), sans les annotations ;
  elle passe par la porte de toutes les images (`pImgAdmit` : nombre, poids, compression proposée). Légende de départ : « document, page n ».
- **La source** est celle d'un passage : document, page, place (`zoneSrc`), et le texte sous le cadre s'il y en a.
- Elle se pose après la ligne choisie, comme un passage (`atlPoseBloc`, `atlMet`) ; une ligne vide est gardée de chaque côté.

## A1600 — Une zone devient un tableau
« En tableau » ne paraît que si la page a du texte et qu'au moins deux colonnes et deux lignes s'y voient (`zoneTable`, pure).
- Les mots proches font une case, les cases qui se recouvrent d'une ligne à l'autre font une colonne.
- **Deux valeurs ne se retrouvent jamais bout à bout** : une suite de case reste à la ligne dans sa case. Une ligne sans première case et
  éloignée reste une ligne à elle : rien n'est deviné.
- Chaque ligne garde sa source. Le message demande de relire chaque case : les colonnes sont déduites de la mise en page.

## A1601 — Regarder n'est pas écrire (rectifie A1589)
Ouvrir un bloc recalcule la place des sources (`h`, `n` d'une ligne). L'enregistrement automatique y voyait un texte écrit : l'appareil qui
regardait passait devant celui qui avait vraiment écrit, dont le texte partait dans « Versions ». Publié avec la v6.77.0. `atlEcrit` compare le texte
et les sources, sans leur place. Trouvé par l'audit complet, où il n'échouait que sous charge.

**Formes refusées.** Lire les caractères d'un scan dans l'app web : il faudrait une bibliothèque de plus (règle 13) ou un serveur, et une dose mal
lue ne se voit pas. Sur iOS, le système sait le faire ; c'est à décider côté natif.

**Limites.** Protocoles seulement, pas les aides. Pendant qu'on trace, le doigt ne fait plus défiler la page : on s'y place avant. Les cellules
fusionnées et les textes tournés ne sont pas reconnus.

**Ordre de travail.** Le § 2 a été complété avec le code et avant la publication, pas avant la première ligne de code.

**Témoins.** `tests.html`, groupe de l'atelier ; `audit-doctrine`, section « A1599-A1600 » (1 180 et 390 px). **Non vérifié** : un vrai scan
volumineux sur iPhone.
