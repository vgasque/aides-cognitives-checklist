// ia/claude.ts — Claude, par le SDK officiel d'Anthropic (A871).
//
// Une demande, une réponse : pas d'outil, pas d'accès au web, pas de conversation. La demande est le
// texte que l'app aurait fait copier ; la réponse est rendue telle quelle, l'app la contrôle.
//   · `fallbacks: 'default'` : quand le modèle demandé DÉCLINE pour une raison de politique (ses filtres
//     se trompent parfois sur un texte médical), Anthropic rejoue la demande sur le modèle qu'il
//     recommande. Sur un modèle qui ne connaît pas ce repli, la demande tourne seule : sans effet.
//   · un refus qui reste un refus (`stop_reason: 'refusal'`) est rendu comme tel — jamais un texte vide
//     présenté comme une réponse ;
//   · les erreurs se lisent par leur CLASSE (jamais par le texte du message).
//   · la réponse est lue AU FIL DE L'EAU (`stream` puis `finalMessage`) : un modèle qui réfléchit longtemps
//     ne laisse pas la connexion muette, et l'abandon de l'appareil (`signal`) coupe l'appel ;
//   · l'hôte est écrit ici : une variable d'environnement de la fonction ne peut pas le déplacer (A874).
// Le modèle est celui que le compte a choisi dans la liste que SA clé lui ouvre.
import Anthropic from 'npm:@anthropic-ai/sdk@1.14.0';

export type Rep = { ok: true; text: string; tin?: number; tout?: number } | { ok: false; err: string };   // A896 : `tin`, `tout` — les tokens que le fournisseur compte pour cette réponse
// v6.41 (lots « créer avec l'IA ») : les fichiers joints — PDF et images — et un plafond de sortie par tâche.
export type Fic = { m: string; b: string };
export const fics = (f?: string | Fic[]): Fic[] => !f ? [] : typeof f === 'string' ? [{ m: 'application/pdf', b: f }] : f;
export type RepModeles = { ok: true; models: string[] } | { ok: false; err: string };

// Aucun rejeu automatique : un délai dépassé rejoué dépasserait la durée de vie de la fonction.
// A1300 : le délai est celui du `signal` de l'appelant (120 s, 380 s pour une aide) ; celui du SDK n'est qu'un plafond.
const client = (cle: string) => new Anthropic({ apiKey: cle, authToken: null, baseURL: 'https://api.anthropic.com', maxRetries: 0, timeout: 400_000 });

function echec(e: unknown): { ok: false; err: string } {
  if (e instanceof Anthropic.AuthenticationError || e instanceof Anthropic.PermissionDeniedError) return { ok: false, err: 'cle' };
  if (e instanceof Anthropic.NotFoundError) return { ok: false, err: 'modele' };
  if (e instanceof Anthropic.RateLimitError) return { ok: false, err: 'debit' };
  if (e instanceof Anthropic.BadRequestError || e instanceof Anthropic.UnprocessableEntityError) return { ok: false, err: 'demande' };
  if (e instanceof Anthropic.APIConnectionError) return { ok: false, err: 'fournisseur' };   // délai dépassé compris
  if (e instanceof Anthropic.APIError) return { ok: false, err: e.status === 402 ? 'debit' : e.status === 413 ? 'demande' : 'fournisseur' };
  console.error('ia : erreur inattendue (claude)');
  return { ok: false, err: 'fournisseur' };
}

// A1043 : `pdf` — l'article joint par l'utilisateur (base64), lu par Claude comme un document : texte, tableaux, figures.
// A1301 : `fixe` (les sources d'une aide) passe avant la demande, marqué pour le cache de prompt : un 2ᵉ tour dans les
// 5 minutes relit fichiers et sources au dixième du prix, et commence plus vite. Sans `fixe`, rien n'est marqué.
export async function claudeAsk(cle: string, model: string, prompt: string, signal: AbortSignal, pdf?: string | Fic[], max = 16000, fixe?: string): Promise<Rep> {
  const F = fics(pdf);
  const cache = { cache_control: { type: 'ephemeral' } };
  try {
    const r = await client(cle).beta.messages.stream({
      model,
      max_tokens: max,
      betas: ['server-side-fallback-2026-07-01'],
      fallbacks: 'default',
      messages: [{ role: 'user', content: F.length || fixe
        ? [...F.map((f, i) => ({ ...(f.m === 'application/pdf'
            ? { type: 'document', source: { type: 'base64', media_type: 'application/pdf', data: f.b } }
            : { type: 'image', source: { type: 'base64', media_type: f.m, data: f.b } }), ...(fixe !== undefined && !fixe && i === F.length - 1 ? cache : {}) })),
           ...(fixe ? [{ type: 'text', text: fixe, ...cache }] : []), { type: 'text', text: prompt }]
        : prompt }],
    }, { signal, timeout: 400_000 }).finalMessage();
    if (r.stop_reason === 'refusal') return { ok: false, err: 'refus' };
    if (r.stop_reason === 'max_tokens') return { ok: false, err: 'coupe' };
    let text = '';
    for (const b of r.content) if (b.type === 'text') text += b.text;
    return text.trim() ? { ok: true, text, tin: Number(r.usage?.input_tokens), tout: Number(r.usage?.output_tokens) } : { ok: false, err: 'refus' };
  } catch (e) { return echec(e); }
}

export async function claudeModels(cle: string, signal: AbortSignal): Promise<RepModeles> {
  try {
    const models: string[] = [];
    for await (const m of client(cle).models.list(undefined, { signal })) { models.push(m.id); if (models.length >= 80) break; }
    return { ok: true, models };
  } catch (e) { return echec(e); }
}
