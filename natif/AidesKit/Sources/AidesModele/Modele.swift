import Foundation

// MODÈLE DE DONNÉES v4 — le même que la PWA, champ pour champ.
//
// Les noms Swift sont français ; les CLÉS JSON restent celles du format (`do`, `expect`, `blocks`…),
// parce que ce format est partagé : base Supabase, exports .json/.zip, fichiers produits par une IA.
// Chaque type porte `extra` : les champs qu'il ne connaît pas, bornés (A695). Un appareil pas encore
// à jour qui les EFFACERAIT les ferait disparaître pour tous à sa prochaine écriture.

public enum Statut: String, Sendable, Hashable, CaseIterable {
    case validee = "validated", aRelire = "review", brouillon = "draft"
}

/// Le rôle d'un item du pool (les cinq listes v3 sont devenues des rôles).
public enum Role: String, Sendable, Hashable, CaseIterable {
    case critere = "entry"       // « Quand l'utiliser » (critères d'entrée / confirmation)
    case faire = "do"            // étape à faire
    case surveiller = "watch"    // à vérifier / surveiller
    case repere = "dose"         // repère posologique
    case differentiel = "ddx"    // diagnostic différentiel
}

/// Le registre d'une étape, annoncé en MOTS (A345) : 3 = CRITIQUE, 2 = VIGILANCE, 1 = ordinaire.
public enum Niveau: Int, Sendable, Hashable, Comparable, CaseIterable {
    case ordinaire = 1, vigilance = 2, critique = 3
    public static func < (a: Niveau, b: Niveau) -> Bool { a.rawValue < b.rawValue }
}

/// Le MOMENT d'une étape (A382, A1173).
public enum Repetition: String, Sendable, Hashable, CaseIterable {
    case aEcheance = "due", uneFois = "once", auBesoin = "need", unPassageSurN = "pass"
}

/// Règle d'un groupe de critères d'entrée (A1305). L'app recopie la règle, elle ne calcule rien.
public enum RegleGroupe: Sendable, Hashable {
    case tous
    case unSeul
    case auMoins(Int)          // n parmi m, 1…20
    case selonTranche
    case score(seuil: String?) // texte du seuil, 60 car.
}

public struct Seuil: Sendable, Hashable {
    public var compteur: String
    public var n: Int
    public init(compteur: String, n: Int) { self.compteur = compteur; self.n = n }
}

public struct Item: Sendable, Hashable, Identifiable {
    public var id: String
    public var role: Role
    public var faire: String            // `do`
    public var attendu: String          // `expect` — la réponse attendue (challenge :: réponse)
    public var niveau: Niveau           // `level`
    public var memoire: Bool            // `memory` ★ — rejoint « Ne pas oublier »
    public var doubleControle: Bool     // `dual` ×2
    public var note: String
    public var lance: String?           // `starts` — la coche LANCE ce minuteur
    public var compte: String?          // `counts` — la coche COMPTE ce compteur
    public var aPartirDe: Seuil?        // `from`
    public var repetition: Repetition?  // `repeat`
    public var tousLes: Int?            // `every` (2…9) avec `.unPassageSurN`
    public var revue: String?           // `review` — id d'un bloc revue
    public var repereLie: String?       // `poso` — id d'un item `dose`
    public var groupe: RegleGroupe?     // `grp` — en-tête d'un groupe de critères
    public var provenances: [Provenance]? = nil   // `src` : d'où ça vient ; nil = « je ne sais pas », [] = retirées exprès (A2152)

    public init(id: String = Identifiant.nouveau("i"), role: Role = .faire, faire: String = "", attendu: String = "",
                niveau: Niveau = .ordinaire, memoire: Bool = false, doubleControle: Bool = false, note: String = "") {
        self.id = id; self.role = role; self.faire = faire; self.attendu = attendu; self.niveau = niveau
        self.memoire = memoire; self.doubleControle = doubleControle; self.note = note
    }
}

public enum NatureBloc: String, Sendable, Hashable {
    case faire = "do", decision = "decision", revue = "review"
}

public struct Option: Sendable, Hashable {
    public var libelle: String   // `label`
    public var cible: String?    // `target` — id d'un bloc de l'aide
    public init(libelle: String, cible: String?) { self.libelle = libelle; self.cible = cible }
}

/// Jalon de boucle (v5.5.0) : règle écrite par l'auteur, jamais déduite.
public struct Jalon: Sendable, Hashable {
    public enum Mesure: String, Sendable, Hashable { case passage = "pass", compte = "count" }
    public var mesure: Mesure     // `at`
    public var n: Int
    public var compteur: String   // `counter` ('' pour un passage)
    public var texte: String      // `text`
    public var renvoi: String     // `go` — cible d'une complication déclarée, ou ''
    public init(mesure: Mesure = .passage, n: Int = 2, compteur: String = "", texte: String = "", renvoi: String = "") {
        self.mesure = mesure; self.n = n; self.compteur = compteur; self.texte = texte; self.renvoi = renvoi
    }
}

public struct Bloc: Sendable, Hashable, Identifiable {
    public var id: String
    public var nature: NatureBloc        // `kind`
    public var titre: String             // `title`
    public var phase: String
    public var image: String?            // data-URL
    public var imageL: Int               // `imageW`
    public var imageH: Int               // `imageH`
    public var imageRef: String?         // A766 : image en attente de sa galerie
    public var items: [String]?          // ids du pool (absent sur une décision qui n'en a jamais eu)
    public var suivant: String?          // `next`
    public var libelleSuivant: String?   // `nextLbl`
    public var minuteur: String?         // `timer` — le bloc MINUTE à chaque entrée
    public var jalons: [Jalon] = []      // `milestones` (tout bloc, décision comprise)
    public var question: String?
    public var options: [Option]?
    public var provenances: [Provenance]? = nil   // `src` : d'où ça vient ; nil = « je ne sais pas », [] = retirées exprès (A2152)
    public var extra: [String: JSON] = [:]

    public init(id: String = Identifiant.nouveau("b"), nature: NatureBloc = .faire, titre: String = "") {
        self.id = id; self.nature = nature; self.titre = titre; self.phase = ""
        self.imageL = 0; self.imageH = 0
        switch nature {
        case .faire: items = []; suivant = nil; libelleSuivant = ""
        case .revue: items = []
        case .decision: question = ""; options = []
        }
    }
}

public struct Minuteur: Sendable, Hashable, Identifiable {
    public enum Nature: String, Sendable, Hashable { case chronometre = "stopwatch", cycle = "interval" }
    public var id: String
    public var libelle: String           // `label`
    public var nature: Nature            // `type`
    public var secondes: Int             // `seconds`
    public var boucle: Bool              // `autoloop`
    public var aEcheance: String         // `onDue` — l'ACTION annoncée à l'échéance
    public var court: String?            // `short`
    public var signalAvant: Int?         // `pre` (5·10·15·20·30)
    public var metronome: Int?           // `metro` (60…160)
    public var arret: String?            // `halt` (« RACS »)
    public var reprise: String?          // `resume`
    public var arretVers: String?        // `haltTo`
    public var repriseVers: String?      // `resumeTo`
    /// `vital` : marqué par l'AUTEUR, il sonne même en silencieux (alarme du système, app pas au premier plan). Écrit
    /// seulement quand il vaut `true` ; absent = non vital. Rien ne l'est par défaut.
    public var vital: Bool = false
    public var provenances: [Provenance]? = nil   // `src` : d'où ça vient ; nil = « je ne sais pas », [] = retirées exprès (A2152)
}

public struct Compteur: Sendable, Hashable, Identifiable {
    public var id: String
    public var libelle: String
    public var pas: Int                  // `step`
    public var depart: Int               // `start`
    public var relance: String           // `timerId` — « ＋ » relance ce minuteur ('' = aucun)
    public var court: String?
    public var provenances: [Provenance]? = nil   // `src` : d'où ça vient ; nil = « je ne sais pas », [] = retirées exprès (A2152)
}

public struct Excursion: Sendable, Hashable {
    public var libelle: String
    public var cible: String
    public var court: String?
}

public struct ImageJointe: Sendable, Hashable, Identifiable {
    public var id: String
    public var donnees: String           // data-URL
    public var l: Int
    public var h: Int
    public var legende: String
    public var echelle: Int              // `scale` : 25·33·50·66·75·100
    public init(id: String, donnees: String, l: Int, h: Int, legende: String, echelle: Int) {
        self.id = id; self.donnees = donnees; self.l = l; self.h = h; self.legende = legende; self.echelle = echelle
    }
}

/// A766 : une image dont le binaire est un fichier du serveur, pas encore sur l'appareil.
public struct ImageEnAttente: Sendable, Hashable, Identifiable {
    public var id: String
    public var l: Int
    public var h: Int
    public var legende: String
    public var echelle: Int
    public var mime: String
    public var taille: Int
    public var empreinte: String         // `fp`
}

public struct Document: Sendable, Hashable, Identifiable {
    public var id: String
    public var nom: String
    public var taille: Int
    public init(id: String, nom: String, taille: Int) { self.id = id; self.nom = nom; self.taille = taille }
}

public struct Video: Sendable, Hashable, Identifiable {
    public var id: String
    public var nom: String
    public var taille: Int
    public var mime: String
    public var echelle: Int?
    public var l: Int?
    public var h: Int?
    public var vignette: String?         // `poster`
    public var duree: Int?               // `dur`
    public init(id: String, nom: String, taille: Int, mime: String, echelle: Int? = nil, l: Int? = nil, h: Int? = nil, vignette: String? = nil, duree: Int? = nil) {
        self.id = id; self.nom = nom; self.taille = taille; self.mime = mime; self.echelle = echelle; self.l = l; self.h = h; self.vignette = vignette; self.duree = duree
    }
}

public struct ProtocoleSource: Sendable, Hashable {
    public var id: String
    public var empreinte: String         // `h`
    public var date: Int                 // `at`
    public init(id: String, empreinte: String, date: Int) { self.id = id; self.empreinte = empreinte; self.date = date }
}

/// Les champs COMMUNS à une aide et à un protocole (`sanitizeEntityCommon`).
public struct Commun: Sendable, Hashable {
    public var id: String
    public var titre: String
    public var discriminant: String
    public var code: String
    public var categorie: String         // '' = sans catégorie
    public var statut: Statut
    public var valideLe: String          // `validatedAt` AAAA-MM
    public var revoirTousLes: Int        // `reviewEvery` : 12 · 24 · 36 mois
    public var ordre: Double             // `order`
    public var images: [ImageJointe]
    public var imagesEnAttente: [ImageEnAttente]
    public var documents: [Document]     // `docs`
    public var liens: [String]           // `links`
    public var sources: [String]
    public var modifiePar: String        // `updatedBy`
    public var modifieLe: Double         // `updatedAt` (ms)
    public var supprimeLe: Double?       // `deletedAt`
    public var proprietaire: String?     // `ownerId`
    public var bibliotheque: String?     // `library` (nil = Perso)
    public var parIA: Bool               // `ai`
}

/// Une AIDE COGNITIVE (`kind: 'procedure'`).
public struct Aide: Sendable, Hashable, Identifiable {
    public var commun: Commun
    public var local: String
    public var protocoleSource: ProtocoleSource?   // `srcP`
    public var items: [Item]                       // LE POOL
    public var excursions: [Excursion]             // complications « à tout moment »
    public var minuteurs: [Minuteur]               // `timers`
    public var compteurs: [Compteur]               // `counters`
    public var depart: String?                     // `start`
    public var blocs: [Bloc]                       // `blocks`
    public var extra: [String: JSON] = [:]

    public var id: String { commun.id }
    public var titre: String { commun.titre }

    public func item(_ id: String) -> Item? { items.first { $0.id == id } }
    public func bloc(_ id: String?) -> Bloc? { id.flatMap { i in blocs.first { $0.id == i } } }
    public func items(du bloc: Bloc) -> [Item] {
        let index = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { _, b in b })
        return (bloc.items ?? []).compactMap { index[$0] }
    }

    /// `roleItems` : les items d'un rôle qui n'appartiennent à aucun bloc.
    public func items(role: Role) -> [Item] {
        let pris = Set(blocs.flatMap { $0.items ?? [] })
        return items.filter { $0.role == role && !pris.contains($0.id) }
    }
}

/// Un PROTOCOLE (« référence » dans le code de la PWA) : texte en mini-Markdown et fichiers joints.
public struct Protocole: Sendable, Hashable, Identifiable {
    public var commun: Commun
    public var texte: String          // `body`
    public var videos: [Video]
    public var lignes: [LigneSourcee]? = nil   // `lines` : d'où vient chaque ligne (A2152) ; nil et [] comme ci-dessus
    public var extra: [String: JSON] = [:]
    public var id: String { commun.id }
    public var titre: String { commun.titre }
}

public struct Categorie: Sendable, Hashable, Identifiable {
    public var id: String
    public var nom: String
    public var couleur: String
    public var bibliotheque: String?
    public init(id: String = Identifiant.nouveau("c"), nom: String, couleur: String, bibliotheque: String? = nil) {
        self.id = id; self.nom = nom; self.couleur = couleur; self.bibliotheque = bibliotheque
    }
}
