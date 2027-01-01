import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque

/// L'app tuée entre deux écritures : passé la n-ième, plus rien n'atteint le disque.
final class DisqueMort: Disque, @unchecked Sendable {
    var reste: Int, noms: [String] = []
    private let vrai = DisqueFichiers()
    init(_ n: Int) { reste = n }
    var disponible: Bool { true }
    func existe(_ u: URL) -> Bool { vrai.existe(u) }
    func lire(_ u: URL) throws -> Data { try vrai.lire(u) }
    func ecrire(_ d: Data, _ u: URL) throws {
        noms.append(u.lastPathComponent)
        guard reste > 0 else { return }
        reste -= 1; try vrai.ecrire(d, u)
    }
    func proteger(_ dossier: URL) {}
}

/// L'APP TUÉE À CHAQUE ÉCRITURE (troisième audit). Chaque geste est joué une fois pour compter ses écritures, puis rejoué
/// en s'arrêtant après la 0ᵉ, la 1ʳᵉ, la 2ᵉ… Au lancement suivant, chaque chose est comme avant ou comme après le geste :
/// jamais disparue, jamais entre les deux.
@MainActor @Suite("Sondes · app tuée à chaque écriture") struct SondesDisque {
    static let pdf = Data("%PDF-1.4 essai".utf8)

    func depart() throws -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("disque-" + UUID().uuidString)
        let b = Bibliotheque(dossier: d)
        let cat = b.creerCategorie("Ma catégorie")!
        for i in 0..<4 {
            var a = Aide.vierge(id: "a\(i)"); a.commun.titre = "Aide \(i)"; a.commun.categorie = cat.id
            if i == 0, case .success(let doc) = b.joindreDocument(Self.pdf, nom: "x.pdf", deja: 0) { a.commun.documents = [doc] }
            b.enregistrer(a)
            var p = Protocole.vierge(id: "p\(i)"); p.commun.titre = "Protocole \(i)"; p.texte = "Texte"; p.commun.categorie = cat.id; b.enregistrer(p)
        }
        _ = b.demarrer(b.aide("a0")!); b.modifier(b.aide("a0")!) { $0.horodater("geste", t: .now) }
        _ = b.demarrer(b.aide("a1")!); b.modifier(b.aide("a1")!) { $0.horodater("ancien", t: .now) }; b.terminer(b.aide("a1")!)
        b.supprimer(["a3", "p3"])
        _ = b.creerCollection("Garde", ids: ["a0", "p0"]); _ = b.basculerEpingle("a2")
        b.ecrireNote("a0", "ma note"); b.ajouterTache(ElementSuivi(ent: "a0", corps: "ma tâche"))
        var x = Aide.vierge(id: "sanstitre"); x.blocs[0].titre = "commencée"; b.garderBrouillon(x)
        return d
    }
    func etat(_ b: Bibliotheque) -> [String: String] {
        var r: [String: String] = [:]
        func commun(_ c: Commun) -> String {
            let cat = c.categorie.isEmpty ? "sans" : b.categorie(c.categorie)?.nom ?? "CATÉGORIE INCONNUE"
            for d in c.documents where b.document(d.id) == nil { r["PDF MANQUANT de " + c.titre] = "oui" }
            return "\(c.supprimeLe != nil ? "corbeille" : "là") · \(cat)"
        }
        for a in b.aides where !Exemples.intact(a.commun) { r["aide " + a.commun.titre] = commun(a.commun) + " · \(a.blocs.count) blocs · \(a.commun.documents.count) pdf" }
        for p in b.protocoles { r["protocole " + p.commun.titre] = commun(p.commun) + " · " + p.texte }
        func nom(_ s: Session) -> String { "session " + (["a0", "a1", "a2"].contains(s.aideId) ? s.aideId : "autre") }
        for s in b.sessions.values { r[nom(s)] = "\(s.journal.count) repères" }
        for s in b.historique { r[nom(s), default: ""] += " \(s.journal.count) repères" }
        for c in b.collections { r["collection " + c.nom] = "\(c.ids.count)" }
        for t in b.suivi { r["tâche " + t.corps] = "là" }
        for a in ["a0", "a1"] { r["note " + a] = b.notePerso(a) }
        for c in b.categories { r["catégorie " + c.nom] = "là" }
        return r
    }

    @Test func chaqueGesteTueAChaqueEcriture() throws {
        var lot = Echange.Lot(fiches: [], protocoles: [], categories: [], memeEspace: false, documents: [:])
        do {
            var a = Aide.vierge(id: "imp"); a.commun.titre = "Importée"; a.commun.categorie = "cx"
            var p = Protocole.vierge(id: "impp"); p.commun.titre = "Importé"; p.texte = "t"; p.commun.categorie = "cx"
            lot.fiches = [a.json]; lot.protocoles = [p.json]; lot.categories = [Categorie(id: "cx", nom: "Du fichier", couleur: "#336699").json]
        }
        let gestes: [(String, (Bibliotheque) -> Void)] = [
            ("terminer", { $0.terminer($0.aide("a0")!) }),
            ("rouvrir", { b in _ = b.rouvrir(b.historique[0].id) }),
            ("démarrer", { b in _ = b.demarrer(b.aide("a2")!) }),
            ("supprimer l'aide en session", { $0.supprimer(["a0", "p0"]) }),
            ("restaurer", { _ = $0.restaurer("a3") }),
            ("effacer", { $0.effacer(["a3", "p3"]) }),
            ("supprimer une catégorie", { b in b.supprimerCategorie(b.categories.first { $0.nom == "Ma catégorie" }!.id) }),
            ("importer", { b in _ = b.importer(lot, garder: ["f:0", "p:0"]) }),
            ("remplacer", { b in _ = b.importer(lot, garder: ["f:0", "p:0"], remplacer: ["f:0", "p:0"]) }),
            ("tout remplacer", { b in _ = b.importer(lot, garder: ["f:0", "p:0"], remplacerTout: true) }),
            ("éditer", { b in let e = EditeurAide(b.aide("a2")!, bibliotheque: b); e.modifier { $0.commun.titre = "Aide 2 bis" }; _ = e.fermer() }),
            ("finir un brouillon", { b in
                let e = EditeurAide(b.aideGardee("sanstitre") ?? Aide.vierge(id: "sanstitre"), bibliotheque: b)
                e.modifier { $0.commun.titre = "Finie" }; _ = e.fermer() }),
            ("dupliquer", { _ = $0.dupliquer("a0") }),
            ("changer d'identité", { _ = $0.changerIdentite("a1") }),
        ]
        var ko: [String] = []
        for (nom, g) in gestes {
            func jouer(_ n: Int) throws -> (avant: [String: String], relu: [String: String], noms: [String]) {
                let d = try depart(); defer { try? FileManager.default.removeItem(at: d) }
                let disque = DisqueMort(n)
                let b = Bibliotheque(dossier: d, disque: disque)
                let avant = etat(b); disque.noms = []; disque.reste = n
                g(b)
                let r = Bibliotheque(dossier: d)
                var e = etat(r)
                if r.aideGardee("sanstitre") != nil { e["brouillon"] = "là" }
                return (avant, e, disque.noms)
            }
            let entier = try jouer(1000), N = entier.noms.count
            var avant = entier.avant; avant["brouillon"] = "là"
            for k in 0...N {
                let x = try jouer(k).relu
                for c in Set(avant.keys).union(entier.relu.keys).union(x.keys).sorted() where x[c] != avant[c] && x[c] != entier.relu[c] {
                    ko.append("\(nom), tuée après \(k)/\(N) [\(entier.noms.joined(separator: " "))] : \(c) = \(x[c] ?? "ABSENT") (avant \(avant[c] ?? "—"), après \(entier.relu[c] ?? "—"))")
                }
                if nom == "finir un brouillon", x["brouillon"] == nil, x["aide Finie"] == nil { ko.append("\(nom) \(k) : ni brouillon ni aide") }
            }
            print("SONDE DISQUE \(nom) : \(entier.noms.joined(separator: " "))")
        }
        for l in ko { print("KO", l) }
        #expect(ko.isEmpty, "\(ko.count) écarts")
    }
}
