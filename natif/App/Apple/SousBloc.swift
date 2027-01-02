import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Ce qui suit le bloc : « Ne pas oublier », chaque revue « à tout moment » avec son compte (absente quand le bloc porte déjà
/// l'étape qui l'ouvre), puis « À vérifier », diagnostics, repères et références, et le contexte local. Des rangées qui
/// ouvrent une feuille : le bloc ne bouge pas. Rien ne s'ouvre seul (règle 11).
struct SousBloc: View {
    let aide: Aide
    let session: Session
    @State private var ouverte: Feuille?
    @Environment(\.dynamicTypeSize) private var tailleTexte

    enum Feuille: Identifiable, Hashable {
        case memoire, revue(String), liste(Role), references, local
        var id: Self { self }
    }

    var body: some View {
        let memoire = aide.items.filter(\.memoire)
        let dansLeBloc = Set(session.blocCourant(aide).map { aide.items(du: $0).compactMap(\.revue) } ?? [])
        let revues = Session.revues(aide).filter { !dansLeBloc.contains($0.id) }
        VStack(spacing: 12) {
            if !memoire.isEmpty || !revues.isEmpty {
                carte {
                    if !memoire.isEmpty { rangee("Ne pas oublier", "exclamationmark.circle", "\(memoire.count)", .memoire, teinte: Color.Contrat.crit) }
                    ForEach(Array(revues.enumerated()), id: \.element.id) { k, rv in
                        if k > 0 || !memoire.isEmpty { filet }
                        let e = session.etatRevue(rv.id, aide: aide)
                        rangee(rv.titre.isEmpty ? "Revue" : rv.titre, "list.bullet", "\(e.cochees)/\(e.total)", .revue(rv.id))
                    }
                }
            }
            let autres = autresListes
            if !autres.isEmpty {
                carte {
                    ForEach(Array(autres.enumerated()), id: \.element.feuille) { k, l in
                        if k > 0 { filet }
                        rangee(l.titre, l.symbole, l.n > 0 ? "\(l.n)" : "", l.feuille)
                    }
                }
            }
        }
        .sheet(item: $ouverte) { f in feuille(f) }
    }

    private struct Autre { let titre: String; let symbole: String; let n: Int; let feuille: Feuille }

    private var sources: [String] { aide.commun.sources.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty } }

    private var autresListes: [Autre] {
        var l: [Autre] = []
        func ajoute(_ t: String, _ s: String, _ r: Role) {
            let n = aide.items(role: r).count
            if n > 0 { l.append(Autre(titre: t, symbole: s, n: n, feuille: .liste(r))) }
        }
        ajoute("À vérifier", "checklist", .surveiller)
        ajoute("Diagnostics différentiels", "arrow.triangle.branch", .differentiel)
        ajoute("Repères posologiques", "syringe", .repere)
        let refs = aide.commun.images.count + aide.commun.imagesEnAttente.count + sources.count
        if refs > 0 { l.append(Autre(titre: "Références", symbole: "photo", n: refs, feuille: .references)) }
        if !aide.local.isEmpty { l.append(Autre(titre: "Contexte local", symbole: "mappin", n: 0, feuille: .local)) }
        return l
    }

    private func carte<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(spacing: 0) { c() }.carte()
    }

    private var filet: some View { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 54) }

    private func rangee(_ titre: String, _ symbole: String, _ compte: String, _ f: Feuille, teinte: Color = Color.Contrat.ink2) -> some View {
        // Très grand texte : le compte et le chevron passent sous le nom, sinon coupé (« Re-cher-cher », A2158).
        let serre = tailleTexte.isAccessibilitySize
        let nombre = Text(compte).font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
        let chevron = Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink3)
            .accessibilityHidden(true)
        return Button { ouverte = f } label: {
            HStack(alignment: serre ? .top : .center, spacing: 12) {
                Image(systemName: symbole).font(.system(size: 19, weight: .medium)).foregroundStyle(teinte).frame(width: 26)
                    .accessibilityHidden(true)
                let nom = Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                if serre {
                    VStack(alignment: .leading, spacing: 4) {
                        nom.motsEntiers(titre, .ui(Mesure.tItem, .semibold))
                        HStack(spacing: 10) { if !compte.isEmpty { nombre }; chevron }
                    }
                } else {
                    nom
                    Spacer(minLength: 8)
                    nombre
                    chevron
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: Mesure.rowH)
            .contentShape(.rect)
        }
        .buttonStyle(.appui())
    }

    @ViewBuilder private func feuille(_ f: Feuille) -> some View {
        switch f {
        case .memoire:
            FeuilleSession(titre: "Ne pas oublier", aideId: aide.id) { a, _ in cadre { Lignes(items: a.items.filter(\.memoire)) } }
        case .revue(let id):
            FeuilleSession(titre: aide.bloc(id)?.titre ?? "Revue", aideId: aide.id) { a, s in
                if let b = a.bloc(id) { RevueContenu(aide: a, session: s, revue: b) }
            }
        case .liste(let r):
            FeuilleSession(titre: autresListes.first { $0.feuille == f }?.titre ?? "", aideId: aide.id) { a, _ in cadre { Lignes(items: a.items(role: r)) } }
        case .references:
            FeuilleSession(titre: "Références", aideId: aide.id) { a, _ in cadre { References(aide: a, sources: sources) } }
        case .local:
            FeuilleSession(titre: "Contexte local", aideId: aide.id) { a, _ in
                cadre { Text(a.local).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).clinique().padding(.vertical, 14) }
            }
        }
    }

    private func cadre<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).carte()
    }
}

/// UNE FEUILLE OUVERTE PENDANT LA SESSION : elle relit la session (une coche posée dedans se voit), et garde sous les yeux le
/// temps qui mène et l'alarme, avec « Vu ».
struct FeuilleSession<Contenu: View>: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let titre: String
    let aideId: String
    @ViewBuilder let contenu: (Aide, Session) -> Contenu

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            NavigationStack {
                ScrollView { contenu(aide, s).padding(16) }
                    .background(Color.Contrat.amb)
                    .safeAreaInset(edge: .bottom, spacing: 0) { BandeTemps(aide: aide, session: s) }
                    .navigationTitle(titre)
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                    #endif
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
            }
            #if os(iOS)
            .presentationDetents([.medium, .large])
            #else
            .frame(minWidth: 480, minHeight: 480)
            #endif
        } else {
            Color.clear.onAppear { fermer() }
        }
    }
}

/// Les hypothèses d'une revue, à cocher (une coche est un enregistrement, jamais une inférence — A396), et
/// « Nouvelle revue » quand elle est commencée.
struct RevueContenu: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let revue: Bloc
    @Environment(\.dynamicTypeSize) private var tailleTexte

    var body: some View {
        let hypotheses = aide.items(du: revue)
        let e = session.etatRevue(revue.id, aide: aide)
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: tailleTexte.isAccessibilitySize ? 300 : 150), spacing: 8)], spacing: 8) {
                ForEach(Array(hypotheses.enumerated()), id: \.element.id) { i, h in
                    let on = session.estCochee(revue: revue.id, i)
                    Button {
                        Appui.surPlace(h.id) {
                            Retour.jouer(.selection)
                            bibliotheque.modifier(aide) { $0.basculer(revue: revue.id, i, aide: aide, t: .now) }
                        }
                    } label: {
                        HStack(alignment: .top, spacing: 8) {
                            CaseRonde(cochee: on, taille: 30)
                            VStack(alignment: .leading, spacing: 2) {
                                if let mot = h.niveau.mot {
                                    Text((h.niveau == .critique ? "▲ " : "△ ") + mot).font(.ui(Mesure.tMeta, .semibold))
                                        .foregroundStyle(h.niveau == .critique ? Color.Contrat.crit : Color.Contrat.warn)
                                }
                                Text(Markdown.attribue(h.faire)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                                    .multilineTextAlignment(.leading).clinique()
                                    .motsEntiers(h.faire, .ui(Mesure.tItem, .semibold))
                                if !h.attendu.isEmpty {
                                    Text(Markdown.insecable(h.attendu)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                                        .multilineTextAlignment(.leading).clinique()
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                        .background(on ? Color.Contrat.okSoft : Color.Contrat.work, in: .rect(cornerRadius: Mesure.r3))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.appui())
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            if e.cochees > 0 {
                Button { bibliotheque.modifier(aide) { $0.nouvelleRevue(revue.id, t: .now) } } label: {
                    Text("Nouvelle revue").frame(maxWidth: .infinity)
                }
                .buttonStyle(.pwaContour)
                .padding(.top, 6)
            }
        }
        .padding(.vertical, 4)
    }
}

/// `refSheetHtml(f, true)` : « Schémas & captures » puis « Sources » (liste numérotée).
struct References: View {
    let aide: Aide
    let sources: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !aide.commun.images.isEmpty || !aide.commun.imagesEnAttente.isEmpty {
                Text("Schémas & captures").font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                Galerie(aide: aide)
            }
            if !sources.isEmpty {
                Text("Sources").font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                ForEach(Array(sources.enumerated()), id: \.offset) { k, t in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(k + 1).").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        Text(Markdown.attribue(t)).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }
}
