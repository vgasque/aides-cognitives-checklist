// Produit les vecteurs de la CONNEXION TEMPORAIRE (A2121) À PARTIR DE LA PWA : lecture du QR d'un poste (`linkParse`),
// nombre de contrôle et ses leurres (`linkCheckNum`, `linkDecoys`), heures de fin proposées (`linkEndChoices`). Un
// nombre différent entre le poste (PWA) et l'iPhone interdirait toute connexion. Usage, depuis la racine du dépôt, la
// PWA servie sur le port 8765 :
//   node natif/outils/vecteurs-lien.mjs
import { chromium } from 'playwright';
import fs from 'fs';
const b = await chromium.launch(process.env.PW_CHROMIUM?{executablePath:process.env.PW_CHROMIUM}:{});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.linkEndChoices);
const out = await p.evaluate(() => {
  const T = window.__ac_test__, id = '0f8fad5b-d9cb-469f-a165-70867728950e', s22 = 'Ab3_-xYz0123456789QRst';
  const secrets = [s22, 'AAAAAAAAAAAAAAAAAAAAAA', 'zzzzzzzzzzzzzzzzzzzzz_', '0123456789abcdefghijkl', '-_-_-_-_-_-_-_-_-_-_-_', 'Zm9vYmFyYmF6cXV4cXV1eA'];
  const textes = ['https://exemple.fr/#lier='+id+'.'+s22, 'https://exemple.fr/app/index.html#lier='+id+'.'+s22, '#lier='+id+'.'+s22,
    'https://exemple.fr/#j=ABCD-EFGH', '#lier='+id+'.court', '#lier='+id.toUpperCase()+'.'+s22, '#lier='+id+'.'+'a'.repeat(65), '#lier='+id+'.'+'a'.repeat(64), '', s22];
  const fins = [null, ['10:00','19:30'], ['08:00','20:15'], ['19:30','10:00'], ['10:00','10:00'], ['24:00','9:00'], ['06:30']];
  const quand = [[2027,0,1,7,45],[2027,0,1,13,0],[2027,0,1,18,10],[2027,0,1,20,0],[2027,0,1,23,59],[2027,0,31,3,20],
    [2027,2,27,18,0],[2027,2,28,1,30],[2027,9,30,18,0],[2027,9,31,8,0]];
  const choix = [];
  for (const q of quand) for (const f of fins) for (const h of [12, 24, 28]) {
    const now = new Date(...q).getTime(), c = T.linkEndChoices(now, f, h);
    choix.push({ now, f, h, r: c.map(x => ({ at: x.at, lbl: x.lbl, sub: x.sub, def: x.def })) });
  }
  return { liens: textes.map(t => ({ t, r: T.linkParse(t) })),
    nombres: secrets.map(s => ({ s, n: T.linkCheckNum(s), d: T.linkDecoys(s) })), choix };
});
fs.writeFileSync('natif/AidesKit/Tests/AidesCompteTests/vecteurs-lien.json', JSON.stringify(out));
console.log(out.liens.length, 'liens ·', out.nombres.length, 'nombres ·', out.choix.length, 'heures de fin');
await b.close();
