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
    let c = try #require(b.creerCategorie("Urgences"))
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
    #expect(b2.categories.isEmpty)
}
