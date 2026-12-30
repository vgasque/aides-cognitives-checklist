# Recopie les polices de la PWA (vendor/fonts, woff2) en TrueType STATIQUES pour l'app native, aux noms que SwiftUI
# retrouve. pip install fonttools brotli.
# ⚠ Les woff2 de la PWA portent des noms inutilisables par `Font.custom` : la Manrope variable se nomme
# « Manrope ExtraLight » (son instance par défaut, 200) et la Plex 600 « IBM Plex Mono SemiBold » — `Font.custom("Manrope")`
# ne trouvait rien et tout s'affichait en police de secours (essai sur iPhone, 27/12/2026). On écrit donc une instance
# statique par graisse employée, famille et nom PostScript posés à la main ; Theme.swift appelle les noms PostScript.
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
import os, glob
racine = os.path.join(os.path.dirname(__file__), '..', '..')
src, dst = os.path.join(racine, 'vendor/fonts'), os.path.join(racine, 'natif/App/Apple/Polices')
for f in glob.glob(os.path.join(dst, '*.ttf')): os.remove(f)

def nommer(t, famille, style, ps):
    n = t['name']
    for nid in list({r.nameID for r in n.names}):
        if nid in (1, 2, 3, 4, 6, 16, 17) or nid >= 256: n.removeNames(nameID=nid)
    for nid, v in ((1, famille), (2, style), (3, ps), (4, f'{famille} {style}'), (6, ps)):
        n.setName(v, nid, 3, 1, 0x409); n.setName(v, nid, 1, 0, 0)

GR = {400: 'Regular', 500: 'Medium', 600: 'SemiBold', 700: 'Bold', 800: 'ExtraBold'}
for w, s in GR.items():
    t = instancer.instantiateVariableFont(TTFont(os.path.join(src, 'manrope-latin-var.woff2')), {'wght': w})
    t.flavor = None; t['OS/2'].usWeightClass = w
    nommer(t, 'Manrope', s, f'Manrope-{s}'); t.save(os.path.join(dst, f'Manrope-{s}.ttf')); print(f'Manrope-{s}')
for a, w, fam, s, ps in (('ibm-plex-mono-latin-600.woff2', 600, 'IBM Plex Mono', 'SemiBold', 'IBMPlexMono-SemiBold'),
                         ('ibm-plex-mono-latin-700.woff2', 700, 'IBM Plex Mono', 'Bold', 'IBMPlexMono-Bold'),
                         ('source-serif-4-latin-600.woff2', 600, 'Source Serif 4', 'SemiBold', 'SourceSerif4-SemiBold')):
    t = TTFont(os.path.join(src, a))
    if 'fvar' in t: t = instancer.instantiateVariableFont(t, {'wght': w})
    t.flavor = None; t['OS/2'].usWeightClass = w
    nommer(t, fam, s, ps); t.save(os.path.join(dst, ps + '.ttf')); print(ps)
