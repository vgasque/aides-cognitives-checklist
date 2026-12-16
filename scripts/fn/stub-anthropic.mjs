class APIError extends Error { constructor(s) { super('x'); this.status = s; } }
class Anthropic {
  constructor(o) { this.o = o; this.beta = { messages: { stream: (q) => ({ finalMessage: async () => { globalThis.__vuClaude = q; if (globalThis.__claudeMs) await new Promise((ok) => setTimeout(ok, globalThis.__claudeMs)); const r = globalThis.__claude; if (r instanceof Error) throw r; return r; } }) } };
    this.models = { list: async () => ({ data: [{ id: 'claude-opus-5-5' }] }) }; }
}
for (const n of ['AuthenticationError', 'PermissionDeniedError', 'NotFoundError', 'RateLimitError', 'BadRequestError', 'UnprocessableEntityError', 'APIConnectionError']) Anthropic[n] = class extends APIError {};
Anthropic.APIError = APIError;
export default Anthropic;
