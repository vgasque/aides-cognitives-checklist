import Foundation
import AidesModele
import AidesMoteur

// MARK: - L'historique de sessions suit le compte (lot 8 : `_pullSessions`, `_pushSessions`, v4.54.0 de la PWA)
//
// OPT-IN, fermé par défaut, et le RÉGLAGE suit le compte : il vit dans les préférences du document de rangement Perso
// (`prefs.syncSessions`), si bien qu'une session activée ici l'est aussi dans la PWA, et inversement. Seules les
// sessions TERMINÉES voyagent (l'historique ne contient qu'elles) : une session vive qui partirait serait un second
// canal de partage, sans code ni rôle. La trace « Relire à voix haute » et le texte archivé des étapes restent sur
// l'appareil qui les a produits (`SESS_LOCAL`) : la ligne dit seulement qu'ils existent ailleurs (`vElsewhere`).

extension Bibliotheque {
    /// `sessSyncOn()` : le choix du compte, lu dans les préférences reçues.
    public var historiqueSuitLeCompte: Bool { preference("syncSessions") == .bool(true) }

    /// `setSessSync` : le réglage part avec les préférences (le document Perso devient « à envoyer »). Activé, tout
    /// l'historique déjà là est à envoyer (le rattrapage de la PWA) : rien ne l'a encore marqué comme envoyé.
    public func suivreHistorique(_ oui: Bool) { poserPreference("syncSessions", .bool(oui)) }

    // MARK: les préférences du compte (`data.prefs` du document Perso)

    /// Une préférence de personne (`theme`, `zoom`, `readMode`…), lue dans le document Perso : la même partout où le
    /// compte est connecté, et celle de cet appareil tant qu'il ne l'est pas.
    public func preference(_ k: String) -> JSON { envoi.prefsAttente[k] ?? envoi.catsDoc[""]?["prefs"][k] ?? .null }
    /// Écrite, elle part avec le document Perso (qui devient « à envoyer ») ; la synchro ne fait que l'écrire, elle ne
    /// change jamais l'écran ouvert (une action non commandée).
    public func poserPreference(_ k: String, _ v: JSON) {
        guard preference(k) != v else { return }
        // Document Perso jamais vu : la préférence attend le document du compte (`rangementRecu` l'y fusionne).
        if envoi.catsSig[""] == nil {
            envoi.prefsAttente[k] = v
            enregistrerEnvoiHistorique()
            return
        }
        var d = envoi.catsDoc[""]?.objet ?? [:]
        var p = d["prefs"]?.objet ?? [:]
        p[k] = v
        d["prefs"] = .object(p)
        envoi.catsDoc[""] = .object(d)
        envoi.catsSig[""] = ""   // diffère de toute empreinte : le document repart
        envoi.catsMaj[""] = max(Self.maintenant, (envoi.catsMaj[""] ?? 0) + 1)
        enregistrerEnvoiHistorique()
    }
    /// `_themeMode` : `auto`, `light` ou `dark`.
    public var theme: String { let t = preference("theme").chaine ?? ""; return ["light", "dark"].contains(t) ? t : "auto" }
    /// `currentZoom` : 100, 115 ou 130 (`ZOOM_STEPS`).
    public var zoom: Int { let z = GardeFous.entierSur(preference("zoom").nombre ?? 100); return [100, 115, 130].contains(z) ? z : 100 }
    /// `currentReadMode` : `overview` (un bloc) ou `static` (tout voir).
    public var modeLecture: String { preference("readMode").chaine == "static" ? "static" : "overview" }

    /// Les sessions dont le serveur n'a pas cette version.
    public var historiqueAEnvoyer: [Session] {
        historique.filter { envoi.sessEnvoye[$0.id] != $0.enregistreeLe.ms }
    }

    /// La ligne de la table `sessions` (`sessionToRow`) : l'enregistrement de la PWA moins ce qui reste ici.
    public static func ligneHistorique(_ s: Session, proprietaire: String, maintenant: Double) -> JSON {
        var d = s.enregistrementPWA().objet ?? [:]
        d["linkArm"] = nil
        var ailleurs = false
        for k in ["verified", "vgaps", "stepTexts"] {
            if let o = d[k]?.objet, !o.isEmpty { ailleurs = true }
            d[k] = nil
        }
        if ailleurs { d["vElsewhere"] = .bool(true) }
        return ["id": .string(s.id), "owner": .string(proprietaire), "data": .object(d), "exercise": .bool(s.exercice),
                "updated_at": .string(Horodatage.iso(maintenant)), "deleted_at": .null]
    }

    /// La tombe d'une session supprimée ici : la ligne garde sa forme, `deleted_at` dit la mort.
    public static func tombeHistorique(_ id: String, le: Double, proprietaire: String) -> JSON {
        ["id": .string(id), "owner": .string(proprietaire), "data": ["id": .string(id), "live": .bool(false)], "exercise": .bool(false),
         "updated_at": .string(Horodatage.iso(le)), "deleted_at": .string(Horodatage.iso(le))]
    }

    /// Supprimée ici : sans synchro, la session part pour de bon ; avec, une tombe — sans elle, la session reviendrait
    /// au prochain tirage depuis un appareil qui ne sait pas encore qu'elle est morte.
    func historiqueSupprime(_ id: String) {
        guard historiqueSuitLeCompte || envoi.sessEnvoye[id] != nil else { return }
        envoi.sessEnvoye[id] = nil
        envoi.sessTombes[id] = Self.maintenant
        enregistrerEnvoiHistorique()
    }

    /// Ce que le serveur a désormais : les versions envoyées, les tombes parties.
    public func historiqueEnvoye(_ versions: [String: Double], tombes: [String]) {
        for (k, v) in versions { envoi.sessEnvoye[k] = v }
        for k in tombes { envoi.sessTombes[k] = nil }
        enregistrerEnvoiHistorique()
    }

    public func poserCurseurHistorique(_ cu: String) { envoi.sessCurseur = cu; enregistrerEnvoiHistorique() }

    /// `_pullTable` des sessions. Une version d'ici que le serveur n'a pas encore n'est pas écrasée (elle part au
    /// prochain envoi) ; une session supprimée ici non plus. Une ligne vive (jamais écrite par un client) est ignorée.
    /// Remplacée, une session garde ce qui n'a pas voyagé : sa trace de vérification et le texte de ses étapes.
    /// Rend le nombre de sessions changées.
    @discardableResult
    public func historiqueRecu(_ rows: [JSON]) -> Int {
        var n = 0
        for r in rows {
            guard let id = r["id"].chaine, GardeFous.idSur(id), !GardeFous.cleInterdite(id), envoi.sessTombes[id] == nil else { continue }
            // Une session ROUVERTE (`rouvrir`) a gardé son identifiant : sa ligne d'avant, rendue par le serveur, ne la
            // remet pas dans l'historique — elle serait à la fois en cours et terminée (relecture du lot 5).
            if sessions.values.contains(where: { $0.id == id }) { continue }
            let ici = historique.firstIndex { $0.id == id }
            if let i = ici, envoi.sessEnvoye[id] != historique[i].enregistreeLe.ms { continue }
            if r["deleted_at"].chaine != nil {
                if let i = ici { historique.remove(at: i); n += 1 }
                envoi.sessEnvoye[id] = nil
                continue
            }
            var d = r["data"].objet ?? [:]
            d["id"] = .string(id)
            d["exercise"] = .bool(r["exercise"] == .bool(true))
            guard d["live"]?.booleen != true, var s = Session(enregistrementPWA: .object(d)) else { continue }
            if let i = ici {
                let l = historique[i]
                s.garderLocal(de: l)
                guard s != l else { continue }
                historique.remove(at: i)
            }
            let pos = historique.firstIndex { ($0.finLe ?? $0.enregistreeLe) < (s.finLe ?? s.enregistreeLe) } ?? historique.count
            historique.insert(s, at: pos)
            envoi.sessEnvoye[id] = s.enregistreeLe.ms
            n += 1
        }
        if historique.count > Self.historiqueMax { historique.removeLast(historique.count - Self.historiqueMax) }
        if n > 0 { enregistrerHistorique() }
        enregistrerEnvoiHistorique()
        return n
    }
}

extension Date {
    var ms: Double { (timeIntervalSince1970 * 1000).rounded() }
}
