// Une fausse base : `globalThis.__db` décide de ce que rend chaque RPC et note chaque appel.
export function createClient(url, key, opts) {
  const qui = opts && opts.global ? 'moi' : 'admin';
  return {
    rpc: async (nom, args) => { globalThis.__rpc.push({ qui, nom, args }); return globalThis.__db(qui, nom, args || {}); },
    from: (table) => { globalThis.__tables = (globalThis.__tables || []).concat(table); const enc = table === 'ai_org_key' ? globalThis.__encEtab : globalThis.__enc;
      const q = { select: () => q, eq: () => q, maybeSingle: async () => ({ data: enc ? { key_enc: enc } : null }) }; return q; },
  };
}
