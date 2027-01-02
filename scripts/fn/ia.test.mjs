// scripts/fn/ia.test.mjs — LA FONCTION SERVEUR `ia` ENTIÈRE, exécutée par Node devant une fausse base et un faux fournisseur.
//
// POURQUOI (A896). Une fonction Edge ne se compile ni ne s'exécute dans ce dépôt (pas de Deno, pas de projet Supabase
// de test joignable) : jusqu'à la v5.188 son code n'était que RELU. Node 22 retire les types à la volée ; deux doublures
// suffisent alors à la faire tourner telle qu'elle est écrite — `npm:@anthropic-ai/sdk` et `npm:@supabase/supabase-js`,
// remplacés par `hooks.mjs`. Rien n'appelle le réseau : `fetch` est remplacé, la base est une fonction (`__db`).
// CE QUE CE BANC NE DIT PAS : que Deno accepte le fichier (ses règles de types sont plus strictes que le retrait de
// types), ni qu'un vrai fournisseur répond dans cette forme. Il dit que le CHEMIN écrit fait ce qu'on en attend.
// Lancer : `npm run test:fn`.
const R = new URL('../../supabase/functions/ia/', import.meta.url).href;
const env = { APP_ORIGIN: 'https://app.test', SUPABASE_ANON_KEY: 'anon', SUPABASE_URL: 'https://x.supabase.co', SUPABASE_SERVICE_ROLE_KEY: 'svc', IA_KEY_SECRET: Buffer.alloc(32, 7).toString('base64') };
let handler; globalThis.Deno = { env: { get: k => env[k] }, serve: f => { handler = f; } };
globalThis.__rpc = [];
const outils = await import(R + 'outils.ts');
await import(R + 'index.ts');
const k = await outils.coffre(); globalThis.__enc = await outils.sceller(k, 'u1', 'claude', 'sk-ant-une-cle-de-test-0000');
let ko = 0; const t = (l, c, d) => { console.log((c ? '  ✓ ' : '  ✗ ') + l + (c ? '' : '\n      ' + JSON.stringify(d))); if (!c) ko++; };
const call = async body => { globalThis.__rpc.length = 0; const r = await handler(new Request('https://x/functions/v1/ia', { method: 'POST', headers: { origin: 'https://app.test', authorization: 'Bearer ' + 'a'.repeat(40), 'content-type': 'application/json' }, body: JSON.stringify(body) })); return { s: r.status, j: await r.json(), rpc: globalThis.__rpc.slice() }; };
const ask = plus => Object.assign({ a: 'ask', task: 'relire', prompt: 'Bonjour', provider: 'claude', model: 'claude-sonnet-5-5' }, plus);
globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: '{"ok":1}' }], usage: { input_tokens: 1234, output_tokens: 56 } };
// 1. Schéma à jour : le plafond part à `ia_take`, les tokens à `ia_tok_srv`.
globalThis.__db = (qui, nom, a) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 3, max: a.p_cap || 60 } } : { data: null };
let r = await call(ask({ cap: 15 }));
t('demande avec plafond : `ia_take` reçoit p_cap, la réponse rend le plafond et les tokens', r.s === 200 && r.j.ok && r.j.max === 15 && r.j.tin === 1234 && r.j.tout === 56 && r.rpc[0].nom === 'ia_take' && r.rpc[0].args.p_cap === 15 && !('p_auto' in r.rpc[0].args), r);
t('les tokens sont écrits par le client de SERVICE, pour le compte que la base a rendu', r.rpc.length === 2 && r.rpc[1].qui === 'admin' && r.rpc[1].nom === 'ia_tok_srv' && JSON.stringify(r.rpc[1].args) === '{"p_uid":"u1","p_in":1234,"p_out":56}', r.rpc);
r = await call(ask({ cap: 45 })); t('un plafond hors du jeu fermé est refusé avant la base', r.s === 400 && r.j.err === 'bad_request' && r.rpc.length === 0, r);
r = await call(ask({})); t('sans plafond (app d’avant) : `ia_take` sans p_cap', r.j.ok && !('p_cap' in r.rpc[0].args), r.rpc);
// 2. Le refus au plafond : avant tout fournisseur, avec le compte.
globalThis.__vuClaude = null; globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: false, err: 'plafond', max: 15, n: 15 } } : { data: null };
r = await call(ask({ cap: 15 })); t('au plafond : 429, « plafond », max et n rendus, aucun fournisseur appelé, aucun token écrit', r.s === 429 && r.j.err === 'plafond' && r.j.max === 15 && r.j.n === 15 && globalThis.__vuClaude === null && r.rpc.length === 1, r);
// 3. Schéma d'avant (ia_take sans p_cap) : la demande est rejouée sans plafond ; la lecture d'office garde le sien.
globalThis.__db = (qui, nom, a) => nom === 'ia_take' ? ('p_cap' in a ? { error: { message: 'function does not exist' } } : { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 60, ...(a.p_auto ? { a: 1 } : {}) } }) : nom === 'ia_tok_srv' ? { error: { message: 'absent' } } : { data: null };
r = await call(ask({ cap: 15 })); t('schéma d’avant : rejouée sans p_cap, la réponse arrive ; le compte des tokens qui échoue ne prive pas de la réponse', r.j.ok && r.rpc.filter(x => x.nom === 'ia_take').length === 2 && !('p_cap' in r.rpc[1].args) && r.j.max === 60, r);
globalThis.fetch = async () => new Response('<PubmedArticleSet><Abstract><AbstractText>Un résumé assez long pour compter, vraiment assez long.</AbstractText></Abstract></PubmedArticleSet>', { status: 200 });
r = await call(ask({ task: 'lire', pmid: '401', auto: 5, cap: 30 })); t('schéma d’avant, lecture d’office : rejouée AVEC p_auto, sans p_cap', r.rpc.filter(x => x.nom === 'ia_take').length === 2 && r.rpc[1].args.p_auto === 5 && !('p_cap' in r.rpc[1].args), { j: r.j, rpc: r.rpc });
// 4. Un fournisseur qui ne rend pas d'usage : la réponse arrive, sans tokens.
globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: 'ok' }] };
globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 30 } } : { data: null };
r = await call(ask({ cap: 30 })); t('sans `usage` : la réponse arrive, rien n’est écrit ni rendu en tokens', r.j.ok && !('tin' in r.j) && r.rpc.length === 1, r);
// 6. A898 — l'IA de l'établissement : la clé qui sert, la consigne ajoutée par le serveur, la part comptée à part.
globalThis.__encEtab = await outils.sceller(k, 'etab', 'mistral', 'cle-de-l-etablissement-0000');
let vuAutre = null; globalThis.fetch = async (u, o) => { vuAutre = { u: String(u), auth: o && o.headers && (o.headers.Authorization || o.headers.authorization), body: o && o.body ? JSON.parse(o.body) : null };
  return new Response(JSON.stringify({ choices: [{ message: { content: 'ok' }, finish_reason: 'stop' }], usage: { prompt_tokens: 300, completion_tokens: 20 } }), { status: 200, headers: { 'content-type': 'application/json' } }); };
globalThis.__tables = []; globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'mistral', model: 'mistral-large', n: 1, max: 30, src: 'etab', cons: { relire: '  Citez toujours la source.  ', lire: 'x' } } } : { data: null };
r = await call(ask({ provider: 'mistral', model: 'mistral-large', cap: 30 }));
t('établissement : la clé qui sert est celle de l’établissement (sa table, sa liaison), envoyée au bon fournisseur', r.j.ok && r.j.src === 'etab' && globalThis.__tables.join() === 'ai_org_key' && /mistral\.ai/.test(vuAutre.u) && vuAutre.auth === 'Bearer cle-de-l-etablissement-0000', { j: r.j, t: globalThis.__tables, vuAutre });
t('établissement : sa consigne pour CET usage est ajoutée par le serveur à la fin de la demande ; celle d’un autre usage ne l’est pas', JSON.stringify(vuAutre.body).includes('Bonjour\\n\\n=== CONSIGNE DE L’ÉTABLISSEMENT ===\\nCitez toujours la source.') && !/CONSIGNE[^"]*\\nx/.test(JSON.stringify(vuAutre.body)), vuAutre.body);
t('établissement : les tokens sont comptés avec la part de l’établissement', r.rpc[1] && r.rpc[1].nom === 'ia_tok_srv' && r.rpc[1].args.p_etab === true && r.rpc[1].args.p_in === 300, r.rpc);
globalThis.__encEtab = await outils.sceller(k, 'u1', 'mistral', 'cle-recopiee-d-un-compte-0000');
r = await call(ask({ provider: 'mistral', model: 'mistral-large' })); t('une clé de compte recopiée dans la table de l’établissement ne s’ouvre pas (« cle »), rien ne part', r.j.err === 'cle', r.j);
// la clé de l'établissement se range par l'administrateur seul ; une clé personnelle respecte les règles
globalThis.fetch = async () => new Response(JSON.stringify({ data: [{ id: 'mistral-large' }, { id: 'mistral-small' }] }), { status: 200, headers: { 'content-type': 'application/json' } });
globalThis.__db = (qui, nom) => nom === 'ia_etab_tick' ? { data: { ok: false, err: 'refuse' } } : { data: null };
r = await call({ a: 'key', scope: 'etab', provider: 'mistral', key: 'une-cle-mistral-de-test-0000' });
t('clé d’établissement : un compte qui n’est pas administrateur est refusé avant tout fournisseur, rien n’est rangé', r.s === 403 && r.j.err === 'refuse' && r.rpc.length === 1 && r.rpc[0].nom === 'ia_etab_tick' && r.rpc[0].qui === 'moi', r);
globalThis.__db = (qui, nom) => nom === 'ia_etab_tick' ? { data: { ok: true, uid: 'adm' } } : { data: null };
r = await call({ a: 'key', scope: 'etab', provider: 'mistral', key: 'une-cle-mistral-de-test-0000' });
{ const put = r.rpc.find(x => x.nom === 'ia_etab_put_srv'), ouverte = put ? await outils.ouvrir(k, 'etab', 'mistral', put.args.p_enc) : null, autre = put ? await outils.ouvrir(k, 'adm', 'mistral', put.args.p_enc) : 'x';
  t('clé d’établissement : vérifiée chez le fournisseur, chiffrée liée à « etab » (pas au compte de l’administrateur), rangée par la clé de service ; la réponse n’en rend que 4 caractères', r.j.ok && r.j.hint === '0000' && !!put && put.qui === 'admin' && ouverte === 'une-cle-mistral-de-test-0000' && autre === null && !JSON.stringify(r.j).includes('une-cle') && !('p_uid' in put.args), { j: r.j, put: put && Object.keys(put.args) }); }
r = await call({ a: 'key', scope: 'autre', provider: 'mistral', key: 'une-cle-mistral-de-test-0000' }); t('une portée inconnue est refusée', r.s === 400, r);
globalThis.__db = (qui, nom) => nom === 'ia_tick' ? { data: { ok: true, uid: 'u1' } } : nom === 'ia_me' ? { data: { etab: { perso: false, four: ['mistral'] } } } : { data: null };
r = await call({ a: 'key', provider: 'mistral', key: 'une-cle-mistral-de-test-0000' }); t('clé personnelle : refusée (« regle ») quand l’établissement ne la permet pas — avant de la faire vérifier, rien n’est rangé', r.j.err === 'regle' && r.s === 403 && !r.rpc.some(x => /put/.test(x.nom)), r);
globalThis.__db = (qui, nom) => nom === 'ia_tick' ? { data: { ok: true, uid: 'u1' } } : nom === 'ia_me' ? { data: { etab: { perso: true, four: ['mistral'] } } } : { data: null };
r = await call({ a: 'key', provider: 'openai', key: 'une-cle-openai-de-test-00000' }); t('clé personnelle : refusée pour un fournisseur que l’établissement n’admet pas', r.j.err === 'regle' && !r.rpc.some(x => /put/.test(x.nom)), r);
r = await call({ a: 'key', provider: 'mistral', key: 'une-cle-mistral-de-test-0000' }); t('clé personnelle : acceptée pour un fournisseur admis', r.j.ok === true && r.rpc.some(x => x.nom === 'ia_key_put_srv'), r);
// 7. A899 — la bibliothèque de l'élément voyage avec la demande ; fermée à l'IA, la base refuse avant tout fournisseur.
globalThis.__vuClaude = null; globalThis.__db = (qui, nom, a) => nom === 'ia_take' ? (a.p_lib === 'lib-fermee' ? { data: { ok: false, err: 'bibliotheque' } } : { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 60, src: 'perso' } }) : { data: null };
globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: 'ok' }] };
r = await call(ask({ lib: 'lib-fermee' })); t('bibliothèque fermée à l’IA : refusée (403, « bibliotheque ») avant tout fournisseur', r.s === 403 && r.j.err === 'bibliotheque' && r.rpc[0].args.p_lib === 'lib-fermee' && globalThis.__vuClaude === null, r);
r = await call(ask({ lib: 'lib-ouverte' })); t('bibliothèque ouverte : la demande part, la bibliothèque a été déclarée à la base', r.j.ok && r.rpc[0].args.p_lib === 'lib-ouverte', r);
r = await call(ask({})); t('sans bibliothèque (Perso) : rien n’est déclaré', r.j.ok && !('p_lib' in r.rpc[0].args), r.rpc);
r = await call(ask({ lib: 'un id; drop' })); t('un identifiant de bibliothèque hors forme est refusé avant la base', r.s === 400 && r.rpc.length === 0, r);
globalThis.__db = (qui, nom, a) => nom === 'ia_take' ? ('p_lib' in a ? { error: { message: 'function does not exist' } } : { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 60 } }) : { data: null };
r = await call(ask({ lib: 'lib-ouverte' })); t('schéma d’avant (sans p_lib) : la demande est rejouée sans la bibliothèque', r.j.ok && r.rpc.filter(x => x.nom === 'ia_take').length === 2 && !('p_lib' in r.rpc[1].args), r.rpc);
// 8. A1043 — l'article joint : son texte remplace le résumé, le PDF part chez qui le lit, rien n'est cherché sur PubMed.
{ const art = 'Texte de l’article. '.repeat(30), pdf = Buffer.from('%PDF-1.7 un petit document').toString('base64');
  let vuPubmed = false; globalThis.fetch = async () => { vuPubmed = true; return new Response('', { status: 500 }); };
  globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 60, src: 'perso' } } : { data: null };
  globalThis.__encEtab = null; globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: '{"points":[]}' }] }; globalThis.__vuClaude = null;
  r = await call(ask({ task: 'lire', doc: { t: art, pdf } }));
  const c = globalThis.__vuClaude && globalThis.__vuClaude.messages[0].content;
  t('article + PDF chez Claude : sans numéro PubMed, PubMed n’est pas appelé, le PDF part en document, le texte de l’article suit la demande', r.j.ok && r.j.art === true && r.j.pdf === true && !vuPubmed && Array.isArray(c) && c[0].type === 'document' && c[0].source.data === pdf && c[1].text.includes('=== ARTICLE') && c[1].text.includes('Texte de l’article.') && !('abs' in r.j), { j: r.j, c });
  r = await call(ask({ task: 'lire', doc: { t: art } }));
  t('article sans PDF : la demande est du texte seul', r.j.ok && r.j.pdf === false && typeof globalThis.__vuClaude.messages[0].content === 'string', r.j);
  r = await call(ask({ task: 'lire', doc: { t: 'trop court' } })); t('un texte d’article trop court est refusé avant la base', r.s === 400 && r.rpc.length === 0, r);
  r = await call(ask({ task: 'lire', doc: { t: art, pdf: Buffer.from('<html>pas un pdf</html>').toString('base64') } })); t('un « PDF » qui ne commence pas par %PDF est refusé', r.s === 400 && r.rpc.length === 0, r);
  r = await call(ask({ task: 'relire', doc: { t: art } })); t('un article hors d’une lecture est refusé', r.s === 400, r);
  r = await call(ask({ task: 'lire', pmid: '401', auto: 5, doc: { t: art } })); t('une lecture d’office ne porte jamais d’article', r.s === 400, r);
  const gros = 'x'.repeat(300_000); r = await call(ask({ task: 'relire', prompt: gros.slice(0, 100_000), q: gros })); t('sans article, un corps de plus de 200 Kio reste refusé', r.s === 400 && r.rpc.length === 0, r);
  globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'mistral', model: 'mistral-large', n: 1, max: 60, src: 'perso' } } : { data: null };
  globalThis.__encEtab = null; let vuM = null;
  globalThis.fetch = async (u, o) => { vuM = JSON.parse(o.body); return new Response(JSON.stringify({ choices: [{ message: { content: 'ok' }, finish_reason: 'stop' }] }), { status: 200, headers: { 'content-type': 'application/json' } }); };
  globalThis.__enc = await outils.sceller(k, 'u1', 'mistral', 'une-cle-mistral-de-test-0000');
  r = await call(ask({ task: 'lire', provider: 'mistral', model: 'mistral-large', doc: { t: art, pdf } }));
  t('chez Mistral, le PDF ne part pas : le texte seul, et la réponse le dit (pdf:false)', r.j.ok && r.j.pdf === false && typeof vuM.messages[0].content === 'string' && !JSON.stringify(vuM).includes(pdf), { j: r.j, vuM });
  globalThis.__enc = await outils.sceller(k, 'u1', 'claude', 'sk-ant-une-cle-de-test-0000'); }
// 9. A1045 — les termes MeSH d'un protocole : la tâche `mesh` est admise, sans numéro PubMed, sans article ; rien n'est cherché sur PubMed.
{ let vuPubmed = false; const f0 = globalThis.fetch; globalThis.fetch = async (...x) => { vuPubmed = true; return f0(...x); };
  globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 60, src: 'perso' } } : { data: null };
  globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: '{"t":["Ankle Injuries",""]}' }] }; globalThis.__vuClaude = null;
  r = await call(ask({ task: 'mesh', prompt: '=== SUJETS ===\n1. Entorse de cheville\n2. Orientation' }));
  t('tâche « mesh » : admise, la réponse rendue telle quelle, PubMed pas appelé', r.j.ok && r.j.text.includes('Ankle Injuries') && !vuPubmed && !('abs' in r.j), r.j);
  r = await call(ask({ task: 'mesh', doc: { t: 'Texte de l’article. '.repeat(30) } })); t('tâche « mesh » : jamais d’article', r.s === 400, r);
  r = await call(ask({ task: 'mesh', auto: 5 })); t('tâche « mesh » : jamais d’office', r.s === 400, r);
  globalThis.fetch = f0; }
// 10. v6.41 — CRÉER UNE AIDE AVEC L'IA : `aide` et `revue` portent leurs sources (texte et fichiers), sortie longue.
{ const src = 'Texte de la recommandation. '.repeat(20), pdf = Buffer.from('%PDF-1.7 une source').toString('base64'), png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 1, 2]).toString('base64');
  globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 60, src: 'perso' } } : { data: null };
  globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: '{"title":"x"}' }] }; globalThis.__vuClaude = null;
  r = await call(ask({ task: 'aide', doc: { t: src, f: [{ m: 'application/pdf', b: pdf }, { m: 'image/png', b: png }] } }));
  const c = globalThis.__vuClaude && globalThis.__vuClaude.messages[0].content;
  t('A1301 · aide chez Claude : les sources avant la demande et marquées pour le cache, la demande en dernier, sans marque', Array.isArray(c) && c.length === 4 && c[2].text.startsWith('=== SOURCES') && c[2].cache_control && c[2].cache_control.type === 'ephemeral' && !c[3].cache_control && !c[0].cache_control && !c[1].cache_control, c && c.map((b) => ({ t: b.type, cc: !!b.cache_control })));
  t('aide chez Claude : le PDF en document, l’image en image, le texte des sources, 32 000 tokens de sortie', r.j.ok && r.j.pdf === true && Array.isArray(c) && c[0].type === 'document' && c[1].type === 'image' && c[1].source.media_type === 'image/png' && c[2].text.includes('=== SOURCES') && globalThis.__vuClaude.max_tokens === 32000, { j: r.j, c, mt: globalThis.__vuClaude && globalThis.__vuClaude.max_tokens });
  r = await call(ask({ task: 'aide', doc: { t: '', f: [{ m: 'image/png', b: png }] } })); t('aide d’après une image seule : admise', r.j.ok, r);
  { const c1 = globalThis.__vuClaude.messages[0].content; t('A1301 · aide d’après des fichiers seuls : le dernier fichier marqué pour le cache', Array.isArray(c1) && c1.length === 2 && c1[0].cache_control && !c1[1].cache_control, c1 && c1.map((b) => ({ t: b.type, cc: !!b.cache_control }))); }
  r = await call(ask({ task: 'relire' })); t('A1301 · une tâche courte n’est pas marquée pour le cache', typeof globalThis.__vuClaude.messages[0].content === 'string', globalThis.__vuClaude.messages[0].content);
  r = await call(ask({ task: 'aide' })); t('aide sans sources : refusée avant la base', r.s === 400 && r.rpc.length === 0, r);
  r = await call(ask({ task: 'aide', doc: { t: 'court' } })); t('aide sans texte suffisant ni fichier : refusée', r.s === 400 && r.rpc.length === 0, r);
  r = await call(ask({ task: 'aide', doc: { t: src, f: [{ m: 'image/gif', b: png }] } })); t('un type de fichier hors liste est refusé', r.s === 400 && r.rpc.length === 0, r);
  r = await call(ask({ task: 'aide', doc: { t: src, f: [{ m: 'image/png', b: pdf }] } })); t('un fichier dont l’en-tête ne répond pas à son type est refusé', r.s === 400 && r.rpc.length === 0, r);
  r = await call(ask({ task: 'aide', doc: { t: src, f: Array(9).fill({ m: 'image/png', b: png }) } })); t('plus de 8 fichiers : refusé', r.s === 400, r);
  r = await call(ask({ task: 'lire', doc: { t: src, f: [{ m: 'image/png', b: png }] } })); t('une lecture ne porte jamais de liste de fichiers', r.s === 400, r);
  // v6.44 (A1288) : `proto` écrit un protocole d'après les mêmes sources, sous les mêmes bornes.
  r = await call(ask({ task: 'proto', doc: { t: src, f: [{ m: 'application/pdf', b: pdf }] } }));
  t('proto chez Claude : le PDF en document, le texte des sources après la demande, 32 000 tokens de sortie', r.j.ok && globalThis.__vuClaude.messages[0].content[0].type === 'document' && globalThis.__vuClaude.max_tokens === 32000, r.j);
  r = await call(ask({ task: 'proto' })); t('proto sans sources : refusé avant la base', r.s === 400 && r.rpc.length === 0, r);
  r = await call(ask({ task: 'proto', auto: 5, doc: { t: src } })); t('proto d’office : refusé', r.s === 400, r);
  r = await call(ask({ task: 'revue', doc: { t: src } }));
  t('revue : admise avec ses sources, texte seul ; une revue jamais d’office', r.j.ok && (c => Array.isArray(c) && c.every((b) => b.type === 'text'))(globalThis.__vuClaude.messages[0].content), r);   // A1301 : texte seul, en deux blocs (sources, puis la demande)
  r = await call(ask({ task: 'revue', auto: 5, doc: { t: src } })); t('revue d’office : refusée', r.s === 400, r);
  const gros = 'y'.repeat(110_000); r = await call(ask({ task: 'aide', doc: { t: gros, f: [{ m: 'application/pdf', b: pdf }] }, prompt: 'Écris' }));
  t('aide : un corps de plus de 200 Kio est admis quand il porte ses sources', r.j.ok, r.s);
  globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: 'z'.repeat(150_000) }] };
  r = await call(ask({ task: 'aide', doc: { t: src } })); t('aide : une réponse de 150 000 caractères n’est pas « coupée »', r.j.ok, r.j.err);
  // A1300 : une aide répond tout de suite (la ligne ne reste jamais muette 150 s), le JSON suit ses espaces de tête ;
  // un refus du fournisseur arrive dans le corps, statut 200.
  { globalThis.__claudeMs = 400; const t0 = Date.now();
    const res = await handler(new Request('https://x/functions/v1/ia', { method: 'POST', headers: { origin: 'https://app.test', authorization: 'Bearer ' + 'a'.repeat(40), 'content-type': 'application/json' }, body: JSON.stringify(ask({ task: 'aide', doc: { t: src } })) }));
    const tot = Date.now() - t0, rd = res.body.getReader(), c1 = new TextDecoder().decode((await rd.read()).value);
    let reste = ''; for (;;) { const x = await rd.read(); if (x.done) break; reste += new TextDecoder().decode(x.value); }
    const j = JSON.parse(c1 + reste); globalThis.__claudeMs = 0;
    t('aide : la réponse part avant celle du fournisseur, un espace d’abord, le JSON ensuite', res.status === 200 && tot < 300 && c1 === ' ' && j.ok === true, { tot, c1, s: res.status }); }
  globalThis.__claude = { stop_reason: 'refusal', content: [] };
  r = await call(ask({ task: 'aide', doc: { t: src } })); t('aide : un refus du fournisseur se lit dans le corps (statut 200)', r.s === 200 && r.j.ok === false && r.j.err === 'refus', r);
  r = await call(ask({ task: 'relire' })); t('une tâche courte garde sa réponse d’un bloc et son statut', r.s === 422 && r.j.err === 'refus', r);
  globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: 'z'.repeat(150_000) }] };
  globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: true, uid: 'u1', provider: 'mistral', model: 'mistral-large', n: 1, max: 60, src: 'perso' } } : { data: null };
  globalThis.__enc = await outils.sceller(k, 'u1', 'mistral', 'une-cle-mistral-de-test-0000');
  let vuM = null; const f0 = globalThis.fetch;
  globalThis.fetch = async (u, o) => { vuM = JSON.parse(o.body); return new Response(JSON.stringify({ choices: [{ message: { content: 'ok' }, finish_reason: 'stop' }] }), { status: 200, headers: { 'content-type': 'application/json' } }); };
  r = await call(ask({ task: 'aide', provider: 'mistral', model: 'mistral-large', doc: { t: '', f: [{ m: 'image/png', b: png }] } }));
  t('chez Mistral, une image seule ne se lit pas : « lecture », rien ne part', r.j.err === 'lecture' && vuM === null, { j: r.j, vuM });
  r = await call(ask({ task: 'aide', provider: 'mistral', model: 'mistral-large', doc: { t: src, f: [{ m: 'application/pdf', b: pdf }] } }));
  t('chez Mistral : le texte des sources part, les fichiers non', r.j.ok && r.j.pdf === false && typeof vuM.messages[0].content === 'string' && !JSON.stringify(vuM).includes(pdf), r.j);
  globalThis.fetch = f0; globalThis.__enc = await outils.sceller(k, 'u1', 'claude', 'sk-ant-une-cle-de-test-0000'); }
// 5. Les autres fournisseurs : les champs d'usage de chacun.
const autres = await import(R + 'autres.ts'), sig = AbortSignal.timeout(5000);
globalThis.fetch = async () => new Response(JSON.stringify({ choices: [{ message: { content: 'salut' }, finish_reason: 'stop' }], usage: { prompt_tokens: 900, completion_tokens: 40 } }), { status: 200, headers: { 'content-type': 'application/json' } });
for (const p of ['openai', 'mistral']) { const x = await autres.autreAsk(p, 'cle', 'm', 'prompt', sig); t(p + ' : prompt_tokens / completion_tokens lus', x.ok && x.tin === 900 && x.tout === 40, x); }
globalThis.fetch = async () => new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: 'salut' }] }, finishReason: 'STOP' }], usageMetadata: { promptTokenCount: 700, candidatesTokenCount: 30 } }), { status: 200, headers: { 'content-type': 'application/json' } });
{ const x = await autres.autreAsk('gemini', 'cle', 'm', 'prompt', sig); t('gemini : promptTokenCount / candidatesTokenCount lus', x.ok && x.tin === 700 && x.tout === 30, x); }
{ let vu = null; const f0 = globalThis.fetch; globalThis.fetch = async (u, o) => { vu = JSON.parse(o.body); return f0(u, o); };
  await autres.autreAsk('gemini', 'cle', 'm', 'prompt', sig, 'JVBERi0xLjc=');
  t('gemini : le PDF part en inlineData application/pdf, avant le texte', vu.contents[0].parts[0].inlineData.mimeType === 'application/pdf' && vu.contents[0].parts[1].text === 'prompt', vu);
  globalThis.fetch = async (u, o) => { vu = JSON.parse(o.body); return new Response(JSON.stringify({ choices: [{ message: { content: 'ok' }, finish_reason: 'stop' }] }), { status: 200, headers: { 'content-type': 'application/json' } }); };
  await autres.autreAsk('openai', 'cle', 'm', 'prompt', sig, 'JVBERi0xLjc=');
  t('chatgpt : le PDF part en fichier (data:application/pdf;base64)', vu.messages[0].content[0].type === 'file' && vu.messages[0].content[0].file.file_data === 'data:application/pdf;base64,JVBERi0xLjc=', vu);
  await autres.autreAsk('mistral', 'cle', 'm', 'prompt', sig, 'JVBERi0xLjc=');
  t('mistral : même appelé avec un PDF, il ne le transmet pas', typeof vu.messages[0].content === 'string', vu);
  globalThis.fetch = async (u, o) => { vu = JSON.parse(o.body); return new Response(JSON.stringify({ choices: [{ message: { content: 'ok' }, finish_reason: 'stop' }] }), { status: 200, headers: { 'content-type': 'application/json' } }); };
  await autres.autreAsk('openai', 'cle', 'm', 'prompt', sig, [{ m: 'image/jpeg', b: '/9j/AAAA' }]);
  t('chatgpt : une image part en image_url (data:image/jpeg;base64)', vu.messages[0].content[0].type === 'image_url' && vu.messages[0].content[0].image_url.url === 'data:image/jpeg;base64,/9j/AAAA', vu);
  globalThis.fetch = async (u, o) => { vu = JSON.parse(o.body); return f0(u, o); };
  await autres.autreAsk('gemini', 'cle', 'm', 'prompt', sig, [{ m: 'image/webp', b: 'UklGRAAA' }]);
  t('gemini : une image part en inlineData de son type', vu.contents[0].parts[0].inlineData.mimeType === 'image/webp', vu); }
// 12. A2222 — la réservation : une demande en cours ailleurs est refusée (`deja`), rien n'est payé ; elle se rend quand la demande échoue.
{ const oui = { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 60, src: 'perso' }, noms = x => x.rpc.map(y => y.nom).join();
  globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: 'ok' }] }; globalThis.__vuClaude = null;
  globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: { ok: false, err: 'deja', fait: true } } : { data: null };
  r = await call(ask({ task: 'cas', cle: 'cas:2027-1:smur' })); t('réservée ailleurs : 409, « deja », aucun fournisseur appelé, aucune réservation rendue', r.s === 409 && r.j.err === 'deja' && r.j.fait === true && r.rpc[0].args.p_cle === 'cas:2027-1:smur' && globalThis.__vuClaude === null && noms(r) === 'ia_take', r);
  globalThis.__db = (qui, nom) => nom === 'ia_take' ? { data: oui } : { data: null };
  r = await call(ask({ task: 'cas', cle: 'cas:2027-1:smur' })); t('un cas écrit garde sa réservation (le temps que le texte arrive au compte)', r.j.ok && noms(r) === 'ia_take', r.rpc);
  r = await call(ask({ task: 'cas' })); t('sans clé (app d’avant, geste voulu) : rien n’est réservé', r.j.ok && !('p_cle' in r.rpc[0].args), r.rpc);
  for (const [task, cle] of [['cas', 'lire:pm:1'], ['relire', 'lire:pm:1'], ['cas', 'cas:2027-1:autre'], ['constructor', 'x']]) { r = await call(ask({ task, cle })); t('une clé qui n’est pas celle de l’usage est refusée avant la base (' + task + ', ' + cle + ')', r.s === 400 && !r.rpc.length, r); }
  globalThis.__claude = { stop_reason: 'end_turn', content: [] };
  r = await call(ask({ task: 'cas', cle: 'cas:2027-1:smur' })); t('une demande qui échoue rend la réservation, par la clé de service', r.j.ok === false && r.rpc.at(-1).nom === 'ia_resa_rend_srv' && r.rpc.at(-1).qui === 'admin' && JSON.stringify(r.rpc.at(-1).args) === '{"p_uid":"u1","p_cle":"cas:2027-1:smur"}', r);
  globalThis.__claude = { stop_reason: 'end_turn', content: [{ type: 'text', text: 'ok' }] };
  r = await call(ask({ task: 'aide', doc: { t: 'x'.repeat(300) }, cle: 'ecrire:t1' })); t('un texte écrit rend la réservation : un second tour peut suivre', r.j.ok && r.rpc.at(-1).nom === 'ia_resa_rend_srv', { j: r.j, n: noms(r) });
  globalThis.__db = (qui, nom, a) => nom === 'ia_take' ? ('p_cle' in a ? { error: { message: 'function does not exist' } } : { data: oui }) : { data: null };
  r = await call(ask({ task: 'cas', cle: 'cas:2027-1:smur', cap: 30 })); t('schéma d’avant : rejouée sans réservation, avec le plafond', r.j.ok && noms(r) === 'ia_take,ia_take' && r.rpc[1].args.p_cap === 30 && !('p_cle' in r.rpc[1].args), r.rpc); }
console.log(ko ? '\n✗ ' + ko + ' échec(s) — fonction `ia`' : '\n✓ fonction `ia` : tout est vert');
process.exit(ko ? 1 : 0);
