// Les imports `npm:` de la fonction Edge → des doublures locales.
const D = new URL('./', import.meta.url).href;
export async function resolve(spec, ctx, next) {
  if (spec.startsWith('npm:@anthropic-ai/sdk')) return { url: D + 'stub-anthropic.mjs', shortCircuit: true };
  if (spec.startsWith('npm:@supabase/supabase-js')) return { url: D + 'stub-supabase.mjs', shortCircuit: true };
  return next(spec, ctx);
}
