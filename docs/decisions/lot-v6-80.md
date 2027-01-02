# Lot v6.80 — D'où vient chaque ligne

Suite de l'atelier. Demande de l'auteur : « on pourrait également avoir un suivi d'où vient chaque ligne du protocole ». Planche validée :
« Sources ». § 2 de la conformité complété avant le code. Serveur : rien à rejouer.

## A1594 — Les sources, en lecture, à la demande
Menu ⋯ d'un protocole › « Sources ». Chaque ligne dit alors d'où elle vient : « p. 1 », « p. 1 · reformulée », « tableau », ou « sans source ».
- **Cachées tant qu'on ne les demande pas**, oubliées en changeant de protocole (`_srcLu`, en mémoire), jamais pendant une session, jamais
  imprimées.
- **Toucher une page** montre le passage d'origine et ouvre le PDF à cet endroit. En lecture, rien ne se détache (`srcMenu(…, lu)`).
- **« Toutes les sources »** : les documents, du plus cité au moins cité, et le nombre de lignes sans source, « à relier ou à laisser ainsi ».
- **Des mots, pas une note** : ni pourcentage, ni couleur d'alerte. Une ligne sans source n'est pas une faute.
- **Un lecteur** voit les pages des documents ; un tableau de travail y est dit « Tableau de travail des éditeurs » (A1590).

## A1595 — Relier un protocole déjà écrit
« Relier les lignes à leur document… » (menu ⋯ de l'éditeur, ou « Toutes les sources ») lit les PDF joints et propose les lignes qui s'y lisent
mot pour mot. L'auteur coche, confirme ; le texte ne change pas ; ↶ retire tout d'un coup.
- **Mot pour mot, aux détails d'écriture près** (`pdfPli`) : accents, majuscules, ponctuation, retours à la ligne. La décimale, %, /, <, >, ≤, ≥, ±
  comptent : « 1,5 » n'est pas « 15 », « 5 mg » n'est ni dans « 15 mg » ni dans « 5 mg/kg » (`pdfOu`).
- **La place exacte** est gardée (`pdfSource`), comme pour un passage pris à la main. Le texte d'un PDF est lu une fois par séance (`pdfTexte`).
- **Les titres ne sont pas proposés** : « Traitement » se trouve dans tous les documents.

**Formes refusées.** Relier les lignes « proches » : ce serait dire que deux formulations se valent. Relier sans demander.

**Limites.** Un texte présent plusieurs fois renvoie à sa première place. Un PDF scanné n'a pas de texte à lire. 200 pages lues par document.

**Témoins.** `tests.html`, groupe de l'atelier ; `audit-doctrine`, section « A1594-A1595 » (1 180 et 390 px).
