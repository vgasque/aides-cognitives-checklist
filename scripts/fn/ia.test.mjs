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
// 5. Les autres fournisseurs : les champs d'usage de chacun.
const autres = await import(R + 'autres.ts'), sig = AbortSignal.timeout(5000);
globalThis.fetch = async () => new Response(JSON.stringify({ choices: [{ message: { content: 'salut' }, finish_reason: 'stop' }], usage: { prompt_tokens: 900, completion_tokens: 40 } }), { status: 200, headers: { 'content-type': 'application/json' } });
for (const p of ['openai', 'mistral']) { const x = await autres.autreAsk(p, 'cle', 'm', 'prompt', sig); t(p + ' : prompt_tokens / completion_tokens lus', x.ok && x.tin === 900 && x.tout === 40, x); }
globalThis.fetch = async () => new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: 'salut' }] }, finishReason: 'STOP' }], usageMetadata: { promptTokenCount: 700, candidatesTokenCount: 30 } }), { status: 200, headers: { 'content-type': 'application/json' } });
{ const x = await autres.autreAsk('gemini', 'cle', 'm', 'prompt', sig); t('gemini : promptTokenCount / candidatesTokenCount lus', x.ok && x.tin === 700 && x.tout === 30, x); }
console.log(ko ? '\n✗ ' + ko + ' échec(s) — fonction `ia`' : '\n✓ fonction `ia` : tout est vert');
process.exit(ko ? 1 : 0);
