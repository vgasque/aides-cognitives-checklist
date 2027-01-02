import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

private func nb(_ n: Int, _ mot: String) -> String { "\(n)\u{a0}\(mot)\(n > 1 ? "s" : "")" }
/// « 03/01/2027 ».
private func jour(_ ms: Double) -> String {
    Date(timeIntervalSince1970: ms / 1000).formatted(Date.FormatStyle(locale: Locale(identifier: "fr_FR")).day(.twoDigits).month(.twoDigits).year())
}

/// L'AIDE ENTIÈRE, avant d'exister (A1280) : Liste, Page, Schéma, dans une bibliothèque jetable — rien n'est écrit.
struct AideEntiere: View {
    @State private var bib: Bibliotheque
    @State private var horloge = Horloge(essai: true)
    private let id: String
    init(_ a: Aide, categories: [Categorie]) { id = a.id; _bib = State(initialValue: Bibliotheque.essai(a, categories: categories)) }
    var body: some View {
        ToutVoirView(aideId: id)
            .environment(bib).environment(horloge).environment(\.essai, true)
            .aLaFermeture { bib.effacerEssai() }
    }
}
private extension View {
    @ViewBuilder func aideEntiere(_ a: Binding<Aide?>, _ categories: [Categorie]) -> some View {
        #if os(iOS)
        fullScreenCover(item: a) { AideEntiere($0, categories: categories) }
        #else
        sheet(item: a) { AideEntiere($0, categories: categories).fenetreEntiere() }
        #endif
    }
}

// MARK: - Les sections d'une revue

/// Ce que l'app et l'IA ont à dire d'une aide, dans l'ordre où le lire (A1278) : les doutes de l'IA, les valeurs absentes des
/// sources, la structure, la relecture. Rien n'y est « validé » : seule l'absence se dit.
private struct SectionsRevue: View {
    let r: RevueAide
    let nomIA: String
    let relecture: EcrivainIA.Relecture?
    var relit = false
    /// Nil : on ne peut pas (re)demander.
    var relire: (() -> Void)?
    var ignorer: ((EcrireIA.Remarque) -> Void)?

    var body: some View {
        if !r.doutes.isEmpty {
            Section {
                ForEach(Array(r.doutes.enumerated()), id: \.offset) { _, d in
                    ligne("△ " + (d.type.isEmpty ? "" : d.type + "\u{a0}· ") + d.texte, encre: Color.Contrat.warn, sous: cite(d.cite))
                }
            } header: { TeteReglages("Doutes de \(nomIA)\u{a0}· \(r.doutes.count)") }
            .rangeePWA()
        }
        Section {
            if let v = r.valeurs {
                if v.absentes.isEmpty { ligne(v.n == 0 ? "Aucune valeur chiffrée à chercher." : "Aucune valeur absente des sources.") }
                ForEach(Array(v.absentes.enumerated()), id: \.offset) { _, x in
                    ligne("△ «\u{a0}\(x.v)\u{a0}»\u{a0}· introuvable dans \(r.libelle.isEmpty ? "les sources" : r.libelle)", encre: Color.Contrat.warn, sous: [x.ou, x.ligne].filter { !$0.isEmpty }.joined(separator: "\u{a0}: "))
                }
            } else { ligne("Pas de texte où chercher\u{a0}: les valeurs de cette aide sont à vérifier une à une.") }
        } header: { TeteReglages("Valeurs") } footer: {
            if let v = r.valeurs, v.n > 0 {
                NoteReglages("\(nb(v.n, "valeur")) cherchée\(v.n > 1 ? "s" : "") par l’application. Seule l’absence est dite\u{a0}: une valeur retrouvée n’est pas validée pour autant.")
            }
        }
        .rangeePWA()
        let S = Relecture.remarques(r.aide)
        if !S.isEmpty {
            Section { ForEach(Array(S.enumerated()), id: \.offset) { _, x in ligne(x.cible, sous: x.texte.hasPrefix("△ ") ? String(x.texte.dropFirst(2)) : x.texte) } } header: { TeteReglages("Structure") }
                .rangeePWA()
        }
        if relecture != nil || relire != nil || relit {
            Section {
                if relit { HStack(spacing: 12) { ProgressView().controlSize(.small); Text("\(nomIA) relit l’aide. Moins d’une minute, souvent.").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) } }
                else {
                    if let x = relecture {
                        if let R = x.remarques {
                            if R.isEmpty { ligne("Aucune remarque.") }
                            ForEach(R) { m in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(m.type.mot + "\u{a0}· " + m.texte).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                                    Text((m.source ? "La source dit " : "L’aide dit ") + "«\u{a0}\(m.cite)\u{a0}»").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                                    if let ignorer { Button("Ignorer") { withAnimation(Mouvement.moyen) { ignorer(m) } }.modifier(LienVeille()).accessibilityLabel("Ignorer\u{a0}: \(m.texte)") }
                                }
                                .fixedSize(horizontal: false, vertical: true)
                            }
                        } else { ligne("△ La relecture n’a pas abouti\u{a0}: " + x.refus, encre: Color.Contrat.warn) }
                    }
                    if let relire { GesteReglage(titre: relecture == nil ? "Faire relire par \(nomIA)" : "Faire relire à nouveau", icone: "sparkles", agir: relire) }
                }
            } header: { TeteReglages("Relecture par \(nomIA)") } footer: {
                NoteReglages((relecture.map { $0.ecartees > 0 ? "\(nb($0.ecartees, "remarque")) écartée\($0.ecartees > 1 ? "s" : "")\u{a0}: citation introuvable, ou un chiffre de l’IA. " : "" } ?? "") + "L’IA ne propose aucune valeur. Une relecture n’est pas une validation.")
            }
            .rangeePWA()
        }
    }

    private func cite(_ c: String) -> String {
        guard !c.isEmpty else { return "" }
        switch r.lieu(c) {
        case .aide(let ou): return ou + "\u{a0}: «\u{a0}\(c)\u{a0}»"
        case .source: return "La source dit «\u{a0}\(c)\u{a0}»"
        case .aucun: return ""
        }
    }
    private func ligne(_ t: String, encre: Color = Color.Contrat.ink, sous: String = "") -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(t).font(.ui(Mesure.tItem, .regular)).foregroundStyle(encre)
            if !sous.isEmpty { Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
        }
        .fixedSize(horizontal: false, vertical: true).accessibilityElement(children: .combine)
    }
}

// MARK: - L'aide que l'IA vient d'écrire

struct RevueEcriture: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(EcrivainIA.self) private var ecrivain
    let x: EcritureIA
    let integree: (String, Bool) -> Void
    @State private var r: RevueAide?
    @State private var entiere: Aide?
    @State private var jeter = false
    @State private var relit = false

    var body: some View {
        List {
            if let r {
                let b = r.aide.blocs, n = b.reduce(0) { $0 + r.aide.items(du: $1).count }
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(r.aide.titre.isEmpty ? "Sans titre" : r.aide.titre).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader).accessibilityIdentifier("revueTitre")
                        Text("\(nb(b.count, "bloc"))\u{a0}· \(nb(n, "étape"))\u{a0}· écrite par \(x.nomIA)\(x.libelle.isEmpty ? "" : " d’après " + x.libelle). Arrivera dans «\u{a0}\(bibliotheque.nomBibliotheque(x.bibliotheque))\u{a0}», en brouillon.")
                            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    GesteReglage(titre: "Voir l’aide entière", icone: "list.bullet.rectangle") { entiere = r.aide }
                }
                .rangeePWA()
                SectionsRevue(r: r, nomIA: x.nomIA, relecture: .init(remarques: x.remarques, ecartees: x.ecartees, refus: x.refusRelecture), relit: relit,
                              relire: service.peutEcrire && !x.source.isEmpty ? { relire(r.aide) } : nil,
                              ignorer: { m in bouger { $0.remarques?.removeAll { $0 == m } } })
            }
            Section { GesteReglage(titre: "Jeter cette aide…", retire: true) { jeter = true } }.rangeePWA()
        }
        .listePWA()
        .navigationTitle("Revue")
        .onAppear {
            guard r == nil, let a = bibliotheque.aideEcrite(x) else { return }
            r = RevueAide(a, source: x.source, libelle: x.libelle, doutes: x.doutes)
        }
        .aideEntiere($entiere, bibliotheque.categories)
        .alert("Jeter cette aide\u{a0}?", isPresented: $jeter) {
            Button("Jeter", role: .destructive) { ecrivain.retirer(x.id) }
            Button("Annuler", role: .cancel) {}
        } message: { Text("Elle n’est pas encore dans vos bibliothèques\u{a0}: rien ne la rendra.") }
        .safeAreaInset(edge: .bottom, spacing: 0) { PiedIntegrer(x: x, integree: integree) }
    }
    private func bouger(_ f: (inout EcritureIA) -> Void) { guard var y = bibliotheque.ecriture(x.id) else { return }; f(&y); bibliotheque.poserEcriture(y) }
    private func relire(_ a: Aide) {
        relit = true
        Task {
            let v = await ecrivain.faireRelire(a, source: x.source, bibliotheque: x.bibliotheque)
            relit = false
            bouger { $0.remarques = v.remarques; $0.ecartees = v.ecartees; $0.refusRelecture = v.refus }
        }
    }
}

/// « Intégrer en brouillon », ou « Corriger dans l'éditeur ».
private struct PiedIntegrer: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(EcrivainIA.self) private var ecrivain
    let x: EcritureIA
    let integree: (String, Bool) -> Void
    @State private var refus = false
    var body: some View {
        PiedEcriture {
            if refus { Text("△ " + (bibliotheque.sessions.isEmpty ? DisqueFerme.mot : "Pas pendant une session.")).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn) }
            Button { integrer(false) } label: { Text("Intégrer en brouillon").frame(maxWidth: .infinity) }.buttonStyle(.pwaPlein).accessibilityIdentifier("integrerEcriture")
            Button("Corriger dans l’éditeur") { integrer(true) }.modifier(LienVeille())
        }
    }
    private func integrer(_ editer: Bool) {
        guard !bibliotheque.aidesFermees, !bibliotheque.protocolesFermes, let id = ecrivain.integrer(x.id) else { withAnimation(Mouvement.court) { refus = true }; return }
        integree(id, editer)
    }
}

// MARK: - Le protocole que l'IA vient d'écrire

struct ProtocoleEcrit: View {
    @Environment(EcrivainIA.self) private var ecrivain
    let x: EcritureIA
    let integree: (String, Bool) -> Void
    @State private var v: (n: Int, absentes: [EcrireIA.Valeur])?
    @State private var toutes = false
    @State private var jeter = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Mis en forme par \(x.nomIA)\(x.libelle.isEmpty ? "" : " d’après " + x.libelle). À relire\u{a0}: une IA peut se tromper, ou oublier.")
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                if let v, v.n > 0 { valeurs(v) }
                TexteRedigeVue(texte: x.texte).padding(.horizontal, 4)
                Button("Jeter ce protocole…") { jeter = true }.modifier(LienVeille()).padding(.horizontal, 4)
            }
            .padding(20).frame(maxWidth: 738, alignment: .leading).frame(maxWidth: .infinity)
            .coordinateSpace(.named("lecture"))
        }
        .background(Color.Contrat.amb)
        .navigationTitle("Revue")
        .onAppear { if v == nil, !x.source.isEmpty { v = EcrireIA.controle(x.texte, source: EcrireIA.norme(x.source)) } }
        .alert("Jeter ce protocole\u{a0}?", isPresented: $jeter) {
            Button("Jeter", role: .destructive) { ecrivain.retirer(x.id) }
            Button("Annuler", role: .cancel) {}
        } message: { Text("Il n’est pas encore dans vos bibliothèques\u{a0}: rien ne le rendra.") }
        .safeAreaInset(edge: .bottom, spacing: 0) { PiedIntegrer(x: x, integree: integree) }
    }

    private func valeurs(_ v: (n: Int, absentes: [EcrireIA.Valeur])) -> some View {
        let L = x.texte.components(separatedBy: "\n"), M = toutes ? v.absentes : Array(v.absentes.prefix(5))
        return VStack(alignment: .leading, spacing: 8) {
            Text(v.absentes.isEmpty ? "Aucune valeur absente des sources" : "△ \(nb(v.absentes.count, "valeur")) introuvable\(v.absentes.count > 1 ? "s" : "") dans les sources")
                .font(.ui(Mesure.tItem, .bold)).foregroundStyle(v.absentes.isEmpty ? Color.Contrat.ink : Color.Contrat.warn)
            ForEach(Array(M.enumerated()), id: \.offset) { _, a in
                VStack(alignment: .leading, spacing: 2) {
                    Text("«\u{a0}\(a.v)\u{a0}»").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    if L.indices.contains(a.ligne) { Text(L[a.ligne].trimmingCharacters(in: .whitespaces)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).lineLimit(3) }
                }
            }
            if v.absentes.count > 5 { Button(toutes ? "Replier" : "Tout afficher\u{a0}· \(v.absentes.count)") { withAnimation(Mouvement.moyen) { toutes.toggle() } }.modifier(LienVeille()) }
            Text("\(nb(v.n, "valeur")) cherchée\(v.n > 1 ? "s" : "") par l’application. Seule l’absence est dite\u{a0}: une valeur retrouvée n’est pas validée pour autant.")
                .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
    }
}

// MARK: - Une aide qui existe (A1286, A1287)

/// « Écrite d'après … » : le protocole d'où l'aide vient ; l'ambre quand il a changé depuis.
struct CarteSource: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let revoir: () -> Void

    var body: some View {
        if let s = aide.protocoleSource, let e = bibliotheque.source(de: aide) {
            let nom = e.protocole.titre.isEmpty ? "Sans titre" : e.protocole.titre
            VStack(alignment: .leading, spacing: 0) {
                NavigationLink(value: e.protocole.id) {
                    RangeeLien {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Écrite d’après «\u{a0}\(nom)\u{a0}»").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                            if s.date > 0 { Text("Version du \(jour(Double(s.date)))").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
                        }
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .buttonStyle(.appui())
                if e.change {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("△ Le protocole a changé depuis\(e.depuis > 0 ? " (le \(jour(e.depuis)))" : ""). Les valeurs de l’aide n’ont pas été recherchées dans la nouvelle version.")
                            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).fixedSize(horizontal: false, vertical: true)
                        if bibliotheque.ecrit(aide.id) { Button("Revoir l’aide…", action: revoir).modifier(LienVeille()).accessibilityIdentifier("revoirAide") }
                    }
                    .padding(.horizontal, Mesure.cardPad).padding(.top, 2).padding(.bottom, 6)
                }
            }
            .carte()
        }
    }
}

/// La revue d'une aide qui existe : ses valeurs cherchées dans ses sources d'aujourd'hui, et la relecture par l'IA si on la
/// demande. Rien ne s'écrit, sauf « Marquer comme revue ».
struct FeuilleRevoir: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(EcrivainIA.self) private var ecrivain
    @Environment(\.dismiss) private var fermer
    let aide: Aide
    /// Ouverte pour faire relire : la demande part d'elle-même.
    var relireDabord = false
    @State private var r: RevueAide?
    @State private var lu = false
    @State private var relecture: EcrivainIA.Relecture?
    @State private var relit = false
    @State private var travail: Task<Void, Never>?

    var body: some View {
        // Ouverte par-dessus l'éditeur, c'est son brouillon qu'on relit : il réécrirait la source par-dessus.
        let change = !relireDabord && bibliotheque.source(de: aide)?.change == true
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(aide.titre.isEmpty ? "Sans titre" : aide.titre).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
                        Text(!lu ? "Lecture des sources…" : r?.source.isEmpty == false ? "Comparée à \(r?.libelle ?? "ses sources")" : "Cette aide n’a ni protocole lié, ni PDF lisible à quoi la comparer.")
                            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .rangeePWA()
                if let r {
                    let peut = service.peutEcrire && r.source.utf16.count >= 200 && bibliotheque.bibliothequeOuverteIA(aide.commun.bibliotheque)
                    SectionsRevue(r: r, nomIA: service.fournisseur?.nom ?? "votre IA", relecture: relecture, relit: relit, relire: peut ? { relire(r) } : nil,
                                  ignorer: { m in relecture?.remarques?.removeAll { $0 == m } })
                }
            }
            .listePWA()
            .navigationTitle("Revoir l’aide").petitTitre()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if change {
                    PiedEcriture {
                        Button { bibliotheque.suivreSourceActuelle(aide.id); fermer() } label: { Text("Marquer comme revue").frame(maxWidth: .infinity) }
                            .buttonStyle(.pwaPlein).accessibilityIdentifier("marquerRevue")
                        Text("L’aide suivra la version actuelle du protocole.").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                }
            }
        }
        .tint(Color.Contrat.act)
        #if os(macOS)
        .frame(minWidth: 560, idealWidth: 680, minHeight: 560, idealHeight: 720)
        #endif
        .onDisappear { travail?.cancel() }
        .task {
            guard !lu else { return }
            let s: (texte: String, libelle: String)
            if let x = bibliotheque.sourcesPourRevoir(aide) { s = x } else {
                var L: [(nom: String, texte: String)] = []
                for d in aide.commun.documents.prefix(4) {
                    if let o = bibliotheque.document(d.id), let x = await LecteurPDF.source(o), !x.texte.isEmpty { L.append((d.nom.isEmpty ? "document" : d.nom, x.texte)) }
                }
                s = (EcrireIA.texteSources(L), EcrireIA.libelleSources(L.map(\.nom)))
            }
            let n = RevueAide(aide, source: s.texte, libelle: s.libelle)
            r = n; lu = true
            if relireDabord, service.peutEcrire, s.texte.utf16.count >= 200 { relire(n) }
        }
    }
    private func relire(_ r: RevueAide) {
        guard !relit else { return }
        relit = true
        travail = Task {
            let v = await ecrivain.faireRelire(aide, source: r.source, bibliotheque: aide.commun.bibliotheque)
            guard !Task.isCancelled else { return }
            relit = false; relecture = v
        }
    }
}
