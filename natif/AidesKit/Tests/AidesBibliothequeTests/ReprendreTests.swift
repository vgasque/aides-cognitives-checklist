import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// « Reprendre » (A1539-A1541, A1553), comparé aux vecteurs de la PWA (`natif/outils/vecteurs-reprendre.mjs`).
@Suite("Reprendre")
struct ReprendreTests {
    let v: JSON = {
        let url = Bundle.module.url(forResource: "vecteurs-reprendre", withExtension: "json")!
        return JSON.lire(try! Data(contentsOf: url))!
    }()
    var now: Double { v["now"].nombre! }
    let paris: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Paris")!; return c }()

    /// Une valeur JSON comparée à une autre : les nombres à l'égalité, l'ordre des tableaux compte, pas celui des clés.
    func egal(_ a: JSON, _ b: JSON) -> Bool { a == b }

    @Test func laLectureBorne() {
        for c in v["sans"].tableau! {
            let r = EtatReprendre.lues(c["v"], maintenant: now).map(\.json)
            #expect(egal(.array(r), c["r"]), "reprSan(\(c["v"]))")
        }
    }

    @Test func lesRetraits() {
        for c in v["xs"].tableau! {
            let r = EtatReprendre.retraits(c["v"], maintenant: now).mapValues { JSON.number($0) }
            #expect(egal(.object(r), c["r"]), "reprXSan")
        }
    }

    @Test func deuxAppareils() {
        for c in v["fus"].tableau! {
            let r = EtatReprendre.fusion(c["l"], c["d"], maintenant: now)
            #expect(egal(r.v.json, c["r"]["v"]), "reprMerge v")
            #expect(r.change == c["r"]["change"].booleen && r.pousse == c["r"]["pousse"].booleen, "reprMerge change/pousse")
        }
    }

    @Test func poserEtRetirer() {
        for j in v["jeux"].tableau! {
            var e = EtatReprendre.lu(.object(["L": j["L"], "x": j["x"]]), maintenant: now)
            for (g, pas) in zip(j["gestes"].tableau!, j["pas"].tableau!) {
                let t = g["t"].nombre!
                if g["put"].estNul {
                    e.retirer(LectureAReprendre.Sorte(rawValue: g["k"].chaine!)!, g["id"].chaine!, maintenant: t)
                } else {
                    let l = EtatReprendre.lues(.array([g["put"].objet.map { o in var o = o; o["at"] = .number(t); return JSON.object(o) }!]), maintenant: t)
                    e.poser(l[0], maintenant: t)
                }
                #expect(egal(.array(e.lectures.map(\.json)), pas["L"]), "reprPut/reprOte L à \(t)")
                #expect(egal(.object(e.retires.mapValues { .number($0) }), pas["x"]), "reprPut/reprOte x à \(t)")
            }
        }
    }

    @Test func lesMots() {
        for c in v["quand"].tableau! {
            #expect(EtatReprendre.quand(c["at"].nombre!, maintenant: now, court: c["c"].booleen!, calendrier: paris) == c["r"].chaine!)
        }
        for c in v["ou"].tableau! {
            let e = c["e"]
            let l = e["k"].chaine == "d"
                ? LectureAReprendre(pdf: "x", page: Int(e["p"].nombre!), pages: Int(e["n"].nombre!), element: "y")
                : LectureAReprendre(protocole: "x", ligne: 0, hauteur: 0, section: e["h"].chaine!, rang: 0, pourcent: Int(e["pc"].nombre!), empreinte: "")
            #expect(EtatReprendre.ou(l) == c["r"].chaine!)
        }
        for c in v["sig"].tableau! { #expect(EtatReprendre.empreinte(c["t"].chaine!) == c["r"].chaine!) }
    }
}

@Suite("Reprendre dans la bibliothèque") @MainActor struct ReprendreBibliothequeTests {
    @Test func uneLectureSeGardeEtSeDit() {
        let dossier = FileManager.default.temporaryDirectory.appendingPathComponent("repr-" + UUID().uuidString)
        let b = Bibliotheque(dossier: dossier)
        var p = Protocole.vierge(); p.commun.titre = "Hyperkaliémie"; p.texte = "# Conduite\n- ECG"
        b.enregistrer(p)
        b.reprendrePoser(LectureAReprendre(protocole: p.id, ligne: 1, hauteur: 0, section: "Conduite", rang: 0, pourcent: 40,
                                           empreinte: EtatReprendre.empreinte(p.texte)))
        b.reprendrePoser(LectureAReprendre(protocole: "absent", ligne: 1, hauteur: 0, section: "", rang: 0, pourcent: 40, empreinte: ""))
        #expect(b.aReprendre.map(\.titre) == ["Hyperkaliémie"], "un élément absent se tait")
        #expect(b.aReprendre.first?.modifie == false)
        // Relue au lancement suivant.
        let relue = Bibliotheque(dossier: dossier)
        #expect(relue.lectureAReprendre(.protocole, p.id)?.h == "Conduite")
        p.texte += "\n- Calcium"; relue.enregistrer(p)
        #expect(relue.aReprendre.first?.modifie == true, "le texte a changé depuis la lecture")
        relue.reprendreRetirer(.protocole, p.id)
        #expect(relue.aReprendre.isEmpty && relue.reprendre.retires["p:" + p.id] != nil)
    }
}
