// Une fausse base : `globalThis.__db` décide de ce que rend chaque RPC et note chaque appel.
export function createClient(url, key, opts) {
  const qui = opts && opts.global ? 'moi' : 'admin';
  return {
    rpc: async (nom, args) => { globalThis.__rpc.push({ qui, nom, args }); return globalThis.__db(qui, nom, args || {}); },
    from: () => { const q = { select: () => q, eq: () => q, maybeSingle: async () => ({ data: { key_enc: globalThis.__enc } }) }; return q; },
  };
}
