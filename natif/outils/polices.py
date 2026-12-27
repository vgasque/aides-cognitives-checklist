# Recopie les polices de la PWA (vendor/fonts, woff2) en TrueType pour l'app native. pip install fonttools brotli.
from fontTools.ttLib import TTFont
import os
racine = os.path.join(os.path.dirname(__file__), '..', '..')
src, dst = os.path.join(racine, 'vendor/fonts'), os.path.join(racine, 'natif/App/Apple/Polices')
for a, b in {'manrope-latin-var.woff2': 'Manrope-Variable.ttf', 'ibm-plex-mono-latin-600.woff2': 'IBMPlexMono-SemiBold.ttf',
             'ibm-plex-mono-latin-700.woff2': 'IBMPlexMono-Bold.ttf', 'source-serif-4-latin-600.woff2': 'SourceSerif4-SemiBold.ttf'}.items():
    f = TTFont(os.path.join(src, a)); f.flavor = None; f.save(os.path.join(dst, b)); print(b)
