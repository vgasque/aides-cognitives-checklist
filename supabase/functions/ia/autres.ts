// ia/autres.ts — Mistral, Gemini, ChatGPT : l'API de chacun, sans bibliothèque (A871).
//
// Même contrat que `claude.ts` : une demande, une réponse, rien de gardé. Trois hôtes écrits ici en dur —
// aucune adresse ne vient de l'appelant ; le nom du modèle, validé par l'appelant de ce module
// (`^[A-Za-z0-9._:/-]{1,80}$`), n'entre dans une adresse qu'encodé.
// Ajouter un fournisseur = une entrée ici, son nom dans `PROVIDERS` (index.ts), dans la contrainte de
// `ai_keys.provider` et dans les deux listes de `ia_use` (schema.sql), et dans `IA_FOURN` (index.html).
import type { Rep, RepModeles, Fic } from './claude.ts';
import { fics } from './claude.ts';

type J = Record<string, any> | null;
// `redirect: 'error'` (A874) : une clé ne suit jamais une redirection vers un autre hôte.
async function appel(url: string, init: RequestInit, signal: AbortSignal): Promise<{ status: number; j: J }> {
  try {
    const r = await fetch(url, { ...init, signal, redirect: 'error' });
    let j: J = null;
    try { j = await r.json(); } catch { j = null; }
    return { status: r.status, j };
  } catch { return { status: 0, j: null }; }   // injoignable, ou délai dépassé
}
// Le refus d'un fournisseur, par son statut HTTP. Gemini répond 400 à une clé invalide : sa raison est lue
// dans le champ structuré `error.details[].reason`, pas dans le texte du message.
function echec(status: number, j: J): { ok: false; err: string } {
  const raisons: string[] = Array.isArray(j?.error?.details) ? j!.error.details.map((d: any) => String(d?.reason ?? '')) : [];
  if (status === 401 || status === 403 || raisons.includes('API_KEY_INVALID')) return { ok: false, err: 'cle' };
  if (status === 404) return { ok: false, err: 'modele' };
  if (status === 429 || status === 402) return { ok: false, err: 'debit' };
  if (status === 0 || status >= 500 || status === 200) return { ok: false, err: 'fournisseur' };   // 200 : une réponse « réussie » illisible
  return { ok: false, err: 'demande' };
}

// ----- Mistral et ChatGPT : la même forme (`/chat/completions`, `/models`) -----
const BASE: Record<string, string> = { openai: 'https://api.openai.com/v1', mistral: 'https://api.mistral.ai/v1' };
const porteur = (cle: string) => ({ 'Authorization': 'Bearer ' + cle, 'content-type': 'application/json' });
// ChatGPT liste aussi ses modèles d'image, de voix et d'indexation : on ne propose que ceux qui conversent.
const OPENAI_OUI = /^(gpt-|o[0-9]|chatgpt-)/, OPENAI_NON = /(embedding|audio|realtime|tts|transcribe|image|whisper|moderation|search|instruct)/;

// A1043 : `pdf` (base64) — ChatGPT le reçoit en fichier joint ; Mistral ne le reçoit jamais (index.ts ne le lui passe pas).
async function compatAsk(p: string, cle: string, model: string, prompt: string, signal: AbortSignal, pdf?: string | Fic[]): Promise<Rep> {
  const F = p === 'openai' ? fics(pdf) : [];   // Mistral : le texte seul
  const content = F.length
    ? [...F.map((f, i) => f.m === 'application/pdf'
        ? { type: 'file', file: { filename: i ? 'source-' + (i + 1) + '.pdf' : 'article.pdf', file_data: 'data:application/pdf;base64,' + f.b } }
        : { type: 'image_url', image_url: { url: 'data:' + f.m + ';base64,' + f.b } }), { type: 'text', text: prompt }]
    : prompt;
  const { status, j } = await appel(BASE[p] + '/chat/completions', { method: 'POST', headers: porteur(cle),
    body: JSON.stringify({ model, messages: [{ role: 'user', content }] }) }, signal);
  if (status !== 200 || !j) return echec(status, j);
  const c = Array.isArray(j.choices) ? j.choices[0] : null;
  if (!c) return { ok: false, err: 'fournisseur' };
  if (c.finish_reason === 'length') return { ok: false, err: 'coupe' };
  if (c.finish_reason === 'content_filter' || c.message?.refusal) return { ok: false, err: 'refus' };
  const m = c.message?.content;
  const text = typeof m === 'string' ? m : Array.isArray(m) ? m.map((x: any) => (x?.type === 'text' && typeof x.text === 'string') ? x.text : '').join('') : '';
  return text.trim() ? { ok: true, text, tin: Number(j.usage?.prompt_tokens), tout: Number(j.usage?.completion_tokens) } : { ok: false, err: 'refus' };   // A896
}
async function compatModels(p: string, cle: string, signal: AbortSignal): Promise<RepModeles> {
  const { status, j } = await appel(BASE[p] + '/models', { method: 'GET', headers: porteur(cle) }, signal);
  if (status !== 200 || !j || !Array.isArray(j.data)) return echec(status, j);
  const ids: string[] = j.data.filter((m: any) => m && typeof m.id === 'string'
      && (p === 'openai' ? OPENAI_OUI.test(m.id) && !OPENAI_NON.test(m.id) : m.capabilities?.completion_chat !== false))
    .map((m: any) => m.id);
  return { ok: true, models: [...new Set(ids)].sort() };
}

// ----- Gemini -----
const GEM = 'https://generativelanguage.googleapis.com/v1beta/models';
const GEM_REFUS = ['SAFETY', 'RECITATION', 'BLOCKLIST', 'PROHIBITED_CONTENT', 'SPII'];
async function geminiAsk(cle: string, model: string, prompt: string, signal: AbortSignal, pdf?: string | Fic[]): Promise<Rep> {
  const F = fics(pdf);
  const { status, j } = await appel(GEM + '/' + encodeURIComponent(model) + ':generateContent', { method: 'POST',
    headers: { 'x-goog-api-key': cle, 'content-type': 'application/json' },
    body: JSON.stringify({ contents: [{ role: 'user', parts: [...F.map((f) => ({ inlineData: { mimeType: f.m, data: f.b } })), { text: prompt }] }] }) }, signal);
  if (status !== 200 || !j) return echec(status, j);
  const c = Array.isArray(j.candidates) ? j.candidates[0] : null;
  if (!c) return { ok: false, err: j.promptFeedback?.blockReason ? 'refus' : 'fournisseur' };
  if (c.finishReason === 'MAX_TOKENS') return { ok: false, err: 'coupe' };
  if (GEM_REFUS.includes(c.finishReason)) return { ok: false, err: 'refus' };
  const text = Array.isArray(c.content?.parts) ? c.content.parts.map((x: any) => typeof x?.text === 'string' ? x.text : '').join('') : '';
  return text.trim() ? { ok: true, text, tin: Number(j.usageMetadata?.promptTokenCount), tout: Number(j.usageMetadata?.candidatesTokenCount) } : { ok: false, err: 'refus' };   // A896
}
async function geminiModels(cle: string, signal: AbortSignal): Promise<RepModeles> {
  const { status, j } = await appel(GEM + '?pageSize=200', { method: 'GET', headers: { 'x-goog-api-key': cle } }, signal);
  if (status !== 200 || !j || !Array.isArray(j.models)) return echec(status, j);
  return { ok: true, models: j.models.filter((m: any) => m && typeof m.name === 'string'
      && Array.isArray(m.supportedGenerationMethods) && m.supportedGenerationMethods.includes('generateContent'))
    .map((m: any) => m.name.replace(/^models\//, '')).sort() };
}

export const autreAsk = (p: string, cle: string, model: string, prompt: string, signal: AbortSignal, pdf?: string | Fic[]): Promise<Rep> =>
  p === 'gemini' ? geminiAsk(cle, model, prompt, signal, pdf) : BASE[p] ? compatAsk(p, cle, model, prompt, signal, pdf) : Promise.resolve({ ok: false, err: 'modele' });
export const autreModels = (p: string, cle: string, signal: AbortSignal): Promise<RepModeles> =>
  p === 'gemini' ? geminiModels(cle, signal) : BASE[p] ? compatModels(p, cle, signal) : Promise.resolve({ ok: false, err: 'modele' });
