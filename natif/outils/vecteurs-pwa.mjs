// Produit les vecteurs de test du noyau natif À PARTIR DE LA PWA elle-même (fonctions de `__ac_test__`),
// pour que le portage Swift de la recherche, du rangement et de la corbeille soit comparé à la source.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-pwa.mjs
// (PW_CHROMIUM=/chemin/vers/chromium si le Chromium de Playwright n'est pas celui installé.)
// Fuseau forcé à Europe/Paris : les tests Swift lisent les dates avec le même calendrier.
import { chromium } from 'playwright';
import fs from 'fs';
const ex = JSON.parse(fs.readFileSync(process.argv[2]||'natif/AidesKit/Sources/AidesModele/Ressources/exemples.json','utf8'));
const b = await chromium.launch(process.env.PW_CHROMIUM?{executablePath:process.env.PW_CHROMIUM}:{});
const ctx = await b.newContext({ timezoneId: 'Europe/Paris' });
const p = await ctx.newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.qTerms);
const out = await p.evaluate((ex) => {
  const T = window.__ac_test__;
  const requetes = ["adrenaline", "l'adrénaline", "ACR, réfractaire", "ACR et réfractaire", "(ECPR)", "LES pouls", "choc anaph",
    "réfractaires", "chevaux", "Œdème", "coeur", "anti-coagulant", "1 mg", "à", "de la", "Arrêt cardio-respiratoire", "amiodaronne",
    "anafilaxie", "adrénalin", "qu'il faut", "hépatite C", "Bloc 2", "  ", "Œdème aigu du poumon", "1mg adrénaline"];
  const mots = ["pouls","ampoule","réfractaires","chevaux","animaux","eaux","bus","os","box"];
  const aides = ex.map(e => T.migrate(JSON.parse(JSON.stringify(e))));
  const hay = aides.map(a => T.ficheHaystack(a));
  const vocab = T.libVocab(aides, []);
  const corps = T.libVocabCorps(aides, a => T.ficheHaystack(a));
  const strip = h => h.replace(/<[^>]+>/g,'').replace(/&amp;/g,'&').replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&quot;/g,'"').replace(/&#39;/g,"'");
  const grasDe = h => [...h.matchAll(/<b>(.*?)<\/b>/g)].map(m => strip(m[1]));
  return {
    replie: ["Adrénaline", "Œdème", "cœur", "l’adrénaline", "ÆGIS", "Ça va", "naïve"].map(s => [s, T.txNorm(s)]),
    termes: requetes.map(q => [q, T.qTerms(q)]),
    racines: mots.map(m => [m, T.qStems(T.txNorm(m))]),
    touche: [["choc anaphylactique","choc"],["choc anaphylactique","anaph"],["choc anaphylactique","phyl"],["ampoule","poul"],["les pouls","poul"],["arret cardio-respiratoire","respiratoire"]].map(([n,t]) => [n,t,T.qHit(n,t),T.qHit(n,t,true)]),
    soudees: ["anti-coagulant et beta-2-mimetique", "1 mg puis 0,5 mg", "10\u00a0ml", "3 ampoules"].map(s => [s, T.hayPlus(s)]),
    distance: [["anafilaxie","anaphylaxie",3],["amiodaronne","amiodarone",2],["abc","bac",2],["chat","chien",1],["kitten","sitting",3]].map(([a,b,m]) => [a,b,m,T.dlev(a,b,m)]),
    meules: hay,
    vocabulaire: vocab, contenu: corps,
    corrections: ["anafilaxie","amiodaronne","adrenalin","choc anafilactique","xyzzyq","arret cardiaqe"].map(q => [q, T.spellFix(q, vocab, corps)]),
    scores: requetes.map(q => [q, aides.map((a,i) => T.qScore(a, q, hay[i]))]),
    correspond: requetes.map(q => [q, hay.map(h => T.hayMatch(h, T.qTerms(q)))]),
    extraits: [["poumon",["Œdème aigu du poumon sur une très longue ligne qui continue encore et encore pour dépasser la fenêtre de cent vingt caractères au moins, vraiment beaucoup plus","autre"]],["adrénaline 1 mg",["Rien ici","Adrénaline 1 mg IV toutes les 4 minutes","adrénaline seule"]],["réfractaires",["FV réfractaire après trois chocs"]]].map(([q,l]) => { const h=T.searchSnippet(l,q); return [q,l,strip(h),grasDe(h)]; }),
    collections: T.sanitizeColls([{id:"k1",name:"  zèbre "},{id:"k2",name:"Ânes",ids:["a","a","__proto__","b"],top:true},{id:"k1",name:"doublon"},{id:"bad id",name:"x"},{id:"k3",name:""},{id:"k4",name:"ane"}]),
    usages: T.mergeUsage({a:{n:3,t:10},b:{n:1,t:5}}, {a:{n:3,t:20},b:{n:2,t:1},"__proto__":{n:9,t:9},c:{n:0,t:3}}),
    frequence: [[{n:4,t:0},10*86400000],[{n:4,t:0},30*86400000],[{n:4,t:0},90*86400000]].map(([u,now]) => T.frecencyScore(u,now)),
    reviewFrom: [["2024-11",24],["2024-03-15",12],["",24],["2023-12",36]].map(([v,m]) => [v,m,T.reviewFrom({validatedAt:v,reviewEvery:m})]),
    stale: [["2024-11",24,new Date(2026,10,1).getTime()],["2024-11",24,new Date(2026,9,31).getTime()],["2024-02-29",12,new Date(2025,1,28).getTime()],["2024-02-29",12,new Date(2025,2,1).getTime()]].map(([v,m,t]) => [v,m,t,T.staleDate(v,m,t)]),
    corbeille: [[new Date(2026,11,25,23,0).getTime(), new Date(2026,11,26,8,0).getTime()],[new Date(2026,11,26,9,0).getTime(), new Date(2026,11,26,18,0).getTime()],[new Date(2026,11,1,9,0).getTime(), new Date(2026,11,26,18,0).getTime()]].map(([a,n]) => [a,n,T.trashQuand(a,n)]),
    lettres: ["Œdème","Ævé","Éclampsie","123","  zona","ñu"].map(s => [s,T.azLetter(s)]),
  };
}, ex);
fs.writeFileSync(process.argv[3]||'natif/AidesKit/Tests/AidesBibliothequeTests/vecteurs-pwa.json', JSON.stringify(out, null, 1));
await b.close();
