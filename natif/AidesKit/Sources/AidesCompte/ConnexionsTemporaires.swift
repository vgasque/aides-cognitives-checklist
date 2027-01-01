import Foundation
import Observation
import AidesModele

/// LA CONNEXION TEMPORAIRE, côté appareil connecté (A2121 ; PWA : A643, A651, A656, `Link.scan`, `Link.approve`,
/// `Link.manage`). Un ordinateur du service affiche un QR et un nombre de contrôle ; on vise l'un, on touche l'autre, on
/// choisit l'heure de fin. L'ordinateur reçoit SA session du serveur, jamais celle de cet appareil.

/// Ce que porte le QR d'un poste (`linkParse`). Un lien n'est pas un écran : il ne se lit que dans le viseur.
public struct LienPoste: Sendable, Equatable {
    public let id: String
    public let secret: String

    public static func lire(_ texte: String) -> LienPoste? {
        guard texte.utf16.count <= 2048,
              let r = texte.range(of: #"#lier=[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.[A-Za-z0-9_-]{22,64}(?![A-Za-z0-9_-])"#,
                                  options: .regularExpression) else { return nil }
        let p = texte[r].dropFirst(6).split(separator: ".", maxSplits: 1)
        guard p.count == 2 else { return nil }
        return LienPoste(id: String(p[0]), secret: String(p[1]))
    }

    /// `linkFnv` : FNV-1a sur les unités UTF-16, comme `charCodeAt`. Un chiffre de contrôle, pas une cryptographie.
    static func fnv(_ s: String) -> UInt32 {
        var h: UInt32 = 0x811C_9DC5
        for u in s.utf16 { h ^= UInt32(u); h = h &* 0x0100_0193 }
        return h
    }

    /// Le nombre affiché par le poste (`linkCheckNum`) : déduit du secret, le même des deux côtés.
    public var nombre: Int { 10 + Int(Self.fnv(secret) % 90) }

    /// Trois nombres triés, dont le vrai (`linkDecoys`).
    public var choix: [Int] {
        var out = [nombre], i = 0
        while out.count < 3 && i < 50 {
            let d = 10 + Int(Self.fnv(secret + "·\(i)") % 90)
            if !out.contains(d) { out.append(d) }
            i += 1
        }
        return out.sorted()
    }
}

/// Une heure de fin proposée (`linkEndChoices`).
public struct FinProposee: Sendable, Equatable, Identifiable {
    public let quand: Date
    public let parDefaut: Bool
    public var id: Date { quand }
}

/// Les heures de fin : on ne demande pas une durée, mais l'heure où la garde se termine.
public enum FinsDeGarde {
    public static let origine = ["10:00", "19:30"]
    public static var calendrier: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = .current; return c }

    /// `linkFinsNorm` : deux heures « HH:MM » différentes, triées ; sinon les repères d'origine.
    public static func normer(_ j: JSON) -> [String] {
        let v = (j.tableau ?? []).compactMap(\.chaine)
            .filter { $0.range(of: #"^([01][0-9]|2[0-3]):[0-5][0-9]$"#, options: .regularExpression) != nil && $0.utf16.count == 5 }.prefix(2)
        return v.count == 2 && v[0] != v[1] ? v.sorted() : origine
    }

    /// Les prochaines occurrences des deux repères entre 1 h et la durée permise, trois au plus ; la première à 6 h ou plus
    /// est choisie d'avance. Jamais vide : sans repère dans la fenêtre, la durée permise, cinq minutes de marge.
    public static func proposees(_ maintenant: Date, _ fins: [String], dureeMax: Int, calendrier c: Calendar = calendrier) -> [FinProposee] {
        let limite = Double(min(28, dureeMax > 0 ? dureeMax : 28) * 3600)
        let ecart = { (d: Date) in (d.timeIntervalSince(maintenant) * 1000).rounded() / 1000 }
        let j = c.dateComponents([.year, .month, .day], from: maintenant)
        var v: [Date] = []
        for k in 0..<3 {
            for f in fins {
                let p = f.split(separator: ":").compactMap { Int($0) }
                guard p.count == 2, let d = c.date(from: DateComponents(year: j.year, month: j.month, day: (j.day ?? 1) + k, hour: p[0], minute: p[1])) else { continue }
                if ecart(d) >= 3600 && ecart(d) <= limite { v.append(d) }
            }
        }
        v = Array(v.sorted().prefix(3))
        if v.isEmpty { v = [Date(timeIntervalSince1970: ((maintenant.timeIntervalSince1970 + limite - 300) / 60).rounded(.down) * 60)] }
        let d = v.firstIndex { ecart($0) >= 6 * 3600 } ?? v.count - 1
        return v.enumerated().map { FinProposee(quand: $1, parDefaut: $0 == d) }
    }

    public static func heure(_ d: Date, calendrier c: Calendar = calendrier) -> String {
        let x = c.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", x.hour ?? 0, x.minute ?? 0)
    }

    private static func jours(_ d: Date, _ n: Date, _ c: Calendar) -> Int {
        c.dateComponents([.day], from: c.startOfDay(for: n), to: c.startOfDay(for: d)).day ?? 0
    }

    /// `linkDayLbl` : « Aujourd'hui », « Ce soir », « Demain », « Après-demain ».
    public static func jour(_ d: Date, _ n: Date = .now, calendrier c: Calendar = calendrier) -> String {
        switch jours(d, n, c) {
        case ...0: c.component(.hour, from: d) >= 17 ? "Ce soir" : "Aujourd’hui"
        case 1: "Demain"
        default: "Après-demain"
        }
    }

    /// Dans une phrase (`linkDayPfx`) : « 19:30 », « demain 10:00 ».
    public static func enClair(_ d: Date, _ n: Date = .now, calendrier c: Calendar = calendrier) -> String {
        let k = jours(d, n, c)
        return (k <= 0 ? "" : k == 1 ? "demain " : "après-demain ") + heure(d, calendrier: c)
    }

    /// `linkLeftTxt` : « 6 h 05 », « 45 min ».
    public static func duree(_ s: TimeInterval) -> String {
        let t = Int((max(0, s) / 60).rounded()), h = t / 60, m = t % 60
        return h > 0 ? "\(h)\u{A0}h" + (m > 0 ? " " + String(format: "%02d", m) : "") : "\(m)\u{A0}min"
    }
}

/// Un appareil connecté temporairement au compte (`link_list`).
public struct AppareilTemporaire: Sendable, Equatable, Identifiable {
    public let id: String
    public let nom: String        // « Chrome · Windows » : une grammaire fermée, tenue par le serveur
    public let depuis: Date
    public let fin: Date

    static func date(_ j: JSON) -> Date? {
        guard let s = j.chaine else { return nil }
        let a = ISO8601DateFormatter(); a.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return a.date(from: s) ?? ISO8601DateFormatter().date(from: s)
    }

    static func lu(_ j: JSON) -> AppareilTemporaire? {
        guard let id = j["id"].chaine, GardeFous.idSur(id), let fin = date(j["ends_at"]) else { return nil }
        return AppareilTemporaire(id: id, nom: ConnexionsTemporaires.nom(j["label"]), depuis: date(j["since"]) ?? .now, fin: fin)
    }
}

/// Ce que le serveur dit d'un code visé (`link_peek`).
public struct DemandePoste: Sendable, Equatable {
    public let lien: LienPoste
    public let nom: String
    public let secondes: Int
    /// Un appareil déjà connecté à ce compte, qui redemande l'accord : aucune heure de fin à choisir.
    public let deverrouiller: Bool
}

@MainActor
@Observable
public final class ConnexionsTemporaires {
    /// nil : pas encore lu pour ce compte.
    public private(set) var appareils: [AppareilTemporaire]?
    public private(set) var indisponible = false
    /// La durée permise, en heures, réglée par l'administration (`get_temp_rules`).
    public private(set) var dureeMax = 28
    @ObservationIgnored let compte: Compte
    @ObservationIgnored private var de: String?

    public init(compte: Compte) { self.compte = compte }

    public nonisolated static func nom(_ j: JSON) -> String {
        let s = String((j.chaine ?? "").prefix(60)).trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? "Appareil" : s
    }

    public func charger() async {
        guard let u = compte.session?.utilisateur else { appareils = nil; de = nil; return }
        if de != u { appareils = nil; dureeMax = 28; de = u }
        let t = try? await compte.rpc("link_list")?.tableau
        let r = try? await compte.rpc("get_temp_rules")
        guard compte.session?.utilisateur == u else { return }   // déconnecté, ou un autre compte, entre-temps
        if let t { appareils = t.compactMap(AppareilTemporaire.lu); indisponible = false } else { indisponible = true }
        if let d = r?["dur"].nombreJS, [12, 24, 28].contains(d) { dureeMax = Int(d) }
    }

    public enum Visee: Sendable, Equatable { case demande(DemandePoste), refus(String) }

    /// Le code visé, lu avant tout accord.
    public func viser(_ l: LienPoste) async -> Visee {
        let r = try? await compte.rpc("link_peek", ["p_id": .string(l.id), "p_secret": .string(l.secret)])
        guard let r, r["ok"] == .bool(true) else {
            let m = switch (r ?? .null)["err"].chaine {
            case "expired": "Ce code a expiré ou a déjà servi. Sur l’appareil à connecter, affichez un nouveau code."
            case "other_account": "Cet appareil est connecté à un autre compte : seul ce compte peut le déverrouiller."
            case "refused": "Votre compte ne peut pas connecter d’appareil (il attend peut-être sa validation)."
            default: "Code introuvable. Vérifiez la connexion, puis visez le code à nouveau."
            }
            return .refus(m)
        }
        let s = r["age_s"].nombreJS ?? 0
        return .demande(DemandePoste(lien: l, nom: Self.nom(r["label"]), secondes: s.isFinite ? Int(min(max(0, s), 3600)) : 0,
                                     deverrouiller: r["kind"].chaine == "unlock"))
    }

    /// L'accord : nil s'il a pris, sinon la raison.
    public func accorder(_ d: DemandePoste, jusqua fin: Date?) async -> String? {
        let r = try? await compte.rpc("link_approve", ["p_id": .string(d.lien.id), "p_secret": .string(d.lien.secret),
                                                       "p_ends_at": d.deverrouiller ? .null : fin.map(Self.iso) ?? .null])
        if r?["ok"] == .bool(true) { if !d.deverrouiller { await charger() }; return nil }
        return switch r?["err"].chaine {
        case "expired": "Ce code a expiré pendant la confirmation. Sur l’appareil à connecter, affichez un nouveau code."
        case "too_many": "Cinq appareils temporaires sont déjà connectés à votre compte. Déconnectez-en un dans Moi › Connexions temporaires."
        case "bad_ends": "Cette heure de fin n’est plus valable. Visez le code à nouveau."
        default: "La confirmation n’a pas abouti. Vérifiez la connexion, puis visez le code à nouveau."
        }
    }

    public func prolonger(_ a: AppareilTemporaire, jusqua fin: Date) async -> String? {
        let r = try? await compte.rpc("link_extend", ["p_id": .string(a.id), "p_ends_at": Self.iso(fin)])
        await charger()
        if r?["ok"] == .bool(true) { return nil }
        return r?["err"].chaine == "bad_ends" ? "Pas au-delà de \(dureeMax)\u{A0}h après la connexion de l’appareil."
            : "Prolongation impossible. Vérifiez la connexion, puis réessayez."
    }

    public func deconnecter(_ id: String) async -> String? {
        let r = try? await compte.rpc("link_revoke", ["p_id": .string(id)])
        await charger()
        return r?["ok"] == .bool(true) ? nil : "Déconnexion impossible. Vérifiez la connexion, puis réessayez."
    }

    private static func iso(_ d: Date) -> JSON { .string(ISO8601DateFormatter().string(from: d)) }
}
