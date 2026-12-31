// UN SUPABASE DE POCHE pour les essais (A2085) : le VRAI `supabase/schema.sql` (politiques, déclencheurs, fonctions) dans un
// Postgres en mémoire (PGlite, WebAssembly), et devant lui ce que l'app appelle : `auth`, `rest`, `storage`. Rien d'autre que
// Node ; aucun compte réel, aucune adresse extérieure, tout part à l'arrêt. Il n'écoute que cette machine.
//   npm i --prefix /tmp/pglite @electric-sql/pglite      (hors du dépôt : ce n'est pas une dépendance de l'app)
//   PGLITE=/tmp/pglite/node_modules/@electric-sql/pglite node natif/outils/serveur/serveur.mjs [port, 8770] [secondes d'un jeton, 3600]
// Tout e-mail se connecte avec le code 12345678 (12345679 : refusé). Commandes d'essai, en POST sur /essai/… :
//   sql {q}               exécuter en propriétaire (semer, regarder) ;  comptes [{email, statut, admin, createur}]
//   panne {motif, mode, ms, fois, methode}   mode : coupure · 500 · page · lent · perdue (exécutée, réponse perdue)
//   journal               les requêtes reçues depuis la dernière lecture ;  vide : tout remettre à neuf
import http from 'http'; import fs from 'fs'; import crypto from 'crypto'; import path from 'path'; import { fileURLToPath, pathToFileURL } from 'url';
const ICI = path.dirname(fileURLToPath(import.meta.url)), RACINE = path.resolve(ICI, '../../..');
const PG = process.env.PGLITE; if (!PG) { console.error('PGLITE : le chemin de @electric-sql/pglite (voir en tête)'); process.exit(2); }
const { PGlite } = await import(pathToFileURL(PG + '/dist/index.js')), { pgcrypto } = await import(pathToFileURL(PG + '/dist/contrib/pgcrypto.js'));
const PORT = +(process.argv[2] || 8770), VIE = +(process.argv[3] || 3600), CODE = '12345678', SECRET = crypto.randomBytes(16);
let db, fichiers, types, pannes = [], journal = [], file = Promise.resolve();
const seul = f => (file = file.catch(() => {}).then(f));   // une connexion : une requête à la fois
async function neuf() {
  db = new PGlite({ extensions: { pgcrypto } }); fichiers = new Map(); pannes = []; journal = [];
  for (const f of [ICI + '/socle.sql', RACINE + '/supabase/schema.sql']) await db.exec(fs.readFileSync(f, 'utf8'));
  await db.exec("set timezone='UTC'");
  types = Object.create(null);
  for (const r of (await db.query(`select p.proname n, p.proargnames a, array(select format_type(t,null) from unnest(p.proargtypes) t) t, p.proretset s, p.prorettype::regtype::text r, tt.typtype k
      from pg_proc p join pg_type tt on tt.oid=p.prorettype where p.pronamespace='public'::regnamespace and p.prokind='f'`)).rows) (types[r.n] ||= []).push(r);
}
await neuf();

// ------------------------------------------------------------------ le jeton
const b64 = x => Buffer.from(x).toString('base64url'), sig = s => crypto.createHmac('sha256', SECRET).update(s).digest('base64url');
const jwt = c => { const s = b64('{"alg":"HS256","typ":"JWT"}') + '.' + b64(JSON.stringify(c)); return s + '.' + sig(s); };
function claims(req) {
  const t = (req.headers.authorization || '').replace(/^Bearer /, ''), p = t.split('.');
  if (p.length !== 3) return { role: 'anon' };
  if (sig(p[0] + '.' + p[1]) !== p[2]) return null;
  const c = JSON.parse(Buffer.from(p[1], 'base64url')); return c.exp * 1000 < Date.now() ? null : c;
}
class Refus extends Error { constructor(s, j) { super(JSON.stringify(j)); this.s = s; this.j = j; } }
const HTTP = { 42501: 403, 23505: 409, 23503: 409, '42P01': 404, 42883: 404, P0001: 400, '40001': 409 };
async function comme(c, f) {
  try { return await db.transaction(async tx => {
    await tx.query("select set_config('request.jwt.claims',$1,true)", [JSON.stringify(c)]);
    await tx.exec('set local role ' + (c.role === 'authenticated' ? 'authenticated' : 'anon')); return f(tx); });
  } catch (e) { if (e instanceof Refus) throw e;
    throw new Refus(c.role === 'anon' && e.code === '42501' ? 401 : HTTP[e.code] || 400, { code: e.code, details: e.detail || null, hint: e.hint || null, message: e.message }); }
}
const jeton = async (uid, email, sid) => { const n = Math.floor(Date.now() / 1000), r = crypto.randomBytes(9).toString('base64url');
  await db.query('insert into auth.refresh_tokens(token,user_id,session_id) values($1,$2,$3)', [r, uid, sid]);
  return { access_token: jwt({ sub: uid, email, role: 'authenticated', aud: 'authenticated', session_id: sid, aal: 'aal1', is_anonymous: false, iat: n, exp: n + VIE, amr: [{ method: 'otp', timestamp: n }] }),
    token_type: 'bearer', expires_in: VIE, expires_at: n + VIE, refresh_token: r, user: { id: uid, email, aud: 'authenticated', role: 'authenticated' } }; };
const compte = async email => { const e = String(email).trim().toLowerCase();
  const r = await db.query('insert into auth.users(email,email_confirmed_at) values($1,now()) on conflict(email) do update set updated_at=now() returning id', [e]); return { id: r.rows[0].id, email: e }; };

async function auth(req, u, corps) {
  const p = u.pathname.slice(8);
  if (p === '/health') return [200, { name: 'GoTrue' }];
  if (p === '/otp') { if (!/^[^@\s]+@[^@\s]+$/.test(corps.email || '')) throw new Refus(400, { code: 400, error_code: 'validation_failed', msg: 'Unable to validate email address: invalid format' }); return [200, {}]; }
  if (p === '/verify') { if (corps.token !== CODE) throw new Refus(403, { code: 403, error_code: 'otp_expired', msg: 'Token has expired or is invalid' });
    const c = await compte(corps.email), s = crypto.randomUUID(); await db.query('insert into auth.sessions(id,user_id) values($1,$2)', [s, c.id]); return [200, await jeton(c.id, c.email, s)]; }
  if (p === '/token') { const r = (await db.query('select t.*,s.id sid,x.email from auth.refresh_tokens t join auth.sessions s on s.id=t.session_id join auth.users x on x.id=s.user_id where token=$1', [corps.refresh_token || ''])).rows[0];
    if (!r || r.revoked) throw new Refus(400, { code: 400, error_code: r ? 'refresh_token_already_used' : 'refresh_token_not_found', msg: 'Invalid Refresh Token' });
    await db.query('update auth.refresh_tokens set revoked=true,updated_at=now() where id=$1', [r.id]); return [200, await jeton(r.user_id, r.email, r.sid)]; }
  if (p === '/logout') { const c = claims(req); if (c?.session_id) await db.query('delete from auth.sessions where id=$1', [c.session_id]); return [204]; }
  throw new Refus(404, { code: 404, msg: 'not found' });
}

// ------------------------------------------------------------------ rest
const nom = s => { if (!/^[a-z_][a-z0-9_]*$/.test(s)) throw new Refus(400, { code: 'PGRST100', message: 'nom ' + s }); return '"' + s + '"'; };
const lit = s => "'" + String(s).replaceAll("'", "''") + "'";
function filtre(cle, v) {
  const k = 't.' + nom(cle);
  const m = /^(not\.)?(eq|neq|gt|gte|lt|lte|is|in)\.([\s\S]*)$/.exec(v); if (!m) throw new Refus(400, { code: 'PGRST100', message: 'filtre ' + cle + '=' + v });
  const o = { eq: '=', neq: '<>', gt: '>', gte: '>=', lt: '<', lte: '<=' }[m[2]];
  const x = m[2] === 'is' ? k + ' is ' + (['null', 'true', 'false'].includes(m[3]) ? m[3] : 'null')
    : m[2] === 'in' ? k + ' in (' + ((m[3].slice(1, -1).match(/"(?:[^"\\]|\\.)*"|[^,]+/g) || []).map(s => lit(s[0] === '"' ? s.slice(1, -1).replace(/\\(.)/g, '$1') : s)).join(',') || 'null') + ')' : k + o + lit(m[3]);
  return m[1] ? 'not(' + x + ')' : x;
}
const colonnes = s => (s.match(/[a-z_0-9*]+(\([^)]*\))?/g) || []).map(c => { const m = /^(\w+)\((.*)\)$/.exec(c); if (!m) return c === '*' ? 't.*' : 't.' + nom(c);
  return `(select row_to_json(x) from (select ${m[2].split(',').map(nom).join(',')} from public.${nom(m[1])} where id=t.library_id) x) as ${nom(m[1])}`; }).join(',');
async function rest(req, u, corps) {
  const c = claims(req); if (!c) throw new Refus(401, { code: 'PGRST303', message: 'JWT expired' });
  const T = u.pathname.slice(9), q = u.searchParams, prefer = req.headers.prefer || '';
  if (T.startsWith('rpc/')) {
    const n = T.slice(4), arg = corps || {}, cles = Object.keys(arg);
    const f = (types[n] || []).find(f => cles.every(k => (f.a || []).includes(k))); 
    if (!f) throw new Refus(404, { code: 'PGRST202', message: `Could not find the function public.${n}(${cles.join(', ')}) in the schema cache` });
    const de = cles.length ? ` from json_to_record($1::json) as x(${cles.map(k => nom(k) + ' ' + f.t[f.a.indexOf(k)]).join(',')})` : '', app = `public.${nom(n)}(${cles.map(k => nom(k) + '=>x.' + nom(k)).join(',')})`;
    const args = cles.length ? [JSON.stringify(arg)] : [];
    return comme(c, async tx => {
      if (f.r === 'void') { await tx.query('select ' + app + de, args); return [204]; }
      const objet = f.r === 'record' || f.k === 'c';
      const r = f.s ? await tx.query(`select coalesce(json_agg(r),'[]')::text j from (select ${objet ? 'z.*' : 'z'} from ${cles.length ? de.slice(6) + ' cross join lateral ' : ''}${app} z) r`, args) : await tx.query(`select to_json(${app})::text j${de}`, args);
      return [200, r.rows[0].j ?? 'null', 1]; });
  }
  const t = 'public.' + nom(T), ou = []; for (const [k, v] of q) if (!['select', 'order', 'limit', 'offset', 'on_conflict', 'columns'].includes(k)) ou.push(filtre(k, v));
  const w = ou.length ? ' where ' + ou.join(' and ') : '', rep = prefer.includes('return=representation');
  const rendre = (r, s) => rep ? [s, r.rows.map(x => x.j)] : [s === 201 ? 201 : 204];
  return comme(c, async tx => {
    if (req.method === 'GET') {
      const ord = q.get('order'), o = ord ? ' order by ' + ord.split(',').map(x => { const [a, ...r] = x.split('.'); return nom(a) + (r.includes('desc') ? ' desc' : ' asc') + (r.includes('nullsfirst') ? ' nulls first' : ''); }).join(',') : '';
      const r = await tx.query(`select coalesce(json_agg(r),'[]')::text j from (select ${colonnes(q.get('select') || '*')} from ${t} t${w}${o} limit ${Math.min(1000, +(q.get('limit') || 1000))} offset ${+(q.get('offset') || 0)}) r`);
      return [200, r.rows[0].j, 1];
    }
    if (req.method === 'DELETE') return rendre(await tx.query(`delete from ${t} t${w}${rep ? ' returning to_json(t.*) j' : ''}`), 200);
    if (req.method === 'PATCH') { const k = Object.keys(corps); return rendre(await tx.query(`update ${t} t set ${k.map(x => nom(x) + '=x.' + nom(x)).join(',')} from json_populate_record(null::${t},$1::json) x${w}${rep ? ' returning to_json(t.*) j' : ''}`, [JSON.stringify(corps)]), 200); }
    const L = Array.isArray(corps) ? corps : [corps]; if (!L.length) return [201];
    const k = Object.keys(L[0]);
    if (L.some(x => Object.keys(x).sort().join() !== [...k].sort().join())) throw new Refus(400, { code: 'PGRST102', message: 'All object keys must match' });
    let suite = '';
    if (/resolution=(merge|ignore)/.test(prefer)) {
      const pk = q.get('on_conflict')?.split(',') || (await tx.query("select a.attname n from pg_index i join pg_attribute a on a.attrelid=i.indrelid and a.attnum=any(i.indkey) where i.indrelid=$1::regclass and i.indisprimary", [t])).rows.map(x => x.n);
      suite = ` on conflict(${pk.map(nom).join(',')}) do ` + (prefer.includes('ignore') ? 'nothing' : 'update set ' + k.map(x => nom(x) + '=excluded.' + nom(x)).join(','));
    }
    return rendre(await tx.query(`insert into ${t} as t(${k.map(nom).join(',')}) select ${k.map(nom).join(',')} from json_populate_recordset(null::${t},$1::json)${suite}${rep ? ' returning to_json(t.*) j' : ''}`, [JSON.stringify(L)]), 201);
  });
}

// ------------------------------------------------------------------ storage (les refus sortent en 400, comme chez Supabase)
const pasLa = new Refus(400, { statusCode: '404', error: 'not_found', message: 'Object not found' });
async function storage(req, u, octets) {
  const c = claims(req); if (!c) throw new Refus(400, { statusCode: '403', error: 'Unauthorized', message: '"exp" claim timestamp check failed' });
  const p = decodeURIComponent(u.pathname.slice('/storage/v1/object/'.length));
  const rls = e => { throw e instanceof Refus && e.j.code === '42501' ? new Refus(400, { statusCode: '403', error: 'Unauthorized', message: 'new row violates row-level security policy' }) : e; };
  if (p.startsWith('list/')) {
    const o = JSON.parse(octets), pre = (o.prefix || '').replace(/\/?$/, '/').replace(/^\/$/, '');
    const r = await comme(c, tx => tx.query('select id,name,metadata,created_at,updated_at from storage.objects where bucket_id=$1 and starts_with(name,$2) order by name', [p.slice(5), pre]));
    const vus = new Map(); for (const x of r.rows) { const [a, b] = x.name.slice(pre.length).split('/'); if (!vus.has(a)) vus.set(a, b === undefined ? { ...x, name: a } : { name: a, id: null, metadata: null, created_at: null, updated_at: null }); }
    return [200, [...vus.values()].slice(o.offset || 0, (o.offset || 0) + Math.min(o.limit || 100, 1000))];
  }
  const i = p.indexOf('/'), b = p.slice(0, i), n = p.slice(i + 1), cle = b + '/' + n;
  if (req.method === 'GET') { const r = await comme(c, tx => tx.query('select metadata from storage.objects where bucket_id=$1 and name=$2', [b, n])); if (!r.rows.length || !fichiers.has(cle)) throw pasLa;
    return [200, fichiers.get(cle), 2, r.rows[0].metadata.mimetype]; }
  if (req.method === 'DELETE') { const r = await comme(c, tx => tx.query('delete from storage.objects where bucket_id=$1 and name=$2 returning name', [b, n])); if (!r.rows.length) throw pasLa; fichiers.delete(cle); return [200, { message: 'Successfully deleted' }]; }
  const B = (await db.query('select * from storage.buckets where id=$1', [b])).rows[0], type = (req.headers['content-type'] || '').split(';')[0];
  if (B?.file_size_limit && octets.length > B.file_size_limit) throw new Refus(413, { statusCode: '413', error: 'Payload too large', message: 'The object exceeded the maximum allowed size' });
  if (B?.allowed_mime_types && !B.allowed_mime_types.includes(type)) throw new Refus(400, { statusCode: '415', error: 'invalid_mime_type', message: 'mime type ' + type + ' is not supported' });
  await comme(c, tx => tx.query(`insert into storage.objects(bucket_id,name,owner,owner_id,metadata) values($1,$2,$3::uuid,$3::text,$4)${req.headers['x-upsert'] === 'true' ? ' on conflict(bucket_id,name) do update set metadata=excluded.metadata,updated_at=now()' : ''}`, [b, n, c.sub || null, { size: octets.length, mimetype: type }])).catch(rls);
  fichiers.set(cle, octets); return [200, { Key: cle }];
}

// ------------------------------------------------------------------ commandes d'essai
async function essai(u, corps) {
  const p = u.pathname.slice(7);
  if (p === 'vide') { await neuf(); return [200, {}]; }
  if (p === 'journal') { const j = journal; journal = []; return [200, j]; }
  if (p === 'panne') { if (corps.motif) pannes.push({ fois: 1, mode: '500', ms: 0, ...corps, motif: new RegExp(corps.motif) }); else pannes = []; return [200, {}]; }
  if (p === 'sql') { const r = await db.query(corps.q, corps.v || []); return [200, r.rows]; }
  if (p === 'comptes') { const o = {}; for (const x of corps) { const c = await compte(x.email); o[x.email] = c.id;
      if (x.statut) await db.query('insert into public.user_status(user_id,email,status) values($1,$3,$2) on conflict(user_id) do update set status=excluded.status', [c.id, x.statut, c.email]);
      if (x.admin) await db.query('insert into public.app_admins(user_id) values($1) on conflict do nothing', [c.id]);
      if (x.createur) await db.query('insert into public.library_creators(user_id) values($1) on conflict do nothing', [c.id]); } return [200, o]; }
  return [404, {}];
}

const attendre = ms => new Promise(r => setTimeout(r, ms));
http.createServer(async (req, res) => {
  const u = new URL(req.url, 'http://x'), L = []; for await (const x of req) L.push(x); const octets = Buffer.concat(L);
  const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': '*, authorization, apikey, content-type, prefer, x-upsert', 'Access-Control-Allow-Methods': 'GET,POST,PATCH,PUT,DELETE' };
  if (req.method === 'OPTIONS') { res.writeHead(204, cors); return res.end(); }
  let r, pn = null;
  if (!u.pathname.startsWith('/essai/')) {
    const ch = decodeURIComponent(u.pathname + u.search);
    pn = pannes.find(p => p.fois > 0 && p.motif.test(ch) && (!p.methode || p.methode === req.method)); if (pn) pn.fois--;
    journal.push([req.method, ch.slice(0, 300), pn ? pn.mode : '']); if (journal.length > 5000) journal.shift();
    if (pn?.ms) await attendre(pn.ms);
    if (pn?.mode === 'coupure') return req.socket.destroy();
    if (pn?.mode === '500') { res.writeHead(500, cors); return res.end('{"message":"essai"}'); }
    if (pn?.mode === 'page') { res.writeHead(200, { 'Content-Type': 'text/html' }); return res.end('<html><body>Connexion au réseau de l’hôpital</body></html>'); }
  }
  const json = () => octets.length ? JSON.parse(octets) : null;
  try { r = await seul(() => u.pathname.startsWith('/essai/') ? essai(u, json()) : u.pathname.startsWith('/auth/v1') ? auth(req, u, json() || {}) : u.pathname.startsWith('/rest/v1/') ? rest(req, u, json())
      : u.pathname.startsWith('/storage/v1/object/') ? storage(req, u, octets) : [404, { message: 'absent' }]);
  } catch (e) { r = e instanceof Refus ? [e.s, e.j] : [500, { message: String(e.message) }]; if (!(e instanceof Refus)) console.error(req.method, u.pathname, e.message); }
  if (pn?.mode === 'perdue') return req.socket.destroy();
  const c = r[1] === undefined ? '' : r[2] ? r[1] : JSON.stringify(r[1]);
  if (journal.length) journal.at(-1)[3] = r[0]; if (r[0] >= 400 && journal.length) journal.at(-1)[4] = String(c).slice(0, 200);
  res.writeHead(r[0], { ...cors, ...(c.length ? { 'Content-Type': r[2] === 2 ? r[3] : 'application/json; charset=utf-8' } : {}), ...(r[2] === 2 ? { 'Cache-Control': 'max-age=3600' } : {}) }); res.end(c);
}).listen(PORT, '127.0.0.1', () => console.log('serveur d’essai : http://127.0.0.1:' + PORT + ' · code ' + CODE));
// Une requête abandonnée par l'app (délai, app quittée) ne fait pas tomber le serveur.
process.on('unhandledRejection', (e) => { if (e?.code !== 'ECONNRESET') console.error(e); });
