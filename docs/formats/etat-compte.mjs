#!/usr/bin/env node
/* RÉFÉRENCE EXÉCUTABLE de docs/formats/etat-compte.md (A2220) : ce que les deux applications doivent rendre.
   `node docs/formats/etat-compte.mjs` : exemples + règles éprouvées au hasard. `--maj` : réécrit les résultats des exemples.
   Elle ne nettoie pas les champs (chaque application a ses contrôles) : elle suppose des valeurs déjà lues par eux. */
import { readFileSync, writeFileSync } from 'node:fs';
import { isDeepStrictEqual as memeObjet } from 'node:util';
import { pathToFileURL, fileURLToPath } from 'node:url';

export const MAX = 370000, LEC_N = 40, RES_N = 4000, HIS_N = 30, NON_N = 500, CH_N = 300, HL_N = 500;
const LISTES = { cas: 6, lib: 12, pm: 20 }, LIEUX = ['Urgences', 'Régulation', 'SMUR'];
export const longueur = (o) => { const t = JSON.stringify(o); return t.length + (t.match(/[,:]/g) || []).length; };
const cmp = (a, b) => (a < b ? -1 : a > b ? 1 : 0);                      // par unités UTF-16, comme `<` de JavaScript
const S = (s) => longueur(s);                                            // part d'une paire « clé:valeur, » dans le document
const recents = (o) => Object.keys(o).sort((a, b) => o[b].at - o[a].at || cmp(a, b));
// À date égale, la version du compte (`r`) reste.
const parDate = (l, r, d) => { const o = {}; for (const k of new Set([...Object.keys(l), ...Object.keys(r)])) o[k] = !(k in r) ? l[k] : !(k in l) ? r[k] : l[k][d] > r[k][d] ? l[k] : r[k]; return o; };
const garde = (o, n) => Object.fromEntries(recents(o).slice(0, n).map((k) => [k, o[k]]));
const gardePar = (o, n, d) => Object.fromEntries(Object.keys(o).sort((a, b) => d(b) - d(a) || cmp(a, b)).slice(0, n).map((k) => [k, o[k]]));
// Les plus récentes d'abord, jusqu'à la première qui ne tient plus : chaque paire compte `"clé":valeur,`.
const tient = (o, base, max) => { let n = base; const s = {}; for (const k of recents(o)) { n += S(k) + 2 + S(o[k]) + 2; if (n > max) break; s[k] = o[k]; } return s; };

/* ── les lectures ── */
export const lecVide = () => ({ L: {} });
export const lecOut = (x, max = MAX) => ({ L: tient(garde(x.L, LEC_N), S({ L: {} }), max) });
export function lecMerge(l, r, max = MAX) { l = l || lecVide(); r = r || lecVide(); return fin(l, r, { L: garde(parDate(l.L, r.L, 'at'), LEC_N) }, lecOut, max); }

/* ── la révision ── */
export const apprVide = () => ({ cu: 0, mode: 'sans', lieu: '', src: '', res: {}, his: [], non: {}, nou: {}, cas: [], lib: [], pm: [], ch: {}, hl: {}, sem: { w: '', f: {}, c: {} } });
const datee = (a) => (a || []).map((v, i) => (typeof v === 'string' ? { v, at: i + 1 } : v));
export const apprLire = (x) => { const o = { ...apprVide(), ...(x || {}) }; for (const k in LISTES) o[k] = datee(o[k]); o.sem = { w: '', f: {}, c: {}, ...(o.sem || {}) }; return o; };
const liste = (l, r, n) => { const m = {}; for (const e of [...l, ...r]) m[e.v] = Math.max(m[e.v] || 0, e.at); return Object.keys(m).map((v) => ({ v, at: m[v] })).sort((a, b) => a.at - b.at || cmp(a.v, b.v)).slice(-n); };
const semN = (w) => { const m = /^(\d{4})-(\d{1,2})$/.exec(w || ''); if (!m) return -1; const j4 = new Date(Date.UTC(+m[1], 0, 4)); return Math.round((Date.UTC(+m[1], 0, 4) - ((j4.getUTCDay() + 6) % 7) * 864e5) / 6048e5) + +m[2] - 1; };
function semaine(l, r, w) {
  const max = semN(w) + 1, lu = (x) => (semN(x.w) < 0 || (w && semN(x.w) > max) ? { w: '', f: {}, c: {} } : x); l = lu(l); r = lu(r);
  if (semN(l.w) !== semN(r.w)) return semN(l.w) > semN(r.w) ? l : r;
  const o = { w: r.w, f: {}, c: {} };
  for (const p of LIEUX) {
    const f = r.f[p] || l.f[p]; if (f) o.f[p] = f;
    const a = l.c[p], b = r.c[p]; if (!a && !b) continue;
    const na = a ? a.n || 0 : -1, nb = b ? b.n || 0 : -1;
    o.c[p] = na > nb || (na === nb && (a.at || 0) < (b.at || 0)) ? a : b;
  }
  return o;
}
export const apprOut = (x, max = MAX) => { const o = { ...x, res: {} }; return { ...o, res: tient(garde(x.res, RES_N), S(o), max) }; };
export function apprMerge(l, r, w, max = MAX) {
  const r0 = r; l = apprLire(l); r = apprLire(r);
  const g = l.cu > r.cu ? l : r, o = { cu: g.cu, mode: g.mode, lieu: g.lieu, src: g.src };
  o.res = garde(parDate(l.res, r.res, 'at'), RES_N);
  const h = {}; for (const s of [...l.his, ...r.his]) h[s.at + '|' + s.el] = s;      // le compte en dernier : il gagne à clé égale
  o.his = Object.values(h).sort((a, b) => a.at - b.at || cmp(a.el, b.el)).slice(-HIS_N);
  o.non = {}; o.nou = {};
  for (const k of new Set([...Object.keys(l.non), ...Object.keys(r.non), ...Object.keys(l.nou), ...Object.keys(r.nou)])) {
    const a = l.nou[k] || 0, b = r.nou[k] || 0, d = Math.max(a, b); if (d) o.nou[k] = d;
    if (d ? (a > b ? l.non[k] : r.non[k]) : l.non[k] || r.non[k]) o.non[k] = 1;
  }
  const da = (k) => o.nou[k] || 0, K = gardePar({ ...o.non, ...o.nou }, NON_N, da); for (const c of ['non', 'nou']) o[c] = Object.fromEntries(Object.entries(o[c]).filter(([k]) => k in K));
  for (const k in LISTES) o[k] = liste(l[k], r[k], LISTES[k]);
  o.ch = parDate(Object.fromEntries(Object.entries(l.ch).map(([k, v]) => [k, { u: 0, ...v }])), Object.fromEntries(Object.entries(r.ch).map(([k, v]) => [k, { u: 0, ...v }])), 'u');
  o.ch = gardePar(o.ch, CH_N, (k) => o.ch[k].u);
  o.hl = gardePar({ ...l.hl, ...r.hl }, HL_N, () => 0);
  o.sem = semaine(l.sem, r.sem, w);
  return fin(l, r0 ? r : null, o, apprOut, max);
}
function fin(l, r, v, out, max) { return { v, change: !memeObjet(v, l), pousse: !r || !memeObjet(out(v, max), r) }; }

/* ── un texte de l'IA : ce que fait l'appareil quand il relit la ligne ──
   `ici` : { m, x } | { m, fin:1 } | null ; `mien` : cet appareil est en train de l'écrire ; `compte` : `data` de la ligne, ou null. */
export function texteMerge(ici, compte, mien = false) {
  if (!compte) return ici ? 'envoie' : 'rien';
  if (compte.fin) return ici && !ici.fin ? 'retire' : 'rien';
  if (!ici) return 'adopte';
  if (ici.fin) return 'envoie';
  if (mien) return ici.m > compte.m ? 'envoie' : 'rien';
  return ici.m > compte.m ? 'envoie' : ici.m < compte.m || !memeObjet(ici.x, compte.x) ? 'adopte' : 'rien';
}

/* ── vérification ── */
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const F = fileURLToPath(new URL('./etat-compte.json', import.meta.url)), J = JSON.parse(readFileSync(F, 'utf8')), maj = process.argv.includes('--maj');
  let n = 0, ko = 0; const ok = (b, t) => { n++; if (!b) { ko++; console.error('✗ ' + t); } };
  const env = (f, out, e) => ({ ...f, envoi: f.pousse ? out(f.v, e.max) : null });   // ce qui partirait
  const joue = { lec: (e) => env(lecMerge(e.ici, e.compte, e.max), lecOut, e), appr: (e) => env(apprMerge(e.ici, e.compte, e.semaine, e.max), apprOut, e), textes: (e) => texteMerge(e.ici, e.compte, e.mien), longueur: (e) => longueur(e.valeur) };
  for (const k in joue) for (const e of J[k]) { const r = JSON.parse(JSON.stringify(joue[k](e))); if (maj) e.attendu = r; else ok(memeObjet(r, e.attendu), k + ' : ' + e.nom); }
  if (maj) { writeFileSync(F, JSON.stringify(J, null, 1) + '\n'); console.log('exemples réécrits : les relire'); process.exit(0); }
  // LES RÈGLES, AU HASARD : des appareils qui relisent et envoient chacun leur tour finissent d'accord, puis se taisent.
  let g = 7; const R = (k) => (g = (g * 48271) % 2147483647) % k, un = (a) => a[R(a.length)];
  const obj = (ks, f) => Object.fromEntries(ks.filter(() => R(2)).map((k) => [k, f()]));
  const gen = { lec: () => ({ L: obj(['pm:1', 'pm:2', 'pm:3', 'pm:4'], () => ({ e: 'p' + R(3), at: R(4) })) }),
    appr: () => ({ ...apprVide(), cu: R(3), lieu: un(LIEUX), res: obj(['a|1', 'a|2', 'b|1'], () => ({ r: un(['ok', 'no']), at: R(3) })), his: [{ el: 'a', at: R(3), n: 3, ok: R(3) }],
      non: obj(['a', 'b'], () => 1), nou: obj(['a', 'b'], () => 1 + R(3)), cas: R(2) ? ['a', 'b'] : [{ v: 'b', at: 1 + R(9) }], ch: obj(['a', 'b'], () => ({ t: un(['c', '']), j: [], u: R(3) })),
      hl: obj(['a|SMUR'], () => 1), sem: { w: un(['2026-53', '2027-1', '2027-9']), f: obj(LIEUX, () => un(['a', 'b'])), c: obj(LIEUX, () => ({ id: un(['a', 'b']), s: 's' + R(9), q: 'q', n: R(2), at: R(3) })) } }) };
  const fus = { lec: (l, r) => lecMerge(l, r, MAX), appr: (l, r) => apprMerge(l, r, '2026-53') }, out = { lec: lecOut, appr: apprOut };
  for (const k in gen) for (let t = 0; t < 3000; t++) {
    const A = [gen[k](), gen[k](), gen[k]()]; let srv = null, pas = 0;
    const tour = (i) => { const m = fus[k](A[i], srv); A[i] = m.v; if (m.pousse) { srv = JSON.parse(JSON.stringify(out[k](m.v))); pas++; } return m; };
    for (const i of [0, 1, 2, 0, 1, 2]) tour(i);
    pas = 0; const fin = [0, 1, 2].map(tour);
    if (pas || fin.some((m) => m.change) || !memeObjet(A[0], A[1]) || !memeObjet(A[1], A[2])) { ok(false, k + ' : les appareils ne s’accordent pas (essai ' + t + ')'); break; }
  }
  n += 2; console.log(ko ? `✗ ${ko} écart(s) sur ${n}` : `✓ état du compte : ${n} contrôles`); process.exit(ko ? 1 : 0);
}
