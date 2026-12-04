# Lot v6.12 — Un protocole porte 20 Mo d'images (A1091)

## A1091 — 20 Mo d'images par protocole ; l'aide garde 10 Mo

Demande de l'auteur (04/12/2026) : relever le plafond de 10 Mo, après A1051 (édition) et A1070 (affichage). Ordre
convenu avec lui : l'affichage rapide d'abord, puis le relèvement, testé sur iPhone avant la fusion.

*Amende A759 (le plafond par élément) pour les seuls protocoles ; précise A766 (une ligne ne s'allège que des images
dont le fichier est confirmé) ; amende J27 (borne de lecture de `migrate`). Le modèle ne change pas, aucun champ ne
part : règle 12 non engagée.*

**Ce qui change.**
- **`MAX_IMG_PROTO` = 20 Mo** ; `MAX_IMG_TOTAL` reste à 10 Mo et ne vaut plus que pour l'AIDE. Le plafond d'un élément se
  lit par `imgMax(fem)` / `imgMaxMo(fem)` / `imgMaxDe(e)` (une aide a des `blocks` ; une cible versée `{images}` est un
  protocole). Toutes les surfaces de A759 et A1040 suivent : compteur de la carte (`imgJauge(n, max)`), feuille de
  compression, ajout, collage d'images d'un autre protocole (`pImgAdopt`), atelier d'import, bilan de l'import.
- **Pourquoi pas l'aide.** Elle sert en session, ses galeries et ses images de blocs s'affichent encore par data-URL
  (A1070 n'a converti que le rendu du texte rédigé), et chaque image de bloc est stockée deux fois (A759) : 20 Mo y
  coûteraient deux fois ce qu'ils coûtent à un protocole, là où l'écran doit rester le plus vif.
- **La borne de lecture** (`_imgBudget`, anti-DoS de `migrate` / `migrateProtocol`) passe de 24 à 32 M de caractères :
  20 Mo en data-URL font ≈ 28 M caractères. Elle reste une borne de lecture, pas la limite du produit.
- **`safeImg` sans retour arrière.** Son expression d'un tenant (`[…]{0,6000000}$`) épuisait la pile du moteur vers
  5,2 M caractères (mesuré sous Node : `RangeError`), en deçà de sa propre borne de 6 M. L'en-tête se lit par une
  expression, le corps par la recherche du premier caractère interdit — linéaire. Même borne, même jeu admis.
- **Une ligne trop lourde attend ses fichiers.** Le serveur refuse une ligne de plus de 20 Mo (`*_data_size_chk`). Les
  images partent en fichiers AVANT les lignes (A766), mais si leur envoi échoue (réseau coupé à ce moment), un protocole
  de 20 Mo garderait ses images en ligne et serait refusé. `_pushTable` ne l'envoie pas (`syncLigneTrop`, au-delà de
  `SYNC_LIGNE_MAX` = 19 Mo) : il reste « à envoyer » ici, intact, et l'erreur de synchro le dit (« 1 protocole en
  attente de ses images ») ; il repart allégé au passage suivant, ses fichiers confirmés.
- **Le parc ne recopie plus les images inchangées** (`parkLeger` / `parkPlein`, `PARK_SAME`). Toutes les 2,5 s de
  frappe, le brouillon entier était écrit au store, EN PLUS de l'enregistrement : une image dont la valeur est celle de
  l'élément enregistré y est garée par son nom, et reprise de l'élément à la réouverture, avant `migrate`. Introuvable
  alors (l'élément a changé entre-temps), elle n'est pas inventée : le nom ne passe pas `safeImg`, elle tombe. Un
  élément NEUF (« Reprendre le brouillon en cours ») garde son parc entier — il n'a rien à quoi renvoyer.

**Mesure (Chromium, photos d'≈ 190 Ko, 40 sections, processeur ralenti).**

| | 10 Mo | 20 Mo avant le parc allégé | 20 Mo |
|---|---|---|---|
| Ouvrir en lecture, 1ʳᵉ fois · préparé (×6) | 0,4 à 0,75 · 0,16 à 0,23 s | — | 0,77 à 0,97 · 0,19 à 0,28 s |
| Frappe, médiane (×4 · ×6) | 73 · 91 ms | 86 ms (×4) | 61 · 103 ms |
| Plus longue tâche pendant 20 frappes (×4 · ×6) | 334 · 351 ms | 636 ms (×4) | 428 · 676 ms |
| Tâches longues cumulées, 20 frappes (×4) | 2,2 s | 4,3 s | 1,3 s |

**Ce qui reste.** Chaque enregistrement automatique écrit l'élément entier (structured clone d'IndexedDB) : à 20 Mo,
≈ 0,4 s à ×4 et ≈ 0,7 s à ×6, une fois par pause de frappe. Le retirer, c'est ranger les images hors de l'élément —
le changement de format reporté avec le chargement à la demande (A1070). Et **un appareil resté en v6.11 ou avant** lit
un protocole de plus de ≈ 17 Mo d'images en coupant ce qui dépasse sa borne de 24 M caractères : à mettre à jour avant
d'y ouvrir un tel protocole (dit dans les notes de version).

**Formes écartées.**
- **20 Mo pour l'aide aussi** : voir ci-dessus — la session et le double stockage des images de blocs.
- **Relever la contrainte du serveur** (`data_size_chk`) pour envoyer une ligne lourde quand même : le serveur à rejouer,
  et des lignes de 28 Mo à tirer sur chaque appareil — exactement ce qu'A766 a retiré.
- **Couper les images d'une ligne trop lourde à l'envoi** : une perte silencieuse côté serveur, que l'appareil suivant
  recopierait.
