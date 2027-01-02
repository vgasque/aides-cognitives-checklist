import PDFKit
import SwiftUI
import UniformTypeIdentifiers
import AidesBibliotheque
import AidesCompte
import AidesModele

private func nb(_ n: Int, _ mot: String) -> String { "\(n)\u{a0}\(mot)\(n > 1 ? "s" : "")" }

/// Le texte d'un PDF, lu sur l'appareil et hors du fil principal : c'est lui qui part, et c'est sur lui que l'app vérifie ce
/// que l'IA en cite.
enum LecteurPDF {
    enum Raison: Error { case illisible, scan }
    struct Lu: Sendable { var texte: String, pages: Int, coupe: Bool }
    static func lire(_ d: Data) async -> Result<Lu, Raison> {
        await Task.detached(priority: .userInitiated) {
            guard let doc = PDFDocument(data: d), !doc.isLocked, doc.pageCount > 0 else { return .failure(.illisible) }
            var t = ""
            for i in 0..<doc.pageCount {
                t += (doc.page(at: i)?.string ?? "") + "\n\n"
                if t.utf16.count > IA.articleMax * 2 { break }
            }
            let a = IA.article(t)
            return a.texte.utf16.count < 400 ? .failure(.scan) : .success(Lu(texte: a.texte, pages: doc.pageCount, coupe: a.coupe))
        }.value
    }
    static func pages(_ d: Data) async -> Int { await Task.detached(priority: .userInitiated) { PDFDocument(data: d)?.pageCount ?? 0 }.value }
}

/// D'où part un cas : le choix, un cas de la semaine, ou un chapitre de l'élément qu'on vient de jouer.
enum DepartCas: Identifiable {
    case choix, hebdo(Bibliotheque.CasHebdo), chapitre(Element, IA.Lieu, hebdo: Bool)
    var id: String { switch self { case .choix: "choix"; case .hebdo(let c): "h" + c.id; case .chapitre(let e, _, _): "c" + e.id } }
}

/// UN CAS CLINIQUE FICTIF (A855, A891, A904, A1048-A1050 ; A2203), d'une seule feuille : où, sur quoi, puis la demande. Le cas
/// est écrit d'après le texte de l'élément, ou, sur un sujet libre, d'après une source que l'app vérifie ligne à ligne.
struct FeuilleCas: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(RechercheVeille.self) private var recherche
    @Environment(\.dismiss) private var fermer
    let depart: DepartCas
    let recu: (SeanceRevision) -> Void

    private enum Etape: Hashable { case elements, sources, documents, chapitres(String), demande(DemandeEnCours) }
    @State private var chemin: [Etape] = []
    /// La demande d'un cas de la semaine : elle est la racine. Les autres sont portées par le chemin.
    @State private var demande: DemandeEnCours?
    /// Ce qui se prépare sur place avant l'envoi, ou pourquoi ça n'a pas abouti.
    @State private var attente: String?
    @State private var echec: String?
    @State private var requete = ""
    @State private var joindre = false
    @State private var parti = false
    @State private var travail: Task<Void, Never>?

    private var possibles: [Element] { bibliotheque.casPossibles(parmi: bibliotheque.revisables) }

    var body: some View {
        // Lus par les pages poussées (recherche, attente, refus) : sans cette lecture ici, SwiftUI ne les y suivrait pas.
        let _ = (requete, attente, echec)
        NavigationStack(path: $chemin) {
            racine
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
                .navigationDestination(for: Etape.self) { p in
                    switch p {
                    case .elements: listeElements
                    case .sources: sources
                    case .documents: documents
                    case .chapitres(let id): if let e = bibliotheque.element(id) { chapitres(e, bibliotheque.apprendre.lieu, hebdo: false) }
                    case .demande(let d): DemandeIAVue(demande: d)
                    }
                }
        }
        .onChange(of: chemin) { _, _ in echec = nil }
        .onDisappear { travail?.cancel() }
        .fileImporter(isPresented: $joindre, allowedContentTypes: [.pdf]) { r in
            guard case .success(let u) = r else { return }
            let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
            lireDocument(try? Data(contentsOf: u), u.deletingPathExtension().lastPathComponent)
        }
    }

    @ViewBuilder private var racine: some View {
        switch depart {
        case .choix: choix
        case .chapitre(let e, let l, let h): chapitres(e, l, hebdo: h)
        case .hebdo(let c):
            Group {
                if let demande { DemandeIAVue(demande: demande) }
                else { List { preparation }.listePWA().navigationTitle("Cas de la semaine") }
            }
            .onAppear { if !parti { parti = true; partir(c) } }
        }
    }

    private func partir(_ c: Bibliotheque.CasHebdo) {
        if let e = c.element { demander(e, c.lieu, .retenue, hebdo: true) }
        else if bibliotheque.apprendre.source == .pubmed { chercherRecommandation(c.lieu, hebdo: true) }
        else { demanderLibre(c.lieu, nil, hebdo: true) }
    }

    // MARK: Le choix

    private var choix: some View {
        let C = possibles, p = bibliotheque.casPropose(C)
        return List {
            Section { lieux } header: { TeteReglages("Où") }.rangeePWA()
            Section {
                if let p, C.count > 1 {
                    Button { demander(p, bibliotheque.apprendre.lieu, .retenue) } label: { ligne("text.document", nom(p), "Proposé", va: true) }
                        .accessibilityIdentifier("casPropose")
                    Button { if let e = bibliotheque.casAuHasard(C) { demander(e, bibliotheque.apprendre.lieu, .retenue) } } label: { ligne("shuffle", "Au hasard", "parmi " + nb(C.count, "élément"), va: true) }
                }
                if !C.isEmpty { Button { chemin.append(.elements) } label: { ligne("books.vertical", "Choisir un élément", "Dans vos bibliothèques", va: true) } }
                Button { chemin.append(.sources) } label: { ligne("questionmark.text.page", "Un sujet hors de vos aides", "écrit par votre IA\u{a0}· " + bibliotheque.apprendre.source.court, va: true) }
            } header: { TeteReglages("Sur") } footer: {
                NoteReglages("Le texte de l’élément part chez \(service.fournisseur?.societe ?? "votre fournisseur"), avec \(service.motsCle). Aucune donnée de patient.")
            }
            .buttonStyle(.plain).rangeePWA()
            preparation
        }
        .listePWA()
        .navigationTitle("Un cas clinique").petitTitre()
    }

    private var lieux: some View {
        Picker("Où", selection: Binding(get: { bibliotheque.apprendre.lieu }, set: { bibliotheque.choisirLieu($0) })) {
            ForEach(IA.Lieu.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented).labelsHidden()
    }

    /// Ce qui se prépare ici (un résumé cherché, un PDF lu), puis ce qui a manqué.
    @ViewBuilder private var preparation: some View {
        if let attente {
            HStack(spacing: 12) { ProgressView().controlSize(.small); Text(attente).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }.rangeePWA()
        }
        if let echec { Text("△ " + echec).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).rangeePWA() }
    }

    private var listeElements: some View {
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let L = Texte.trier(possibles.filter { q.isEmpty || Texte.replie($0.titre).contains(q) }) { $0.titre }
        return List {
            if L.isEmpty { CarteVide(titre: "Aucun titre ne contient «\u{a0}\(requete)\u{a0}»") { EmptyView() }.rangeeNue() }
            ForEach(L) { e in
                let n = bibliotheque.chapitres(de: e).count, un = bibliotheque.apprendre.chapitres[e.id]?.un == true
                VStack(alignment: .leading, spacing: 0) {
                    Button { demander(e, bibliotheque.apprendre.lieu, .retenue) } label: {
                        ligne(e.estAide ? "list.bullet" : "doc.text", nom(e), (e.estAide ? "Aide" : "Protocole") + (bibliotheque.apprendre.ecartes.contains(e.id) ? "\u{a0}· plus proposé" : ""))
                    }
                    .buttonStyle(.plain)
                    if n > 1 {
                        Button(un ? "Un chapitre à la fois\u{a0}· changer" : "Tout le protocole\u{a0}· ou un chapitre") { chemin.append(.chapitres(e.id)) }
                            .modifier(LienVeille()).padding(.leading, 38)
                    }
                }
                .rangeePWA()
            }
        }
        .listePWA()
        .searchable(text: $requete, prompt: "Chercher un titre")
        .navigationTitle("Sur quel élément\u{a0}?").petitTitre()
    }

    private func chapitres(_ e: Element, _ l: IA.Lieu, hebdo: Bool) -> some View {
        let C = bibliotheque.chapitres(de: e), k = bibliotheque.apprendre.chapitres[e.id], propose = Apprendre.chapitrePropose(C, k?.joues ?? [])
        return List {
            Section {
                Button { demander(e, l, .tout, hebdo: hebdo) } label: { ligne("doc.text", "Tout le protocole", k?.un == true ? "" : "Choix actuel") }
                ForEach(C.indices, id: \.self) { i in
                    Button { demander(e, l, .chapitre(i), hebdo: hebdo) } label: {
                        ligne("text.alignleft", C[i].t, (k?.joues ?? []).contains(C[i].t) ? "Déjà joué" : i == propose ? "Proposé" : "")
                    }
                }
            } footer: { NoteReglages("Un nouveau cas sera écrit. Choisir un chapitre retient «\u{a0}un chapitre à la fois\u{a0}» pour ce protocole.") }
            .buttonStyle(.plain).rangeePWA()
        }
        .listePWA()
        .navigationTitle("Sur quel chapitre\u{a0}?").petitTitre()
    }

    // MARK: Un sujet hors de ses aides (A1049, A1050)

    private var sources: some View {
        List {
            Section {
                ForEach(SourceLibre.allCases) { s in
                    Button { choisir(s) } label: { ligne(s == .document ? "doc.richtext" : s == .pubmed ? "magnifyingglass" : "sparkles", s.nom, s.dit, va: s != .aucune || service.branchee) }
                }
            } header: { TeteReglages("Avec quelle source\u{a0}?") } footer: {
                NoteReglages("Avec une source, chaque ligne de la correction est retrouvée mot pour mot dans le texte\u{a0}; les autres sont écartées. Aucun texte de vos aides ne part.")
            }
            .buttonStyle(.plain).disabled(attente != nil).rangeePWA()
            preparation
        }
        .listePWA()
        .navigationTitle("Un sujet hors de vos aides").petitTitre()
    }
    private func choisir(_ s: SourceLibre) {
        bibliotheque.choisirSource(s); echec = nil
        switch s {
        case .document: chemin.append(.documents)
        case .pubmed: chercherRecommandation(bibliotheque.apprendre.lieu, hebdo: false)
        case .aucune: demanderLibre(bibliotheque.apprendre.lieu, nil, hebdo: false)
        }
    }

    private var documents: some View {
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let L = Texte.trier(bibliotheque.catalogue.visibles.filter { bibliotheque.iaLit($0) }.flatMap { e in e.commun.documents.map { (d: $0, e: e) } }
            .filter { q.isEmpty || Texte.replie($0.d.nom + " " + $0.e.titre).contains(q) }) { $0.d.nom }
        return List {
            Section { GesteReglage(titre: "Joindre un PDF…", icone: "paperclip") { joindre = true } }.disabled(attente != nil).rangeePWA()
            preparation
            if !L.isEmpty {
                Section {
                    ForEach(L, id: \.d.id) { x in
                        Button { lireDocument(bibliotheque.document(x.d.id), x.d.nom) } label: { ligne("doc.richtext", x.d.nom, nom(x.e)) }
                    }
                } header: { TeteReglages("Dans vos bibliothèques", L.count) }
                .buttonStyle(.plain).disabled(attente != nil).rangeePWA()
            }
        }
        .listePWA()
        .searchable(text: $requete, prompt: "Chercher un document")
        .navigationTitle("Quel document\u{a0}?").petitTitre()
    }

    private func chercherRecommandation(_ l: IA.Lieu, hebdo: Bool) {
        attente = "Recherche d’une recommandation sur PubMed…"; echec = nil
        travail = Task {
            let r = await recherche.recommandation(l)
            attente = nil
            guard !Task.isCancelled else { return }
            switch r {
            case .trouve(let x): demanderLibre(l, (x.texte, x.source, x.pmid), hebdo: hebdo)
            // Un cas de la semaine ne s'arrête pas là : il s'écrit sans source, et l'écran le dit (« non sourcée »).
            case .rien: if hebdo { demanderLibre(l, nil, hebdo: true) } else { echec = "PubMed n’a rien rendu pour ce lieu. Réessayez, ou choisissez une autre source." }
            case .muet: if hebdo { demanderLibre(l, nil, hebdo: true) } else { echec = "PubMed n’a pas répondu. Réessayez plus tard, ou choisissez une autre source." }
            }
        }
    }
    private func lireDocument(_ d: Data?, _ nom: String) {
        echec = nil
        guard let d else { echec = "Ce document n’est pas encore sur cet appareil."; return }
        attente = "Lecture du document sur cet appareil…"
        travail = Task {
            let r = await LecteurPDF.lire(d)
            attente = nil
            guard !Task.isCancelled else { return }
            switch r {
            case .success(let x): demanderLibre(bibliotheque.apprendre.lieu, (x.texte, nom + "\u{a0}· " + nb(x.pages, "page"), nil), hebdo: false)
            case .failure(.scan): echec = "Ce PDF n’a presque pas de texte lisible (pages scannées\u{a0}?)\u{a0}: l’application ne pourrait pas vérifier ce que l’IA en cite."
            case .failure(.illisible): echec = "Ce PDF n’a pas pu être lu sur cet appareil."
            }
        }
    }

    // MARK: Les demandes

    private func lancer(_ d: DemandeEnCours) {
        if case .hebdo = depart { demande = d; return }   // la racine EST la demande
        chemin.append(.demande(d))
    }
    private func finir(_ s: SeanceRevision) { bibliotheque.garderSeance(s); recu(s); fermer() }

    private func demander(_ e: Element, _ l: IA.Lieu, _ portee: Bibliotheque.PorteeCas, hebdo: Bool = false) {
        let ci = bibliotheque.chapitrePour(e, portee), C = bibliotheque.chapitres(de: e), ch = ci.map { C[$0] }
        let t = Apprendre.casTexte(e, ch).texte, n = nom(e)
        lancer(DemandeEnCours(envoi: DemandeIA(.cas, prompt: IA.demandeCas(l, texte: t, consigne: bibliotheque.ia.consignes[.cas] ?? ""), bibliotheque: e.commun.bibliotheque,
                                               cle: hebdo && portee == .retenue && bibliotheque.casGarde(l, e.id) == nil ? IA.cleCas(l) : nil),
                              quoi: "le texte de «\u{a0}\(n)\u{a0}»" + (ch.map { " (chapitre «\u{a0}\($0.t)\u{a0}»)" } ?? "") + " et le lieu du cas") { r in
            guard let o = IA.objet(r.texte) else { return .refus("forme") }
            switch IA.cas(o, .element(t)) {
            case .cas(let c): finir(bibliotheque.casRecu(c, sur: e, lieu: l, portee: portee, chapitre: ci, hebdo: hebdo)); return .recue
            case .lieu:
                bibliotheque.casHorsLieu(e.id, l)
                return .phrase("«\u{a0}\(n)\u{a0}» ne dit rien de ce que l’on fait \(l.dans)\u{a0}: pas de cas ici. Choisissez un autre élément, ou «\u{a0}Un sujet hors de vos aides\u{a0}».")
            case .dose: return .refus("dose")
            case .forme: return .refus("forme")
            }
        })
    }

    private func demanderLibre(_ l: IA.Lieu, _ src: (texte: String, source: String, pmid: String?)?, hebdo: Bool) {
        let p = IA.demandeCasLibre(l, vus: bibliotheque.apprendre.sujetsLibres, document: src?.texte, consigne: bibliotheque.ia.consignes[.cas] ?? "")
        lancer(DemandeEnCours(envoi: DemandeIA(.cas, prompt: p, cle: hebdo && bibliotheque.casGarde(l, nil) == nil ? IA.cleCas(l) : nil),
                              quoi: "le lieu du cas et les sujets de vos derniers cas libres, " + (src.map { "le texte de «\u{a0}\($0.source)\u{a0}»" } ?? "aucun texte de vos aides")) { r in
            guard let o = IA.objet(r.texte) else { return .refus("forme") }
            switch IA.cas(o, src.map { .document($0.texte) } ?? .aucune) {
            case .cas(let c):
                if c.rejets > 0 {
                    MotSuivant.poser(nb(c.rejets, "ligne") + " de la correction \(c.rejets > 1 ? "ont été écartées" : "a été écartée")\u{a0}: sa phrase n’est pas dans \(src?.pmid != nil ? "le résumé" : "le document").")
                }
                finir(bibliotheque.casLibreRecu(c, lieu: l, source: src?.source ?? "", pmid: src?.pmid, hebdo: hebdo)); return .recue
            case .lieu: return .phrase("«\u{a0}\(src?.source ?? "Cette source")\u{a0}» ne permet pas de cas \(l.dans). Choisissez une autre source.")
            case .dose: return .refus("dose")
            case .forme: return .refus("forme")
            }
        })
    }

    private func nom(_ e: Element) -> String { Apprendre.nomDe(e) }
    private func ligne(_ image: String, _ t: String, _ sous: String, va: Bool = false) -> some View {
        HStack(spacing: 14) {
            Image(systemName: image).font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.act).frame(width: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                if !sous.isEmpty { Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
            }
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            if va { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true) }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Le titre d'une page de feuille, dans la barre.
    @ViewBuilder func petitTitre() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}

/// DES QUESTIONS ÉCRITES PAR L'IA (A878), d'après le texte de l'élément, chacune contrôlée. Un refus, une panne : les questions
/// du texte prennent leur place, et l'écran le dit.
struct QuestionsIAVue: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let element: Element
    let recu: (CibleSeance) -> Void

    var body: some View {
        let t = Apprendre.texte(element), e = element
        DemandeIAVue(demande: DemandeEnCours(
            envoi: DemandeIA(.quiz, prompt: IA.demandeQuiz(texte: t, consigne: bibliotheque.ia.consignes[.quiz] ?? ""), bibliotheque: e.commun.bibliotheque),
            quoi: "le texte de «\u{a0}\(Apprendre.nomDe(e))\u{a0}»",
            repli: { m in
                MotSuivant.poser(m + " Voici des questions tirées du texte.")
                recu(.neuve(e.id, ouvertes: true))
            }) { r in
            guard let Q = IA.objet(r.texte).flatMap({ IA.quiz($0, texte: t) }) else { return .refus("forme") }
            bibliotheque.garderSeance(bibliotheque.seance(questions: Q, sur: e))
            recu(.reprise)
            return .recue
        })
    }
}

// MARK: - La correction

/// « Relu par une IA · 2 manquent · 1 diffère » (A904, A905), et le détail replié. L'IA compare deux textes ; elle ne note pas.
struct RelectureVue: View {
    let r: IA.Relecture
    /// Un passage n'a pas retrouvé sa place dans le texte : le détail s'ouvre de lui-même.
    let perdu: Bool
    @State private var ouvert: Bool?

    var body: some View {
        let on = ouvert ?? perdu
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(r.vide ? "Relu par une IA\u{a0}· rien d’exploitable dans cette réponse" : "**Relu par une IA**\u{a0}· \(r.mots)")
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !r.vide {
                    Button(on ? "Masquer" : "Détail") { withAnimation(Mouvement.moyen) { ouvert = !on } }.modifier(LienVeille())
                }
            }
            if on {
                VStack(alignment: .leading, spacing: 14) {
                    groupe("✓ Présent", r.acquis.map { (nil, $0) })
                    groupe("≈ En partie", r.partiel.map { ($0.vous, $0.cite) })
                    groupe("△ Diffère de votre texte", r.ecarts.map { ($0.vous, $0.cite) })
                    groupe("Manque", r.manques.map { (nil, $0) })
                    groupe("Hors de votre texte, non jugé", r.hors.map { ($0, "") })
                }
            }
        }
        .padding(.horizontal, 4)
    }

    @ViewBuilder private func groupe(_ nom: String, _ L: [(vous: String?, cite: String)]) -> some View {
        if !L.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(nom.hasPrefix("△") ? Color.Contrat.warn : Color.Contrat.ink2).accessibilityAddTraits(.isHeader)
                ForEach(Array(L.enumerated()), id: \.offset) { _, x in
                    VStack(alignment: .leading, spacing: 2) {
                        if let v = x.vous, !v.isEmpty { Text("Vous\u{a0}: «\u{a0}\(v)\u{a0}»").foregroundStyle(Color.Contrat.ink2) }
                        if !x.cite.isEmpty { Text("«\u{a0}\(x.cite)\u{a0}»").foregroundStyle(Color.Contrat.ink) }
                    }
                    .font(.ui(Mesure.tBody, .regular)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// « VOTRE TEXTE » APRÈS UNE RÉPONSE (A905, A1048) : entier, ou, dès qu'une ligne est marquée, les lignes marquées, leurs
/// voisines et les autres rubriques repliées.
struct TexteCorrige: View {
    let correction: Apprendre.Correction
    /// Sans relecture : les lignes que l'IA a citées pour ce lieu.
    let cible: Bool
    @State private var ouverts: Set<Int> = []
    @State private var autres = false

    var body: some View {
        let C = correction, tues = C.rubriques.filter { !$0.marquee && !$0.lignes.isEmpty }
        VStack(alignment: .leading, spacing: 16) {
            ForEach(C.rubriques.filter { $0.marquee || autres }) { rubrique($0) }
            if !tues.isEmpty {
                Button(autres ? "Masquer les autres rubriques" : "+\u{a0}" + nb(tues.count, "rubrique") + (cible ? (tues.count > 1 ? " non citées pour ce lieu" : " non citée pour ce lieu") : " sans remarque")) {
                    withAnimation(Mouvement.moyen) { autres.toggle() }
                }
                .modifier(LienVeille())
            }
        }
    }

    private struct Morceau: Identifiable { let id: Int; var md: String, marque: Apprendre.Marque?, n: Int }
    /// Les lignes de même sort se rendent ensemble ; un tableau ne se coupe jamais (une rangée seule ne se lit pas).
    private func morceaux(_ L: [Apprendre.LigneMarquee]) -> [Morceau] {
        var out: [Morceau] = [], tableau = false
        for l in L {
            let t = l.md.trimmingCharacters(in: .whitespaces).hasPrefix("|")
            if t && tableau, let d = out.indices.last {
                // La ligne de séparation a été retirée avec les vides : le tableau la retrouve après son en-tête.
                if out[d].n == 1 { out[d].md += "\n|" + String(repeating: " --- |", count: max(1, out[d].md.filter { $0 == "|" }.count - 1)) }
                out[d].md += "\n" + l.md; out[d].n += 1
                if let m = l.marque, m.rawValue > out[d].marque?.rawValue ?? -1 { out[d].marque = m }
            } else if !t, !tableau, l.marque == nil, let d = out.indices.last, out[d].marque == nil {
                out[d].md += "\n" + l.md; out[d].n += 1
            } else { out.append(Morceau(id: out.count, md: l.md, marque: l.marque, n: 1)) }
            tableau = t
        }
        return out
    }

    private func rubrique(_ r: Apprendre.Rubrique) -> some View {
        let M = morceaux(r.lignes), tout = !r.marquee || ouverts.contains(r.id)
        let caches = M.filter { $0.marque == nil }.reduce(0) { $0 + $1.n }
        return VStack(alignment: .leading, spacing: 10) {
            if !r.titre.isEmpty { Text(r.titre).font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader) }
            ForEach(M.filter { tout || $0.marque != nil }) { m in
                VStack(alignment: .leading, spacing: 4) {
                    TexteRedigeVue(texte: m.md)
                    if let k = m.marque, !k.mot.isEmpty {
                        Text(k.mot).etiquette(fond: k == .differe ? Color.Contrat.warnSoft : Color.Contrat.amb2, encre: k == .differe ? Color.Contrat.warn : Color.Contrat.ink2)
                    }
                }
            }
            if r.marquee && caches > 0 {
                Button(tout ? "Masquer les autres lignes" : "+\u{a0}" + (caches > 1 ? "\(caches)\u{a0}autres lignes" : "1\u{a0}autre ligne")) {
                    withAnimation(Mouvement.moyen) { ouverts.formSymmetricDifference([r.id]) }
                }
                .modifier(LienVeille())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
