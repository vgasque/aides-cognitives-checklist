import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// Audit U1, U4 : une bibliothèque en lecture seule ne se change pas sur l'appareil ; « Dupliquer » et « Restaurer »
/// replient dans Perso ce qu'on ne peut plus écrire là (`canEditFiche`, `dupToPerso`, `trashRestore`).
@Suite("Lecture seule (audit U1, U4)") @MainActor struct LectureSeuleTests {
    func biblio() -> (Bibliotheque, Aide, Aide) {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("ls-" + UUID().uuidString))
        b.poserBibliotheques([BibliothequePartagee(id: "L1", nom: "SAMU", role: .lecteur),
                              BibliothequePartagee(id: "L2", nom: "SMUR", role: .editeur)])
        var lu = Exemples.aides()[0]; lu.commun.id = "f_lu"; lu.commun.bibliotheque = "L1"; lu.commun.categorie = "c1"
        var ec = Exemples.aides()[1]; ec.commun.id = "f_ec"; ec.commun.bibliotheque = "L2"
        b.enregistrer(lu); b.enregistrer(ec)
        return (b, lu, ec)
    }

    @Test func rienNeChangeEnLectureSeule() {
        let (b, lu, ec) = biblio()
        #expect(!b.ecrit(lu.id) && b.ecrit(ec.id))
        #expect(b.modifiables([lu.id, ec.id]) == [ec.id])
        b.ranger([lu.id, ec.id], dans: "c9")
        #expect(b.aide(lu.id)?.commun.categorie == "c1", "le filet de modifierCommun")
        #expect(b.aide(ec.id)?.commun.categorie == "c9")
        b.supprimer([lu.id])
        #expect(b.aide(lu.id)?.commun.supprimeLe == nil)
    }

    @Test func dupliquerReplieDansPerso() {
        let (b, lu, ec) = biblio()
        let c = b.dupliquer(lu.id)
        #expect(c?.commun.bibliotheque == nil && c?.commun.categorie == "")
        #expect(b.dupliquer(ec.id)?.commun.bibliotheque == "L2", "éditeur : la copie reste dans sa bibliothèque")
    }

    @Test func restaurerReplieQuandLeRoleABaisse() {
        let (b, _, ec) = biblio()
        b.supprimer([ec.id])
        b.poserBibliotheques([BibliothequePartagee(id: "L2", nom: "SMUR", role: .lecteur)])
        #expect(b.restaurer(ec.id))
        #expect(b.aide(ec.id)?.commun.bibliotheque == nil && b.aide(ec.id)?.commun.supprimeLe == nil)
    }

    @Test func sansCompteToutEstASoi() {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("ls-" + UUID().uuidString))
        #expect(b.ecritDans(nil) && b.ecritDans("L-importee"))
    }
}
