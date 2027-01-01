import Testing
import Foundation
@testable import AidesBibliotheque

@MainActor @Test("La bibliothèque locale : épingler, ranger, collection, corbeille, relue du disque") func cycleComplet() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let b = Bibliotheque(dossier: d)
    #expect(b.aides.count == 2)
    #expect(b.epingles.count == 2)
    let id = b.aides[0].id
    #expect(b.basculerEpingle(id) == nil)       // retire
    #expect(!b.estEpingle(id))
    let c = try #require(b.creerCategorie("Garde de nuit"))
    b.ranger([id], dans: c.id)
    let k = try #require(b.creerCollection("Garde", ids: [id]))
    b.basculerEnTete(k.id)
    b.ouvert(id)
    b.supprimer([id])
    #expect(b.corbeille.map(\.id) == [id])
    #expect(b.catalogue.recents().isEmpty)
    #expect(b.quand(b.corbeille[0]).hasPrefix("supprimé aujourd"))
    // relecture depuis le disque
    let b2 = Bibliotheque(dossier: d)
    #expect(b2.corbeille.count == 1)
    #expect(b2.collections.first?.enTete == true)
    #expect(b2.aide(id)?.commun.categorie == c.id)
    #expect(b2.usages[id]?.n == 1)
    b2.restaurer(id)
    #expect(b2.corbeille.isEmpty && b2.catalogue.visibles.count == 2)
    #expect(!b2.catalogue.liste(requete: "adrenaline").isEmpty)
    b2.supprimer([id]); b2.viderCorbeille()
    #expect(Bibliotheque(dossier: d).aides.count == 1)
    b2.supprimerCategorie(c.id)
    #expect(b2.categorie(c.id) == nil && b2.categories.count == 8)
}

@MainActor @Test("Premier lancement : les exemples « à relire », rangés dans Urgences et SMUR (addSeedFichesOnce)") func exemplesRanges() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let b = Bibliotheque(dossier: d)
    #expect(b.aides.allSatisfy { $0.commun.statut == .aRelire })
    let noms = b.aides.map { b.categorie($0.commun.categorie)?.nom }
    #expect(noms == ["Urgences", "SMUR"])
    #expect(b.categories.count == 8)
    #expect(b.categorie("c-pediatrie")?.couleur == "#116b4c")
    #expect(Bibliotheque.slug("Réanimation") == "reanimation")
}

@MainActor @Test("« Partir de zéro » retire les exemples intacts, jamais une aide touchée ; « Ajouter les 2 exemples » les rend (A2109)") func partirDeZero() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let b = Bibliotheque(dossier: d)
    #expect(b.premierLancement)
    b.retirerExemples()
    #expect(b.aides.isEmpty && b.epingles.isEmpty && b.corbeille.isEmpty)
    let b2 = Bibliotheque(dossier: d)
    #expect(!b2.premierLancement && b2.aides.isEmpty && b2.categories.count == 8)   // relancée, elle reste vide
    b2.ajouterExemples()
    #expect(b2.aides.map(\.commun.statut) == [.aRelire, .aRelire] && b2.epingles == b2.aides.map(\.id))
    #expect(b2.aides.map { b2.categorie($0.commun.categorie)?.nom } == ["Urgences", "SMUR"])
    var mien = b2.aides[0]; mien.commun.titre = "Mon anaphylaxie"
    b2.enregistrer(mien)
    b2.retirerExemples()
    #expect(b2.aides.map(\.commun.titre) == ["Mon anaphylaxie"] && b2.epingles == [mien.id])
    #expect(Bibliotheque(dossier: d).aides.count == 1)
}

@MainActor @Test("Un fichier d'aides illisible n'est jamais remplacé par les exemples") func illisibleGarde() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    let abime = Data("[{\"id\":\"f1\",\"title\":\"Mon aide".utf8)
    try abime.write(to: d.appendingPathComponent("aides.json"))
    let b = Bibliotheque(dossier: d)
    #expect(b.aides.isEmpty)
    #expect(b.illisibles == ["aides.json"])
    let fichiers = try FileManager.default.contentsOfDirectory(atPath: d.path)
    let copie = try #require(fichiers.first { $0.hasPrefix("aides.illisible-") })
    #expect(try Data(contentsOf: d.appendingPathComponent(copie)) == abime)
    #expect(try Data(contentsOf: d.appendingPathComponent("aides.json")) == abime)
}

@MainActor @Test("Le pas de l'horloge n'écrit la session que si elle a changé") func sessionSansEcritureInutile() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let b = Bibliotheque(dossier: d)
    let a = b.aides[0]
    _ = b.demarrer(a)
    let u = d.appendingPathComponent("sessions.json")
    let avant = try FileManager.default.attributesOfItem(atPath: u.path)[.modificationDate] as? Date
    try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 0)], ofItemAtPath: u.path)
    b.modifier(a) { _ = $0.avancer(aide: a, t: .now) }
    let apres = try FileManager.default.attributesOfItem(atPath: u.path)[.modificationDate] as? Date
    #expect(apres == Date(timeIntervalSince1970: 0))
    #expect(avant != nil)
}
