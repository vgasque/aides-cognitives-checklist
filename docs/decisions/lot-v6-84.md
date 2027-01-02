# Lot v6.84 — « Travail » à la place de « Suivi », et un Accueil pour la crise et la lecture

Demande de l'auteur : séparer le travail à froid (suivi, écriture, mise à jour) de la crise (sessions, lecture) ; pouvoir débuter depuis un
PDF ou un tableau blanc ; que cela serve aussi à METTRE À JOUR, pas seulement à créer. Sur carte de décision, il a choisi « Des lieux :
Accueil et Travail ». Serveur : rien à rejouer. Modèle : rien ne change.

## A1602 — Le lieu s'appelle « Travail » (amende A985, A986)
La barre du téléphone, la colonne, le titre de la page et le glossaire disent « Travail » (icône : un crayon ; une mallette depuis A1642). Ses trois onglets restent À faire ·
Veille · Apprendre. **« Suivi » ne désigne plus qu'une chose** : les notes et les tâches d'un élément (volet des éditeurs, « ＋ Ajouter au suivi »).
Les noms internes (`suivi…`, `data-navsuivi`, les clés de stockage) ne changent pas : les renommer n'apporterait rien à l'usage et casserait des réglages gardés.

## A1603 — « Commencer », puis « En cours », puis « À faire »
En tête de « À faire » (`travPageHtml`) :
- **Commencer** (`travPortes`, `travGo`) : « Partir d'un PDF », « Partir d'un tableau blanc », « Créer sans source ». Trois cartes en large ; au
  téléphone, un bouton dans la rangée du haut (`[data-travmenu]`), pour que ce qui attend reste en premier.
- **Créer ou mettre à jour** (`travCible`) : après la source, une seule question, avec « Nouveau protocole », « Nouvelle aide », puis tous les
  éléments qu'on peut modifier. Ceux qui ont déjà ce PDF sont groupés sous « Ce PDF y est déjà ».
- **Un PDF** : de l'appareil, ou déjà dans la bibliothèque (le choix d'A846, `pdfPick` avec `source`). Un protocole s'ouvre avec le PDF à côté
  (A1584) ; un protocole publié se travaille à part, comme l'atelier le fait déjà (A1586). Une aide reçoit le PDF dans son éditeur.
- **Un tableau blanc** : protocoles seulement, parce qu'une aide n'a pas de tableau (A1593). Le titre et la liste le disent ; rien n'est promis.
- **En cours** (`travEnCours`) : mises à jour commencées, brouillons, séance d'« Apprendre » interrompue, le plus récent d'abord. Cinq, puis « Tout
  afficher » sur place. Rien pendant une session ni sur un appareil temporaire. Une rangée n'a pas de croix : on abandonne depuis l'éditeur.
- « ＋ Tâche » est au bout de l'intertitre « À faire » (amende A1578).

## A1604 — L'Accueil ne garde que la crise et la lecture (amende A1546, A1552, A713)
- « Reprendre » ne montre plus que des lectures, d'un protocole ou d'un PDF. Brouillons et séances sont dans « Travail › En cours ».
- Plus de « Créer » sur l'Accueil (`crtAccueil`), sauf quand une collection, une catégorie ou une bibliothèque y est ouverte : on crée alors
  dedans (A725). Il reste aux Bibliothèques (A713). Un accueil vide garde ses portes de création (A1576).
- Purgés : `reprAccueil`, `broCourant`, `broTaire`, `broLigne`, `reprVus`, `[data-brol]`, `.rpr-bro`. Un `x` de `ac-bro` écrit avant est ignoré.

**Formes refusées.** Un interrupteur « Crise / Travail » pour toute l'application (un mode de plus à vérifier sous stress) ; réordonner l'Accueil
sans en sortir le travail (auteur, sur carte de décision).

**Accord avec l'app native** : mêmes mots et même ordre. Écart : sur iPhone, tant que l'atelier n'y est pas, « Commencer » ouvre « Créer ».

**Limites.** « Modifier », depuis un protocole ouvert, ne propose pas de source : on passe par son menu ou par « Travail ». Pas de document à côté d'une aide.

**Témoins.** `audit-doctrine`, section « A1602-A1604 » (1 280 et 390 px, un vrai fichier au sélecteur) ; sections A985, A1544-A1546 et A1552 réécrites.
**Non vérifié** : un vrai iPhone.
