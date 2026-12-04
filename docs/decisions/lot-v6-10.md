# Lot v6.10 — la source d'un cas libre, au choix (A1050)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

Demande de l'auteur (04/12/2026), sur le cas libre de la v6.9 (A1049) : « Et si tu essayais de trouver des sources
pour les cas libres ? », puis, devant les options : « Option pour sourcé (document choisi, PubMed) et non sourcé ;
sans encombrer l'app ou l'expérience, simplement laisser le choix. »

## A1050 — Un cas libre se lance sans source, sur un document ou sur une recommandation de PubMed (complète A1049)

**Décision.**
- **Un seul choix de plus.** « Un sujet hors de vos aides » (la feuille « Un cas clinique », A952) ouvre « Avec quelle
  source ? » : *Un document* (un PDF de vos bibliothèques, ou joint · chaque ligne vérifiée) ; *Une recommandation de
  PubMed* (récente, lue sur son résumé · chaque ligne vérifiée) ; *Sans source* (correction non sourcée, à vérifier).
  Le choix est retenu (`appr.src`) et la rangée de la feuille le dit (« écrit par votre IA · sur un document »).
  « ‹ » revient à la feuille. Rien d'autre ne change à l'écran.
- **Un document** : la liste des PDF des éléments visibles (`pdfCatalog`), filtrable au-delà de huit, et « Joindre un
  PDF… » en tête (`pickFile`). Le texte est extrait SUR L'APPAREIL (`artPdf`, A1043) ; un PDF absent de l'appareil,
  illisible ou scanné le dit et ne part pas. Le PDF lui-même ne part jamais, seul son texte.
- **PubMed** : une requête FIXE par lieu (`apprPmQuery` : recommandations, consensus, avec résumé, huit ans ;
  « emergency department » aux urgences, « prehospital » et « dispatch » en régulation et en SMUR), quatre-vingts
  numéros, six tirés au hasard hors des vingt derniers joués (`appr.pm`), lus par `efetch` ; le premier dont le
  résumé dépasse 600 caractères (`apprPmParse`) part comme DOCUMENT, avec son titre.
- **Le contrat** (`IA_CONTRAT_SOURCE`) : le cas est tiré du DOCUMENT ; chaque attendu porte `t` (en français, sans
  dose) et `src`, la phrase du document copiée à l'identique ; `{"hors":true}` si le document ne permet aucun cas dans
  ce lieu.
- **Le contrôle** (`iaCas(o, document, 'src')`) : un attendu n'est gardé que si sa phrase est retrouvée à la lettre
  (`iaCite`) ; les autres sont comptés et dits (« 1 ligne de la correction a été écartée : sa phrase n'est pas dans le
  document ») ; moins de deux attendus, pas de cas ; une dose dans l'énoncé ou dans `t` refuse le cas ; la phrase
  recopiée est affichée telle quelle.
- **L'écran** : « Cas libre · écrit par une IA d'après un document · lieu » (ou « d'après PubMed ») ; au-dessus de la
  correction, « Correction écrite par une IA, chaque ligne retrouvée dans le document » (ou « dans le résumé ») ; chaque
  ligne, puis sa phrase entre guillemets ; « Source : » nomme le document (nom, pages) ou la recommandation (PMID,
  titre, revue, année).
- **Le cas de la semaine** d'un lieu non traité (A1049) suit la source retenue si c'est PubMed ; un document ne
  s'impose jamais d'office (il se choisit). Le cas écrit garde ses phrases (`sem.c[l].r`, `.o`).

**Formes écartées.** Une source NOMMÉE par l'IA puis cherchée sur PubMed (prouverait l'existence de la recommandation,
pas ce qu'elle dit) ; un réglage « source par défaut » dans « Veille et IA » (le choix au moment du cas suffit, et se
retient) ; envoyer le PDF lui-même (le texte suffit à vérifier, et ne coûte pas d'images) ; laisser taper une requête
PubMed (un champ libre peut recevoir autre chose qu'un sujet).

**Vérifié.** Tests unitaires (`iaCas` sourcé : phrase retrouvée, écartées comptées, « hors », dose ; `iaPrompt` du
document ; `apprPmQuery` ; `apprPmParse`) ; section « A1048-A1049 » d'`audit-doctrine` : le menu de la source, un
cas sur un document, un cas sur PubMed (réponses simulées), aucune autre requête.
