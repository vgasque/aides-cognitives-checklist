#!/usr/bin/env python3
"""SOUS-ENSEMBLES DES POLICES EMBARQUÉES (v6.48, A1415) — reproductibles, depuis l'amont.

POURQUOI CE SCRIPT. Jusqu'à v6.47, les quatre woff2 de `vendor/fonts/` étaient les fichiers
« latin » servis tels quels par Google Fonts. Ce sous-ensemble ne contient PAS les signes d'un
texte clinique : ≥ ≤ ≠ ≈ → ← μ Δ ‰ ₂ ᵉ ʳ… sortaient d'une police de repli différente selon
l'appareil (Inter, DejaVu, Apple Symbols, une police chinoise…), au milieu du texte qu'ils
qualifient — le « ≥ » d'un seuil, « 1ʳᵉ intention », « 5 μg/kg ». Ce script refait les quatre
fichiers DEPUIS LES FONTES AMONT, avec la plage latine de Google PLUS la plage des signes.

USAGE (aucune dépendance du dépôt ; fontTools + brotli dans un environnement à part) :

    python3 -m venv /tmp/ftv && /tmp/ftv/bin/pip install fonttools brotli
    # sources officielles (SIL OFL 1.1) — voir vendor/fonts/README.txt pour les adresses exactes
    /tmp/ftv/bin/python -I scripts/fonts-subset.py <dossier-des-sources> vendor/fonts

Le dossier des sources contient : `IBMPlexSans[wdth,wght].ttf`, `IBMPlexMono-SemiBold.ttf`,
`IBMPlexMono-Bold.ttf`, `SourceSerif4[opsz,wght].ttf` (dépôt google/fonts, branche main).

CE QU'IL FAIT, PAR FONTE
  1. Source Serif 4 : instance STATIQUE wght 600 · opsz 14 de la fonte variable — c'est le point
     de l'espace dont Google tirait son fichier « 600 » (avances et contours identiques, mesurés
     glyphe à glyphe, aux arrondis près).
  2. Glyphes AJOUTÉS, seulement là où l'amont n'a pas le point de code :
     - « ᵉ » (U+1D49) et « ʳ » (U+02B3) dans IBM Plex Sans et IBM Plex Mono : un COMPOSITE du « e » et
       du « r » de la fonte, à l'échelle et à la hauteur de ses propres chiffres supérieurs
       (« ⁴ » rapporté à « 4 ») — jamais un dessin inventé ; dans Plex Mono la chasse reste 600.
     - Plex Mono : « μ » (U+03BC) pointe le glyphe de « µ » (U+00B5), « Δ » (U+0394) celui de
       « ∆ » (U+2206) : le même dessin sous le point de code qu'on tape.
  3. Sous-ensemble : plage latine de Google + SIGNES (ci-dessous), mêmes fonctionnalités
     OpenType que les fichiers de Google (IBM Plex Sans garde `tnum`), sans hinting, en woff2.

IBM Plex Sans perd sa table HVAR (les avances variables se lisent alors dans gvar — chemin standard
de HarfBuzz et de CoreText) : un glyphe ajouté n'a pas de ligne dans le magasin de variations
d'HVAR, et en reconstruire un pour deux composites coûterait plus que la table elle-même.
"""
import sys, os, copy
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import Glyph, GlyphComponent
from fontTools.ttLib.tables.TupleVariation import TupleVariation
from fontTools.varLib import instancer
from fontTools import subset

# Plage « latin » de Google Fonts (celle des @font-face d'index.html jusqu'à v6.47), plus les points
# que les fichiers de Google portaient en dehors de cette plage (Ă, accents combinants d'un texte NFD).
LATIN = "U+0102,U+0300-0301,U+0303,U+0309,U+0323,U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD"
# Les SIGNES d'un texte clinique (A1415). À reporter À L'IDENTIQUE dans les unicode-range.
SIGNES = "U+02B3,U+0394,U+03B1-03B2,U+03BC,U+1D49,U+2070,U+2074-2079,U+2080-2089,U+2190-2193,U+2206,U+2248,U+2260,U+2264-2265"

def plage(s):
    out = set()
    for p in s.split(','):
        p = p.strip()[2:]
        a, _, b = p.partition('-')
        out.update(range(int(a, 16), int(b or a, 16) + 1))
    return out

def cmaps(f):
    return [t for t in f['cmap'].tables if t.isUnicode()]

def bounds(f, name):
    g = f['glyf'][name]
    g.recalcBounds(f['glyf'])
    return g.yMin, g.yMax

def superieur(f, base, nom, cp, mono=None):
    """« ᵉ » = le « e » de la fonte à l'échelle de SES chiffres supérieurs (⁴ / 4)."""
    cm = f.getBestCmap()
    if cp in cm:
        return
    glyf, hmtx = f['glyf'], f['hmtx']
    d, s = cm[ord('4')], cm[0x2074]
    y0, y1 = bounds(f, d); s0, s1 = bounds(f, s)
    k = (s1 - s0) / (y1 - y0)
    dy = round(s0 - y0 * k)
    adv = hmtx[base][0]
    if mono:
        larg, dx = mono, round((mono - adv * k) / 2)
    else:
        pad = round(f['head'].unitsPerEm * 0.02)
        larg, dx = round(adv * k) + 2 * pad, pad
    c = GlyphComponent()
    c.glyphName, c.x, c.y = base, dx, dy
    c.transform = [[k, 0], [0, k]]
    c.flags = 0x4  # ROUND_XY_TO_GRID
    g = Glyph(); g.numberOfContours = -1; g.components = [c]
    order = f.getGlyphOrder() + [nom]
    f.setGlyphOrder(order)
    glyf.glyphs[nom] = g
    glyf.glyphOrder = order
    g.recalcBounds(glyf)
    hmtx[nom] = (larg, g.xMin)
    for t in cmaps(f):
        t.cmap[cp] = nom
    if 'GDEF' in f and f['GDEF'].table.GlyphClassDef:
        f['GDEF'].table.GlyphClassDef.classDefs[nom] = 1
    if 'gvar' in f:
        # Composite : un point par composant (décalage, fixe) + 4 points fantômes. L'avance suit
        # celle du « e » à l'échelle k ; le reste ne varie pas.
        vs = []
        for tv in f['gvar'].variations.get(base, []):
            ph = tv.coordinates[-4:]
            ph = [(0, 0) if p is None else p for p in ph]
            nv = [(0, 0), (round(ph[0][0] * k), 0), (round(ph[1][0] * k), 0), (0, 0), (0, 0)]
            vs.append(TupleVariation(dict(tv.axes), nv))
        f['gvar'].variations[nom] = vs
    f['maxp'].numGlyphs = len(order)

def alias(f, cp, depuis):
    cm = f.getBestCmap()
    if cp in cm or depuis not in cm:
        return
    for t in cmaps(f):
        t.cmap[cp] = cm[depuis]

def construire(src, dst, features, prep=None):
    f = TTFont(src)
    if prep:
        f = prep(f)
    # Lire les tables AVANT d'allonger l'ordre des glyphes : gvar se décompile contre lui.
    for t in ('glyf', 'hmtx', 'gvar', 'GDEF', 'post', 'cmap', 'maxp', 'GSUB', 'GPOS'):
        if t in f:
            f[t]
    if 'glyf' in f:
        superieur(f, f.getBestCmap()[ord('e')], 'uni1D49', 0x1D49, mono=f['hmtx']['e'][0] if f['post'].isFixedPitch else None)
        superieur(f, f.getBestCmap()[ord('r')], 'uni02B3', 0x02B3, mono=f['hmtx']['r'][0] if f['post'].isFixedPitch else None)
    alias(f, 0x03BC, 0x00B5)
    alias(f, 0x0394, 0x2206)
    if 'HVAR' in f:
        del f['HVAR']
    opts = subset.Options()
    opts.flavor = 'woff2'
    opts.layout_features = features
    opts.hinting = False
    opts.drop_tables += ['DSIG', 'VDMX', 'meta', 'HVAR']
    opts.name_IDs = [0, 1, 2, 3, 4, 5, 6]
    opts.notdef_outline = True
    opts.recalc_bounds = True
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=sorted(plage(LATIN) | plage(SIGNES)))
    sub.subset(f)
    f.flavor = 'woff2'
    f.recalcTimestamp = False  # reproductible : la date de la fonte amont, jamais l'heure du build
    f.save(dst)
    print(f'{os.path.basename(dst)} ({os.path.getsize(dst)} octets)')

def sans(f):
    # Le sous-ensemble modifié respecte le nom réservé de la licence OFL.
    f = instancer.instantiateVariableFont(f, {'wdth': 100})
    for glyph in f.getGlyphOrder():
        f['gvar'].variations.setdefault(glyph, [])
    for n in f['name'].names:
        if n.nameID in (1, 3, 4, 6, 16, 25):
            text = n.toUnicode().replace('IBM Plex Sans', 'AC Sans').replace('IBMPlexSans', 'ACSans')
            n.string = text.encode(n.getEncoding())
    return f

def serif600(f):
    return instancer.instantiateVariableFont(f, {'wght': 600, 'opsz': 14})

if __name__ == '__main__':
    s, d = sys.argv[1], sys.argv[2]
    F_SANS = ['ccmp', 'mark', 'mkmk', 'calt', 'dnom', 'frac', 'liga', 'locl', 'numr', 'pnum', 'tnum', 'kern']
    F_MONO = ['ccmp', 'dnom', 'frac', 'numr', 'mark']
    F_SERIF = ['ccmp', 'dnom', 'frac', 'liga', 'locl', 'numr', 'pnum', 'tnum', 'kern', 'mark', 'mkmk']
    construire(f'{s}/IBMPlexSans[wdth,wght].ttf', f'{d}/ac-sans-latin-var.woff2', F_SANS, sans)
    construire(f'{s}/IBMPlexMono-SemiBold.ttf', f'{d}/ibm-plex-mono-latin-600.woff2', F_MONO)
    construire(f'{s}/IBMPlexMono-Bold.ttf', f'{d}/ibm-plex-mono-latin-700.woff2', F_MONO)
    construire(f'{s}/SourceSerif4[opsz,wght].ttf', f'{d}/source-serif-4-latin-600.woff2', F_SERIF, serif600)
