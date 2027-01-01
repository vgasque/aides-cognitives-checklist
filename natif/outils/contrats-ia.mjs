// Écrit `ContratsIA.swift` (A2203) À PARTIR DE LA PWA : les consignes d'origine et les règles que reçoit l'IA sont les MÊMES
// sur les deux clients, à la lettre. Ne pas éditer le fichier produit : changer `index.html`, puis relancer.
// Usage, depuis la racine du dépôt : node natif/outils/contrats-ia.mjs
import fs from 'fs';
const src = fs.readFileSync('index.html', 'utf8');
const bloc = (de, a) => { const i = src.indexOf(de), j = src.indexOf(a, i); if (i < 0 || j < 0) throw new Error('introuvable : ' + de); return src.slice(i, j); };
const code = bloc('const IA_TASKS={', "/* ===== L'IA BRANCHÉE") + bloc('const IA_MESH_CONS=', 'const iaMeshPrompt=');
const C = new Function(code + ';return {IA_TASKS,IA_CAS_LIEUX,IA_CONTRAT_LIBRE,IA_CONTRAT_SOURCE,IA_CONTRAT,IA_CONTRAT_SRV,IA_CONTRAT_ART,IA_MESH_CONS,IA_CONTRAT_MESH};')();
const s = t => '#"""\n' + t.split('\n').map(l => '        ' + l).join('\n') + '\n        """#';
const k = ['relire', 'lire', 'cas', 'quiz'];
const out = `// PRODUIT par \`natif/outils/contrats-ia.mjs\` à partir de la PWA : ne pas éditer à la main.

enum ContratsIA {
    static let taches: [String: (nom: String, fait: String, ou: String, consigne: String)] = [
${k.map(x => `        "${x}": (${JSON.stringify(C.IA_TASKS[x].nom)}, ${JSON.stringify(C.IA_TASKS[x].fait)}, ${JSON.stringify(C.IA_TASKS[x].ou)}, ${s(C.IA_TASKS[x].cons)})`).join(',\n')}]
    /// Les règles, par tâche, non modifiables.
    static let regles: [String: String] = [
${k.map(x => `        "${x}": ${s(C.IA_CONTRAT[x])}`).join(',\n')}]
    /// Une parution lue sur le résumé que le serveur joint.
    static let lireResume = ${s(C.IA_CONTRAT_SRV.lire)}
    /// Une parution lue sur l'article joint.
    static let lireArticle = ${s(C.IA_CONTRAT_ART.lire)}
    static let casLibre = ${s(C.IA_CONTRAT_LIBRE)}
    static let casSource = ${s(C.IA_CONTRAT_SOURCE)}
    static let meshConsigne = ${s(C.IA_MESH_CONS)}
    static let mesh = ${s(C.IA_CONTRAT_MESH)}
}
`;
fs.writeFileSync('natif/AidesKit/Sources/AidesBibliotheque/ContratsIA.swift', out);
console.log(out.length);
