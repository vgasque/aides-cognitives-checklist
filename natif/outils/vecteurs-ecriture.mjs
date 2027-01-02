// Produit les vecteurs d'« ÉCRIRE AVEC L'IA » (A2205) À PARTIR DE LA PWA : la demande, les réponses lues, les valeurs
// absentes des sources, la relecture, la file « À traiter ». Textes inventés.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-ecriture.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => typeof aideIaLire === 'function');
const out = await p.evaluate(async () => {
  const J = x => JSON.parse(JSON.stringify(x === undefined ? null : x));
  const qs = [{ q: 'Adulte seul ?', pr: 'Oui, adulte seul', r: '' }, { q: 'Quel lieu ?', pr: '', r: 'SMUR' }, { q: 'Autre ?', pr: '', r: '' }];
  const tours = [[], [{ qs }], [{ qs, ok: true }], [{ qs }, { dit: 'Je ne lis pas la page deux.', r: '' }], [{ dit: 'Précisez.', r: 'L’adulte' }, { qs }, { qs: [qs[0]] }]];
  const demandes = []; ['a', 'p'].forEach(k => tours.forEach((t, i) => [2, 3, 9].forEach(max => {
    const g = iaQsTours; const cons = i % 2 ? '  Un minuteur de 2 min. ' : ''; let s = iaDemandeEcrire(k, { cons, app: true, tours: [] });
    s = s.replace('\n\n=== SOURCES ===\n', () => iaEchangesTxt(t, max) + '\n\n=== SOURCES ===\n'); demandes.push({ k, cons, t, max, n: s.length, h: protoSig(s), fin: iaEchangesTxt(t, max) }); })));
  const fiche = { title: 'Choc anaphylactique', category: 'Urgences', local: 'Chariot au déchocage', entry: [], confirmation: ['Éruption et hypotension'], notForget: ['Appeler le réanimateur'], posology: ['⚠ Adrénaline IM : 0,5 mg', 'Remplissage 20 mL/kg en 10 min'],
    sources: ['Recommandation inventée 2026'], timers: [{ id: 't1', type: 'interval', label: 'Adrénaline', seconds: 300, autoloop: true }, { id: 't2', type: 'stopwatch', label: 'Durée' }], counters: [{ id: 'c1', label: 'Doses (1 dose)' }],
    blocks: [{ id: 'b1', kind: 'do', title: 'Premiers gestes', items: ['⚠ Adrénaline 0,5 mg IM :: face antéro-latérale', 'Oxygène 15 L/min', 'Salbutamol 5 mg en aérosol'], next: 'b2' }, { id: 'b2', kind: 'decision', title: '', question: 'PAS < 90 mmHg après 5 min ?', options: [{ label: 'Oui : 0,1 µg/kg/min', target: 'b1' }, { label: 'Non', target: null }] }] };
  const src = '--- protocole.pdf ---\nAdrénaline intramusculaire 0,5 mg, face antéro-latérale de la cuisse. Oxygène à 15 l / min. Remplissage 20 ml/kg. Noradrénaline 0.1 μg/kg/min si la PAS reste sous 90 mmHg. Salbutamol 15 mg. Surveillance de 24 h. Prescrire un auto-injecteur à la sortie.';
  const T = s => J(s);
  const ok = JSON.stringify({ version: 4, categories: [], fiches: [fiche], doutes: [{ type: 'Population', texte: 'L’enfant n’est pas traité', cite: 'la cuisse' }, 'Une phrase seule', { k: 'x', t: '' }, 4, { type: 3, k: 'k', texte: 'Type qui n’est pas un mot' }] });
  const reponses = ['', '   ', 'Bonjour, quel âge ?', ok, '```json\n' + ok + '\n```', 'Voici :\n' + ok + '\nVoilà.', ok.replace('"blocks":[', '"blocks":[').replace(/\]\}$/, ',]}'), ok.slice(0, 200), '{"questions":[{"q":"Adulte ?","propose":"Oui"},"Une question nue",{"question":" Lieu ? ","proposition":"SMUR"},{"q":""},5]}',
    '{"questions":[]}', JSON.stringify(fiche), '{"title":"Seule"}', '{"autre":1}', '{ rien', '}{', '{"fiches":[],"questions":[{"q":"x"}]}', '{"a":"b" "c"}', JSON.stringify({ aids: [fiche] })];
  const md = '# Anaphylaxie\n\n## Traitement\n- Adrénaline : 0,5 mg\n\n## Sources\nInventée';
  const protos = ['', md, '```markdown\n' + md + '\n```', 'Voici le protocole :\n\n```markdown\n' + md + '\n```\nDites-moi.', 'Voici :\n' + md, 'a\nb\nc\nd\n' + md, 'Je ne peux pas lire la page 2.', '{"questions":[{"q":"Quel service ?"}]}', '{"questions":[]}', '## Sans titre de premier niveau\nTexte', md.replace(/\n/g, '\r\n'), '#\nTitre dessous'];
  const textes = ['', 'Adrénaline 1 mg, 0,5mg IM ; 30 mL/kg puis 10 µg/kg/min, 5 mg/24 h', '```\n3 mg\n```\n[lien 4 mg](https://x/5mg) ![i](a){width=50%} `6 mg` 7 mg', '15 L/min 15 l/min 1000mg 2.5 mg/m² 2 m2 A4 mg 3,5,6 mg 12 mgx', '37,5 °C  90 mmHg 100 % 12h 1 h 30 min 20 gouttes 7 Fr 14 G\n\n200 J'];
  const dans = ['0,5 mg', '5 mg', '15 mg', '15 L/min', '20 mL/kg', '20 mL', '0,1 µg/kg/min', '24 h', '90 mmHg', '4 h', '0.5 mg', 'mg', '1 mg'];
  const F = migrate(J(fiche)), aT = aideTexte(F), N = valNorm(src);
  const revues = [{ remarques: [{ type: 'manque', cite: 'Prescrire un auto-injecteur', texte: 'La sortie n’est pas traitée.' }, { type: 'differe', cite: 'Salbutamol 5 mg en aérosol', texte: 'La source dit\n autre chose.' }, { type: 'differe', cite: 'Salbutamol 5 mg', texte: 'La source dit 15 mg.' }, { type: 'autre', cite: 'Oxygène 15 L/min', texte: 'x' }, { type: 'ordre', cite: 'inventé de toutes pièces', texte: 'Ordre.' }, { type: 'stress', cite: 'Appeler le réanimateur', texte: '' }, null, { type: 'stress', cite: 'court', texte: 'Trop court' }] }, { remarques: [] }, {}, { remarques: 'x' }];
  const atrs = [null, {}, [{ id: 'x1', etat: 'ecrit', k: 'p', at: 5, titre: 'T', p: 'claude', cons: 'c'.repeat(700), src: { txt: 'src', lbl: 'lbl' }, dest: { lib: 'L1', cat: 'c1' } }, { id: '__proto__', etat: 'prete' }, { id: 'x2', etat: 'prete' }, { id: 'x3', etat: 'zz' },
    { id: 'x4', etat: 'prete', at: 7, txt: '{}', rem: [{ type: 'manque', cite: 'a', texte: 'b', ou: 'source' }, { type: 'zz' }], remEc: 3.7, remErr: 'e', dout: [{ k: 'K', t: 'T', c: 'C' }], srcP: { id: 'p1', h: 'abc12', at: 4.5 } },
    { id: 'x5', etat: 'questions', at: 8, qs: [{ q: 'Q', pr: 'P', r: 'R', au: true }, { q: ' ' }], tours: [{ qs: [{ q: 'A' }], ok: true }, { dit: 'd', r: 'r' }, 4] }], [{ id: 'y1', etat: 'questions', at: 1, qs: [], dit: 'Je lis mal', dr: 'ok' }, { id: 'y2', etat: 'questions', at: 1, qs: [], dit: ' ' }, { id: 'y3', etat: 'echec', at: 2, ek: 'coupe', err: 'E', rep: 'R', srcP: { id: 'p', h: 'É' }, dest: { lib: 'b', cat: 'c2' } }]];
  const pieces = [[], [{ b64: 'AAAA', mime: 'application/pdf' }], Array.from({ length: 10 }, () => ({ b64: 'AAAAAAAA', mime: 'image/png' }))];
  return { demandes, fiche: J(F), src, aT,
    reponses: reponses.map(s => { const r = aideIaLire(s); return { s, err: r.err || null, qs: J(r.qs), dout: J(r.dout), o: r.txt ? JSON.parse(r.txt) : null }; }),
    protos: protos.map(s => ({ s, r: J(protoRepLire(s)), t: protoIaTexte(s) })),
    valeurs: textes.map(s => ({ s, r: J(valExtrait(s)) })), dans: dans.map(v => ({ v, r: valDans(v, N) })), normes: ['  2,5 ΜG ', 'a\u202f\n b m²', src].map(s => ({ s, r: valNorm(s) })),
    absentes: J(aideValeurs(F, N)), revues: revues.map(x => JSON.stringify(x)).concat(['pas du json', '```json\n{"remarques":[]}\n```']).map(s => ({ s, r: J(revueParse(s, aT, src)), d: J(revueRemDe({ ok: true, text: s }, aT, src, 'claude')) })),
    sources: [[], [{ n: 'a.pdf', t: ' x ' }, { n: '', t: 'y' }, { n: 'vide', t: ' ' }]].map(L => ({ L, r: aideSrcTexte(L) })), lbls: [[], ['a'], ['a', 'b'], ['a', '', 'b', 'c'], ['a', 'b', 'c', 'd']].map(L => ({ L, r: aideSrcLbl(L) })),
    md: [['Titre', 'Texte\n\n\n\n![x](img:1){width=40%}\n![y](z)\nfin'], ['', ' a ']].map(([t, m]) => ({ t, m, r: aideIaProtoMd(t, m) })),
    jetons: [[0, 0, 0, true], [35000, 10, 2, true], [35000, 10, 2, false], [5249, 0, 0, false], [5250, 0, 0, false], [61234, 3, 0, true]].map(a => ({ a, r: iaEstimTok(...a) })), pct: [0, 1, 10, 30, 60, 120, 600].map(s => ({ s, a: crtPct(s, IA_DUREE.a), p: crtPct(s, IA_DUREE.p), r: crtPct(s, IA_DUREE.r) })),
    atrs: atrs.map(a => ({ a, r: J(sanitizeAtr(J(a))) })) };
});
fs.writeFileSync('natif/AidesKit/Tests/AidesBibliothequeTests/vecteurs-ecriture.json', JSON.stringify(out, null, 1));
console.log(Object.keys(out).join(' '));
await b.close();
