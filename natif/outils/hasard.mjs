// LES DEUX APPS DEVANT LES MÊMES ENTRÉES TIRÉES AU HASARD (second audit, A2080). Les vecteurs écrits à la main ne trouvent
// que ce à quoi on a pensé : ici la PWA calcule des milliers de cas à graine fixe, et `SondesHasardPWA.swift` refait chacun.
// Rien n'est gardé dans le dépôt : le fichier se refait, avec d'autres graines si l'on veut.
//   python3 -m http.server 8765 &   (racine du dépôt)
//   node natif/outils/hasard.mjs /tmp/hasard.json [graine] [n]
//   VECTEURS_HASARD=/tmp/hasard.json swift test --filter SondesHasardPWA
import { chromium } from 'playwright';
import fs from 'fs';
const ex = JSON.parse(fs.readFileSync('natif/AidesKit/Sources/AidesModele/Ressources/exemples.json', 'utf8'));
const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.mdBlocks);
const out = await p.evaluate(({ ex, graine, N }) => {
  const T = window.__ac_test__;
  let e = graine >>> 0;
  const rnd = () => { e = (e + 0x6D2B79F5) >>> 0; let t = e; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const ent = n => Math.floor(rnd() * n), un = a => a[ent(a.length)];
  const mots = ['Adrénaline', 'cœur', '1 mg', '0,5', '.5 mg', 'IV', 'l’eau', "d'abord", 'ŒDÈME', '😀', '👩‍⚕️', 'é', 'SpO₂', '**gras**', '*it*', '***x***', '~~b~~', '==s==', '`c`', '**', '*', '==', '`', '|', '\\|', '[l](https://x.org/a?b=1&c=2)', '[d](att:a1#p3)', '[m](javascript:alert(1))', '<b>', '&', '"', '![x](img:i1)', '![](vid:v1){width=40%}', '\u00a0', '\t', '((', ')', '10 ug', '5,0 mL', '#', '-', '1.', '>', '[!NOTE]', '[ ]', '<br>', ':', 'Titre :', '___', '__', '{width=30%}', 'e\u0301'];
  const phrase = () => Array.from({ length: 1 + ent(5) }, () => un(mots)).join(un([' ', ' ', '']));
  const debuts = ['', '', '', '# ', '## ', '### ', '#### ', '- ', '- ', '* ', '+ ', '    - ', '  - ', '        - ', '1. ', '3. ', '2) ', '    1. ', '- [ ] ', '- [x] ', '    - [X] ', '> ', '> - ', '> [!WARNING] ', '> [!TIP]', '>', '  ', '    ', '\t', '| ', '```', '---', '***', '{widths="30 70"}', '⚠ '];
  const ligne = () => { const r = rnd();
    if (r < .08) return ''; if (r < .13) return '|---|:-:|'; if (r < .19) return '| ' + phrase() + ' | ' + phrase() + ' |'; if (r < .21) return un(['```', '---', '![S](img:i1)', '    ![S](img:i2){width=50% align=center}', '{widths="20 80"}', '- ', '1. ', '> ', '**' + un(['Clinique', 'Traitement :', 'Dose.']) + '**']);
    return un(debuts) + phrase(); };
  const texte = () => Array.from({ length: 1 + ent(9) }, ligne).join(un(['\n', '\n', '\n', '\r\n']));
  const aides = ex.map(x => T.migrate(JSON.parse(JSON.stringify(x)))), hay = aides.map(a => T.ficheHaystack(a)), vocab = T.libVocab(aides, []), corps = T.libVocabCorps(aides, a => T.ficheHaystack(a));
  const cas = []; const cop = x => x === undefined ? null : JSON.parse(JSON.stringify(x));
  const dit = (op, args, f) => { let r; if (!JSON.stringify(args).isWellFormed() || /\\ud[89a-f]/i.test(JSON.stringify(args))) { cas.push(null); return; } try { r = cop(f()); } catch (x) { r = { leve: String(x).slice(0, 80) }; } cas.push([op, args, r]); };
  const ta = document.createElement('textarea'); document.body.appendChild(ta);
  const app = (v, r) => r ? [v.slice(0, r.from) + r.seg + v.slice(r.to), r.sa, r.sb] : null;
  for (let k = 0; k < N; k++) {
    const t = texte(), u = phrase(), v = t.replace(/\r\n/g, '\n');
    dit('blocs', [t], () => T.mdBlocks(t));
    { const x = phrase() + ' ' + phrase(); dit('enLigne', [x], () => T.mdInline(x)); }
    const a = ent(v.length + 1), c = Math.min(v.length, a + (rnd() < .5 ? 0 : ent(20)));
    const jouer = (op, arg) => { ta.value = v; ta.focus(); ta.setSelectionRange(a, c); let r = true;
      if (op === 'wrap') mdWrapSel(ta, arg); else if (op === 'blk') mdBlkType(ta, arg); else if (op === 'callout') mdCalloutLines(ta, arg); else if (op === 'prefix') mdPrefixLines(ta, arg); else r = mdListEnter(ta);
      return r === false || (op === 'blk' && ta.value === v) ? null : [ta.value, ta.selectionStart, ta.selectionEnd]; };
    { const op = un(['wrap', 'blk', 'callout', 'prefix', 'enter', 'enter']), arg = { wrap: ['**', '*', '==', '~~', '`'], blk: ['h1', 'h2', 'h3', 'ul', 'ol', 'p'], callout: ['NOTE', 'WARNING', 'CAUTION', 'TIP'], prefix: ['- [ ] ', '> '], enter: [null] }[op];
      const g = un(arg); dit(op, [v, a, c, g], () => jouer(op, g)); }
    { const o = rnd() < .5; dit('niveau', [v, a, c, o], () => app(v, mdListLvl(v, a, c, o))); }
    { const d = rnd() < .5 ? 1 : -1; dit('deplacer', [v, a, c, d], () => { const r = mdLineMove(v, a, c, d); return r && [r.v, r.a, r.b]; }); }
    dit('tableau', [v, a], () => { const r = mdTableAt(v, a); return r && [r.from, r.to, mdTableMd(r)]; });
    { const n = 1 + ent(4); dit('grille', [v, n], () => { const r = mdGrille(v, n); return r && [r.md, r.k, r.rows]; }); }
    dit('relecture', [v], () => mdLint(v, [{ id: 'a1' }]).map(x => [x.k, x.ln, x.cible, x.from, x.to, x.was, x.fix ?? null]));
    { const g = un(['dose', 'titre']); dit('toutCorriger', [v, g], () => { const r = mdLintAll(v, [], g, []); return [r.v, r.conv]; }); }
    dit('strip', [v], () => T.mdStrip(v).trim().split(/\s+/).join(' '));
    // Recherche
    const s = phrase() + un([' ', '-', '’', ', ']) + un(['réfractaires', 'chevaux', 'anti-coagulant', '10ml', '2 mg/kg', 'ACR', 'l’œdème', 'eaux', 'os', 'Bêta-2']);
    dit('replie', [s], () => T.txNorm(s)); dit('termes', [s], () => T.qTerms(s)); dit('soudees', [T.txNorm(s)], () => T.hayPlus(T.txNorm(s)));
    { const m = un(T.txNorm(s).split(' ')) || 'x'; dit('racines', [m], () => T.qStems(m)); const h = T.txNorm(v); const q = m.slice(0, 1 + ent(6)); dit('touche', [h, q], () => [T.qHit(h, q), T.qHit(h, q, true)]); }
    { const L = v.split('\n').filter(x => x.trim()); const q = un(['adrénaline', 'coeur', 'eau', 'gras', 'oedème', 'iv', 'traitement']) + un(['', ' ', ' mg', ' 1 mg', " d'abord"]);
      dit('extrait', [q, L], () => { const h = T.searchSnippet(L, q); const net = h => h.replace(/<[^>]+>/g, '').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, '&'); return h ? [net(h), [...h.matchAll(/<b>(.*?)<\/b>/g)].map(m => net(m[1]))] : null; }); }
    { const A = un(aides), q = un([...hay.join(' ').split(/\s+/)]); const f = q.length > 5 ? q.slice(0, 2 + ent(q.length - 3)) + un(['', 'x', 'e', q.slice(4)]) : q;
      const qq = f + (rnd() < .4 ? ' ' + un(hay.join(' ').split(/\s+/)) : '');
      dit('score', [aides.indexOf(A), qq], () => T.qScore(A, qq, hay[aides.indexOf(A)])); dit('corriger', [qq], () => T.spellFix(qq, vocab, corps) || null); }
    // Données entrantes abîmées
    const sales = [null, '', -1, 1e9, 2.5, '5', 'x', [], {}, true, false, '__proto__', 'toString', 'constructor', 'é'.repeat(400), 1e300, [null], [[]], { a: 1 }, '<b>', '2026-13', 0];
    const abimer = j => { for (let z = 0; z < 1 + ent(6); z++) { let o = j; for (let d = 0; d < 7; d++) { const ks = Object.keys(o); if (!ks.length) break; const key = un(ks); if (o[key] && typeof o[key] === 'object' && rnd() < .75) { o = o[key]; continue; } if (rnd() < .15) delete o[key]; else o[key] = cop(un(sales)); break; } } return j; };
    { const j = abimer(cop(un(ex))); dit('migrer', [j], () => T.migrate(cop(j))); }
    { const j = abimer({ id: 'p1', title: un(mots) + ' ' + s, qualifier: 'Q', code: 'C1', category: 'cat_1', status: un(['validated', 'review', 'draft']), validatedAt: un(['2025-03', '03/2025', 'mars 2025', '2025-03-15', '']), reviewEvery: un([12, 24, 36, 7]),
        body: v, images: [{ id: 'i1', data: 'data:image/png;base64,iVBORw0KGgo=', w: 100, h: 50, caption: 'L', scale: 50 }], docs: [{ id: 'a1', name: 'x.pdf', size: 1200 }], videos: [{ id: 'v1', name: 'f.mp4', size: 99, mime: 'video/mp4', scale: 66, w: 640, h: 360, dur: 12 }], links: ['f1', 'p2'], sources: ['SFAR 2020'], library: null, updatedAt: 1700000000000, order: 5, useBody: rnd() < .5 });
      dit('migrerP', [j], () => T.migrateProtocol(cop(j))); }
    { const x = (id) => { const t = un(['hl', 'ul', 'pen', 'mk', 'txt', 'rect', 'arr', 'note', 'rep', 'stp', 'img']); const o = { id, t, p: ent(5), c: un(['jaune', 'rouge', 'bleu']), w: ent(3), at: 1700000000000 + ent(1e6), by: 'u1', s: un([undefined, 'lib1']), au: 'a@b.fr' };
        const R = () => [ent(300), ent(300), 300 + ent(300), 300 + ent(300)]; if (t === 'hl' || t === 'ul') { o.q = Array.from({ length: 8 * (1 + ent(2)) }, () => rnd() * 500); o.qt = phrase(); } else if (t === 'pen' || t === 'mk') { o.ps = [Array.from({ length: 6 }, () => rnd() * 500)]; if (rnd() < .3) o.sg = 1; } else if (t === 'rect' || t === 'arr') o.g = R(); else if (t === 'rep') { o.pa = 'n1'; o.tx = phrase(); } else if (t === 'stp') { o.r = R(); o.tx = 'VALIDÉ'; } else if (t === 'img') { o.r = R(); o.im = 'data:image/png;base64,iVBORw0KGgo='; } else { o.r = R(); o.tx = phrase(); o.pt = un([12, 14, 13]); } return o; };
      const A = {}; for (let z = 0; z < 4; z++) A['n' + z] = x('n' + z); const j = abimer(cop({ v: 1, a: A, h: [{ t: 5, c: [{ id: 'n0', b: null, x: A.n0 }] }, { t: 6, c: [{ id: 'n1', b: A.n1, x: null }] }], r: [{ t: 7, c: [{ id: 'n2', b: A.n2, x: A.n2 }] }], d: { n1: 9, n3: 1700000000000 }, sc: 'm' }));
      dit('annot', [j], () => T.annOut(T.annNorm(cop(j)))); }
  }
  return cas.filter(c => c && !/\\ud[89a-f]/i.test(JSON.stringify(c)));
}, { ex, graine: +(process.argv[3] || 1), N: +(process.argv[4] || 1500) });
fs.writeFileSync(process.argv[2], JSON.stringify(out));
console.log(out.length + ' cas');
await b.close();
