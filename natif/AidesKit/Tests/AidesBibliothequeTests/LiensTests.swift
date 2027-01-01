import Testing
import Foundation
import AidesModele
@testable import AidesBibliotheque

/// Les liens d'application, cas par cas contre `deepLinkFromHash` et `shareCodeFromHash` de la PWA.
@Suite("Liens d'application") struct LiensTests {
    @Test("Le lien d'invitation https (A2122) ; sans domaine, pas de lien") func adresseWeb() {
        let l = LienApp.rejoindre("ABCD2345")
        #expect(l.adresseWeb("aides.exemple.fr")?.absoluteString == "https://aides.exemple.fr/#j=ABCD2345")
        #expect(l.adresseWeb("aides.exemple.fr").flatMap { LienApp.lire($0.absoluteString) } == l)
        for d in [nil, "", "$(SITE_DOMAINE)", "exemple", "a.fr/x", "https://a.fr"] as [String?] { #expect(l.adresseWeb(d) == nil) }
    }

    @Test func commeLaPWA() {
        #expect(LienApp.lire("https://exemple.fr/app/#a=f_abc-1") == .ouvrir("f_abc-1"))
        #expect(LienApp.lire("aidescognitives://#a=f_abc") == .ouvrir("f_abc"))
        #expect(LienApp.lire("aidescognitives://a=f_abc") == .ouvrir("f_abc"))
        #expect(LienApp.lire("https://x.fr/#a=__proto__") == nil, "badKey")
        #expect(LienApp.lire("https://x.fr/#creer") == .aller(.creer))
        #expect(LienApp.lire("https://x.fr/#acces-direct") == .aller(.accesDirect))
        #expect(LienApp.lire("https://x.fr/#inconnu") == nil)
        #expect(LienApp.lire("https://x.fr/#bibliotheque=perso") == .bibliotheque(nil))
        #expect(LienApp.lire("https://x.fr/#bibliotheque=lib_1") == .bibliotheque("lib_1"))
        #expect(LienApp.lire("https://x.fr/#collection=c1") == .collection("c1"))
        #expect(LienApp.lire("https://x.fr/#collection=c1&x") == nil)
        #expect(LienApp.lire("https://x.fr/#j=abcd-2345") == .rejoindre("ABCD2345"))
        #expect(LienApp.lire("https://x.fr/sans-fragment") == nil)
    }
    @Test func allerRetour() {
        for l: LienApp in [.ouvrir("f1"), .aller(.sessions), .bibliotheque(nil), .bibliotheque("l1"), .collection("c"), .rejoindre("ABCD2345")] {
            #expect(LienApp.lire(l.adresse) == l)
        }
    }
}

@Suite("Préférences du compte") @MainActor struct PreferencesTests {
    @Test func commeLaPWA() {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        #expect(b.theme == "auto" && b.zoom == 100 && b.modeLecture == "overview")
        b.poserPreference("theme", .string("dark")); b.poserPreference("zoom", .number(130))
        #expect(b.theme == "dark" && b.zoom == 130)
        // Document Perso jamais vu : la préférence attend le document du compte, sans dater un document local.
        #expect(b.envoi.catsSig[""] == nil && b.envoi.prefsAttente["theme"] == .string("dark"))
        b.poserPreference("zoom", .number(117)); b.poserPreference("theme", .string("rose"))
        #expect(b.zoom == 100 && b.theme == "auto", "hors du jeu fermé : la valeur par défaut")
        b.suivreHistorique(true)
        #expect(b.historiqueSuitLeCompte && b.preference("theme") == .string("rose"), "une préférence n'efface pas les autres")
    }
}
