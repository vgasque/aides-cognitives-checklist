import Foundation

// « RÉGLER COMME… » (A1199) — `sstJumelle`, `sstCfg`, `SST_CFG` et le geste `[data-sstcopy]` de la PWA : sur la feuille
// d'une étape, la proposition de reprendre les réglages d'une étape du même nom ailleurs dans l'aide (« Adrénaline » du
// bloc « Rythme non choquable »). La réponse attendue n'est pas un réglage : elle peut différer (« 1 mg immédiatement »).

extension Aide {
    /// `SST_CFG` + le registre : ce que « Régler comme… » recopie, comparable d'une étape à l'autre.
    public struct Reglages: Hashable, Sendable {
        public var niveau: Niveau
        public var memoire: Bool, doubleControle: Bool
        public var lance: String?, compte: String?
        public var aPartirDe: Seuil?
        public var repetition: Repetition?, tousLes: Int?
        public var repereLie: String?

        public init(_ it: Item) {
            niveau = it.niveau; memoire = it.memoire; doubleControle = it.doubleControle
            lance = it.lance; compte = it.compte; aPartirDe = it.aPartirDe
            repetition = it.repetition; tousLes = it.tousLes; repereLie = it.repereLie
        }
        /// `stepSetOn` : l'étape porte au moins un réglage (sinon elle n'a rien à prêter).
        public var regle: Bool {
            niveau != .ordinaire || memoire || doubleControle || lance != nil || compte != nil || aPartirDe != nil
                || repetition != nil || repereLie != nil
        }
        /// Les mots de la proposition (« même importance, même compteur, même rythme »).
        public var mots: String {
            var w: [String] = []
            if niveau != .ordinaire { w.append("même importance") }
            if compte != nil { w.append("même compteur") } else if lance != nil { w.append("même minuteur") }
            if aPartirDe != nil || repetition != nil { w.append("même rythme") }
            if repereLie != nil { w.append("même repère") }
            if memoire || doubleControle { w.append("mêmes rappels") }
            return w.isEmpty ? "mêmes réglages" : w.joined(separator: ", ")
        }
    }

    private static func nomEtape(_ s: String) -> String {
        s.split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
    }

    /// `sstJumelle` : la première étape du même nom, dans un bloc d'étapes, qui porte des réglages DIFFÉRENTS.
    public func jumelle(_ bloc: String, _ i: Int) -> (bloc: Bloc, rang: Int, item: Item)? {
        guard let b = self.bloc(bloc), let ids = b.items, ids.indices.contains(i), let moi = item(ids[i]) else { return nil }
        let nom = Self.nomEtape(moi.faire)
        guard !nom.isEmpty else { return nil }
        let cfg = Reglages(moi)
        for o in blocs where o.nature == .faire {
            for (k, id) in (o.items ?? []).enumerated() {
                guard !(o.id == bloc && k == i), let it = item(id), it.revue == nil, Self.nomEtape(it.faire) == nom else { continue }
                let r = Reglages(it)
                if r.regle && r != cfg { return (o, k, it) }
            }
        }
        return nil
    }

    /// Le geste : l'étape prend les réglages de `source` (et son registre), garde son texte et sa réponse attendue.
    public mutating func reglerComme(_ bloc: String, _ i: Int, source: String) {
        guard let ids = self.bloc(bloc)?.items, ids.indices.contains(i), let src = item(source) else { return }
        let r = Reglages(src)
        modifierItem(ids[i]) { it in
            it.niveau = r.niveau; it.memoire = r.memoire; it.doubleControle = r.doubleControle
            it.lance = r.lance; it.compte = r.compte; it.aPartirDe = r.aPartirDe
            it.repetition = r.repetition; it.tousLes = r.tousLes; it.repereLie = r.repereLie
        }
    }
}
