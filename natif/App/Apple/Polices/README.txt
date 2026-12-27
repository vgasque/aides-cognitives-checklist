Les polices de la PWA, pour l'app native (direction A : « la PWA telle quelle », choisie par l'auteur le 27/12/2026).
Ce sont les fichiers de vendor/fonts/ (sous-ensembles latin + signes cliniques, SIL OFL), décompressés de woff2 en
TrueType (iOS et macOS ne lisent pas le woff2) par fontTools, sans autre changement :
  Manrope-Variable.ttf        ← manrope-latin-var.woff2        (interface, graisses 500 à 800 ; famille « Manrope »)
  IBMPlexMono-SemiBold.ttf    ← ibm-plex-mono-latin-600.woff2  (valeurs : temps, comptes ; famille « IBM Plex Mono »)
  IBMPlexMono-Bold.ttf        ← ibm-plex-mono-latin-700.woff2
  SourceSerif4-SemiBold.ttf   ← source-serif-4-latin-600.woff2 (marque et document ; famille « Source Serif 4 »)
Une mise à jour des polices de la PWA se refait ici : python3 natif/outils/polices.py (même conversion).
Chargées au lancement par Theme.enregistrerPolices() (CTFontManager), sans entrée dans Info.plist.
