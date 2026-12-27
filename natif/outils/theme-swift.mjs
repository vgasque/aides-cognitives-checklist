// Projette le CONTRAT DE DESIGN de la PWA (design/contrat.mjs, règle 16) en Swift : natif/App/Apple/Theme+Contrat.swift.
// Direction A (« la PWA telle quelle », choisie par l'auteur le 27/12/2026) : l'app native lit les mêmes valeurs que la
// PWA — couleurs des deux thèmes, corps, rayons, espacements, hauteurs. Le fichier Swift est GÉNÉRÉ : on ne le modifie
// pas à la main, on change le contrat puis on relance `node natif/outils/theme-swift.mjs` (`--verifier` : échoue si le
// fichier n'est plus la projection du contrat).
import { PRIMITIVES, ROLES } from '../../design/contrat.mjs';
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const sortie = fileURLToPath(new URL('../App/Apple/Theme+Contrat.swift', import.meta.url));

const prim = (nom) => {
  const [f, k] = nom.split('.');
  const v = PRIMITIVES[f]?.[k];
  if (v === undefined) throw new Error('primitive inconnue : ' + nom);
  return v;
};

// Résout un rôle pour un thème en une valeur CSS brute (ou null s'il ne se projette pas : color-mix, env()…).
function brut(role, theme, pile = []) {
  const r = ROLES[role];
  if (!r) return null;
  if (pile.includes(role)) throw new Error('cycle : ' + pile.join(' → '));
  const v = theme === 'sombre' && r.sombre !== undefined ? r.sombre : r.clair;
  if (v === null || v === undefined) return null;
  if (typeof v === 'string') return prim(v);
  let e = v.expr.trim();
  const seul = e.match(/^var\((--[\w-]+)\)$/);
  if (seul) return brut(seul[1], theme, [...pile, role]);
  const rgb = e.match(/^rgb\(var\((--[\w-]+)\)\)$/);
  if (rgb) { const t = brut(rgb[1], theme, [...pile, role]); return t ? `rgb(${t})` : null; }
  return null;
}

function rgba(css) {
  if (!css) return null;
  let m = css.match(/^#([0-9a-f]{6})$/i);
  if (m) { const n = parseInt(m[1], 16); return [n >> 16, (n >> 8) & 255, n & 255, 1]; }
  m = css.match(/^#([0-9a-f]{3})$/i);
  if (m) return [...m[1]].map((c) => parseInt(c + c, 16)).concat(1);
  m = css.match(/^rgba?\(([^)]+)\)$/);
  if (m) { const p = m[1].split(',').map((x) => parseFloat(x)); return [p[0], p[1], p[2], p[3] ?? 1]; }
  if (css === 'transparent') return [0, 0, 0, 0];
  return null;
}

const nomSwift = (role) => role.slice(2).replace(/-([a-z0-9])/g, (_, c) => c.toUpperCase()).replace(/^(\d)/, '_$1');
const f3 = (x) => (Math.round(x * 1000) / 1000).toString();
const couleur = ([r, g, b, a]) => `RVB(${f3(r / 255)}, ${f3(g / 255)}, ${f3(b / 255)}, ${f3(a)})`;

const lignesCouleurs = [];
const lignesMesures = [];
for (const role of Object.keys(ROLES)) {
  const r = ROLES[role];
  const j = rgba(brut(role, 'clair'));
  const n = rgba(brut(role, 'sombre'));
  if (j || n) {
    const jj = j ?? n, nn = n ?? j;
    lignesCouleurs.push(`        /// ${r.dit.replace(/\s+/g, ' ')}\n        static let ${nomSwift(role)} = Color.contrat(clair: ${couleur(jj)}, sombre: ${couleur(nn)})`);
    continue;
  }
  const px = (brut(role, 'clair') ?? '').match(/^(-?[\d.]+)px$/);
  if (px) lignesMesures.push(`    /// ${r.dit.replace(/\s+/g, ' ')}\n    static let ${nomSwift(role)}: CGFloat = ${px[1]}`);
}

const cats = PRIMITIVES.categories.map((h) => couleur(rgba(h))).join(',\n        ');

const swift = `// GÉNÉRÉ par natif/outils/theme-swift.mjs depuis design/contrat.mjs — ne pas modifier à la main.
// La projection des rôles du contrat de design de la PWA (règle 16) : mêmes noms, mêmes valeurs, clair et sombre.
import SwiftUI

extension Color {
    /// Les couleurs du contrat, par rôle (\`--work\` → \`Color.Contrat.work\`).
    enum Contrat {
${lignesCouleurs.join('\n')}

        /// Les teintes de catégorie (\`PALETTE\` de la PWA), dans l'ordre du contrat.
        static let categories: [Color] = [
        ${cats}
        ].map { Color.contrat(clair: $0, sombre: $0) }
    }
}

/// Les mesures du contrat (corps, rayons, espacements, hauteurs), en points.
enum Mesure {
${lignesMesures.join('\n')}
}
`;

if (process.argv.includes('--verifier')) {
  const actuel = readFileSync(sortie, 'utf8');
  if (actuel !== swift) { console.error('✗ Theme+Contrat.swift n’est plus la projection du contrat : node natif/outils/theme-swift.mjs'); process.exit(1); }
  console.log('✓ Theme+Contrat.swift est la projection du contrat');
} else {
  writeFileSync(sortie, swift);
  console.log(`Theme+Contrat.swift : ${lignesCouleurs.length} couleurs, ${lignesMesures.length} mesures`);
}
