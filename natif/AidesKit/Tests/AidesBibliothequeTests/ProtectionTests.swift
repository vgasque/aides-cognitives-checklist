import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque

/// Un disque qui refuse ce qu'on lui dit : un fichier présent mais illisible (appareil pas encore déverrouillé),
/// une écriture refusée, ou toutes les données protégées indisponibles.
final class DisqueSimule: Disque, @unchecked Sendable {
    var refusLecture: Set<String> = []
    var refusEcriture: Set<String> = []
    var indisponible = false
    var ecritures: [String] = []
    private let vrai = DisqueFichiers()
    var disponible: Bool { !indisponible }
    func existe(_ u: URL) -> Bool { vrai.existe(u) }
    func lire(_ u: URL) throws -> Data {
        if indisponible || refusLecture.contains(u.lastPathComponent) { throw CocoaError(.fileReadNoPermission) }
        return try vrai.lire(u)
    }
    func ecrire(_ d: Data, _ u: URL) throws {
        if indisponible || refusEcriture.contains(u.lastPathComponent) { throw CocoaError(.fileWriteNoPermission) }
        ecritures.append(u.lastPathComponent)
        try vrai.ecrire(d, u)
    }
    func proteger(_ dossier: URL) {}
}

@MainActor
@Suite("Protection au repos : un fichier présent mais illisible n'est jamais réécrit (A2052)")
struct ProtectionTests {
    func dossier() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("prot-" + UUID().uuidString) }

    /// Une bibliothèque avec une session vive, un historique, une épingle de plus et une aide neuve.
    func preparer(_ d: URL) -> (aide: String, neuve: String) {
        let b = Bibliotheque(dossier: d)
        let a = b.aides[0]
        _ = b.demarrer(b.aides[1]); b.terminer(b.aides[1])
        _ = b.demarrer(a)
        var x = Aide.vierge(); x.commun.titre = "Intubation difficile"
        b.enregistrer(x)
        _ = b.basculerEpingle(x.id)
        return (a.id, x.id)
    }

    /// La signature passe par la même porte : refusée, elle attend et se relit ; retirée, plus rien n'attend.
    @Test func laSignatureParLaMemePorte() throws {
        let d = dossier(), disque = DisqueSimule()
        let b = Bibliotheque(dossier: d, disque: disque)
        let sig = try #require(SignatureTracee(["ps": [[10, 20, 110, 70]], "w": 200, "h": 100]))
        disque.refusEcriture = ["signature.json"]
        b.signature = sig
        #expect(b.signature == sig && b.ecrituresRetenues == ["signature.json"] && b.alerteEcriture != nil)
        disque.refusEcriture = []
        b.relire()
        #expect(b.signature == sig && b.ecrituresRetenues.isEmpty && b.alerteEcriture == nil && disque.ecritures.contains("signature.json"))
        b.signature = nil
        #expect(b.signature == nil && Bibliotheque(dossier: d).signature == nil)
    }

    @Test func illisiblesAuLancementPuisRelus() throws {
        let d = dossier(); let (aide, neuve) = preparer(d)
        let octets = try Data(contentsOf: d.appendingPathComponent("aides.json"))
        let disque = DisqueSimule()
        disque.refusLecture = ["aides.json", "sessions.json", "historique.json", "preferences.json"]
        let b = Bibliotheque(dossier: d, disque: disque)
        #expect(b.aides.isEmpty && b.sessions.isEmpty && b.historique.isEmpty)
        #expect(b.bloques.isSuperset(of: disque.refusLecture))
        #expect(b.illisibles.isEmpty, "bloqué n'est pas illisible : rien n'est mis de côté")
        // Aucun exemple réinstallé, aucune préférence par défaut écrite, rien d'écrit par-dessus.
        #expect(!disque.ecritures.contains("aides.json") && !disque.ecritures.contains("preferences.json"))
        var y = Aide.vierge(); y.commun.titre = "Geste pendant le blocage"
        b.enregistrer(y)
        #expect(try Data(contentsOf: d.appendingPathComponent("aides.json")) == octets, "le vrai fichier n'est pas touché")

        disque.refusLecture = []
        b.relire()
        #expect(b.bloques.isEmpty)
        #expect(b.aide(neuve) != nil && b.sessions[aide] != nil && b.historique.count == 1)
        #expect(b.epingles.contains(neuve))
    }

    /// Aides illisibles : la création est fermée, « Enregistré » ne se dit pas, une session reste possible ; ce qui serait
    /// entré quand même s'ajoute au relire, sans rien remplacer.
    @Test func rienDeCreeNEstPerduPendantLeBlocage() {
        let d = dossier(); let (_, neuve) = preparer(d)
        let disque = DisqueSimule(); disque.refusLecture = ["aides.json", "protocoles.json"]
        Bibliotheque(dossier: d).enregistrer(Protocole.vierge())   // un vrai protocoles.json à relire
        let b = Bibliotheque(dossier: d, disque: disque)
        #expect(b.aidesFermees && b.protocolesFermes && b.attendLeDisque && !b.aidesEcrites)
        var y = Aide.vierge(); y.commun.titre = "Créée trop tôt"
        b.enregistrer(y)
        var p = Protocole.vierge(); p.commun.titre = "Écrit trop tôt"
        b.enregistrer(p)
        #expect(b.dupliquer(y.id) == nil && b.dupliquerProtocole(p.id) == nil)
        _ = b.demarrer(y)
        #expect(b.sessions[y.id] != nil)
        disque.refusLecture = []
        b.relire()
        #expect(!b.aidesFermees && !b.protocolesFermes && !b.attendLeDisque && b.aidesEcrites)
        let relue = Bibliotheque(dossier: d)
        #expect(relue.aide(y.id) != nil && relue.aide(neuve) != nil && relue.aides.count == 4)
        #expect(relue.protocole(p.id) != nil && relue.protocoles.count == 2)
    }

    /// Note, tâche, collection, catégorie, épingle, texte commencé, brouillon : créés pendant que leur fichier est illisible, ils
    /// s'ajoutent à ce que le disque gardait.
    @Test func ceQuiEstCreePendantLeBlocageSAjoute() throws {
        let d = dossier(); let (aide, neuve) = preparer(d)
        func tache(_ mot: String) -> ElementSuivi { ElementSuivi(ent: aide, corps: mot) }
        // Sans titre, avec un texte : un brouillon vide n'est pas gardé.
        func sansTitre() -> Protocole { var p = Protocole.vierge(); p.texte = "Commencé"; return p }
        do {
            let b = Bibliotheque(dossier: d)
            b.ajouterTache(tache("Ancienne")); b.creerCollection("Garde"); b.creerCategorie("Bloc")
            b.ecrireNote(aide, "Avant"); b.garderEbauche("s:a", tache("e1")); b.poserJoursCorbeille(12)
            b.garderBrouillon(sansTitre())
        }
        let disque = DisqueSimule()
        let noms: Set = ["categories.json", "suivi.json", "notes.json", "ebauches.json", "brouillons.json", "preferences.json"]
        disque.refusLecture = noms
        let b = Bibliotheque(dossier: d, disque: disque)
        #expect(b.suivi.isEmpty && b.collections.isEmpty && b.notes.isEmpty)
        b.ajouterTache(tache("Neuve")); b.creerCollection("Astreinte"); b.creerCategorie("Rea bis")
        b.ecrireNote(aide, "Pendant"); b.ecrireNote(neuve, "Seule"); b.garderEbauche("s:b", tache("e2")); b.garderBrouillon(sansTitre())
        let autre = try #require(b.aides.first { $0.id != aide && $0.id != neuve })
        _ = b.basculerEpingle(autre.id)
        #expect(noms.isDisjoint(with: disque.ecritures))
        disque.refusLecture = []
        b.relire()
        let r = Bibliotheque(dossier: d)
        #expect(Set(r.suivi.map(\.corps)) == ["Ancienne", "Neuve"])
        #expect(Set(r.collections.map(\.nom)) == ["Garde", "Astreinte"])
        #expect(Set(r.categories.map(\.nom)).isSuperset(of: ["Bloc", "Rea bis", "Urgences"]))
        #expect(r.notePerso(aide) == "Avant\n\nPendant" && r.notePerso(neuve) == "Seule")
        #expect(Set(r.ebauches.keys) == ["s:a", "s:b"] && r.brouillons.gardes.count == 2)
        #expect(r.epingles.contains(neuve) && r.epingles.contains(autre.id) && r.joursCorbeille == 12)
    }

    /// Un fichier absent au relire : ce qui a été créé pendant l'attente s'écrit quand même.
    @Test func fichierAbsentAuRelire() {
        let d = dossier(), disque = DisqueSimule(); disque.indisponible = true
        let b = Bibliotheque(dossier: d, disque: disque)
        var p = Protocole.vierge(); p.commun.titre = "Écrit avant"
        b.enregistrer(p); b.creerCollection("Garde")
        disque.indisponible = false
        b.relire()
        let r = Bibliotheque(dossier: d)
        #expect(r.protocole(p.id) != nil && r.collections.map(\.nom) == ["Garde"] && r.aides.count == 2)
    }

    /// Une écriture refusée n'est pas « enregistrée » : c'est dit, jusqu'à ce qu'elle passe.
    @Test func enregistreSeulementSiEcrit() {
        let d = dossier(); _ = preparer(d)
        let disque = DisqueSimule(); disque.refusEcriture = ["aides.json"]
        let b = Bibliotheque(dossier: d, disque: disque)
        #expect(b.aidesEcrites)
        var x = Aide.vierge(); x.commun.titre = "Refusée"
        b.enregistrer(x)
        #expect(!b.aidesEcrites)
        disque.refusEcriture = []
        b.relire()
        #expect(b.aidesEcrites)
    }

    @Test func indisponibleRienNEstDecideNiEcrit() throws {
        let d = dossier(); _ = preparer(d)
        let avant = try FileManager.default.contentsOfDirectory(atPath: d.path).sorted()
        let disque = DisqueSimule(); disque.indisponible = true
        let b = Bibliotheque(dossier: d, disque: disque)
        #expect(b.aides.isEmpty && disque.ecritures.isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: d.path).sorted() == avant)
        disque.indisponible = false
        b.relire()
        #expect(b.aides.count == 3 && b.sessions.count == 1)
    }

    /// Un dossier neuf, appareil pas encore déverrouillé : les exemples attendent, puis s'installent au relire.
    @Test func premierLancementAttendLeDeverrouillage() {
        let d = dossier()
        let disque = DisqueSimule(); disque.indisponible = true
        let b = Bibliotheque(dossier: d, disque: disque)
        #expect(b.aides.isEmpty && disque.ecritures.isEmpty)
        disque.indisponible = false
        b.relire()
        #expect(b.aides.count == 2 && b.epingles.count == 2)
        #expect(!b.attendLeDisque && Bibliotheque(dossier: d).epingles.count == 2, "installés ET écrits")
    }

    /// « Arrêter » d'une alarme sur une app relancée verrouillée : le geste fait pendant le blocage survit au relire.
    @Test func sessionsFusionneesAuRelire() {
        let d = dossier(); let (aide, _) = preparer(d)
        let disque = DisqueSimule(); disque.refusLecture = ["sessions.json", "historique.json"]
        let b = Bibliotheque(dossier: d, disque: disque)
        #expect(b.aides.count == 3 && b.sessions.isEmpty)
        let autre = b.aides.first { $0.id != aide }!
        _ = b.demarrer(autre)
        #expect(!disque.ecritures.contains("sessions.json"))
        disque.refusLecture = []
        b.relire()
        #expect(b.sessions[aide] != nil && b.sessions[autre.id] != nil)
        let relue = Bibliotheque(dossier: d)
        #expect(relue.sessions.count == 2 && relue.historique.count == 1)
    }

    @Test func ecritureRefuseeRetenuePuisRejouee() {
        let d = dossier(); _ = preparer(d)
        let disque = DisqueSimule(); disque.refusEcriture = ["aides.json"]
        let b = Bibliotheque(dossier: d, disque: disque)
        var x = Aide.vierge(); x.commun.titre = "Écrite plus tard"
        b.enregistrer(x)
        #expect(b.ecrituresRetenues == ["aides.json"])
        #expect(b.alerteEcriture == Bibliotheque.motEcritureRetenue)
        b.alerteVue()
        var y = x; y.commun.titre = "Écrite plus tard, retouchée"
        b.enregistrer(y)
        #expect(b.alerteEcriture == nil, "dite une fois par épisode")
        #expect(Bibliotheque(dossier: d).aide(x.id) == nil)
        disque.refusEcriture = []
        b.relire()
        #expect(b.ecrituresRetenues.isEmpty && b.alerteEcriture == nil)
        #expect(Bibliotheque(dossier: d).aide(x.id)?.commun.titre == "Écrite plus tard, retouchée")
    }

    /// Un calque d'annotations présent mais illisible n'est jamais remplacé par un calque vide.
    @Test func annotationsBloqueesNeSontPasReecrites() throws {
        let d = dossier()
        let b0 = Bibliotheque(dossier: d)
        var st = EtatAnnotations(); st.a["n1"] = Annotation(id: "n1", t: "note", p: 1)
        b0.enregistrerAnnotations(st, de: "doc1")
        let octets = try Data(contentsOf: d.appendingPathComponent("annotations/doc1.json"))
        let disque = DisqueSimule(); disque.refusLecture = ["doc1.json"]
        let b = Bibliotheque(dossier: d, disque: disque)
        _ = b.annotations(de: "doc1")
        b.enregistrerAnnotations(EtatAnnotations(), de: "doc1")
        #expect(try Data(contentsOf: d.appendingPathComponent("annotations/doc1.json")) == octets)
        disque.refusLecture = []
        _ = b.annotations(de: "doc1")
        #expect(!b.bloques.contains("annotations/doc1.json"))
    }
}

@MainActor
@Suite("Les fichiers annexes illisibles sont mis de côté, comme les aides (A2052)")
struct AnnexesIllisiblesTests {
    @Test func annexesIllisiblesMisesDeCote() throws {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("annx-" + UUID().uuidString)
        _ = Bibliotheque(dossier: d)
        let noms = ["suivi.json", "ebauches.json", "notes.json", "synchro.json", "brouillons.json", "reprendre.json", "versions.json"]
        for n in noms { try Data("{pas du json".utf8).write(to: d.appendingPathComponent(n)) }
        let b = Bibliotheque(dossier: d)
        #expect(Set(b.illisibles).isSuperset(of: noms))
        let fichiers = try FileManager.default.contentsOfDirectory(atPath: d.path)
        for n in noms {
            let base = (n as NSString).deletingPathExtension
            let copie = try #require(fichiers.first { $0.hasPrefix(base + ".illisible-") }, "\(n) mis de côté")
            #expect(try Data(contentsOf: d.appendingPathComponent(copie)) == Data("{pas du json".utf8))
        }
    }
}
