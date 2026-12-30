import Foundation

// LA RELECTURE D'UNE AIDE (K2, A660, A933, A999) — `reviewNotes`, `nfGuardTxt`, `stepGuardTxt`, `stepNote` de la PWA.
// Des remarques, jamais bloquantes, jamais rouges : on suggère, on n'empêche rien. Le compte se dit « n remarques »,
// neutre (A933, A999) ; la remarque d'une étape vit aussi sous la ligne qu'elle vise.

public struct Remarque: Hashable, Sendable {
    public enum Ancre: Hashable, Sendable { case nePasOublier, bloc(String), minuteur(String), complication(Int) }
    public let ancre: Ancre
    public let cible: String
    public let texte: String
}

public enum Relecture {
    static func sansGras(_ s: String) -> String { s.replacingOccurrences(of: "**", with: "") }

    /// `nfGuardTxt` : au-delà de 4 rappels plus rien n'est saillant ; un rappel de plus de 110 caractères est trop long.
    public static func nePasOublier(_ textes: [String]) -> String? {
        let s = textes.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        var p: [String] = []
        if s.count > 4 {
            p.append("\(s.count) rappels — au-delà de 4, plus rien n’est saillant. Un rappel lié à une étape précise est plus sûr en étape ⚠ du bloc concerné, une surveillance dans «\u{a0}À vérifier\u{a0}»")
        }
        let lg = s.filter { sansGras($0).count > 110 }.count
        if lg > 0 {
            let pl = lg > 1 ? "s" : ""
            p.append("\(lg) rappel\(pl) très long\(pl) — style télégraphique : au-delà de 110 caractères, le chapeau pousse la première action sous le bas de l’écran")
        }
        return p.isEmpty ? nil : "△ " + p.joined(separator: " · ")
    }

    static func cumule(_ c: String) -> Bool { c.matches(of: /\s[·+]\s/).count >= 2 }

    /// `stepGuardTxt` (bilan complet) : plus de 7 étapes, étapes trop longues, étapes qui cumulent des actions.
    public static func etapes(_ textes: [String]) -> String? {
        let s = textes.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        var p: [String] = []
        if s.count > 7 { p.append("\(s.count) étapes — au-delà de 7, scinder le bloc (lisibilité sous stress)") }
        let long = s.filter { $0.count > 110 }.count
        if long > 0 {
            let pl = long > 1 ? "s" : ""
            p.append("\(long) challenge\(pl) très long\(pl) — style télégraphique : une action courte, la valeur en réponse «\u{a0}challenge :: réponse\u{a0}»")
        }
        let cumul = s.filter(cumule).count
        if cumul > 0 {
            let pl = cumul > 1 ? "s" : ""
            p.append("\(cumul) étape\(pl) cumulant plusieurs actions — une action cochable = une ligne (sinon on coche «\u{a0}à moitié fait\u{a0}»)")
        }
        return p.isEmpty ? nil : "△ " + p.joined(separator: " · ")
    }

    /// `stepNote` : la remarque sous une étape (sans glyphe : elle est déjà à sa place).
    public static func noteEtape(_ faire: String) -> String? {
        let c = faire.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !c.isEmpty else { return nil }
        if cumule(c) { return "Plusieurs actions dans une étape cochable — une action = une ligne, sinon on coche «\u{a0}à moitié fait\u{a0}»" }
        if c.count > 110 { return "Challenge très long (\(c.count) c.) — style télégraphique : l’action courte, la valeur en réponse «\u{a0}::\u{a0}»" }
        return nil
    }

    /// `reviewNotes` : le bilan, dans l'ordre de la PWA.
    public static func remarques(_ a: Aide) -> [Remarque] {
        var out: [Remarque] = []
        // `forgetAll` : le texte v4 de l'étape (`v4ItemToStr` : marque, action, «\u{a0}::\u{a0}» et la réponse attendue).
        let v4: (Item) -> String = { it in
            (it.niveau == .critique ? "⚠ " : it.niveau == .vigilance ? "△ " : "") + it.faire + (it.attendu.isEmpty ? "" : " :: " + it.attendu)
        }
        if let t = nePasOublier(a.items.filter { $0.role == .faire && $0.memoire }.map(v4)) { out.append(Remarque(ancre: .nePasOublier, cible: "Ne pas oublier", texte: t)) }
        for b in a.blocs where b.nature != .decision {
            if let t = etapes((b.items ?? []).compactMap { a.item($0)?.faire }) {
                let ti = b.titre.trimmingCharacters(in: .whitespaces)
                out.append(Remarque(ancre: .bloc(b.id), cible: ti.isEmpty ? "Bloc d’étapes" : ti, texte: t))
            }
        }
        for (k, b) in a.blocs.enumerated() {
            if b.nature == .decision {
                let n = (b.options ?? []).filter { !$0.libelle.trimmingCharacters(in: .whitespaces).isEmpty && $0.cible == nil }.count
                if n > 0 {
                    let q = (b.question ?? "").trimmingCharacters(in: .whitespaces)
                    out.append(Remarque(ancre: .bloc(b.id), cible: q.isEmpty ? "Décision" : q,
                                        texte: "△ " + (n > 1 ? "\(n) réponses ne mènent" : "Une réponse ne mène") + " nulle part — choisissez le bloc suivant"))
                }
            } else if b.titre.trimmingCharacters(in: .whitespaces).isEmpty {
                out.append(Remarque(ancre: .bloc(b.id), cible: "Bloc \(k + 1)", texte: "△ Bloc sans titre — c’est son nom dans le parcours et le compte rendu"))
            }
        }
        for m in a.minuteurs where m.nature == .cycle && m.secondes <= 0 {
            let l = m.libelle.trimmingCharacters(in: .whitespaces)
            out.append(Remarque(ancre: .minuteur(m.id), cible: l.isEmpty ? "Minuteur" : l, texte: "△ Minuteur à cycle sans durée — il sonnerait aussitôt lancé"))
        }
        for (i, c) in a.excursions.enumerated() {
            let l = c.libelle.trimmingCharacters(in: .whitespaces)
            if !l.isEmpty && c.cible.isEmpty {
                out.append(Remarque(ancre: .complication(i), cible: l, texte: "△ Complication sans bloc cible — elle ne sera pas enregistrée"))
            }
        }
        return out
    }
}
