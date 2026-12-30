Les polices de la PWA, pour l'app native (direction A : « la PWA telle quelle », choisie par l'auteur le 27/12/2026).
Ce sont les fichiers de vendor/fonts/ (sous-ensembles latin + signes cliniques, SIL OFL), convertis de woff2 en
TrueType STATIQUE (iOS et macOS ne lisent pas le woff2) par fontTools : une instance par graisse employée, famille et
nom PostScript posés à la main.
  Manrope-Regular/Medium/SemiBold/Bold/ExtraBold.ttf  ← manrope-latin-var.woff2 (instances wght 400 à 800)
  IBMPlexMono-SemiBold.ttf / IBMPlexMono-Bold.ttf     ← ibm-plex-mono-latin-600 / -700.woff2
  SourceSerif4-SemiBold.ttf                           ← source-serif-4-latin-600.woff2
⚠ Theme.swift appelle les NOMS POSTSCRIPT (enum Police), jamais un nom de famille : les woff2 d'origine se nomment
« Manrope ExtraLight » et « IBM Plex Mono SemiBold », et `Font.custom("Manrope")` ne trouvait rien (essai du 27/12/2026).
Une mise à jour des polices de la PWA se refait ici : python3 natif/outils/polices.py.
Chargées au lancement par Theme.enregistrerPolices() (CTFontManager), sans entrée dans Info.plist.
