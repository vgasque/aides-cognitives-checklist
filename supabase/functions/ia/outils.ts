// ia/outils.ts — le coffre des clés et le résumé d'une parution (A871). Deux outils sans état, exportés
// pour que la fonction `ia` les compose — et pour qu'on puisse les éprouver seuls.
const MAX_ABS = 12_000;

// ----- le coffre : AES-GCM, la clé liée au compte ET au fournisseur (une ligne recopiée ailleurs ne s'ouvre pas) -----
const enc = new TextEncoder(), dec = new TextDecoder();
const b64 = (u: Uint8Array) => { let s = ''; for (const c of u) s += String.fromCharCode(c); return btoa(s); };
const unb64 = (s: string) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
export async function coffre(): Promise<CryptoKey | null> {
  let raw: Uint8Array;
  try { raw = unb64((Deno.env.get('IA_KEY_SECRET') ?? '').trim()); } catch { return null; }
  if (raw.length !== 32) return null;
  return await crypto.subtle.importKey('raw', raw, 'AES-GCM', false, ['encrypt', 'decrypt']);
}
export async function sceller(k: CryptoKey, uid: string, provider: string, cle: string): Promise<string> {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const ct = await crypto.subtle.encrypt({ name: 'AES-GCM', iv, additionalData: enc.encode(uid + ':' + provider) }, k, enc.encode(cle));
  return 'v1.' + b64(iv) + '.' + b64(new Uint8Array(ct));
}
export async function ouvrir(k: CryptoKey, uid: string, provider: string, s: string): Promise<string | null> {
  const p = String(s ?? '').split('.');
  if (p.length !== 3 || p[0] !== 'v1') return null;
  try {
    const pt = await crypto.subtle.decrypt({ name: 'AES-GCM', iv: unb64(p[1]), additionalData: enc.encode(uid + ':' + provider) }, k, unb64(p[2]));
    return dec.decode(pt);
  } catch { return null; }
}

// ----- le résumé d'une parution, sur PubMed (l'hôte est écrit ici ; seul le numéro vient de l'appelant, des chiffres) -----
// A874 : un exposant garde sa marque (« 10<sup>9</sup>/L » se lisait « 109/L » : un autre nombre) ; un indice se
// colle, comme on l'écrit sans mise en forme (CO2). Un code de caractère hors plage vaut une espace, jamais une erreur.
const car = (n: number) => (n > 0 && n <= 0x10ffff && !(n >= 0xd800 && n <= 0xdfff)) ? String.fromCodePoint(n) : ' ';
export const texte = (s: string) => s.replace(/<sup\b[^>]{0,200}>/gi, '^').replace(/<[^>]{0,200}>/g, '')
  .replace(/&#x([0-9a-f]{1,6});/gi, (_, h) => car(parseInt(h, 16)))
  .replace(/&#([0-9]{1,7});/g, (_, n) => car(Number(n)))
  .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&')
  .replace(/\s+/g, ' ').trim();
export async function resume(pmid: string): Promise<string> {
  try {
    const r = await fetch('https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pubmed&retmode=xml&rettype=abstract&tool=aides-cognitives&id=' + pmid,
      { signal: AbortSignal.timeout(12_000) });
    if (!r.ok) return '';
    const xml = (await r.text()).slice(0, 400_000), out: string[] = [];
    for (const m of xml.matchAll(/<AbstractText\b([^>]{0,300})>([\s\S]*?)<\/AbstractText>/g)) {
      const lab = /Label="([^"]{1,60})"/.exec(m[1]);
      const t = texte(m[2]);
      if (t) out.push((lab ? texte(lab[1]) + ' : ' : '') + t);
    }
    return out.join('\n').slice(0, MAX_ABS).trim();
  } catch { return ''; }
}
