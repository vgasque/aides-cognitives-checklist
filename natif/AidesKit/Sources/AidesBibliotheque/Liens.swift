import Foundation
import AidesModele
import AidesMoteur

/// LES LIENS D'APPLICATION (A464, A586) : `deepLinkFromHash` de la PWA, lu sur le FRAGMENT d'une adresse. Les mêmes
/// fragments ouvrent l'app native par son schéma (`aidescognitives://#a=…`) : un lien copié dans la PWA se lit ici en
/// changeant son début, et un raccourci de l'app Raccourcis vise l'un ou l'autre. Un lien ne fait qu'OUVRIR : jamais
/// par-dessus une session réelle à l'écran (règle 11, tenu par l'app), jamais rien d'écrit.
public enum LienApp: Sendable, Equatable {
    /// `#a=<id>` : une aide ou un protocole.
    case ouvrir(String)
    /// `APP_LINKS` : `#chercher`, `#sessions`, `#creer`, `#acces-direct`, `#bibliotheques`.
    case aller(Destination)
    /// `#bibliotheque=<id>` (« perso » : son Perso, rendu `nil`) et `#collection=<id>`.
    case bibliotheque(String?)
    case collection(String)
    /// `#j=<code>` : rejoindre une session partagée (`shareCodeFromHash`).
    case rejoindre(String)

    public enum Destination: String, Sendable, CaseIterable {
        case chercher, sessions, creer, accesDirect = "acces-direct", bibliotheques
    }

    public static let schema = "aidescognitives"

    /// Le fragment d'une adresse (après `#`), ou ce qui suit `schema://` quand il n'y en a pas.
    static func fragment(_ s: String) -> String? {
        if let i = s.firstIndex(of: "#") { return "#" + s[s.index(after: i)...] }
        let p = schema + "://"
        if s.lowercased().hasPrefix(p) { return "#" + s.dropFirst(p.count) }
        return nil
    }

    public static func lire(_ adresse: String) -> LienApp? {
        guard adresse.count <= 2048, let h = fragment(adresse) else { return nil }
        if let c = Partage.codeDuLien(h) { return .rejoindre(c) }
        if let r = h.range(of: #"[#&]a=([A-Za-z0-9_-]{1,64})"#, options: .regularExpression) {
            let id = String(h[r].drop { $0 != "=" }.dropFirst())
            return GardeFous.cleInterdite(id) ? nil : .ouvrir(id)
        }
        let corps = String(h.dropFirst())
        if corps.range(of: #"^[a-z-]{1,24}$"#, options: .regularExpression) != nil {
            return Destination(rawValue: corps).map(LienApp.aller)
        }
        if let r = corps.range(of: #"^(bibliotheque|collection)=([A-Za-z0-9_-]{1,64})$"#, options: .regularExpression), r == corps.startIndex..<corps.endIndex {
            let (k, id) = (String(corps.prefix { $0 != "=" }), String(corps.drop { $0 != "=" }.dropFirst()))
            guard !GardeFous.cleInterdite(id) else { return nil }
            return k == "collection" ? .collection(id) : .bibliotheque(id == "perso" ? nil : id)
        }
        return nil
    }

    /// L'écriture inverse (`appLinkFrag`) : le lien que l'app donne, dans son schéma.
    public var adresse: String { Self.schema + "://" + fragment }

    /// Le même lien sur le site de la PWA (`shareJoinUrl`, A2122) : il ouvre l'app où elle est installée, la PWA sinon.
    /// `domaine` est un nom d'hôte seul ; absent ou mal formé, pas de lien plutôt qu'un lien faux.
    public func adresseWeb(_ domaine: String?) -> URL? {
        guard let d = domaine, d.range(of: #"^([a-z0-9-]+\.)+[a-z]{2,}$"#, options: .regularExpression) != nil else { return nil }
        return URL(string: "https://" + d + "/" + fragment)
    }

    private var fragment: String {
        let f: String
        switch self {
        case .ouvrir(let id): f = "#a=" + id
        case .aller(let d): f = "#" + d.rawValue
        case .bibliotheque(let id): f = "#bibliotheque=" + (id ?? "perso")
        case .collection(let id): f = "#collection=" + id
        case .rejoindre(let c): f = "#j=" + c
        }
        return f
    }
}
