#if targetEnvironment(simulator)
import Foundation
import AidesBibliotheque
import AidesModele

/// `-essaiVeille` (essais et captures, simulateur seulement) : une veille active et ses parutions INVENTÉES ; aucune requête
/// ne quitte le simulateur. Les titres ne disent rien de clinique.
enum EssaiVeille {
    @MainActor static func poser(_ b: Bibliotheque) -> RechercheVeille {
        if !b.veille.active {
            b.reglerVeille { $0.active = true }
            let els = b.calculVeille.els.prefix(3), at = Date.now.timeIntervalSince1970 * 1000
            for e in els { b.reglerElement(e.id, .aLaMain(["emergencies"])) }
            let noms = [("recommandation d’exemple, mise à jour", RangVeille.reco), ("recommandation d’exemple, annexe", .reco), ("synthèse de plusieurs essais d’exemple", .meta),
                        ("premier essai d’exemple", .essai), ("deuxième essai d’exemple", .essai), ("troisième essai d’exemple", .essai)]
            let C = b.calculVeille
            b.reglerVeille { v in
                v.at = at; v.fluxLe = at; v.flux = ["fx:has:p_0000001"]
                v.parutions["fx:has:p_0000001"] = Parution(titre: "Guide d’exemple, sans rapport avec vos éléments", revue: "HAS", date: "2026-11", rang: .reco)
                for (i, e) in els.enumerated() {
                    var t = EtatVeille.Trouve()
                    t.at = at; t.k = Veille.cleRecherche(C.requete(e, C.termes(e)), Veille.depuis(e.valideLe))
                    for (j, n) in noms.enumerated() where (i + j) % 2 == 0 {
                        let k = "pm:\(90_000_000 + j)"
                        t.ids.append(k)
                        v.parutions[k] = Parution(titre: n.0.prefix(1).uppercased() + n.0.dropFirst(), revue: "Revue d’exemple", date: "2026-\(String(format: "%02d", 6 + j))", rang: n.1)
                    }
                    t.n = t.ids.count
                    v.trouves[e.id] = t
                }
            }
        }
        return RechercheVeille(b, lecture: LectureEssai(), attendre: { _ in })
    }
}

/// PubMed, joué sur place : un descripteur pour la recherche d'un terme, rien de nouveau pour le reste.
private struct LectureEssai: LectureVeille {
    func lire(_ adresse: String) async throws -> Data {
        guard adresse.contains("eutils") else { throw URLError(.notConnectedToInternet) }
        let r = !adresse.contains("db=mesh") ? #"{"esearchresult":{"count":"0","idlist":[]},"result":{}}"#
            : adresse.contains("esearch") ? #"{"esearchresult":{"count":"1","idlist":["68004630"]}}"#
            : #"{"result":{"uids":["68004630"],"68004630":{"uid":"68004630","ds_meshui":"D004630","ds_meshterms":["Emergencies","Emergency"],"ds_idxlinks":[]}}}"#
        return Data(r.utf8)
    }
}
#endif
