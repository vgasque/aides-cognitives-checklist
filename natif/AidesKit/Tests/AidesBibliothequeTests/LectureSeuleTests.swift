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

    /// Audit U16 : « Dupliquer » un protocole, comme une aide ; un PDF ne change pas d'espace par une simple copie (A689).
    @Test func dupliquerUnProtocole() {
        let (b, _, _) = biblio()
        var p = Protocole.vierge(); p.commun.id = "p_lu"; p.commun.titre = "Brûlures"; p.commun.bibliotheque = "L1"; p.texte = "# Brûlures"
        b.enregistrer(p)
        let c = b.dupliquerProtocole("p_lu")
        #expect(c?.titre == "Brûlures (copie)" && c?.commun.bibliotheque == nil && c?.commun.statut == .brouillon)
        #expect(c?.texte == "# Brûlures" && c?.id != "p_lu")
        var d = b.protocole("p_lu")!; d.commun.documents = [Document(id: "att1", nom: "Reco.pdf", taille: 10)]
        b.enregistrer(d)
        #expect(!b.peutDupliquerProtocole("p_lu") && b.dupliquerProtocole("p_lu") == nil, "lecteur : pas de copie aux liens morts")
        var e = d; e.commun.id = "p_ec"; e.commun.bibliotheque = "L2"; b.enregistrer(e)
        #expect(b.dupliquerProtocole("p_ec")?.commun.documents.map(\.id) == ["att1"], "même espace : le PDF reste cité")
    }

    @Test func dupliquerUneAideQuiPorteDesDocuments() {
        let (b, _, _) = biblio()
        var a = Aide.vierge(); a.commun.id = "f_lu"; a.commun.titre = "ACR"; a.commun.bibliotheque = "L1"
        a.commun.documents = [Document(id: "att2", nom: "Reco.pdf", taille: 10)]
        b.enregistrer(a)
        #expect(!b.peutDupliquer("f_lu") && b.dupliquer("f_lu") == nil, "lecteur : le PDF d'une autre bibliothèque n'est pas cité dans Perso")
        var c = a; c.commun.id = "f_ec"; c.commun.bibliotheque = "L2"; b.enregistrer(c)
        #expect(b.dupliquer("f_ec")?.commun.documents.map(\.id) == ["att2"])
    }

    @Test func sansCompteToutEstASoi() {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("ls-" + UUID().uuidString))
        #expect(b.ecritDans(nil) && b.ecritDans("L-importee"))
    }
}
