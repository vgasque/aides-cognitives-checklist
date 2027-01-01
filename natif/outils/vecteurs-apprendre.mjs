// Produit les vecteurs d'« APPRENDRE » (A2201) À PARTIR DE LA PWA : `Apprendre.swift` est comparé à la source — valeurs
// chiffrées, textes à trous, comparaison à la lettre, lignes qui précèdent, exercices d'un élément, tirage d'une séance,
// semaine, sujet de la semaine, texte d'un élément. Fuseau fixé : Europe/Paris.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-apprendre.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const ctx = await b.newContext({ timezoneId: 'Europe/Paris' });
const p = await ctx.newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => typeof apprExos === 'function');
const out = await p.evaluate(() => {
  const textes = ['Adrénaline 1 mg IV toutes les 3 à 5 min', 'Remplissage 1 000 mL puis 500 mL', '10 000 UI', 'Choc 150-200 J', 'PAS < 90 mmHg : 20 mL/kg', 'sans valeur',
    'v2.5 mg', 'SpO2 94 %', '0,5 µg/kg/min', '37°C', '3/4 min', '12h', 'Ca 1g', '5 mgr', '2–4 L/min et 3 mg et 4 mg', '1000 mL', 'FC > 120/min', ''];
  const paires = [['1 mg', '1mg'], ['1 mg', '1 MG'], ['0,5 mg', '0.5 mg'], ['1 mg', '1 g'], ['1 mg', '2 mg'], ['1 mg', ''], ['3 à 5 min', '3-5 min'], ['3 à 5 min', '3 – 5 min'],
    ['3 à 5 min', '3 min'], ['1 000 mL', '1000 ml'], ['1 µg', '1 μg'], ['1 mg', 'mg'], ['1 mg', '1']];
  const proto = (id, title, body) => migrateProtocol({ id, title, body, kind: 'protocol' });
  const corps = [
    '# Bilan\nFC > 120/min\n- NaCl 0,9 % 500 mL\n\n**Critères :**\n- lactate > 2 mmol/L\n- OU diurèse < 0,5 mL/kg/h\n- ET PAS < 90 mmHg\n\n## Traitement\nLigne courte 3 mg\n\n### Détail\nPremière ligne assez longue pour en faire une question sans autre ligne que celle-ci.\n',
    '# Protocole\n## Orientation\n### Structures\nRéanimation si lactate > 4 mmol/L\nSoins intensifs sinon\n## Orientation\nET un texte qui commence mal 5 mg\n\nou bien 3 mg\n\npuis 2 mg si besoin\n',
    'Avant tout titre 5 mg\n\n| Poids | Dose |\n|---|---|\n| 10 kg | 100 mg |\n\n> [!ATTENTION] Jamais plus de 3 mg\n\n1. **Gras** 2 mg\n2) ==surligné== 4 mg, [lien](https://x.fr) 5 mg\n- [ ] coché 6 mg\n#### Petit titre\n- après 7 mg\n* ' + 'x '.repeat(120) + '8 mg\n',
    '# A\n- un 1 mg\n- deux 2 mg\n- trois 3 mg\n- quatre 4 mg\n- cinq 5 mg\n- sauf six 6 mg\n\n\n**Titre en gras**\n\n- sept 7 mg\n  - sous 8 mg\n\n# ' + 'Long '.repeat(3) + '\n' + 'Une phrase très longue qui dépasse quatre-vingts caractères pour être coupée proprement :\n- et voilà 9 mg\n',
    '', '# Seul', 'x\n'.repeat(3) + '#sans espace 3 mg\n#### quatre 4 mg',
  ].map((t, i) => proto('p' + i, i === 1 ? 'Protocole' : 'P ' + i, t));
  const aides = [seed(), seed2(), migrate({ id: 'a1', title: '**Essai** de titre', kind: 'procedure',
    items: [{ id: 'i1', role: 'do', do: 'Adrénaline', expect: '1 mg' }, { id: 'i2', role: 'do', do: 'et amiodarone 300 mg' }, { id: 'i3', role: 'do', do: 'Tamponnade', expect: 'échographie' },
      { id: 'i4', role: 'do', do: 'ou choc 150 J' }, { id: 'i5', role: 'do', do: '  ' }, { id: 'i6', role: 'dose', do: 'Kétamine 2 mg/kg', expect: 'puis 1 mg/kg' }, { id: 'i7', role: 'ddx', do: 'Sepsis' },
      { id: 'i8', role: 'entry', do: 'PAS < 90 mmHg' }, { id: 'i9', role: 'watch', do: 'Glycémie' }].concat(Array.from({ length: 14 }, (_, i) => ({ id: 'n' + i, role: 'do', do: 'Étape ' + i }))),
    blocks: [{ id: 'b1', kind: 'do', title: 'Départ', items: ['i1', 'i2', 'i3', 'i5'] }, { id: 'b2', kind: 'do', title: '', items: ['i4'] },
      { id: 'b3', kind: 'decision', title: '', question: 'Choquable ?', options: [{ label: 'Oui', target: 'b1' }, { label: 'Non', target: 'b2' }] },
      { id: 'b4', kind: 'decision', title: 'Rythme', question: 'Lequel ?', options: [{ label: '', target: 'b1' }] },
      { id: 'b5', kind: 'do', title: 'Longue', items: Array.from({ length: 14 }, (_, i) => 'n' + i) }] })];
  const L = aides.concat(corps);
  const norme = x => x.k === 'trou' ? { k: x.k, id: x.id, ctx: x.ctx, avant: x.avant || [], parts: x.parts, vals: x.vals }
    : x.k === 'ordre' ? { k: x.k, id: x.id, ctx: x.ctx, tr: !!x.tr, steps: x.steps } : { k: x.k, id: x.id, ctx: x.ctx, face: x.face || '', q: x.q, rep: x.rep, md: x.md || '' };
  const avLignes = corps.map(c => c.body.split('\n'));
  const dates = [[2026, 11, 28, 0, 0], [2027, 0, 1, 0, 30], [2027, 0, 3, 23, 59], [2027, 0, 4, 0, 0], [2026, 2, 29, 2, 30], [2024, 11, 30, 12, 0], [2026, 5, 15, 12, 0], [2026, 11, 4, 23, 59], [2026, 11, 5, 0, 1]];
  const ids = ['b', 'B', 'a_1', 'a-1', 'a1', 'A1', 'aa', 'Ab', 'ab', 'aB', '_x', '-x', '9', '10', 'p-a', 'p_a', 'pa', 'Z', 'zz', 'f-ab12', 'f-AB12', 'f-ab2'];
  const tirages = [];
  L.forEach((e, i) => { const X = apprExos(e); if (X.length < 2) return; ['2026-53', '2027-1', 'x'].forEach((w, k) => {
    const res = {}; if (k) X.forEach((x, j) => { const v = [null, 'no', 'part', 'ok'][(j + k) % 4]; if (v) res[x.id] = { r: v, at: 1 }; });
    tirages.push({ i, res: Object.fromEntries(Object.entries(res).map(([a, v]) => [a, v.r])), g: w + e.id, r: apprPick(X, res, w + e.id, 8).map(x => ({ id: x.id, mix: x.mix || [] })) }); }); });
  return {
    nums: textes.map(t => ({ t, n: apprNums(t).map(x => ({ v: x.v, at: x.at })), trou: apprTrou(t) })),
    match: paires.map(([a, d]) => ({ a, d, r: apprMatch(a, d) })),
    avant: avLignes.flatMap(R => R.map((_, j) => ({ R, j, r: apprAvant(R, j) }))),
    els: L.map(e => ({ e: JSON.parse(JSON.stringify(e)), x: apprExos(e).map(norme), t: iaTexte(e) })),
    tirages,
    rng: ['', 'a', '2026-53f1', 'é😀'].map(s => { const R = apprRng(s); return { s, r: [R(), R(), R(), R(), R()] }; }),
    sem: dates.map(d => ({ ms: new Date(...d).getTime(), r: apprWeek(new Date(...d)) })),
    ordre: { ids, r: ids.slice().sort((a, b) => a.localeCompare(b)) },
  };
});
await b.close();
const url = new URL('../AidesKit/Tests/AidesBibliothequeTests/vecteurs-apprendre.json', import.meta.url);
fs.writeFileSync(url, JSON.stringify(out) + '\n');
console.log(out.els.map(x => x.x.length).join(' '), '·', out.tirages.length, 'tirages');
