import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Observation
import AidesModele

/// Ce que la veille lit sur le réseau : des adresses publiques, sans compte ni cookie.
public protocol LectureVeille: Sendable { func lire(_ adresse: String) async throws -> Data }

public struct LectureReseau: LectureVeille {
    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.httpCookieStorage = nil; c.urlCache = nil; c.httpShouldSetCookies = false
        c.timeoutIntervalForRequest = 15; c.timeoutIntervalForResource = 15   // au-delà, PubMed « n'a pas répondu »
        return URLSession(configuration: c)
    }()
    public init() {}
    public func lire(_ adresse: String) async throws -> Data {
        guard let u = URL(string: adresse) else { throw RechercheVeille.Panne.adresse }
        let (d, r) = try await Self.session.data(from: u)
        guard let h = r as? HTTPURLResponse, (200..<300).contains(h.statusCode), d.count < 20_000_000 else { throw RechercheVeille.Panne.reponse }
        return d
    }
}

/// LA RECHERCHE (`veilleRun`) : au plus une fois par semaine et par élément, une requête à la fois (PubMed tolère trois appels
/// par seconde), JAMAIS pendant une session (règle 11), ni en pause, ni tant que la veille n'est pas activée.
@MainActor @Observable
public final class RechercheVeille {
    public enum Panne: Error { case adresse, reponse }
    public private(set) var occupee = false
    /// PubMed n'a pas répondu : ce qui est affiché vient de la dernière recherche qui a abouti.
    public private(set) var panne = false
    /// « 3 sur 12 », dès qu'il y a plus d'un élément.
    public private(set) var pas: (fait: Int, sur: Int)?
    /// L'app sait-elle le réseau absent ? Posé par l'app.
    public var horsLigne = false

    @ObservationIgnored private let bib: Bibliotheque
    @ObservationIgnored private let lecture: LectureVeille
    @ObservationIgnored private let attendre: @Sendable (Int) async -> Void
    @ObservationIgnored private let horloge: @MainActor () -> Date
    @ObservationIgnored private var fluxEnCours = false
    @ObservationIgnored private var encore = false
    /// L'IA branchée écrit un descripteur par sujet (A1045, A1090) ; nil : elle n'est pas là.
    @ObservationIgnored public var ia: (peut: @MainActor (ElementVeille) -> Bool, termes: @MainActor (ElementVeille, [String]) async -> [String]?)?

    public init(_ b: Bibliotheque, lecture: LectureVeille = LectureReseau(),
                attendre: @escaping @Sendable (Int) async -> Void = { try? await Task.sleep(for: .milliseconds($0)) },
                horloge: @escaping @MainActor () -> Date = { .now }) {
        bib = b; self.lecture = lecture; self.attendre = attendre; self.horloge = horloge
    }

    private var ms: Double { (horloge().timeIntervalSince1970 * 1000).rounded(.down) }
    private var enSoin: Bool { !bib.sessions.isEmpty }
    private var permise: Bool { bib.veille.active && !bib.veille.enPause(Suivi.aujourdhui(horloge())) && !enSoin }
    private func depuis(_ e: ElementVeille) -> String { Veille.depuis(e.valideLe, maintenant: horloge()) }
    private func iaPeut(_ e: ElementVeille) -> Bool { ia?.peut(e) ?? false }
    private func parSujets(_ id: String) -> Bool { if case .sujets = bib.veille.reglages[id] { return true }; return bib.veille.reglages[id] == nil }

    // MARK: - Une requête

    private func pubmed(_ q: String) async throws -> Data { try await lecture.lire(Veille.api + q + "&tool=aides-cognitives") }
    private func json(_ q: String) async throws -> Data {
        let d = try await pubmed(q)
        guard JSON.lire(d) != nil else { throw Panne.reponse }
        return d
    }

    // MARK: - Quoi chercher

    /// `veilleSjDu`.
    private func sujetsDus(_ e: ElementVeille) -> Bool {
        let c = bib.veille.trouves[e.id] ?? .init()
        guard !e.sujets.isEmpty else { return !c.sk.isEmpty }
        return c.sk != Veille.cleSujets(e.sujets) || (c.so == "tt" && iaPeut(e) && ms - c.sa > Veille.age)
    }
    private func due(_ e: ElementVeille, _ C: CalculVeille) -> Bool {
        guard let c = bib.veille.trouves[e.id], c.at > 0, ms - c.at <= Veille.age else { return true }
        if C.mode(e.id) == .auto, C.cleAuto(e) != c.ak || sujetsDus(e) { return true }
        let t = C.termes(e)
        return t.isEmpty ? !c.k.isEmpty : c.k != Veille.cleRecherche(C.requete(e, t), depuis(e))
    }
    private func fluxDu(_ force: Bool) -> Bool {
        let v = bib.veille
        return !fluxEnCours && Veille.Flux.allCases.contains { v.suivies.contains($0.societe) } && !bib.calculVeille.suivis.isEmpty
            && (force || v.fluxLe == 0 || ms - v.fluxLe > 864e5)
    }

    /// `force` : « Vérifier maintenant », touché par l'utilisateur.
    public func chercher(force: Bool = false) async {
        guard !occupee, permise, !horsLigne else { return }
        let C = bib.calculVeille, todo = C.suivis.filter { force || due($0, C) }, fx = fluxDu(force)
        guard !todo.isEmpty || fx else { return }
        occupee = true; panne = false; pas = todo.count > 1 ? (0, todo.count) : nil
        var rates = 0, n = 0
        let avant = bib.veille.termesAEnvoyer(.max)
        // La HAS et la revue de la SFMU, une fois par jour au plus, EN PARALLÈLE : une source lente ne retarde pas PubMed.
        let tf = fx ? Task { await flux() } : nil
        for e in todo {
            guard permise, !Task.isCancelled else { break }
            do { try await element(e) } catch {
                rates += 1
                bib.poserVeille { $0.trouves[e.id, default: .init()].panne = true }
                if rates >= 2 { break }
            }
            n += 1
            if pas != nil { pas = (n, todo.count) }
            if n % 10 == 0 { bib.enregistrerVeille() }
            await attendre(400)
        }
        await tf?.value
        occupee = false; pas = nil; panne = rates > 0
        bib.poserVeille(enregistre: true) { if rates == 0 && n == todo.count { $0.at = ms } }
        if bib.veille.termesAEnvoyer(.max) != avant { bib.etatSali("veille") }   // les termes trouvés ici servent aux autres appareils
        if encore { encore = false; if rates == 0 { await chercher() } }
    }
    /// Des termes sont arrivés du compte : on cherche avec eux, après la recherche en cours s'il y en a une.
    public func termesRecus() async { if occupee { encore = true } else { await chercher() } }

    // MARK: - Un élément (`veilleFetchEl`)

    private func element(_ e: ElementVeille) async throws {
        var c = bib.veille.trouves[e.id] ?? .init()
        c.panne = false
        func poser() { bib.poserVeille { $0.trouves[e.id] = c } }
        let auto = parSujets(e.id)
        if auto, sujetsDus(e) {   // le périmètre d'abord
            if e.sujets.isEmpty { c.sj = []; c.sk = ""; c.so = ""; c.sd = 0 }
            else {
                let vieux = c.sj.map(\.s), m = try await perimetre(e, c)
                c.sj = m.sj; c.so = m.o; c.sk = Veille.cleSujets(e.sujets); c.sd = ms
                if m.sa > 0 { c.sa = m.sa }
                // Les corrections suivent leur section renommée (A1047).
                if case .sujets(let d, var noms, var rep) = bib.veille.reglages[e.id], !vieux.isEmpty {
                    let R = Veille.reporter(vieux, e.sujets, d)
                    if !R.deplaces.isEmpty {
                        for (a, b) in R.deplaces {
                            let ka = Veille.cleSujet(a), kb = Veille.cleSujet(b)
                            rep[kb] = Apprendre.prefixe(rep[ka] ?? a, 80); noms[kb] = Apprendre.prefixe(b, 80); rep[ka] = nil; noms[ka] = nil
                        }
                        bib.reglerVeille { $0.reglages[e.id] = .sujets(d: R.d, n: noms, r: rep) }
                    }
                }
            }
            poser()
        }
        if auto {
            let ak = Veille.cleAuto(titre: e.titre, sources: e.sources)
            if bib.calculVeille.parSujets(e) { c.ak = ak; c.ap = true }   // couvert par ses sujets : la règle du titre attend
            else {
                let parTitre = ak.hasPrefix(Veille.cleTitre)
                if c.ap || ak != c.ak || (!parTitre && c.a.isEmpty) || (c.r == "flou" && c.s.isEmpty)
                    || (c.a.isEmpty && (c.r == "rare" || c.r == "flou") && iaPeut(e) && ms - c.ta > Veille.age) {
                    let R = ak == Veille.cleTitre ? Trouvaille(r: "mots") : try await automatique(e)
                    if R.a.map({ $0.lowercased() }) != c.a.map({ $0.lowercased() }) { c.ad = R.a.isEmpty ? 0 : ms }
                    if ak != c.ak || R.a != c.a { c.td = ms }
                    c.a = R.a; c.r = R.r; c.s = R.s; c.sn = min(99, R.n); c.ak = ak; c.ap = false; c.parIA = R.ia
                    if R.ta > 0 { c.ta = R.ta }
                }
            }
            poser()
        }
        let C = bib.calculVeille, termes = C.termes(e)
        guard !termes.isEmpty else { c.ids = tenus(c.ids, []); c.k = ""; c.at = ms; poser(); return }
        let q = C.requete(e, termes), dep = depuis(e)
        func chercher(_ q: String) async throws -> (ids: [String], n: Int) {
            Veille.identifiants(try await json("esearch.fcgi?db=pubmed&retmode=json&retmax=25&sort=pub+date&datetype=edat&mindate=" + dep + "&maxdate=3000&term=" + Veille.enc(q)), max: 25)
        }
        let A = try await chercher(q)
        await attendre(350)
        let B = try await chercher(Veille.requeteReco(termes, ou: C.parSujets(e)))   // les recommandations, d'où qu'elles viennent
        let neufs = Veille.uniques(B.ids + A.ids), garde = tenus(c.ids, neufs.map { "pm:" + $0 })
        let ids = Array(neufs.prefix(50 - garde.count))
        c.n = max(A.n, A.ids.count)
        let manque = ids.filter { bib.veille.parutions["pm:" + $0] == nil }
        if !manque.isEmpty {
            let F = Veille.fiches(try await json("esummary.fcgi?db=pubmed&retmode=json&id=" + manque.joined(separator: ",")), manque)
            bib.poserVeille { for (id, p) in F { $0.parutions["pm:" + id] = p } }
        }
        c.ids = (ids.map { "pm:" + $0 } + garde).filter { bib.veille.parutions[$0] != nil }
        c.k = Veille.cleRecherche(q, dep); c.at = ms
        poser()
    }
    /// `veilleTenus` (A1304) : les parutions CLASSÉES que la nouvelle recherche ne ramène pas, 20 au plus.
    private func tenus(_ anc: [String], _ neuves: [String]) -> [String] {
        let v = bib.veille
        return Array(anc.filter { $0.hasPrefix("pm:") && v.parutions[$0] != nil && v.marques[$0]?.classee == true && !neuves.contains($0) }
            .sorted { let a = v.marques[$0]!.a, b = v.marques[$1]!.a; return a != b ? a > b : EtatVeille.avant($0, $1) }.prefix(20))
    }

    // MARK: - Trouver un terme

    private struct Trouvaille { var a: [String] = [], r = "", s: [Veille.Proposition] = [], n = 0, ia = false, ta = 0.0 }

    /// `veilleAuto` : d'après les articles cités ; sinon un sigle connu, l'IA quand elle est là, le titre.
    private func automatique(_ e: ElementVeille) async throws -> Trouvaille {
        let pm = Veille.pmids(e.sources)
        if !pm.isEmpty { return Trouvaille(a: Veille.termesCites(try await pubmed("efetch.fcgi?db=pubmed&retmode=xml&id=" + pm.joined(separator: ",")))) }
        let sg = Veille.siglesDuTitre(e.titre)
        if !sg.isEmpty { return Trouvaille(a: sg) }
        if let ia, ia.peut(e) {
            if let t = await ia.termes(e, [Apprendre.trim(e.titre)])?.first, !t.isEmpty, let v = try await verifier([t])[t.lowercased()] {
                return Trouvaille(a: [v.nom], ia: true, ta: ms)
            }
            var t = try await titre(e.titre); t.ta = ms; return t
        }
        return try await titre(e.titre)
    }
    /// `veilleDuTitre` : le titre entier d'abord ; à défaut ses parties, la première qui trouve.
    private func titre(_ t: String) async throws -> Trouvaille {
        if Veille.motsDuTitre(t).isEmpty { return Trouvaille(r: "mots") }
        var best = try await articles(t)
        if best.count < 3 { for p in Veille.partiesDuTitre(t) { let l = try await articles(p); if l.count >= 3 { best = l; break } } }
        if best.count < 3 { return Trouvaille(r: "rare") }
        let L = Veille.termesDuLot(try await pubmed("efetch.fcgi?db=pubmed&retmode=xml&id=" + best.joined(separator: ",")))
        return Trouvaille(a: L.a, r: !L.a.isEmpty ? "" : L.n < 3 ? "rare" : "flou", s: L.a.isEmpty ? L.s : [], n: L.n)
    }
    /// `veilleTitreIds` : l'expression entière, puis ses mots, jamais moins de la moitié.
    private func articles(_ t: String) async throws -> [String] {
        let w = Veille.motsDuTitre(t), x = Veille.expression(t)
        guard !w.isEmpty else { return [] }
        var Q = x.isEmpty ? [] : ["\"" + x + "\"[tt]"]
        for k in stride(from: w.count, through: max(1, (w.count + 1) / 2), by: -1) { Q.append(w.prefix(k).map { $0 + "[tt]" }.joined(separator: " AND ")) }
        var best: [String] = []
        for q in Q where best.count < 5 {
            let l = Veille.identifiants(try await json("esearch.fcgi?db=pubmed&retmode=json&retmax=25&sort=relevance&term=" + Veille.enc(q)), max: .max).ids
            if l.count > best.count { best = l }
            await attendre(350)
        }
        return best
    }
    /// `veilleMeshVerif` : un nom que MeSH ne connaît pas est écarté.
    private func verifier(_ noms: [String]) async throws -> [String: DescripteurMeSH] {
        let L = Veille.uniques(noms.filter { !$0.isEmpty }).prefix(12)
        var ids: [String] = [], out: [String: DescripteurMeSH] = [:]
        for n in L {
            for x in Veille.identifiants(try await json("esearch.fcgi?db=mesh&retmode=json&retmax=3&term=" + Veille.enc("\"" + n + "\"[MH]")), max: 3, chiffres: 10).ids where !ids.contains(x) { ids.append(x) }
            await attendre(350)
        }
        guard !ids.isEmpty else { return out }
        let F = Veille.fichesMeSH(try await json("esummary.fcgi?db=mesh&retmode=json&id=" + ids.joined(separator: ",")), ids)
        for n in L { if let f = Veille.reconnu(F, n) { out[n.lowercased()] = f } }
        return out
    }
    /// `veilleSjMap` : un sujet inchangé garde son terme ; seuls les nouveaux sont cherchés.
    private func perimetre(_ e: ElementVeille, _ c: EtatVeille.Trouve) async throws -> (o: String, sa: Double, sj: [EtatVeille.Sujet]) {
        func cle(_ s: String, _ t: String) -> String { Veille.cleSujet(s) + "\u{1}" + t.lowercased() }
        var P: [String: EtatVeille.Sujet] = [:], D: [String: Double] = [:]
        for r in c.sj where !r.s.isEmpty {
            if !r.t.isEmpty { D[cle(r.s, r.t)] = r.d }
            if c.so == "ia" || !iaPeut(e) { P[Veille.cleSujet(r.s)] = r }
        }
        func garde(_ s: String) -> EtatVeille.Sujet? { P[Veille.cleSujet(s)].map { var x = $0; x.s = s; return x } }
        let N = e.sujets.filter { garde($0) == nil }
        if N.isEmpty { return (c.so.isEmpty ? "tt" : c.so, 0, e.sujets.compactMap(garde)) }
        var T: [String]?, o = "tt", sa = 0.0
        if let ia, ia.peut(e) { sa = ms; T = await ia.termes(e, N); if T != nil { o = "ia" } }
        if T == nil {
            var l: [String] = []
            for s in N {
                if enSoin { break }
                if let t = Veille.siglesDuTitre(s).first { l.append(t) } else { l.append(try await titre(s).a.first ?? "") }
            }
            T = l
        }
        let V = try await verifier(T!)
        var neuf: [String: EtatVeille.Sujet] = [:]
        for (i, s) in N.enumerated() {
            let t = i < T!.count ? T![i] : "", v = t.isEmpty ? nil : V[t.lowercased()]
            neuf[Veille.cleSujet(s)] = .init(s: s, t: v?.nom ?? "", tn: v?.tn ?? [], inconnu: !t.isEmpty && v == nil, d: v.map { D[cle(s, $0.nom)] ?? ms } ?? 0)
        }
        return (e.sujets.count > N.count ? (c.so == "ia" && o == "ia" ? "ia" : "tt") : o, sa, e.sujets.compactMap { neuf[Veille.cleSujet($0)] ?? garde($0) })
    }

    // MARK: - La HAS et la revue de la SFMU (`veilleFlux`)

    private func flux() async {
        guard !fluxEnCours, bib.veille.active else { return }
        fluxEnCours = true
        var par = Dictionary(grouping: bib.veille.flux) { Veille.Flux.de($0) }, ok = false
        for f in Veille.Flux.allCases where bib.veille.suivies.contains(f.societe) {
            let u = f == .has ? Veille.adresseHAS : Veille.adresseAFMU(Calendar.current.gregorien.component(.year, from: horloge()))
            guard let d = try? await lecture.lire(u) else { continue }
            let L = f == .has ? Veille.lireHAS(d) : Veille.lireAFMU(d)
            if !L.isEmpty {
                let ks = L.map(\.k), v = bib.veille
                par[f] = ks + (par[f] ?? []).filter { v.marques[$0]?.classee == true && !ks.contains($0) }
                bib.poserVeille { for x in L { $0.parutions[x.k] = x.p } }
            }
            ok = true
        }
        bib.poserVeille {
            $0.flux = Array(Veille.uniques((par[.has] ?? []) + (par[.afmu] ?? [])).prefix(200))
            if ok { $0.fluxLe = self.ms }
        }
        fluxEnCours = false
    }

    // MARK: - Chercher à la main

    public enum Reponse<T: Sendable>: Sendable { case trouve(T), rien, muet }
    /// `veilleMeshCherche` : les descripteurs MeSH qui répondent à un mot anglais. Le mot cherché part, rien d'autre.
    public func descripteurs(_ mot: String) async -> Reponse<[String]> {
        do {
            let ids = Veille.identifiants(try await json("esearch.fcgi?db=mesh&retmode=json&retmax=8&term=" + Veille.enc(Veille.terme(Apprendre.prefixe(mot, 60)))), max: 8, chiffres: 10).ids
            guard !ids.isEmpty else { return .rien }
            await attendre(350)
            let n = Veille.nomsMeSH(try await json("esummary.fcgi?db=mesh&retmode=json&id=" + ids.joined(separator: ",")), ids)
            return n.isEmpty ? .rien : .trouve(n)
        } catch { return .muet }
    }
    /// Une recommandation récente pour un cas libre (`apprPmReco`), prise au hasard parmi les plus pertinentes, jamais une déjà
    /// jouée tant qu'il en reste. La requête est fixe par lieu : rien de l'utilisateur ne part.
    public func recommandation(_ l: IA.Lieu) async -> Reponse<Veille.Resume> {
        do {
            let q = Apprendre.requetePubMed(l, annee: Calendar.current.gregorien.component(.year, from: horloge()))
            let tous = Veille.identifiants(try await json("esearch.fcgi?db=pubmed&retmode=json&retmax=80&sort=relevance&term=" + Veille.enc(q)), max: 80).ids
            let neufs = tous.filter { !bib.apprendre.pubmedJoues.contains($0) }
            let L = (neufs.isEmpty ? tous : neufs).shuffled().prefix(6)
            guard !L.isEmpty else { return .rien }
            await attendre(350)
            return Veille.resumes(try await pubmed("efetch.fcgi?db=pubmed&retmode=xml&id=" + L.joined(separator: ","))).first.map(Reponse.trouve) ?? .rien
        } catch { return .muet }
    }
    public struct Revue: Sendable, Equatable { public var ta: String, nom: String, articles: Int }
    /// `veilleAddCherche` : c'est PubMed qui écrit l'abréviation d'une revue, pas l'utilisateur.
    public func revue(_ nom: String) async -> Reponse<Revue> {
        do {
            let r = Veille.identifiants(try await json("esearch.fcgi?db=pubmed&retmode=json&retmax=1&sort=pub+date&term=" + Veille.enc("\"" + Veille.terme(nom) + "\"[Journal]")), max: 1)
            guard let id = r.ids.first else { return .rien }
            let v = (JSON.lire(try await json("esummary.fcgi?db=pubmed&retmode=json&id=" + id)) ?? .null)["result"][id]
            let ta = Veille.terme(Apprendre.prefixe(v["source"].texteJS, 80))
            return ta.isEmpty ? .rien : .trouve(Revue(ta: ta, nom: Apprendre.prefixe(v["fulljournalname"].texteJS, 120), articles: r.n))
        } catch { return .muet }
    }
}
