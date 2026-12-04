# Lot v6.8.1 — Un élément illustré s'édite sans recopier ses images à chaque frappe (A1048)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

Question de l'auteur (04/12/2026) : « Limite des 10 Mo ? Est-ce possible de la relever ? », puis « niveau performance
même sur un iPhone ou Android moins puissant qu'un flagship ? ». Mesure demandée avant tout relèvement (« Oui »), puis
l'accélération de l'éditeur (« Oui »).

## A1048 — Le brouillon se compare et se copie par jetons d'images ; la grammaire d'une image se vérifie une fois

*Précise A759 (le plafond de 10 Mo ne change pas) et K5 (l'enregistrement se dit) ; le comportement ne change pas.*

**Mesure (Chromium, protocole de photos d'≈ 190 Ko, processeur ralenti ×4 et ×6 pour un téléphone moyen).** Le coût
suivait le poids des images, et c'était l'ÉDITEUR qui le payait :

| Images | Ouvrir l'éditeur (ordi · ×4 · ×6) | Une touche, ×4 (médiane) | Tas JS, éditeur ouvert |
|---|---|---|---|
| 10 Mo (53) | 1,1 · 5,1 · 6,9 s | ≈ 2 s | 70 Mo |
| 20 Mo (107) | 2,2 · 9,6 · 14,7 s | 3,8 à 5,1 s | 136 Mo |
| 30 Mo (161) | 3,1 · 14,6 · 24 s | — | 203 à 445 Mo |

**Les causes, au profileur.** (1) `safeImg` parcourait chaque image ENTIÈRE avec son expression à chaque rendu (≈ 250 000
caractères par photo) — premier poste de l'ouverture. (2) Chaque frappe faisait du brouillon une chaîne JSON ENTIÈRE,
images comprises (`edTouch`, garde « rien n'a bougé ») ; chaque pause deux de plus (`edUndoNote`, la publication) ; le filet
de 2,5 s une autre (parc) ; l'anneau ↶ gardait jusqu’à 20 copies entières (`ED_UNDO_MAX`) ; l'ouverture et la publication copiaient
le brouillon par `JSON.parse(JSON.stringify(…))`.

**Ce qui change.**
- **`safeImg` retient ce qui a passé sa grammaire** (`_safeImgOk`, par valeur, vidé au-delà de 1 500) : une chaîne est
  immuable, celle qui a passé l'expression la passera toujours. La défense en profondeur reste entière.
- **`edSig` / `edUnsig`** : la signature d'un brouillon remplace chaque data-URL par un jeton tenu PAR VALEUR (`_edTok`) —
  deux signatures égales sont deux brouillons égaux, à l'octet ; `edUnsig` rend le brouillon, images comprises. Les jetons
  portent un préfixe tiré au hasard (aucun texte saisi ne peut en imiter un) ; un jeton inconnu lève une erreur plutôt
  que de laisser un jeton à la place d'une image. Utilisée pour `draftBase`, `_lastParked`, `_edPubFor`, l'anneau ↶ ↷, le
  filet de 2,5 s, le parc, la garde de `versPoser`, la sortie d'un brouillon neuf.
- **`edSigReset`**, seul point où la table se vide : à l'OUVERTURE d'un brouillon, juste avant sa signature d'ouverture,
  avec l'anneau ↶ (seul autre lecteur des jetons). Un aperçu « Essayer » puis le retour gardent donc des signatures
  comparables.
- **`clonePartage`** : la copie de `JSON.parse(JSON.stringify(x))`, au même résultat, mais les data-URL y sont PARTAGÉES
  (jetons propres à l'appel) — ouverture des éditeurs, parc restauré, « Repartir de la version enregistrée »,
  `edSnapshot`, `versRetenir`.

**Après (mêmes sondes).** Une touche à 20 Mo, ×4 : **≈ 0,1 s** (médiane ; 4 à 5 s avant). Ouvrir l'éditeur : −35 à −45 %
(10 Mo : 0,7 · 2,7 · 3,7 s ; 30 Mo : 1,8 · 6,9 · 10,7 s). Tas JS, éditeur ouvert : 48 Mo à 10 Mo, 126 Mo à 30 Mo.

**Ce qui reste, et pourquoi le plafond ne bouge pas ici.** Les rendus portent toujours les data-URL dans leur HTML (lecture,
aperçu, bloc ouvert) : la lecture d'un protocole de 10 Mo prend encore 1,4 à 2,3 s à ×4-×6, et toute la bibliothèque est
chargée au démarrage. L'enregistrement réécrit l'élément entier sur l'appareil (0,3 s à 10 Mo, ×4). Relever le plafond
(A759) exige en plus : retenir une ligne tant que ses images ne sont pas montées (sinon la ligne de secours dépasse les
20 Mo du serveur au-delà d'≈ 14 Mo), et relever l'anti-DoS de lecture de `migrate` (24 M de caractères, ≈ 18 Mo). À
décider avec l'auteur, après une mesure sur un vrai téléphone.

**Témoins.** `tests.html` A1048 : `clonePartage` égal à la copie JSON ; signature courte, sans les images, réversible ;
même brouillon → même signature, image ou texte changés → autre signature ; un texte qui imite un jeton reste du texte ;
jeton d'avant `edSigReset` refusé ; `safeImg` retenu et toujours refusé ce qui ne passe pas. Vérifié capable d'échouer
(`edSig` ramené à `JSON.stringify` → deux rouges).

*Formes écartées.* Une signature par EMPREINTE échantillonnée (`imgFp`) au lieu de jetons par valeur : moins chère encore,
mais deux images de même longueur et de mêmes octets échantillonnés se confondraient — la garde « rien n'a bougé »
pourrait taire une modification. Une table de jetons jamais vidée : elle retiendrait toutes les images vues dans un
éditeur. Des URL `blob:` dans les rendus : le vrai remède du HTML lourd, mais il touche chaque gabarit qui pose une image
(et ce qui relit `src`) — lot à part.
