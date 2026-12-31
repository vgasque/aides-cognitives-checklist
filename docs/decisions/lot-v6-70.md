# Lot v6.70 — Tout ce qui s'exporte se réimporte

**Origine.** L'auteur, 29/12/2026, après la v6.69.1 (« un élément de plus de 120 Mo s'exporte, mais ne se réimporte pas ») :
« Par contre dommage de ne pas pouvoir remporter » (lu : réimporter). Aucun changement de modèle ni de serveur.

## A1555 — Un élément trop lourd se partage entre plusieurs fichiers, et une archive se lit pièce par pièce
**Pourquoi 120 Mo.** L'import chargeait l'archive entière en mémoire : la borne protégeait l'appareil. Un protocole peut pourtant peser
bien plus (20 vidéos de 30 Mo, 10 PDF de 15 Mo). Relever la borne sans changer la lecture aurait tué l'onglet d'un téléphone.

**Décision.**
- **À l'import, une archive de l'application se lit pièce par pièce** (`zipLire`) : son répertoire, son texte, puis chaque document ou
  vidéo au moment de l'écrire. Une seule pièce en mémoire, 64 Mo au plus. La porte accepte 2 Go (`IMP_FIC_MAX`). Tout est contrôlé
  **avant** la première écriture : une archive endommagée reste refusée d'un bloc.
- **À l'export, aucun fichier ne dépasse plus le plafond de 80 Mo** : un élément plus lourd part avec ce qui tient de ses pièces, les
  autres remplissent les fichiers suivants (`expPlan`, `ou`). Un fichier de plusieurs centaines de Mo aurait échoué à la feuille de
  partage, la panne même d'A1554.
- **Les fichiers d'une même série se complètent** (`serie` dans `donnees.json` : `{id, i, n, ou}` ; `impReunir`), choisis d'un même geste,
  dans n'importe quel ordre. Un fichier d'un autre export ne prête jamais ses pièces (A669). La marque n'est écrite que si un élément est
  partagé ; une version antérieure l'ignore.
- **Un fichier manquant est nommé** (« Il manque le fichier 2 sur 3 »), avant toute écriture : Annuler, ou « Importer sans ». Une suite
  importée seule dit ce qu'elle est.
- **L'avancement se dit** au-delà de 40 Mo : lecture, puis importation.

Amende A1554 (« un élément qui dépasse 120 Mo ne se réimporte pas ») et la borne d'A757 : `MAX_IMPORT_BYTES` (120 Mo) ne vaut plus que
pour ce qui se lit d'un bloc (.json, .md, .html, archive Notion).

**Formes écartées.** Relever la borne seule (mémoire). Un seul fichier par élément, quel que soit son poids (feuille de partage). Ajouter
les suites plus tard, en un second import : hors du même espace les identifiants changent (A669), rien ne les relierait.

**Témoins.** `tests.html`, groupe A1555 ; `audit-doctrine`, section « A1555 » (protocole de 140 Mo exporté, un fichier manquant, une suite
seule, réimport complet, archive unique de 140 Mo).
