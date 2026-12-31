import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// A2044 : une séance d'écriture par blocs, touche après touche.
@MainActor struct SeanceBlocsTests {
    func seance(_ t: String) -> SeanceBlocs {
        var p = Protocole.vierge(); p.commun.titre = "Essai"; p.texte = t
        let dossier = FileManager.default.temporaryDirectory.appendingPathComponent("blocs-" + UUID().uuidString)
        return SeanceBlocs(EditeurProtocole(p, neuf: true, bibliotheque: Bibliotheque(dossier: dossier)))
    }
    /// Tape des caractères comme le champ : à la place du curseur, un par un.
    func taper(_ s: SeanceBlocs, _ t: String) {
        for c in t {
            if c == "\n" { if s.touche(.entree) { continue } }
            guard let o = s.ouvert else { return }
            let n = (o.champ as NSString).replacingCharacters(in: NSRange(location: s.selDe, length: s.selA - s.selDe), with: String(c))
            let p = s.selDe + String(c).utf16.count
            s.frappe(n, de: p, a: p)
        }
    }

    @Test func ecrireDeZero() {
        let s = seance("")
        s.neuf(apres: -1)
        taper(s, "# Transport\nUn mot\n- un\ndeux\n\nFin")
        #expect(s.texte == "# Transport\n\nUn mot\n\n- un\n- deux\n\nFin")
        #expect(s.genre == .p && s.rangees.map(\.genre) == [.h1, .p, .ul, .p] && s.rangees.last!.ouvert)
        s.termine()
        #expect(s.rangees.count == 4 && s.ouvert == nil)
    }
    @Test func titreEtEffacer() {
        let s = seance("Un\n\n## Deux\n\nTrois")
        s.ouvrir(1)
        #expect(s.ouvert!.champ == "Deux" && s.genre == .h2)
        s.choisir(0, 0)
        #expect(s.touche(.effacer) && s.texte == "Un\n\nDeux\n\nTrois")
        #expect(s.touche(.effacer) && s.texte == "Un Deux\n\nTrois" || s.texte == "UnDeux\n\nTrois" || s.texte == "Un\nDeux\n\nTrois")
        #expect(s.ouvert!.rang == 0)
    }
    @Test func couperAuMilieu() {
        let s = seance("Un deux\n\nTrois")
        s.ouvrir(0, 3)
        #expect(s.touche(.entree))
        #expect(s.texte == "Un\n\ndeux\n\nTrois" && s.ouvert!.champ == "deux" && s.ouvert!.rang == 1 && s.selA == 0)
        #expect(s.touche(.haut) && s.ouvert!.rang == 0 && s.ouvert!.champ == "Un")
        #expect(s.touche(.bas) && s.ouvert!.champ == "deux")
        s.annuler()
        #expect(s.texte == "Un deux\n\nTrois")
    }
    @Test func vide() {
        let s = seance("Un\n\nDeux")
        s.neuf(apres: 0)
        #expect(s.texte == "Un\n\nDeux" && s.rangees.map(\.ouvert) == [false, true, false])
        s.changer(.h2)
        #expect(s.genre == .h2)
        s.toucher(2)   // « Deux », montré au rang 2 : le titre vide part
        #expect(s.texte == "Un\n\nDeux" && s.ouvert!.champ == "Deux" && s.ouvert!.rang == 1)
        s.ajouter(.ul); taper(s, "a"); s.niveau(sortir: false)
        #expect(s.texte.hasPrefix("Un\n\nDeux\n\n") && s.genre == .ul)
        s.ajouterEncadre("WARNING"); taper(s, "Attention à deux"); s.termine()
        #expect(s.texte.hasSuffix("> [!WARNING]\n> Attention à deux"))
    }
    @Test func bloc() {
        let s = seance("Un\n\n![](img:a)\n\n| a | b |\n|---|---|\n| c | d |\n\nDeux")
        s.toucher(1)
        #expect(s.choisi?.genre == .img && s.ouvert == nil)
        s.dupliquer()
        #expect(s.rangees.map(\.genre) == [.p, .img, .img, .tbl, .p] && s.choisis == [2])
        #expect(Set(s.rangees.map(\.id)).count == 5)
        s.supprimer()
        #expect(s.rangees.count == 4)
        s.deposer(.blocs([1]), .dansCase(bloc: 2, r: 1, c: 0))
        #expect(s.texte.contains("c<br>![](img:a)") && s.choisis == [1])
        s.ouvrir(0); s.entourer("**")
        #expect(s.texte.hasPrefix("Un****") )
        s.frappe("Un\n\n- x\n- y", de: 10, a: 10)
        #expect(s.genre == .ul && s.ouvert!.rang == 1)
    }
    @Test func paragrapheAvantUnMedia() {
        let s = seance("![](img:a)\n\nDeux")
        s.ouvrir(1, 0)
        #expect(s.touche(.effacer) && s.texte == "![](img:a)\n\nDeux" && s.ouvert != nil)
    }

    /// Un bloc vide qu'on vise d'un peu trop bas reste ouvert ; le vide de la page referme toujours un bloc.
    @Test func leVideTouchePresDUnBlocVide() {
        let s = seance("Un")
        s.ajouter(.p)
        s.releve("ouvert").bloc = CGRect(x: 0, y: 40, width: 300, height: 22)
        s.toucherLeVide(CGPoint(x: 150, y: 51)); #expect(s.ouvert != nil, "sur sa ligne")
        s.toucherLeVide(CGPoint(x: 150, y: 80)); #expect(s.ouvert != nil && s.veutClavier, "à un demi-doigt")
        s.toucherLeVide(CGPoint(x: 150, y: 200)); #expect(s.ouvert == nil, "loin de lui")
        s.ouvrir(0)
        s.releve("ouvert").bloc = CGRect(x: 0, y: 0, width: 300, height: 22)
        s.toucherLeVide(CGPoint(x: 150, y: 40)); #expect(s.ouvert == nil && s.texte == "Un", "un bloc écrit se referme d'un toucher à côté")
    }
}
