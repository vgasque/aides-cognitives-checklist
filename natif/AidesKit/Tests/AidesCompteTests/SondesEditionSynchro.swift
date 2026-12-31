import Foundation
import Testing
@testable import AidesModele
import AidesBibliotheque
@testable import AidesCompte

/// Écrire pendant qu'une synchro remplit la bibliothèque : l'éditeur tient sa copie, la bibliothèque bouge dessous.
/// Le premier jour d'un gros compte est exactement cela : des centaines d'images arrivent pendant qu'on travaille.
@Suite("Écrire pendant une synchro") @MainActor struct SondesEditionSynchro {
    static let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) + Data((0..<6000).map { UInt8($0 % 251) })
    func neuve() -> Bibliotheque {
        Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("edsync-" + UUID().uuidString))
    }
    func attente(_ id: String) -> ImageEnAttente { ImageEnAttente(id: id, l: 10, h: 10, legende: "", echelle: 3, mime: "image/png", taille: Self.png.count, empreinte: "") }

    @Test func protocole_uneImageRecuePendantQuOnEcritReste() throws {
        let b = neuve()
        var p = Protocole.vierge(); p.commun.titre = "Brûlures"; p.texte = "![](img:i1)\n\n![](img:i2)"
        p.commun.imagesEnAttente = [attente("i1"), attente("i2")]
        b.enregistrer(p)
        let ed = EditeurProtocole(b.protocole(p.id)!, neuf: false, bibliotheque: b)
        let x = try #require(b.imagesAttendues.first { $0.image.id == "i1" })
        #expect(b.imageRecue(x, Self.png))
        ed.modifier { $0.commun.titre = "Brûlures graves" }
        ed.enregistrer()
        let c = try #require(b.protocole(p.id)).commun
        #expect(c.titre == "Brûlures graves")
        #expect(c.images.map(\.id) == ["i1"] && c.imagesEnAttente.map(\.id) == ["i2"], "reçues \(c.images.map(\.id)), encore attendues \(c.imagesEnAttente.map(\.id))")
    }
    @Test func aide_uneImageRecuePendantQuOnEcritReste() throws {
        let b = neuve()
        var a = Aide.vierge(); a.commun.titre = "ACR"; a.commun.imagesEnAttente = [attente("i1")]
        b.enregistrer(a)
        let ed = EditeurAide(b.aide(a.id)!, bibliotheque: b)
        let x = try #require(b.imagesAttendues.first)
        #expect(b.imageRecue(x, Self.png))
        ed.modifier { $0.commun.titre = "ACR adulte" }
        ed.enregistrer()
        let c = try #require(b.aide(a.id)).commun
        #expect(c.images.map(\.id) == ["i1"] && c.imagesEnAttente.isEmpty, "reçues \(c.images.map(\.id))")
    }
    func ailleurs(_ e: Element, _ titre: String) -> JSON {
        var r = Synchro.ligne(e, proprietaire: "u1").objet!
        var d = r["data"]!.objet!; d["title"] = .string(titre); r["data"] = .object(d); r["title"] = .string(titre)
        r["updated_at"] = .string(Horodatage.iso(Date.now.timeIntervalSince1970 * 1000 + 5000))
        return .object(r)
    }
    @Test func laVersionDUnCollegueRecuePendantQuOnEcritEstGardee() throws {
        let b = neuve()
        var p = Protocole.vierge(); p.commun.titre = "Brûlures"; p.texte = "a"
        var a = Aide.vierge(); a.commun.titre = "ACR"
        b.enregistrer(p); b.enregistrer(a); b.marquerEnvoyes(b.aEnvoyer)
        p = b.protocole(p.id)!; a = b.aide(a.id)!
        let ep = EditeurProtocole(p, neuf: false, bibliotheque: b), ea = EditeurAide(a, bibliotheque: b)
        b.appliquerLignes([ailleurs(.protocole(p), "Brûlures, revu par un collègue")], table: "protocols")
        b.appliquerLignes([ailleurs(.aide(a), "ACR, revue par un collègue")], table: "cognitive_aids")
        #expect(b.aide(a.id)?.commun.titre == "ACR, revue par un collègue")
        ep.modifier { $0.texte = "b" }; ep.enregistrer()
        ea.modifier { $0.commun.titre = "ACR adulte" }; ea.enregistrer()
        #expect(b.versions(de: p.id).contains { $0.donnees["title"].chaine == "Brûlures, revu par un collègue" }, "protocole : \(b.versions(de: p.id).map { $0.donnees["title"].chaine ?? "" })")
        #expect(b.versions(de: a.id).contains { $0.donnees["title"].chaine == "ACR, revue par un collègue" }, "aide : \(b.versions(de: a.id).map { $0.donnees["title"].chaine ?? "" })")
    }
    /// ✕ « Ne pas garder » rend l'état d'avant MA séance, pas une version plus ancienne que celle reçue entre-temps.
    @Test func neRienGarderNEffacePasCeQuiEstArrive() throws {
        let b = neuve()
        var p = Protocole.vierge(); p.commun.titre = "Brûlures"; b.enregistrer(p); b.marquerEnvoyes(b.aEnvoyer)
        p = b.protocole(p.id)!
        let ep = EditeurProtocole(p, neuf: false, bibliotheque: b)
        ep.modifier { $0.texte = "b" }; ep.enregistrer(); b.marquerEnvoyes(b.aEnvoyer)
        b.appliquerLignes([ailleurs(.protocole(b.protocole(p.id)!), "du collègue")], table: "protocols")
        ep.rendreOrigine()
        #expect(b.protocole(p.id)?.commun.titre == "du collègue" || b.versions(de: p.id).contains { $0.donnees["title"].chaine == "du collègue" })
    }

    /// `imgCarry` finit par `imgResolve` : la ligne d'un collègue revient allégée, l'image déjà là reste DANS SON BLOC.
    @Test func lImageDUnBlocResteQuandUnCollegueModifieLAide() throws {
        let b = neuve()
        var a = Aide.vierge(); a.commun.titre = "ACR"
        let url = "data:image/png;base64," + Self.png.base64EncodedString()
        a.commun.images = [ImageJointe(id: "i1", donnees: url, l: 10, h: 10, legende: "", echelle: 3)]
        a.blocs[0].image = url; a.blocs[0].imageL = 10; a.blocs[0].imageH = 10
        b.enregistrer(a); b.marquerEnvoyes(b.aEnvoyer)
        a = b.aide(a.id)!
        var r = ailleurs(.aide(a), "ACR, revue").objet!, d = r["data"]!.objet!
        d["images"] = .array([.object(["id": .string("i1"), "w": .number(10), "h": .number(10), "mime": .string("image/png"),
                                       "size": .number(6008), "fp": .string(Synchro.empreinteImage(url))])])
        d["blocks"] = .array(d["blocks"]!.tableau!.map { x in
            guard var o = x.objet, o["image"]?.chaine != nil else { return x }
            o["image"] = .null; o["imageRef"] = .string("i1"); return .object(o) })
        r["data"] = .object(d)
        b.appliquerLignes([.object(r)], table: "cognitive_aids")
        let recue = try #require(b.aide(a.id))
        #expect(recue.commun.titre == "ACR, revue" && recue.commun.images.count == 1 && recue.commun.imagesEnAttente.isEmpty)
        #expect(recue.blocs[0].image == url && recue.blocs[0].imageRef == nil, "image du bloc : \(recue.blocs[0].image == nil ? "perdue" : "là")")
    }
}
