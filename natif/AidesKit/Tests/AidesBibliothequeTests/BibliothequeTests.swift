import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque

/// Les vecteurs ont été produits par la PWA elle-même (`index.html?__actest`, fonctions de
/// `__ac_test__`, fuseau Europe/Paris) : chaque test compare le portage natif à la source.
/// Les régénérer après un changement de ces fonctions dans la PWA (voir `natif/PLAN.md`).
struct Vecteurs {
    static let j: JSON = {
        let url = Bundle.module.url(forResource: "vecteurs-pwa", withExtension: "json")!
        return JSON.lire(try! Data(contentsOf: url))!
    }()
    static func paires(_ k: String) -> [[JSON]] { (j[k].tableau ?? []).map { $0.tableau ?? [] } }
    static var aides: [Aide] { Exemples.aides() }
    static let paris: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Paris")!; return c }()
}

extension JSON {
    var textes: [String] { (tableau ?? []).compactMap(\.chaine) }
}

@Suite("Recherche, comparée à la PWA")
struct RechercheTests {
    @Test func replie() {
        for p in Vecteurs.paires("replie") { #expect(Texte.replie(p[0].chaine!) == p[1].chaine!) }
    }

    @Test func termes() {
        for p in Vecteurs.paires("termes") { #expect(Recherche.termes(p[0].chaine!) == p[1].textes, "\(p[0])") }
    }

    @Test func racines() {
        for p in Vecteurs.paires("racines") { #expect(Recherche.racines(Texte.replie(p[0].chaine!)) == p[1].textes, "\(p[0])") }
    }

    @Test func touche() {
        for p in Vecteurs.paires("touche") {
            let n = p[0].chaine!, t = p[1].chaine!
            #expect(Recherche.touche(n, t) == Int(p[2].nombre!), "\(n) / \(t)")
            #expect(Recherche.touche(n, t, fin: true) == Int(p[3].nombre!), "\(n) / \(t) (fin)")
        }
    }

    @Test func graphiesSoudees() {
        for p in Vecteurs.paires("soudees") { #expect(Recherche.avecGraphiesSoudees(p[0].chaine!) == p[1].chaine!) }
    }

    @Test func distance() {
        for p in Vecteurs.paires("distance") {
            #expect(Recherche.distance(p[0].chaine!, p[1].chaine!, max: Int(p[2].nombre!)) == Int(p[3].nombre!), "\(p)")
        }
    }

    @Test func meulesDesExemples() {
        let attendu = (Vecteurs.j["meules"].tableau ?? []).compactMap(\.chaine)
        let obtenu = Vecteurs.aides.map { Recherche.meule($0) }
        #expect(obtenu.count == attendu.count)
        for (o, a) in zip(obtenu, attendu) { #expect(o == a) }
    }

    @Test func vocabulaires() {
        let a = Vecteurs.aides
        #expect(Set(Recherche.vocabulaire(a.flatMap { [$0.titre, $0.commun.code, $0.commun.discriminant] })) == Set(Vecteurs.j["vocabulaire"].textes))
        #expect(Set(Recherche.vocabulaireDuContenu(a.map { Recherche.meule($0) })) == Set(Vecteurs.j["contenu"].textes))
    }

    @Test func corrections() {
        let v = Vecteurs.j["vocabulaire"].textes, c = Vecteurs.j["contenu"].textes
        for p in Vecteurs.paires("corrections") {
            #expect(Recherche.corriger(p[0].chaine!, vocabulaire: v, contenu: c) == p[1].chaine, "\(p[0])")
        }
    }

    @Test func pertinence() {
        let a = Vecteurs.aides
        for p in Vecteurs.paires("scores") {
            let q = p[0].chaine!
            let obtenu = a.map { x in Recherche.score(titre: x.titre, code: x.commun.code, discriminant: x.commun.discriminant,
                                                       categorie: "", requete: q, meule: Recherche.meule(x)) }
            #expect(obtenu == (p[1].tableau ?? []).map { Int($0.nombre!) }, "\(q)")
        }
    }

    @Test func correspondance() {
        let h = Vecteurs.aides.map { Recherche.meule($0) }
        for p in Vecteurs.paires("correspond") {
            let q = p[0].chaine!
            #expect(h.map { Recherche.correspond($0, Recherche.termes(q)) } == (p[1].tableau ?? []).map { $0 == .bool(true) }, "\(q)")
        }
    }

    @Test func extraits() {
        for p in Vecteurs.paires("extraits") {
            let e = Recherche.extrait(p[1].textes, requete: p[0].chaine!)
            #expect(e?.texte == p[2].chaine!, "\(p[0])")
            #expect(e.map { x in x.gras.map { String(x.texte[$0]) } } == p[3].textes, "\(p[0])")
        }
    }

    @Test func lettres() {
        for p in Vecteurs.paires("lettres") { #expect(Texte.lettre(p[0].chaine!) == p[1].chaine!, "\(p[0])") }
    }
}

@Suite("Rangement et corbeille, comparés à la PWA")
struct RangementTests {
    @Test func collections() {
        let entree: JSON = [["id": "k1", "name": "  zèbre "], ["id": "k2", "name": "Ânes", "ids": ["a", "a", "__proto__", "b"], "top": true],
                            ["id": "k1", "name": "doublon"], ["id": "bad id", "name": "x"], ["id": "k3", "name": ""], ["id": "k4", "name": "ane"]]
        #expect(Rangement.json(Rangement.collections(entree)) == Vecteurs.j["collections"])
    }

    @Test func usages() {
        let a = Rangement.usages(["a": ["n": 3, "t": 10], "b": ["n": 1, "t": 5]])
        let b = Rangement.usages(["a": ["n": 3, "t": 20], "b": ["n": 2, "t": 1], "__proto__": ["n": 9, "t": 9], "c": ["n": 0, "t": 3]])
        #expect(Rangement.json(Rangement.fusionner(a, b)) == Vecteurs.j["usages"])
    }

    @Test func frequence() {
        let att = (Vecteurs.j["frequence"].tableau ?? []).map { $0.nombre! }
        let u = Rangement.Usage(n: 4, t: 0)
        #expect([10.0, 30, 90].map { Rangement.frequence(u, maintenant: $0 * 86_400_000) } == att)
    }

    @Test func epingles() throws {
        var e: [String] = []
        try Rangement.basculer("a", dans: &e, estBrouillon: false)
        #expect(throws: Rangement.RefusEpingle.brouillon) { try Rangement.basculer("b", dans: &e, estBrouillon: true) }
        e = (0..<50).map { "x\($0)" }
        #expect(throws: Rangement.RefusEpingle.plein) { try Rangement.basculer("y", dans: &e, estBrouillon: false) }
        try Rangement.basculer("x3", dans: &e, estBrouillon: true)   // désépingler reste possible
        #expect(e.count == 49 && !e.contains("x3"))
        #expect(Rangement.epingles(["a", "__proto__", "b c", "d"]) == ["a", "d"])
    }

    @Test func revision() {
        for p in Vecteurs.paires("reviewFrom") {
            #expect(Revision.aPartirDe(valideLe: p[0].chaine!, tousLes: Int(p[1].nombre!)) == p[2].chaine!)
        }
        for p in Vecteurs.paires("stale") {
            let d = Date(timeIntervalSince1970: p[2].nombre! / 1000)
            #expect(Revision.aReverifier(valideLe: p[0].chaine!, tousLes: Int(p[1].nombre!), maintenant: d, calendrier: Vecteurs.paris) == (p[3] == .bool(true)), "\(p)")
        }
    }

    @Test func corbeille() {
        for p in Vecteurs.paires("corbeille") {
            #expect(Corbeille.quand(supprimeLe: p[0].nombre!, maintenant: p[1].nombre!, jours: 30, calendrier: Vecteurs.paris) == p[2].chaine!)
        }
        #expect(Corbeille.jours(0) == 30 && Corbeille.jours(366) == 30 && Corbeille.jours(7) == 7)
        #expect(!Corbeille.contient(supprimeLe: Corbeille.definitive, maintenant: 2, jours: 30))
        #expect(Corbeille.contient(supprimeLe: 1000, maintenant: 1000 + 29 * 86_400_000, jours: 30))
        #expect(!Corbeille.contient(supprimeLe: 1000, maintenant: 1000 + 30 * 86_400_000, jours: 30))
    }
}

@Suite("Catalogue")
struct CatalogueTests {
    var catalogue: Catalogue {
        var a = Vecteurs.aides
        a[0].commun.categorie = "c-urg"
        return Catalogue(elements: a.map(Element.aide),
                         categories: [Categorie(id: "c-urg", nom: "Urgences", couleur: "#45556b", bibliotheque: nil)],
                         epingles: [a[1].id])
    }

    @Test func listeAlphabetiqueEpinglesDabord() {
        let l = catalogue.liste()
        #expect(l.first?.element.id == "ex-acr")   // épinglée
        #expect(l.count == 2)
    }

    @Test func rechercheClasseParPertinence() {
        let l = catalogue.liste(requete: "anaphylaxie")
        #expect(l.first?.element.id == "ex-ana")
        #expect(l.first!.score > 0)
    }

    @Test func filtres() {
        let c = catalogue
        #expect(c.liste(Filtre(categorie: "c-urg")).map(\.id) == ["ex-ana"])
        #expect(c.liste(Filtre(type: .protocoles)).isEmpty)
        #expect(c.liste(requete: "urgences").first?.id == "ex-ana")   // le nom de catégorie se cherche, et pèse plus que le contenu
    }

    /// L'onglet Bibliothèque de la PWA (`bibGroups`, `ctgCatRows`) : Perso puis les partagées, vides comprises ; les
    /// catégories d'une bibliothèque, « Sans catégorie » à la fin ; le filtre par bibliothèque (A2027).
    @Test func parBibliotheque() {
        var a = Vecteurs.aides
        a[0].commun.categorie = "c-urg"
        var smur = Aide.vierge(); smur.commun.titre = "Intubation"; smur.commun.bibliotheque = "L1"; smur.commun.categorie = "c-l1"
        var autre = Aide.vierge(); autre.commun.titre = "Rangée ailleurs"; autre.commun.bibliotheque = "L1"; autre.commun.categorie = "c-urg"
        let c = Catalogue(elements: (a + [smur, autre]).map(Element.aide),
                          categories: [Categorie(id: "c-urg", nom: "Urgences", couleur: "#45556b"),
                                       Categorie(id: "c-l1", nom: "Voies aériennes", couleur: "#116b4c", bibliotheque: "L1"),
                                       Categorie(id: "c-vide", nom: "Vide", couleur: "#116b4c", bibliotheque: "L1")])
        let g = c.groupes(partagees: [BibliothequePartagee(id: "L2", nom: "Zèbre", role: .lecteur),
                                      BibliothequePartagee(id: "L1", nom: "SMUR", role: .editeur)])
        #expect(g.map(\.nom) == ["Perso", "SMUR", "Zèbre"])
        #expect(g.map(\.nombre) == [2, 2, 0], "une bibliothèque vide reste, pour y créer")
        #expect(g[0].role == nil && g[1].role == .editeur)
        #expect(c.categories(de: "L1").map(\.nom) == ["Voies aériennes", "Sans catégorie"], "une catégorie vide ne mène nulle part")
        #expect(c.categories(de: "L1", courante: "c-vide").map(\.id) == ["c-l1", "c-vide", ""], "sauf la courante")
        #expect(c.categories(de: "").map(\.nom) == ["Urgences", "Sans catégorie"])
        #expect(c.liste(Filtre(bibliotheque: "L1")).map(\.element.titre).sorted() == ["Intubation", "Rangée ailleurs"])
        #expect(c.liste(Filtre(bibliotheque: "")).count == 2)
        #expect(c.liste(Filtre(categorie: "", bibliotheque: "L1")).map(\.element.titre) == ["Rangée ailleurs"],
                "une catégorie d'un autre espace compte « Sans catégorie », comme la rangée qui y mène")
        #expect(c.liste(Filtre(categorie: "c-urg")).count == 2, "hors bibliothèque, le filtre de catégorie ne change pas")
    }

    /// Relecture de faf0387 : « Créer » ne passe jamais une catégorie d'un autre espace que celui où l'on crée.
    @MainActor @Test func laCategorieDUnElementCreeEstDeSonEspace() {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("cc-" + UUID().uuidString))
        b.poserBibliotheques([BibliothequePartagee(id: "L1", nom: "SMUR", role: .lecteur),
                              BibliothequePartagee(id: "L2", nom: "SAMU", role: .editeur)])
        let perso = b.creerCategorie("Urgences")!
        #expect(b.creerCategorie("Voies aériennes", bibliotheque: "L1") == nil, "un lecteur ne crée pas de catégorie")
        let l2 = b.creerCategorie("Régulation", bibliotheque: "L2")!
        #expect(b.categoriePourCreer(l2.id, dans: "L2") == l2.id)
        #expect(b.categoriePourCreer(l2.id, dans: nil) == nil, "créé dans Perso : pas de catégorie d'une bibliothèque")
        #expect(b.categoriePourCreer(perso.id, dans: "L2") == nil)
        #expect(b.categoriePourCreer(perso.id, dans: nil) == perso.id)
        #expect(b.categoriePourCreer("", dans: nil) == nil && b.categoriePourCreer(nil, dans: "L2") == nil)
    }

    @Test func correctionSurZeroResultat() {
        let c = catalogue
        #expect(c.liste(requete: "anafilaxie").isEmpty)
        #expect(c.correction("anafilaxie") == "anaphylaxie")
    }

    @Test func corbeilleCacheLesSupprimes() {
        var c = catalogue
        if case .aide(var a) = c.elements[0] { a.commun.supprimeLe = 1; c.elements[0] = .aide(a) }
        #expect(c.liste().map(\.id) == ["ex-acr"])
    }

    @Test func groupesParCategorie() {
        let g = catalogue.parCategorie(catalogue.liste())
        #expect(g.map { $0.categorie?.nom } == ["Urgences", nil])
    }

    /// A2124 : « Par catégorie » de l'accueil réunit par nom ; ce qui n'a pas de catégorie n'y est pas.
    @Test func categoriesDeLAccueil() {
        var c = catalogue
        let avant = c.categoriesParNom
        #expect(avant.map(\.nom) == ["Urgences"] && avant.first?.nombre == 1)
        // La même, ailleurs et écrite autrement : une seule tuile, qui compte les deux.
        var autre = c.categories[0]; autre.id = "ailleurs"; autre.nom = "URGENCES"
        c.categories.append(autre)
        for i in c.elements.indices {
            if case .aide(var a) = c.elements[i], !c.categories.contains(where: { $0.id == a.commun.categorie }) {
                a.commun.categorie = "ailleurs"; c.elements[i] = .aide(a)
            }
        }
        #expect(c.categoriesParNom.map(\.nombre) == [2])
        #expect(c.elements(categorieNommee: c.categoriesParNom[0].id).count == 2)
        #expect(c.elements(categorieNommee: "inconnue").isEmpty)
    }
}

@Suite("Séance d'édition")
@MainActor
struct EditeurAideTests {
    func biblio() -> Bibliotheque {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("ed-" + UUID().uuidString)
        return Bibliotheque(dossier: d)
    }

    @Test func neuveSansTitreNeLaisseRien() {
        let b = biblio(), n = b.aides.count
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        e.modifier { $0.ajouterBloc() }
        #expect(e.etat == .sansTitre)
        #expect(e.fermer())
        #expect(b.aides.count == n)
    }

    /// « Ne pas garder les changements » (A2046) : une aide existante est rendue telle qu'à l'ouverture, une neuve part.
    @Test func rendreLOrigine() {
        let b = biblio(), a = b.aides[0]
        let e = EditeurAide(a, bibliotheque: b)
        #expect(!e.change)
        e.modifier(nil) { $0.commun.titre = "Autre titre"; $0.ajouterBloc() }
        #expect(e.change && b.aide(a.id)?.titre == "Autre titre")
        e.rendreOrigine()
        #expect(b.aide(a.id)?.titre == a.titre && b.aide(a.id)?.blocs == a.blocs)

        let n = EditeurAide(Aide.vierge(), bibliotheque: b)
        n.modifier(nil) { $0.commun.titre = "Neuve" }
        #expect(b.aide(n.brouillon.id) != nil)
        n.rendreOrigine()
        #expect(b.aide(n.brouillon.id)?.commun.supprimeLe != nil)
    }

    @Test func titrePuisEnregistreEtVersionGardeeUneFois() {
        let b = biblio()
        let a = b.aides[0]
        let e = EditeurAide(a, bibliotheque: b)
        e.modifier(nil) { $0.commun.code = "X1" }
        #expect(e.etat == .enregistre && b.aide(a.id)?.commun.code == "X1")
        e.modifier(nil) { $0.commun.code = "X2" }
        #expect(b.versions(de: a.id).count == 1)
        #expect(b.versions(de: a.id).first?.origineTexte(partagee: false) == "avant modification")
        let r = b.restaurer(version: b.versions(de: a.id)[0])
        #expect(r?.commun.code == a.commun.code)
        #expect(b.versions(de: a.id).count == 2)
    }

    /// Le parcours du simulateur : « Appeler le renfort », Entrée (liaison réécrite deux fois), « P » encore tapé dans
    /// l'ancien champ, puis « Poser une voie » dans le neuf — deux étapes, pas trois, et rien de perdu.
    @Test func unRetourNeCoupeQuUneFois() {
        let b = biblio()
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        var bloc = ""
        e.modifier(nil) { bloc = $0.ajouterBloc() }
        let premier = e.brouillon.blocs.first { $0.id == bloc }!.items!.first!
        let t0 = Date()
        let creer: (inout Aide, [String]) -> String? = { a, l in
            var r = 0, d: String?
            for x in l { r += 1; d = a.ajouterEtape(bloc, r, x) }
            return d
        }
        e.ecrireLigne(premier, "Appeler le renfort", cle: "e", t: t0, creer: creer)
        let n1 = e.ecrireLigne(premier, "Appeler le renfort\n", cle: "e", t: t0.addingTimeInterval(1), creer: creer)
        let n2 = e.ecrireLigne(premier, "Appeler le renfort\n", cle: "e", t: t0.addingTimeInterval(1.05), creer: creer)
        let n3 = e.ecrireLigne(premier, "Appeler le renfort\nP", cle: "e", t: t0.addingTimeInterval(1.2), creer: creer)
        #expect(n1 != nil && n1 == n2 && n2 == n3)
        e.ecrireLigne(n1!, "Poser une voie", cle: "e", t: t0.addingTimeInterval(1.5), creer: creer)
        // un écho tardif de l'ancien champ n'écrase pas ce qui a été tapé dans le neuf
        e.ecrireLigne(premier, "Appeler le renfort\nP", cle: "e", t: t0.addingTimeInterval(1.6), creer: creer)
        let ids = e.brouillon.blocs.first { $0.id == bloc }!.items!
        #expect(ids.count == 2)
        #expect(e.brouillon.item(ids[0])?.faire == "Appeler le renfort")
        #expect(e.brouillon.item(ids[1])?.faire == "Poser une voie")
        // passé le délai, un nouveau retour coupe de nouveau
        let n4 = e.ecrireLigne(n1!, "Poser une voie\n", cle: "e", t: t0.addingTimeInterval(5), creer: { a, l in a.ajouterEtape(bloc, 2, l[0]) })
        #expect(n4 != nil && n4 != n1)
        #expect(e.brouillon.blocs.first { $0.id == bloc }!.items!.count == 3)
    }

    /// Essai iPhone (vidéo) : « Poser une voie » tapé juste après Entrée devenait « Posie ». L'ancien champ verse encore
    /// « Pos… er une vo » dans la ligne neuve, le champ neuf reste sur « Pos » et écrit « Posi », « Posie ».
    @Test func leChampNeufResteEnRetardSansRienPerdre() {
        let b = biblio()
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        var bloc = ""
        e.modifier(nil) { bloc = $0.ajouterBloc() }
        let premier = e.brouillon.blocs.first { $0.id == bloc }!.items!.first!
        let creer: (inout Aide, [String]) -> String? = { a, l in a.ajouterEtape(bloc, 1, l[0]) }
        let t0 = Date()
        var t = t0
        func pas() -> Date { t = t.addingTimeInterval(0.05); return t }
        e.ecrireLigne(premier, "Appeler le renfort", cle: "e", t: pas(), creer: creer)
        let n = e.ecrireLigne(premier, "Appeler le renfort\nP", cle: "e", t: pas(), creer: creer)!
        for s in ["Po", "Pos", "Pose", "Poser", "Poser ", "Poser u", "Poser un", "Poser une", "Poser une ", "Poser une v", "Poser une vo"] {
            e.ecrireLigne(premier, "Appeler le renfort\n" + s, cle: "e", t: pas(), creer: creer)
        }
        #expect(e.brouillon.item(n)?.faire == "Poser une vo")
        // le champ neuf, resté sur « Pos »
        e.ecrireLigne(n, "Posi", cle: "e", t: pas(), creer: creer)
        e.ecrireLigne(n, "Posie", cle: "e", t: pas(), creer: creer)
        #expect(e.brouillon.item(n)?.faire == "Poser une voie")
        // il montre enfin la ligne entière : il écrit normalement, et un effacement efface
        e.ecrireLigne(n, "Poser une voie ", cle: "e", t: pas(), creer: creer)
        e.ecrireLigne(n, "Poser une voie", cle: "e", t: pas(), creer: creer)
        e.ecrireLigne(n, "Poser une voi", cle: "e", t: pas(), creer: creer)
        #expect(e.brouillon.item(n)?.faire == "Poser une voi")
        #expect(e.brouillon.item(premier)?.faire == "Appeler le renfort")
    }

    /// Essai iPhone : « Posne voie ». La frappe rapide arrive groupée, la ligne neuve naît avec « Pos » ; l'ancien champ
    /// verse encore « Poser u », le champ neuf resté sur « Pos » écrit « Posn » : rien ne doit se perdre.
    @Test func laLigneNeuveNeeAvecDuTexteNePerdRien() {
        let b = biblio()
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        var bloc = ""
        e.modifier(nil) { bloc = $0.ajouterBloc() }
        let premier = e.brouillon.blocs.first { $0.id == bloc }!.items!.first!
        let creer: (inout Aide, [String]) -> String? = { a, l in a.ajouterEtape(bloc, 1, l[0]) }
        var t = Date()
        func pas() -> Date { t = t.addingTimeInterval(0.05); return t }
        e.ecrireLigne(premier, "Appeler le renfort", cle: "e", t: pas(), creer: creer)
        let n = e.ecrireLigne(premier, "Appeler le renfort\nPos", cle: "e", t: pas(), creer: creer)!
        e.ecrireLigne(premier, "Appeler le renfort\nPoser u", cle: "e", t: pas(), creer: creer)
        for s in ["Posn", "Posne", "Posne ", "Posne v", "Posne vo", "Posne voi", "Posne voie"] {
            e.ecrireLigne(n, s, cle: "e", t: pas(), creer: creer)
        }
        #expect(e.brouillon.item(n)?.faire == "Poser une voie")
        #expect(e.brouillon.item(premier)?.faire == "Appeler le renfort")
    }

    /// La coupe différée (essai iPad, « Posvoie ») : toute la rafale reste dans le champ, la coupe se fait d'un coup.
    @Test func laCoupeDiffereeGardeToutLaRafale() {
        let b = biblio()
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        var bloc = ""
        e.modifier(nil) { bloc = $0.ajouterBloc() }
        let premier = e.brouillon.blocs.first { $0.id == bloc }!.items!.first!
        let creer: (inout Aide, [String]) -> String? = { a, l in
            var r = 0, d: String?
            for x in l { r += 1; if let n = a.ajouterEtape(bloc, r, x) { d = n } }
            return d
        }
        var t = Date()
        func pas() -> Date { t = t.addingTimeInterval(0.05); return t }
        let txt = "Appeler le renfort\nPoser une voie"
        for k in 1...txt.count {
            #expect(e.ecrireLigne(premier, String(txt.prefix(k)), cle: "e", t: pas(), differer: true, creer: creer) == nil)
        }
        #expect(e.texteDe(premier) == txt)
        #expect(e.brouillon.blocs.first { $0.id == bloc }!.items!.count == 1, "rien n'est coupé pendant la rafale")
        let n = e.couperEnAttente(premier, t: pas())
        #expect(n != nil && e.brouillon.item(n!)?.faire == "Poser une voie")
        #expect(e.brouillon.item(premier)?.faire == "Appeler le renfort")
        #expect(e.texteDe(premier) == "Appeler le renfort")
        // Entrée puis pause : l'étape vide dessous ; deux Entrée dans la rafale : une ligne de plus
        let m = e.ecrireLigne(n!, "Poser une voie\n", cle: "e2", t: t.addingTimeInterval(5), differer: true, creer: creer)
        #expect(m == nil)
        let vide = e.couperEnAttente(n!, t: t.addingTimeInterval(5.3))
        #expect(vide != nil && e.brouillon.item(vide!)?.faire == "")
        // le retour effacé avant la pause : rien à couper ; un enregistrement coupe ce qui attend
        e.ecrireLigne(premier, "Appeler le renfort\n", cle: "e3", t: t.addingTimeInterval(9), differer: true, creer: creer)
        e.ecrireLigne(premier, "Appeler le renfort", cle: "e3", t: t.addingTimeInterval(9.1), differer: true, creer: creer)
        #expect(!e.coupeEnAttente)
        e.ecrireLigne(premier, "Appeler le renfort\nA\nB", cle: "e3", t: t.addingTimeInterval(12), differer: true, creer: creer)
        let avant = e.brouillon.blocs.first { $0.id == bloc }!.items!.count
        e.couperTout(t: t.addingTimeInterval(12.3))
        let apres = e.brouillon.blocs.first { $0.id == bloc }!.items!.map { e.brouillon.item($0)?.faire ?? "?" }
        #expect(!e.coupeEnAttente && apres.count == avant + 2, "\(apres)")
        // l'enregistrement coupe aussi ce qui attend (un champ sans coupe récente)
        e.ecrireLigne(vide!, "X\nY", cle: "e4", differer: true, creer: creer)
        e.enregistrer()
        #expect(!e.coupeEnAttente && e.brouillon.item(vide!)?.faire == "X")
    }

    /// Après la coupe, le curseur de la ligne neuve est là où il était (essai iPhone : « P|oser une voie »).
    @Test func laCoupeDitOuPoserLeCurseur() {
        let b = biblio()
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        var bloc = ""
        e.modifier(nil) { bloc = $0.ajouterBloc() }
        let premier = e.brouillon.blocs.first { $0.id == bloc }!.items!.first!
        let creer: (inout Aide, [String]) -> String? = { a, l in a.ajouterEtape(bloc, 1, l[0]) }
        let brut = "Appeler le renfort\nPoser une voie"
        e.ecrireLigne(premier, brut, cle: "e", differer: true, creer: creer)
        let n = e.couperEnAttente(premier, curseur: brut.count)!
        #expect(e.prendreCurseur(n) == "Poser une voie".count)
        #expect(e.prendreCurseur(n) == nil)
        // Entrée au milieu : « Appeler| le renfort », puis « X » tapé : le curseur après « X »
        let brut2 = "Poser une voie\nX le renfort"
        e.ecrireLigne(n, brut2, cle: "e2", t: Date().addingTimeInterval(5), differer: true, creer: { a, l in a.ajouterEtape(bloc, 2, l[0]) })
        let m = e.couperEnAttente(n, curseur: "Poser une voie\nX".count, t: Date().addingTimeInterval(5.3))!
        #expect(e.brouillon.item(m)?.faire == "X le renfort" && e.prendreCurseur(m) == 1)
    }

    /// Hors d'un retard, un champ neuf s'écrit et s'efface comme les autres.
    @Test func leChampNeufSansRetard() {
        let b = biblio()
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        var bloc = ""
        e.modifier(nil) { bloc = $0.ajouterBloc() }
        let premier = e.brouillon.blocs.first { $0.id == bloc }!.items!.first!
        let t0 = Date()
        e.ecrireLigne(premier, "Un", cle: "e", t: t0, creer: { a, l in a.ajouterEtape(bloc, 1, l[0]) })
        let n = e.ecrireLigne(premier, "Un\n", cle: "e", t: t0.addingTimeInterval(0.1), creer: { a, l in a.ajouterEtape(bloc, 1, l[0]) })!
        for (k, v) in ["D", "De", "Deu", "De", "Dx"].enumerated() {
            e.ecrireLigne(n, v, cle: "e", t: t0.addingTimeInterval(0.2 + Double(k) * 0.05), creer: { _, _ in nil })
        }
        #expect(e.brouillon.item(n)?.faire == "Dx")
    }

    @Test func frappeRegroupeeEtAnnulation() {
        let b = biblio()
        let e = EditeurAide(b.aides[0], bibliotheque: b)
        let t0 = Date(timeIntervalSince1970: 1000)
        let titre = e.brouillon.commun.titre
        e.modifier("titre", t: t0) { $0.commun.titre = titre + "a" }
        e.modifier("titre", t: t0.addingTimeInterval(0.5)) { $0.commun.titre = titre + "ab" }
        e.modifier("titre", t: t0.addingTimeInterval(3)) { $0.commun.titre = titre + "abc" }
        e.annuler()
        #expect(e.brouillon.commun.titre == titre + "ab")
        e.annuler()
        #expect(e.brouillon.commun.titre == titre && !e.peutAnnuler)
        e.refaire()
        #expect(e.brouillon.commun.titre == titre + "ab")
    }

    @Test func versionsBornees() {
        let b = biblio()
        var a = b.aides[0]
        for k in 0..<8 { a.commun.code = "V\(k)"; b.garderVersion(a) }
        #expect(b.versions(de: a.id).count == Bibliotheque.versionsMax)
        #expect(b.versions(de: a.id).first?.donnees["code"].chaine == "V7")
    }

    /// A1005 : un protocole garde ses versions, et se restaure comme une aide (l'état actuel gardé avant).
    @Test func versionsDUnProtocole() {
        let b = biblio()
        var p = Protocole.vierge()
        p.commun.titre = "Sepsis"; p.texte = "Avant"
        b.enregistrer(p)
        b.garderVersion(b.protocole(p.id)!)
        b.garderVersion(b.protocole(p.id)!)   // le même état : pas de doublon
        #expect(b.versions(de: p.id).count == 1)
        var q = b.protocole(p.id)!; q.texte = "Après"; b.enregistrer(q)
        #expect(b.versions(de: p.id).first?.lueProtocole?.texte == "Avant")
        let r = b.restaurerProtocole(version: b.versions(de: p.id)[0])
        #expect(r?.texte == "Avant" && b.protocole(p.id)?.texte == "Avant")
        #expect(b.versions(de: p.id).count == 2 && b.versions(de: p.id).first?.origine == .restauration)
    }

    @Test func dupliquerEnBrouillon() {
        let b = biblio()
        let c = b.dupliquer(b.aides[0].id)
        #expect(c != nil && c!.id != b.aides[0].id && c!.commun.statut == .brouillon && c!.commun.titre.hasSuffix("(copie)"))
    }
}

@Suite("Brouillons (A2020)")
@MainActor
struct BrouillonsTests {
    func biblio(_ d: URL = FileManager.default.temporaryDirectory.appendingPathComponent("bro-" + UUID().uuidString)) -> Bibliotheque {
        Bibliotheque(dossier: d)
    }

    @Test func uneAideSansTitreEstGardeeEtSeRelit() {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("bro-" + UUID().uuidString)
        let b = biblio(d), n = b.aides.count
        var a = Aide.vierge()
        a.items[0].faire = "Poser une voie"
        let e = EditeurAide(a, bibliotheque: b)
        e.modifier(nil) { $0.items[0].faire = "Poser une voie veineuse" }
        #expect(e.etat == .sansTitre && b.aides.count == n)
        let c = b.brouillonCourant
        #expect(c?.neuf == true && c?.titre == "Aide sans titre" && c?.extrait == "Poser une voie veineuse")
        // Relu au lancement suivant, données entières.
        let b2 = biblio(d)
        #expect(b2.aideGardee(a.id)?.items.first?.faire == "Poser une voie veineuse")
        #expect(b2.tousLesBrouillons.first?.elementId == a.id)
    }

    @Test func uneAideViergeNEstPasGardee() {
        let b = biblio()
        let e = EditeurAide(Aide.vierge(), bibliotheque: b)
        e.modifier(nil) { $0.commun.code = "X" }
        #expect(b.brouillons.gardes.isEmpty)
    }

    @Test func leTitreFaitEntrerEtLeBrouillonPart() {
        let b = biblio()
        var a = Aide.vierge(); a.commun.statut = .brouillon; a.items[0].faire = "Intuber"
        let e = EditeurAide(a, bibliotheque: b)
        e.modifier(nil) { $0.items[0].faire = "Intuber vite" }
        #expect(b.brouillons.gardes.count == 1)
        e.modifier(nil) { $0.commun.titre = "Intubation" }
        #expect(b.brouillons.gardes.isEmpty && b.aide(a.id) != nil)
        let c = b.brouillonCourant
        #expect(c?.neuf == false && c?.titre == "Intubation" && c?.elementId == a.id)
    }

    @Test func supprimerOuQuitterSansGarderLeRetire() {
        let b = biblio()
        var a = Aide.vierge(); a.items[0].faire = "x"
        let e = EditeurAide(a, bibliotheque: b)
        e.modifier(nil) { $0.items[0].faire = "xy" }
        #expect(b.brouillonCourant != nil)
        e.abandonner()
        #expect(b.brouillonCourant == nil && b.brouillons.gardes.isEmpty)
    }

    @Test func laCroixTaitJusquALaProchaineEcriture() async throws {
        let b = biblio()
        var p = Protocole.vierge(); p.texte = "## Contexte\n\n- **Douleur** thoracique"
        b.garderBrouillon(p)
        #expect(b.brouillonCourant?.extrait == "Contexte")
        b.taireBrouillons()
        #expect(b.brouillonCourant == nil && b.tousLesBrouillons.count == 1)
        try await Task.sleep(for: .milliseconds(5))
        b.garderBrouillon(p)
        #expect(b.brouillonCourant?.titre == "Protocole sans titre")
    }

    @Test func unProtocoleQuiNePorteQuUnPDFEstGardeEtRienNEstPlafonne() {
        let b = biblio()
        var p = Protocole.vierge()
        p.commun.documents = [Document(id: "d1", nom: "fiche.pdf", taille: 10)]
        b.garderBrouillon(p)
        #expect(b.brouillons.gardes.count == 1)
        for _ in 0..<25 { var a = Aide.vierge(); a.items[0].faire = "x"; b.garderBrouillon(a) }
        #expect(b.brouillons.gardes.count == 26)
    }

    @Test func premiersMotsDUnProtocole() {
        var p = Protocole.vierge()
        p.texte = "![](img:a)\n\n---\n\n1. [Voir](https://x.fr) *la suite*"
        #expect(EtatBrouillons.premiersMots(p) == "Voir la suite")
    }

    @Test func lEtatEstBorne() {
        let j: JSON = ["x": 5, "L": [["k": "f", "id": "__proto__", "at": 3], ["k": "z", "id": "a1", "at": 3], ["k": "p", "id": "a2", "at": 4]],
                       "P": [["k": "f", "id": "a3", "at": 2, "d": "texte"]]]
        let e = EtatBrouillons.lu(j)
        #expect(e.tait == 5 && e.ecrits.map(\.id) == ["a2"] && e.gardes.isEmpty)
    }
}


@Suite("Apple Watch en miroir (A2021)")
@MainActor
struct MontreTests {
    func biblio() -> Bibliotheque {
        Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("mo-" + UUID().uuidString))
    }
    /// L'ACR d'exemple, démarrée.
    func acr(_ b: Bibliotheque) -> (Aide, Session) {
        let a = b.aides.first { !$0.minuteurs.isEmpty && !$0.compteurs.isEmpty }!
        let s = b.demarrer(a)
        return (a, s)
    }

    @Test func leMiroirFaitLAllerRetourSansImages() throws {
        let b = biblio()
        let (a, s) = acr(b)
        let m = b.miroirMontre
        #expect(m.entrees.count == 1 && m.entrees[0].session == s)
        let relu = MiroirMontre.lu(m.donnees())
        #expect(relu == m)
        #expect(relu.entrees[0].aideLue.titre == a.titre && relu.entrees[0].aideLue.commun.images.isEmpty)
        #expect(MiroirMontre.lu(Data("{}".utf8)).entrees.isEmpty)
    }

    /// A2066 : l'activité en direct s'affichait pour un exercice, et la montre disait qu'aucune session n'était en cours.
    @Test func unExerciceVaAuPoignetEtSeDit() throws {
        let b = biblio()
        _ = b.demarrer(b.aides[0], exercice: true)
        let e = try #require(MiroirMontre.lu(b.miroirMontre.donnees()).entrees.first)
        #expect(e.session.exercice && CoupDOeil(e.session, aide: e.aideLue, t: .now).exercice)
    }

    /// A2066 : une longue aide part comprimée au lieu de partir vide ; ce qui ne part pas, ou ne se lit pas, se dit.
    @Test func uneLongueAideArriveAuPoignet() throws {
        var a = Aide.vierge(); a.commun.titre = "Longue"
        let id = a.ajouterBloc()
        for k in 0..<900 { a.ajouterEtape(id, 0, String(repeating: "Étape \(k) longue ", count: 8)) }
        let m = MiroirMontre.de([(Session(aide: a, debut: .now), a)])
        let nue = try #require(m.envoi())
        #expect(nue.lourd && MiroirMontre.lu(nue.octets).entrees.isEmpty)
        // Mêmes octets qu'un miroir sans session : c'est l'envoi entier qui se compare, sinon « trop longue » ne partait pas.
        let rien = try #require(MiroirMontre(entrees: []).envoi())
        #expect(rien.octets == nue.octets && rien != nue)
        let z = try #require(m.envoi(comprimer: { _ in Data([1, 2, 3]) }))
        #expect(z.cle == "z" && !z.lourd && z.octets.count == 3)
        #expect(MiroirMontre.lisible(Data("{}".utf8)) == nil)
        #expect(MiroirMontre.lisible(MiroirMontre(entrees: []).donnees())?.entrees.isEmpty == true)
    }

    @Test func uneCocheRejoueeDeuxFoisNeDecochePas() throws {
        let b = biblio()
        let (a, s) = acr(b)
        let p = try #require(s.passageCourant)
        let g = GesteDate(session: s.id, aide: a.id, geste: .cocher(passage: p, index: 0, coche: true), t: .now)
        #expect(b.rejouer(g))
        #expect(!b.rejouer(g))
        #expect(b.session(pour: a)?.estCochee(0) == true)
        // Une autre session (terminée puis relancée) : le geste ne la touche pas.
        #expect(!b.rejouer(GesteDate(session: "s-autre", aide: a.id, geste: .cocher(passage: p, index: 1, coche: true), t: .now)))
    }

    @Test func unGestePerimeNeFaitRien() throws {
        let b = biblio()
        let (a, s) = acr(b)
        let p = try #require(s.passageCourant)
        let c = try #require(a.compteurs.first)
        let avant = s.compteurs[c.id] ?? c.depart
        #expect(b.rejouer(GesteDate(session: s.id, aide: a.id, geste: .compter(compteur: c.id, avant: avant), t: .now)))
        // Le même « ＋ » arrivé deux fois ne compte qu'une fois.
        #expect(!b.rejouer(GesteDate(session: s.id, aide: a.id, geste: .compter(compteur: c.id, avant: avant), t: .now)))
        #expect(b.session(pour: a)?.compteurs[c.id] == avant + c.pas)
        // « Continuer » d'un passage qui n'est pas le courant.
        #expect(!b.rejouer(GesteDate(session: s.id, aide: a.id, geste: .continuer(passage: Session.Passage(bloc: "nulle-part", visite: 99)), t: .now)))
        _ = p
    }

    /// Le geste d'un minuteur, avec l'empreinte vue sur la session à cet instant.
    func g(_ b: Bibliotheque, _ a: Aide, _ s: Session, _ f: (String, String) -> GesteMontre, _ m: String, _ t: Date) -> GesteDate {
        var x = b.session(pour: a)!
        x.avancer(aide: b.aideEnSession(a.id)!, t: t)
        return GesteDate(session: s.id, aide: a.id, geste: f(m, x.empreinte(minuteur: m, aide: b.aideEnSession(a.id)!)), t: t)
    }

    @Test func minuteurLancePuisPause() throws {
        let b = biblio()
        let (a, s) = acr(b)
        let m = try #require(a.minuteurs.first)
        let t0 = Date.now
        let lancer = g(b, a, s, { .lancer(minuteur: $0, vu: $1) }, m.id, t0)
        #expect(b.rejouer(lancer))
        #expect(!b.rejouer(lancer))
        let pause = g(b, a, s, { .pause(minuteur: $0, vu: $1) }, m.id, t0.addingTimeInterval(5))
        #expect(b.rejouer(pause))
        #expect(abs((b.session(pour: a)?.ecoule(m.id, t: .now) ?? 0) - 5) < 0.01)
        // Le « lancer » reçu une seconde fois, après l'arrêt : il ne relance pas un minuteur arrêté depuis.
        #expect(!b.rejouer(lancer))
        #expect(b.session(pour: a)?.minuteurs[m.id]?.enMarche == false)
        // Un « pause » en retard, vu avant une relance faite sur l'iPhone : ignoré.
        let vieux = g(b, a, s, { .pause(minuteur: $0, vu: $1) }, m.id, t0.addingTimeInterval(6))
        b.modifier(b.aideEnSession(a.id)!) { $0.relancer(m.id, t: t0.addingTimeInterval(7)) }
        #expect(!b.rejouer(vieux))
        #expect(b.session(pour: a)?.minuteurs[m.id]?.enMarche == true)
        // Le poignet applique le geste à sa copie sans attendre l'iPhone.
        var miroir = b.miroirMontre
        let e = miroir.empreinte(session: s.id, minuteur: m.id, t: t0.addingTimeInterval(8))
        miroir.appliquer(GesteDate(session: s.id, aide: a.id, geste: .remettre(minuteur: m.id, vu: e), t: t0.addingTimeInterval(8)))
        #expect(miroir.entrees[0].session.ecoule(m.id, t: .now) == 0)
    }

    @Test func lEmpreinteNeBougePasQuandUnCycleBoucle() throws {
        let b = biblio()
        let (a, _) = acr(b)
        let ap = b.aideEnSession(a.id)!
        guard let m = ap.minuteurs.first(where: { $0.nature == .cycle && $0.boucle && $0.secondes > 0 }) else { return }
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var x = b.session(pour: a)!
        x.demarrer(m.id, t: t0)
        let e0 = x.empreinte(minuteur: m.id, aide: ap)
        x.avancer(aide: ap, t: t0.addingTimeInterval(Double(m.secondes) * 2 + 3))
        #expect(x.minuteurs[m.id]!.cycles >= 2 && x.empreinte(minuteur: m.id, aide: ap) == e0)
    }

    @Test func continuerAttendLesEtapesNecessaires() throws {
        let b = biblio()
        let (a, s) = acr(b)
        let ap = b.aideEnSession(a.id)!
        let p = try #require(s.passageCourant)
        guard s.restantes(ap) > 0 else { return }
        #expect(!b.rejouer(GesteDate(session: s.id, aide: a.id, geste: .continuer(passage: p), t: .now)))
        #expect(b.session(pour: a)?.passageCourant == p)
    }

    @Test func aucunTexteLibreNeVaAuPoignet() throws {
        let b = biblio()
        let (a, _) = acr(b)
        let ap = b.aideEnSession(a.id)!
        b.modifier(ap) { $0.horodater("Patient M. Dupont", t: .now) }
        let d = try #require(b.miroirMontre.donnees())
        #expect(String(decoding: d, as: UTF8.self).contains("Dupont") == false)
        // Deux miroirs égaux font les mêmes octets (clés triées).
        #expect(b.miroirMontre.donnees() == d)
    }

    /// L'arrêt cardiaque d'exemple : le cycle, « RACS », les gestes (A2060, A2061).
    func arret(_ b: Bibliotheque) throws -> (Aide, Session, Minuteur) {
        let a = try #require(b.aides.first { $0.minuteurs.contains { $0.arret != nil } })
        let s = b.demarrer(a)
        let ap = try #require(b.aideEnSession(a.id))
        return (ap, s, try #require(Conduite.cycle(ap)))
    }

    /// A2118 : remis à zéro, un minuteur est prêt, pas « en pause », à l'écran, sur la carte et au poignet.
    @Test func remisAZeroRienNEstEnPause() throws {
        let b = biblio()
        let (a, _, m) = try arret(b)
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        func phase(_ t: Double) -> CoupDOeil.Phase { CoupDOeil(b.session(pour: a)!, aide: a, t: t0.addingTimeInterval(t)).phase }
        b.modifier(a) { $0.demarrer(m.id, t: t0) }
        b.modifier(a) { $0.pause(m.id, t: t0.addingTimeInterval(20)) }
        #expect(phase(21) == .pause)
        b.modifier(a) { $0.remettre(m.id) }
        #expect(phase(22) == .pret && b.session(pour: a)?.minuteurs[m.id]?.premierLancement == t0)
    }

    /// La carte d'une app endormie dit les échéances d'après : son temps, lui, s'arrêtera (A2170).
    @Test func laCarteEndormieDitLesEcheancesDApres() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var o = CoupDOeil()
        o.phase = .marche; o.boucle = true; o.duree = 120; o.fin = t0
        let r = o.rattrape(t0.addingTimeInterval(1))
        #expect(r.fin == t0.addingTimeInterval(120))
        #expect(r.echeancesSuivantes() == [240, 360, 480].map { t0.addingTimeInterval($0) })
        o.duree = 30
        #expect(o.echeancesSuivantes().isEmpty)
        o.duree = 120; o.boucle = false
        #expect(o.echeancesSuivantes().isEmpty)
    }

    /// Le mot d'échéance voyage entier jusqu'à la montre ; la PWA, elle, le coupe à 32 caractères (`tmDueMot`).
    @Test func unLongMotDEcheanceArriveEntierALaMontre() throws {
        let b = biblio()
        let (x, _, c) = try arret(b)
        let t0 = Date(timeIntervalSince1970: 1_800_000_000), long = "Analyse du rythme (relais du masseur)"
        var a = x, s = b.session(pour: x)!
        a.minuteurs[a.minuteurs.firstIndex { $0.id == c.id }!].aEcheance = long
        s.demarrer(c.id, t: t0)
        let m = a.minuteurs.first { $0.id == c.id }!
        #expect(Conduite.motEcheance(m).hasSuffix("…") && Conduite.motEcheanceEntier(m) == long)
        #expect(CoupDOeil(s, aide: a, t: t0).mot == long && CoupDOeil(s, aide: a, t: t0).motBref == "Analyse du rythme")
        let e = try #require(PlanAlarmes.echeances([(s, a)], t: t0).first { $0.minuteur == c.id })
        #expect(e.titreAlarme(derniere: false) == "Analyse du rythme — " + a.titre)
        #expect(Conduite.motBref("Réévaluation clinique complète, gaz du sang") == "Réévaluation clinique complète")
    }

    @Test func leCycleSeConduitAuPoignet() throws {
        let b = biblio()
        let (a, s, m) = try arret(b)
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(CoupDOeil(b.session(pour: a)!, aide: a, t: t0).phase == .pret)
        #expect(b.rejouer(g(b, a, s, { .lancer(minuteur: $0, vu: $1) }, m.id, t0)))
        let o = CoupDOeil(b.session(pour: a)!, aide: a, t: t0.addingTimeInterval(30))
        #expect(o.phase == .marche && o.tete == "Cycle 1" && o.mot == "Analyse du rythme" && o.suite == "relais du masseur")
        #expect(o.fin == t0.addingTimeInterval(Double(m.secondes)))
        // « ✓ Analyse du rythme » reçu deux fois : un seul cycle de plus.
        let suivant = g(b, a, s, { .cycleSuivant(minuteur: $0, vu: $1) }, m.id, t0.addingTimeInterval(100))
        #expect(b.rejouer(suivant) && !b.rejouer(suivant))
        #expect(b.session(pour: a)?.minuteurs[m.id]?.cycles == 1)
        // « RACS », puis « Nouvel arrêt ».
        let racs = g(b, a, s, { .arreterCycle(minuteur: $0, vu: $1) }, m.id, t0.addingTimeInterval(130))
        #expect(b.rejouer(racs) && !b.rejouer(racs) && !b.rejouer(suivant))
        let r = CoupDOeil(b.session(pour: a)!, aide: a, t: t0.addingTimeInterval(140))
        #expect(r.phase == .arrete && r.arret == "RACS" && r.depuis == t0.addingTimeInterval(130) && r.reprise == "Nouvel arrêt")
        #expect(r.bloc.hasPrefix("RACS"))
        let repart = g(b, a, s, { .reprendreCycle(minuteur: $0, vu: $1) }, m.id, t0.addingTimeInterval(200))
        #expect(b.rejouer(repart) && !b.rejouer(repart))
        #expect(CoupDOeil(b.session(pour: a)!, aide: a, t: t0.addingTimeInterval(200)).phase == .marche)
    }

    @Test func compterAuPoignetCocheLEtape() throws {
        let b = biblio()
        let (a, s, _) = try arret(b)
        let choc = try #require(a.compteurs.first { $0.libelle.hasPrefix("Choc") })
        let bloc = try #require(a.blocs.first { b in b.nature == .faire && a.items(du: b).contains { $0.compte == choc.id } })
        b.modifier(a) { $0.allerA(bloc.id, aide: a, t: .now) }
        let i = try #require(a.items(du: bloc).firstIndex { $0.compte == choc.id })
        #expect(b.rejouer(GesteDate(session: s.id, aide: a.id, geste: .compter(compteur: choc.id, avant: 0), t: .now)))
        #expect(b.session(pour: a)?.estCochee(i) == true && b.session(pour: a)?.compteurs[choc.id] == 1)
        let o = CoupDOeil(b.session(pour: a)!, aide: a, t: .now)
        #expect(o.gestes.first { $0.id == choc.id }.map { $0.compte == 1 && $0.dernier != nil } == true)
    }

    @Test func unDoubleAppuiNeCompteQuUneFois() throws {
        let b = biblio()
        let (a, s, _) = try arret(b)
        let choc = try #require(a.compteurs.first { $0.libelle.hasPrefix("Choc") })
        let t0 = Date.now
        func compter(_ avant: Int, _ t: TimeInterval) -> Bool {
            b.rejouer(GesteDate(session: s.id, aide: a.id, geste: .compter(compteur: choc.id, avant: avant), t: t0.addingTimeInterval(t)))
        }
        // Le second appui porte déjà le nouveau compte : l'écran s'est redessiné entre les deux.
        #expect(compter(0, 0) && !compter(1, 0.6))
        #expect(compter(1, 2) && b.session(pour: a)?.compteurs[choc.id] == 2)
    }

    @Test func uneComplicationEtUneHeureAuPoignet() throws {
        let b = biblio()
        let (a, s, _) = try arret(b)
        let x = try #require(a.excursions.first)
        let p = try #require(b.session(pour: a)?.passageCourant)
        let ouvrir = GesteDate(session: s.id, aide: a.id, geste: .complication(cible: x.cible, passage: p), t: .now)
        #expect(b.rejouer(ouvrir) && !b.rejouer(ouvrir))
        let ici = try #require(b.session(pour: a)?.passageCourant)
        let retour = GesteDate(session: s.id, aide: a.id, geste: .reprendre(passage: ici), t: .now)
        #expect(b.rejouer(retour) && !b.rejouer(retour))
        #expect(b.session(pour: a)?.passageCourant == p)
        let n = b.session(pour: a)!.journal.count
        let h = GesteDate(session: s.id, aide: a.id, geste: .horodater, t: .now)
        #expect(b.rejouer(h) && !b.rejouer(h))
        #expect(b.session(pour: a)?.journal.count == n + 1)
    }

    @Test func unMinuteurSimpleEchuSeDitDepuisSonHeure() throws {
        let b = biblio()
        let a = try #require(b.aides.first { a in Conduite.cycle(a) == nil && a.minuteurs.contains { $0.nature == .cycle } })
        _ = b.demarrer(a)
        let ap = b.aideEnSession(a.id)!
        let m = try #require(ap.minuteurs.first { $0.nature == .cycle })
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        b.modifier(ap) { $0.demarrer(m.id, t: t0); $0.avancer(aide: ap, t: t0.addingTimeInterval(Double(m.secondes) + 40)) }
        let o = CoupDOeil(b.session(pour: ap)!, aide: ap, t: t0.addingTimeInterval(Double(m.secondes) + 40))
        #expect(o.phase == .echu && !o.vu && o.depuis == t0.addingTimeInterval(Double(m.secondes)))
    }
}
