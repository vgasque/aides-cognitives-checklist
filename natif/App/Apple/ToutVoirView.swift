import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Les trois façons de regarder l'aide entière (A977) : la Liste numérotée à renvois écrits, la Page imprimable,
/// le Schéma. La vue retenue l'est par appareil (A978).
enum VueToutVoir: String, CaseIterable, Identifiable {
    case liste, page, schema
    var id: String { rawValue }
    var mot: String {
        switch self { case .liste: "Liste"; case .page: "Page"; case .schema: "Schéma" }
    }
}

/// Le bloc regardé dans l'aperçu (A1207) : un passage du chemin, ou un bloc sans passage (une suite, un bloc du plan).
struct Apercu: Identifiable, Hashable {
    var bloc: String
    var index: Int?
    var id: String { "\(bloc)#\(index ?? -1)" }
}

/// LA VUE D'ENSEMBLE (« Tout voir » de la PWA) : l'aide entière, avant la session comme pendant. En session, rien n'y coche ni ne change le
/// parcours ; toucher un bloc ouvre son aperçu. Écarter deux doigts sur la Liste revient au bloc (A1218).
struct ToutVoirView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var dismiss
    let aideId: String
    private func fermer() { dismiss() }
    @AppStorage("toutVoir.vue") private var vue: VueToutVoir = .liste
    @Environment(\.accessibilityReduceMotion) private var calme
    @State private var apercu: Apercu?

    var body: some View {
        NavigationStack {
            if let aide = bibliotheque.aideEnSession(aideId) {
                let session = bibliotheque.session(pour: aide)
                let plan = Plan(aide)
                ZStack {
                Group {
                    switch vue {
                    case .liste:
                        ListeAide(aide: aide, plan: plan, session: session) { id in
                            if session != nil { apercu = Apercu(bloc: id, index: nil) }
                        }
                        .simultaneousGesture(MagnifyGesture().onEnded { v in
                            if session != nil && v.magnification > 1.25 { fermer() }
                        })
                    case .page:
                        PageAide(aide: aide, plan: plan)
                    case .schema:
                        SchemaAide(aide: aide, session: session) { id in
                            if session != nil { apercu = Apercu(bloc: id, index: nil) }
                        }
                    }
                }
                // A1217 : d'une vue d'ensemble à l'autre, un fondu (`.zm-fd`), pas une coupe sèche. L'animation est sur le
                // conteneur : posée sur la vue que `.id(vue)` remplace, elle ne voyait jamais la valeur changer (films du
                // 30/12, coupe sèche). Le mouvement réduit garde un fondu court.
                .id(vue)
                .transition(.opacity)
                }
                .animation(calme ? Mouvement.calme : Mouvement.long, value: vue)
                .navigationTitle(aide.titre)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Picker("Façon de regarder l’aide entière", selection: $vue) {
                            ForEach(VueToutVoir.allCases) { Text($0.mot).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 320)
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        // Une croix, comme toute feuille ; ce qu'elle fait est dit à VoiceOver.
                        Button(session.map { retour($0, aide, plan) } ?? "Fermer", systemImage: "xmark") { fermer() }
                            .labelStyle(.iconOnly)
                    }
                }
                .sheet(item: $apercu) { a in
                    ApercuView(aideId: aideId, apercu: a, apresAller: { fermer() }, apresRetour: { fermer() })
                }
                // Le temps qui mène et l'alarme restent sous les yeux, avec « Vu ».
                .safeAreaInset(edge: .bottom, spacing: 0) { if let session { BandeTemps(aide: aide, session: session) } }
            }
        }
    }

    private func retour(_ s: Session, _ aide: Aide, _ plan: Plan) -> String {
        guard let p = s.passageCourant else { return "Revenir à l’aide" }
        if let n = plan.numero(p.bloc) { return "Revenir au bloc \(n)" }
        return "Revenir à « \(aide.bloc(p.bloc)?.titre ?? "l’aide") »"
    }
}

// MARK: - La Liste

/// LA LISTE (A979, ex-« Se repérer ») : le plan en arbre indenté, les branches sous leur option, les renvois écrits
/// (« → 3 », « ↺ 2 ») qui sautent à leur rangée. En session elle peint ICI et ce qui est fait ; elle ne coche rien.
struct ListeAide: View {
    /// Très grand texte : un badge, une pastille passent SOUS leur texte (une lettre par ligne sinon, essai iPhone).
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let aide: Aide
    let plan: Plan
    let session: Session?
    let toucher: (String) -> Void
    /// La colonne « Parcours » du mode crise large (`#railTk`) : les noms des blocs et leurs branches, sans les étapes
    /// dépliées ni la pastille « Ici » (le numéro peint en bleu suffit) — dans 280 pt, « Reconnaissance » se coupait.
    var compacte = false
    @State private var eclaire: String?

    var body: some View {
        ScrollViewReader { defiler in
            List {
                ForEach(Array(plan.entrees.enumerated()), id: \.offset) { _, e in
                    rangee(e, defiler)
                }
                let horsTronc = aide.excursions.filter { plan.numero($0.cible) == nil && aide.bloc($0.cible) != nil }
                if !horsTronc.isEmpty {
                    Section("À tout moment") {
                        ForEach(horsTronc, id: \.cible) { cx in
                            if let b = aide.bloc(cx.cible) { blocRangee(b, numero: nil, profondeur: 0) }
                        }
                    }
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            #endif
            .scrollContentBackground(.hidden)
            // En colonne : la carte à 12 pt du filet de la colonne et de sa tête (essai iPad, elle touchait le filet).
            .contentMargins(.horizontal, compacte ? 12 : nil, for: .scrollContent)
            .contentMargins(.top, compacte ? 4 : nil, for: .scrollContent)
            .background(Color.Contrat.amb)
            .onAppear {
                if let p = session?.passageCourant { defiler.scrollTo("b-" + p.bloc, anchor: .center) }
            }
        }
    }

    @ViewBuilder
    private func rangee(_ e: Plan.Entree, _ defiler: ScrollViewProxy) -> some View {
        switch e {
        case .bloc(let id, let p):
            if let b = aide.bloc(id) { blocRangee(b, numero: plan.numero(id), profondeur: p) }
        case .branche(_, _, let libelle, _, let p):
            Label {
                Text("Si « \(libelle) »").font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline))
            } icon: {
                Image(systemName: "arrow.turn.down.right")
            }
            .foregroundStyle(Color.Contrat.warn)
            .padding(.leading, retrait(p - 1))
            // Un seul fond du contrat : ces rangées restaient au gris du système en sombre (essai iPhone).
            .listRowBackground(Color.Contrat.work)
        case .lien(let vers, _, let p, let r):
            Button {
                withAnimation { defiler.scrollTo("b-" + vers, anchor: .center) }
                eclaire = vers
            } label: {
                let n = plan.numero(vers).map(String.init) ?? "⚡\u{FE0E}"
                Label("\(r ? "Reprendre à" : "Aller à") \(n)\u{00A0}· \(aide.bloc(vers)?.titre ?? "")",
                      systemImage: r ? "arrow.counterclockwise" : "arrow.right")
                    .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline))
            }
            .padding(.leading, retrait(p))
            .listRowBackground(Color.Contrat.work)
        case .fin(let p):
            Label("Fin", systemImage: "stop.fill").font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                .padding(.leading, retrait(p))
                .listRowBackground(Color.Contrat.work)
        case .finBranche:
            EmptyView()
        }
    }

    private func retrait(_ p: Int) -> CGFloat { CGFloat(max(0, p)) * 18 }

    /// `.pf-q` : double contrôle, moment, et ce que la coche fait (« +1 Adrénaline », « lance Cycle RCP »).
    private func quand(_ it: Item) -> String {
        var l: [String] = []
        if it.doubleControle { l.append("double contrôle") }
        if it.repetition == .unPassageSurN, let n = it.tousLes { l.append("un passage sur \(n)") }
        if it.repetition == .aEcheance { l.append("à l’échéance") }
        if let c = it.compte, let cn = aide.compteurs.first(where: { $0.id == c }) {
            l.append("+\(cn.pas) " + (cn.court ?? Libelle.parties(cn.libelle).nom))
        }
        if let t = it.lance, let m = aide.minuteurs.first(where: { $0.id == t }) {
            l.append("lance " + (m.court ?? Libelle.parties(m.libelle).nom))
        }
        return l.joined(separator: "\u{00A0}· ")
    }

    private func seuil(_ s: Seuil) -> String {
        let nom = aide.compteurs.first { $0.id == s.compteur }.map { Libelle.parties($0.libelle).nom } ?? ""
        return (nom.isEmpty ? "compteur" : nom) + " ≥ \(s.n)"
    }

    private func blocRangee(_ b: Bloc, numero: Int?, profondeur: Int) -> some View {
        let ici = session?.passageCourant?.bloc == b.id
        let dernier = session.flatMap { s in s.chemin.lastIndex { $0.bloc == b.id } }
        let fait = session.flatMap { s in dernier.map { Fil.complet(s, aide: aide, index: $0) } } ?? false
        return Button { toucher(b.id) } label: {
            HStack(alignment: .top, spacing: 10) {
                NumeroBloc(numero: numero, decision: b.nature == .decision, ici: ici)
                VStack(alignment: .leading, spacing: 4) {
                    let pile = tailleTexte.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 6))
                    pile {
                        Text(b.titre.isEmpty ? (b.nature == .decision ? "Décision" : "Étapes") : b.titre)
                            .font(.ui(compacte ? Mesure.tBody : Mesure.tStep, .heavy, relativeTo: .headline))
                            .accessibilityValue(ici ? "ici" : "")
                        if compacte { if fait && !ici { Image(systemName: "checkmark").foregroundStyle(Color.Contrat.ok).accessibilityLabel("Fait") } }
                        else if ici { EtatPastille(mot: "Ici", symbole: "location.fill", couleur: Color.Contrat.act) }
                        else if fait { EtatPastille(mot: "Fait", symbole: "checkmark", couleur: Color.Contrat.ok) }
                    }
                    if compacte {
                        EmptyView()
                    } else if b.nature == .decision {
                        if let q = b.question, !q.isEmpty { Text(Markdown.attribue(q)).font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2) }
                    } else {
                        // P1-1 : la ligne entière, comme la PWA (`.pf-lb`, `.pf-r`, `.pf-q`) — le geste, sa précision (la
                        // dose), le mot du registre au bout, puis ce qu'elle fait et quand ; une revue a sa rangée.
                        let its = aide.items(du: b)
                        ForEach(Array(its.enumerated()), id: \.element.id) { k, it in
                            // La condition d'un groupe d'étapes (`.pf-gh`, « Si Chocs délivrés ≥ 3 : ») : une dose ne se lit
                            // jamais sans elle (relecture du lot 1).
                            if let se = it.aPartirDe, k == 0 || its[k - 1].aPartirDe != se {
                                Text("Si " + seuil(se) + " :").font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                                    .foregroundStyle(Color.Contrat.ink2).padding(.top, 2)
                            }
                            if let rv = it.revue {
                                Text("Revue\u{00A0}· " + (aide.bloc(rv)?.titre ?? "à tout moment"))
                                    .font(.ui(Mesure.tItem, .medium, relativeTo: .callout)).foregroundStyle(Color.Contrat.ink2)
                            } else {
                                VStack(alignment: .leading, spacing: 2) {
                                    // Le registre AU-DESSUS du texte (comme l'étape en session) : à droite, son mot figé
                                    // prenait la largeur et la dose se coupait (« 0,01 / mg/kg », essai iPad).
                                    if it.niveau != .ordinaire {
                                        Text(it.niveau == .critique ? "CRITIQUE" : "VIGILANCE").font(.ui(Mesure.tMeta, .heavy, relativeTo: .caption2))
                                            .foregroundStyle(it.niveau.teinte)
                                    }
                                    Text("\(Text(Markdown.attribue(it.faire)).foregroundStyle(Color.Contrat.ink))\(Text(it.attendu.isEmpty ? "" : " — \(Markdown.insecable(it.attendu))").foregroundStyle(Color.Contrat.ink2))")
                                        .font(.ui(Mesure.tItem, .medium, relativeTo: .callout)).clinique()
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    let q = quand(it)
                                    if !q.isEmpty {
                                        // « puis 3–5 min » : jamais coupé entre « 3– » et « 5 » (essai iPhone, bloc 4).
                                        Text(CompteRenduView.insecable(q)).font(.ui(Mesure.tMeta, .regular, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                                    }
                                }
                                .padding(.leading, it.aPartirDe == nil ? 0 : 10)
                            }
                        }
                        // Les jalons du bloc (`.pf-jl`), chacun avec sa condition.
                        ForEach(Array(b.jalons.enumerated()), id: \.offset) { _, j in
                            let cond = aide.conditionJalon(j)
                            Text(Markdown.attribue((j.mesure == .compte ? "Si " + cond : cond.prefix(1).uppercased() + cond.dropFirst())
                                                   + (j.texte.isEmpty ? "" : " : " + j.texte)))
                                .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            // L'environnement réduit jusqu'à 0,6 (RacineView) : ici une ligne passe à la ligne plutôt que de descendre
            // sous le plancher de 11 pt (« lance Cycle RCP » sortait à 7 pt, essai iPhone).
            .minimumScaleFactor(1)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.leading, retrait(profondeur))
        // Les filets entre blocs à la même longueur, quel que soit le retrait ou le numéro (essai iPhone).
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .listRowBackground(eclaire == b.id ? Color.Contrat.act.opacity(0.12)
                           // P2-7 : le bloc où l'on est sur le bleu doux, une décision sur l'ambre doux, le reste sur le travail.
                           : ici ? Color.Contrat.primarySoft : b.nature == .decision ? Color.Contrat.warnSoft : Color.Contrat.work)
        .id("b-" + b.id)
        .task(id: eclaire) {
            guard eclaire == b.id else { return }
            try? await Task.sleep(for: .milliseconds(900))
            eclaire = nil
        }
    }
}

/// Le numéro d'un bloc (`.pf-n` de la PWA, P2-7) : un carré arrondi gris foncé (`--sys`, chiffre `--sys-ink` 13,5/800),
/// bleu pour le bloc où l'on est ; une décision en losange ; l'éclair d'une complication en encre du système, jamais en rouge
/// (rien de permanent n'est rouge, règle 8).
struct NumeroBloc: View {
    let numero: Int?
    let decision: Bool
    var ici = false
    var body: some View {
        let fond = ici ? Color.Contrat.act : Color.Contrat.sys
        let encre = ici ? Color.Contrat.onPrimary : Color.Contrat.sysInk
        ZStack {
            if decision {
                RoundedRectangle(cornerRadius: Mesure.r1 / 2).rotation(.degrees(45)).fill(fond).frame(width: 21, height: 21)
            } else {
                RoundedRectangle(cornerRadius: Mesure.r1).fill(fond).frame(width: 28, height: 28)
            }
            if let n = numero { Text("\(n)").font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline)).monospacedDigit().foregroundStyle(encre) }
            else { Image(systemName: "bolt.fill").font(.ui(Mesure.tMeta, .bold, relativeTo: .caption)).foregroundStyle(encre) }
        }
        .frame(width: 30, height: 30)
        .accessibilityLabel(numero.map { "Bloc \($0)" } ?? "Complication")
    }
}

/// Un état en mot, avec son glyphe : jamais la couleur seule (règle 8).
struct EtatPastille: View {
    let mot: String
    let symbole: String
    let couleur: Color
    var body: some View {
        // Le glyphe collé au mot : un `Label` en liste écartait les deux de 20 pt (essai iPhone).
        HStack(spacing: 3) {
            Image(systemName: symbole).imageScale(.small)
            Text(mot)
        }
            .font(.ui(Mesure.tMeta, .bold, relativeTo: .caption))
            .fixedSize()
            .accessibilityElement(children: .combine)
            .foregroundStyle(couleur)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(couleur.opacity(0.12), in: .capsule)
    }
}

// MARK: - La Page

/// LA PAGE (A344, A392) : l'aide entière en document, telle qu'on l'imprime — cartouche, quand l'utiliser, les blocs
/// dans l'ordre du plan avec leurs suites écrites, les complications, les repères. Sur papier, en clair.
struct PageAide: View {
    let aide: Aide
    let plan: Plan
    @State private var pdf: URL?
    @State private var echec = false
    @Environment(Bibliotheque.self) private var bibliotheque

    var body: some View {
        ScrollView {
            DocumentAide(aide: aide, plan: plan, categorie: bibliotheque.categorie(aide.commun.categorie)?.nom ?? "")
                .padding(24)
                .frame(maxWidth: 760)
                .background { RoundedRectangle(cornerRadius: 12).fill(Color.Contrat.work).shadow(color: Color.Contrat.ombre, radius: 8, y: 2) }
                .padding()
                .frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if let pdf {
                    ShareLink(item: pdf) { Label("Imprimer ou enregistrer…", systemImage: "printer") }
                } else if echec {
                    // U40 : l'échec dit, jamais un sablier sans fin.
                    Label("PDF impossible à écrire", systemImage: "exclamationmark.triangle").foregroundStyle(Color.Contrat.warn)
                } else {
                    ProgressView()
                }
            }
        }
        .task(id: aide.id) { pdf = PDFPapier.ecrire(DocumentAide(aide: aide, plan: plan, categorie: bibliotheque.categorie(aide.commun.categorie)?.nom ?? ""), nom: Echange.nomDeFichier(aide.commun.code.isEmpty ? "aide" : aide.commun.code)); echec = pdf == nil }
    }
}

struct DocumentAide: View {
    let aide: Aide
    let plan: Plan
    /// Le nom de la catégorie, passé par la vue (le PDF se rend hors de l'environnement de l'app).
    var categorie = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                // Le sur-titre de la Page (`svCartoucheHtml`, A1109) : la catégorie, le code, le statut, en capitales 12/700.
                Text([categorie, aide.commun.code, aide.commun.statut.mot, aide.commun.valideLe.isEmpty ? "" : AideView.valideeTxt(aide.commun.valideLe)]
                    .filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                    .font(.ui(Mesure.tCap, .bold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                Text(aide.titre).font(.titre(Mesure.tStepL, relativeTo: .largeTitle))
                if !aide.commun.discriminant.isEmpty { Text(aide.commun.discriminant).font(.ui(Mesure.tStep, .semibold, relativeTo: .title3)).foregroundStyle(Color.Contrat.ink2) }
            }
            // « Ne pas oublier » (★, `.pg-mem`) en tête, en rouge : ce qui tue si on l'oublie (P2-8).
            let memoire = aide.items.filter(\.memoire)
            if !memoire.isEmpty {
                section("Ne pas oublier", couleur: Color.Contrat.crit) { ForEach(memoire) { LigneItem(item: $0) } }
            }
            let criteres = aide.items(role: .critere)
            let ddx = aide.items(role: .differentiel)
            // Quand l'utiliser et les diagnostics différentiels côte à côte quand la largeur le permet.
            if !criteres.isEmpty || !ddx.isEmpty {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 18) {
                        if !criteres.isEmpty { section("Quand l’utiliser") { Criteres(items: criteres) }.frame(minWidth: 300, idealWidth: 300, maxWidth: .infinity, alignment: .leading) }
                        if !ddx.isEmpty { section("Diagnostics différentiels") { ForEach(ddx) { LigneItem(item: $0) } }.frame(minWidth: 300, idealWidth: 300, maxWidth: .infinity, alignment: .leading) }
                    }
                    VStack(alignment: .leading, spacing: 18) {
                        if !criteres.isEmpty { section("Quand l’utiliser") { Criteres(items: criteres) } }
                        if !ddx.isEmpty { section("Diagnostics différentiels") { ForEach(ddx) { LigneItem(item: $0) } } }
                    }
                }
            }
            ForEach(plan.ordre, id: \.self) { id in
                if let b = aide.bloc(id) { blocDoc(b, numero: plan.numero(id)) }
            }
            let horsTronc = aide.excursions.compactMap { cx in plan.numero(cx.cible) == nil ? aide.bloc(cx.cible) : nil }
            if !horsTronc.isEmpty {
                section("À tout moment") { ForEach(horsTronc) { blocDoc($0, numero: nil) } }
            }
            let reperes = aide.items(role: .repere)
            if !reperes.isEmpty {
                section("Repères posologiques") { ForEach(reperes) { LigneItem(item: $0) } }
            }
            if !aide.local.isEmpty { section("Contexte local") { Text(aide.local) } }
            Text("Support de contenu rédigé et validé par son auteur ; l’application ne calcule rien.")
                .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.Contrat.work)
    }

    private func section<C: View>(_ titre: String, couleur: Color = Color.Contrat.ink, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titre).font(.ui(Mesure.tStep, .bold, relativeTo: .title3)).foregroundStyle(couleur)
            Rectangle().fill(Color.Contrat.line).frame(height: 1)
            c()
        }
    }

    private func blocDoc(_ b: Bloc, numero: Int?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                NumeroBloc(numero: numero, decision: b.nature == .decision)
                Text(b.titre).font(.ui(Mesure.tItem, .bold, relativeTo: .headline))
            }
            if b.nature == .decision {
                if let q = b.question, !q.isEmpty { Text(Markdown.attribue(q)).italic() }
                ForEach(Array((b.options ?? []).enumerated()), id: \.offset) { i, o in
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(i + 1). \(o.libelle.isEmpty ? "Option \(i + 1)" : o.libelle)").fontWeight(.semibold)
                        Spacer()
                        Text(suite(o.cible)).foregroundStyle(Color.Contrat.ink2)
                    }
                }
            } else {
                ForEach(Array(aide.items(du: b).enumerated()), id: \.element.id) { i, it in
                    if it.revue == nil {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(i + 1).").monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                            LigneItem(item: it)
                        }
                    }
                }
                if let s = b.suivant { Text(suite(s)).font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2) }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: Mesure.r1).strokeBorder(Color.Contrat.workLine, lineWidth: 1))
    }

    private func suite(_ cible: String?) -> String {
        guard let c = cible, let b = aide.bloc(c) else { return "puis fin de l’algorithme" }
        return "vers " + (plan.numero(c).map { "le bloc \($0)\u{00A0}: " } ?? "") + "« \(b.titre) »"
    }
}

// MARK: - Le Schéma

/// LE SCHÉMA : l'organigramme en couches (géométrie du noyau, `Schema.dessin`), les arêtes tracées à angle droit,
/// pleines vers le bas, pointillées en retour (une boucle). Le pincer zoome ; « Largeur » ajuste au cadre (A1075).
/// En session, le bloc courant est entouré, un bloc fait porte ✓ — et toucher un bloc ouvre son aperçu.
struct SchemaAide: View {
    let aide: Aide
    let session: Session?
    let toucher: (String) -> Void
    @State private var zoom: CGFloat?
    @State private var pince: CGFloat = 1

    var body: some View {
        let d = Schema.dessin(aide)
        GeometryReader { geo in
            // La largeur du dessin compte les couloirs des retours, à droite des blocs : sans eux, leur remontée sortait du cadre.
            let L = max(CGFloat(d.schema.largeur), bordDroit(d.schema)), H = CGFloat(d.schema.hauteur)
            let ajuste = min(1, max(0.25, (geo.size.width - 16) / max(1, L)))
            let z = min(4, max(0.25, (zoom ?? ajuste) * pince))
            ScrollView([.horizontal, .vertical]) {
                dessin(d.schema, d.contenus)
                    .frame(width: L, height: H)
                    .scaleEffect(z, anchor: .topLeading)
                    .frame(width: L * z, height: H * z, alignment: .topLeading)
                    .padding(8)
            }
            // Le fond du contrat, pas le noir du système (essai iPhone en sombre).
            .background(Color.Contrat.amb)
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { pince = $0.magnification }
                    .onEnded { v in zoom = min(4, max(0.25, (zoom ?? ajuste) * v.magnification)); pince = 1 }
            )
            // Couché, la barre de zoom passe en colonne à droite : en bas, elle couvrait les réponses à l'ouverture
            // (essai iPhone, peu de hauteur).
            .safeAreaInset(edge: .bottom) { if !couche(geo.size) { barreZoom(z, ajuste, colonne: false) } }
            .safeAreaInset(edge: .trailing) { if couche(geo.size) { barreZoom(z, ajuste, colonne: true).padding(.trailing, 4) } }
        }
    }

    private func couche(_ t: CGSize) -> Bool { t.width > t.height && t.height < 500 }

    private func barreZoom(_ z: CGFloat, _ ajuste: CGFloat, colonne: Bool) -> some View {
        let pile = colonne ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        return pile {
            Button("Réduire", systemImage: "minus") { zoom = max(0.25, (zoom ?? ajuste) / 1.25) }
            Text("\(Int((z * 100).rounded())) %").monospacedDigit().frame(minWidth: 56)
            Button("Agrandir", systemImage: "plus") { zoom = min(4, (zoom ?? ajuste) * 1.25) }
            Button("Largeur", systemImage: "arrow.left.and.right") { zoom = nil }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.pwaContour)
        .padding(8)
        .background { RoundedRectangle(cornerRadius: 26).fill(Color.Contrat.work).shadow(color: Color.Contrat.ombre, radius: 8, y: 6) }
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.Contrat.workLine, lineWidth: 1))
    }

    /// La taille du dessin à l'échelle 1, et le dessin seul (`SchemaReduit`).
    var mesure: CGSize {
        let s = Schema.dessin(aide).schema
        return CGSize(width: max(CGFloat(s.largeur), bordDroit(s)), height: CGFloat(s.hauteur))
    }
    var planche: some View { let d = Schema.dessin(aide); return dessin(d.schema, d.contenus) }

    private func dessin(_ s: Schema, _ c: [String: Schema.Contenu]) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { ctx, _ in aretes(ctx, s) }
            ForEach(Array(s.cadres.keys), id: \.self) { id in
                if let b = aide.bloc(id), let r = s.cadres[id], let ct = c[id] {
                    NoeudSchema(bloc: b, contenu: ct, depart: id == s.depart, complication: s.complications.contains(id),
                                ici: session?.passageCourant?.bloc == id, fait: fait(id))
                        .frame(width: r.l, height: r.h)
                        .offset(x: r.x, y: r.y)
                        .onTapGesture { toucher(id) }
                }
            }
            ForEach(Array(s.aretes.enumerated()), id: \.offset) { _, a in
                if !a.libelle.isEmpty, let p = s.cadres[a.de], let q = s.cadres[a.vers] {
                    let pt = libellePos(a, p, q, s)
                    Text(a.libelle)
                        .font(.uiFixe(9.5, .semibold))
                        .lineLimit(1).truncationMode(.tail)
                        .foregroundStyle(Color.Contrat.warn)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color.Contrat.work, in: .capsule)
                        .overlay(Capsule().strokeBorder(Color.Contrat.warn.opacity(0.7), lineWidth: 1))
                        .fixedSize(horizontal: a.sorte != .avant, vertical: true)
                        .frame(maxWidth: a.sorte == .avant ? max(40, q.l - 12) : nil)
                        .position(x: pt.x, y: pt.y)
                }
            }
        }
    }

    private func fait(_ id: String) -> Bool {
        guard let s = session, let i = s.chemin.lastIndex(where: { $0.bloc == id }) else { return false }
        return Fil.complet(s, aide: aide, index: i)
    }

    /// Le point de sortie d'une arête vers le bas : les sorties d'une même source réparties sur son bas, dans l'ordre
    /// des cibles de gauche à droite (`flowRoute`).
    private func sortie(_ a: Schema.Arete, _ s: Schema) -> CGFloat {
        guard let p = s.cadres[a.de] else { return 0 }
        let soeurs = s.aretes.filter { $0.de == a.de && $0.sorte == .avant }.sorted { (s.cadres[$0.vers]?.x ?? 0) < (s.cadres[$1.vers]?.x ?? 0) }
        let k = soeurs.firstIndex(of: a) ?? 0
        return p.x + p.l * Double(k + 1) / Double(soeurs.count + 1)
    }

    private func entree(_ a: Schema.Arete, _ s: Schema) -> CGFloat {
        guard let q = s.cadres[a.vers] else { return 0 }
        let soeurs = s.aretes.filter { $0.vers == a.vers && $0.sorte == .avant }.sorted { (s.cadres[$0.de]?.x ?? 0) < (s.cadres[$1.de]?.x ?? 0) }
        let k = soeurs.firstIndex(of: a) ?? 0
        return q.x + min(q.l - 8, q.l * Double(k + 1) / Double(soeurs.count + 1) + 6)
    }

    private func libellePos(_ a: Schema.Arete, _ p: Schema.Cadre, _ q: Schema.Cadre, _ s: Schema) -> CGPoint {
        switch a.sorte {
        // Sur la descente vers SA cible, pas sous la source : les réponses d'une question ne se chevauchent plus.
        case .avant: return CGPoint(x: entree(a, s), y: q.y - max(10, (q.y - p.bas) / 4))
        case .retour: return CGPoint(x: couloir(a, s), y: (p.y + p.h / 2 + q.y + q.h / 2) / 2)
        case .laterale: return CGPoint(x: (p.milieuX + q.milieuX) / 2, y: p.y + p.h / 2 - 12)
        }
    }

    /// Le bord droit utile : le plus lointain couloir de retour, plus la place de son trait et de son étiquette.
    private func bordDroit(_ s: Schema) -> CGFloat {
        s.aretes.filter { $0.sorte == .retour }.map { CGFloat(couloir($0, s)) + 14 }.max() ?? 0
    }

    /// La remontée d'un retour passe à droite de tout bloc qu'elle longe, un couloir par retour.
    private func couloir(_ a: Schema.Arete, _ s: Schema) -> CGFloat {
        guard let p = s.cadres[a.de], let q = s.cadres[a.vers] else { return 0 }
        let lo = min(p.y, q.y), hi = max(p.bas, q.bas)
        let droite = s.cadres.values.filter { $0.y < hi && $0.bas > lo }.map { $0.x + $0.l }.max() ?? (p.x + p.l)
        let k = s.aretes.filter { $0.sorte == .retour }.firstIndex(of: a) ?? 0
        return droite + 18 + Double(k) * 16
    }

    private func aretes(_ ctx: GraphicsContext, _ s: Schema) {
        let gris = Color.Contrat.ink2, ambre = Color.Contrat.warn
        for a in s.aretes {
            guard let p = s.cadres[a.de], let q = s.cadres[a.vers] else { continue }
            var path = Path()
            let fin: CGPoint, dir: CGVector
            switch a.sorte {
            case .avant:
                let x1 = sortie(a, s), x2 = entree(a, s), ym = p.bas + (q.y - p.bas) / 2
                path.move(to: CGPoint(x: x1, y: p.bas))
                path.addLine(to: CGPoint(x: x1, y: ym))
                path.addLine(to: CGPoint(x: x2, y: ym))
                path.addLine(to: CGPoint(x: x2, y: q.y))
                fin = CGPoint(x: x2, y: q.y); dir = CGVector(dx: 0, dy: 1)
            case .retour:
                let bx = couloir(a, s), y1 = p.y + p.h * 0.6, y2 = q.y + q.h * 0.4
                path.move(to: CGPoint(x: p.x + p.l, y: y1))
                path.addLine(to: CGPoint(x: bx, y: y1))
                path.addLine(to: CGPoint(x: bx, y: y2))
                path.addLine(to: CGPoint(x: q.x + q.l, y: y2))
                fin = CGPoint(x: q.x + q.l, y: y2); dir = CGVector(dx: -1, dy: 0)
            case .laterale:
                let versDroite = q.x > p.x, y = p.y + p.h / 2
                let x1 = versDroite ? p.x + p.l : p.x, x2 = versDroite ? q.x : q.x + q.l
                path.move(to: CGPoint(x: x1, y: y))
                path.addLine(to: CGPoint(x: x2, y: y))
                fin = CGPoint(x: x2, y: y); dir = CGVector(dx: versDroite ? 1 : -1, dy: 0)
            }
            let retour = a.sorte == .retour
            ctx.stroke(path, with: .color(retour ? ambre : gris),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round, dash: retour ? [5, 4] : []))
            var tete = Path()
            let px = CGVector(dx: -dir.dy, dy: dir.dx)
            tete.move(to: fin)
            tete.addLine(to: CGPoint(x: fin.x - dir.dx * 8 + px.dx * 4.5, y: fin.y - dir.dy * 8 + px.dy * 4.5))
            tete.addLine(to: CGPoint(x: fin.x - dir.dx * 8 - px.dx * 4.5, y: fin.y - dir.dy * 8 - px.dy * 4.5))
            tete.closeSubpath()
            ctx.fill(tete, with: .color(retour ? ambre : gris))
        }
    }
}

/// Le schéma entier, réduit à la largeur donnée : on le regarde, un toucher ouvre la vue d'ensemble.
struct SchemaReduit: View {
    let aide: Aide
    @State private var place: CGFloat = 0
    var body: some View {
        let v = SchemaAide(aide: aide, session: nil) { _ in }
        let t = v.mesure
        let z = place > 0 ? min(1, place / max(1, t.width)) : 0.5
        Color.clear
            .frame(maxWidth: .infinity).frame(height: t.height * z)
            .overlay(alignment: .top) {
                v.planche.frame(width: t.width, height: t.height).scaleEffect(z, anchor: .topLeading)
                    .frame(width: t.width * z, height: t.height * z, alignment: .topLeading)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { place = $0 }
            .allowsHitTesting(false)
    }
}


/// Un bloc du schéma : bandeau (« DÉPART », « ⚡ À TOUT MOMENT »), titre, lignes enroulées. Une complication est en
/// registre alerte en CONTOUR (v4.26.1) ; la couleur n'est jamais seule.
struct NoeudSchema: View {
    let bloc: Bloc
    let contenu: Schema.Contenu
    let depart: Bool
    let complication: Bool
    let ici: Bool
    let fait: Bool

    var body: some View {
        let dec = bloc.nature == .decision
        let bord: Color = complication ? Color.Contrat.crit : (dec ? Color.Contrat.warn.opacity(0.6) : Color.Contrat.ink2.opacity(0.4))
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 2) {
                if depart { bandeau("DÉPART", nil, Color.Contrat.act, plein: true) }
                if complication { bandeau("À TOUT MOMENT", "bolt.fill", Color.Contrat.crit, plein: false) }
                Text(contenu.titre.joined(separator: " "))
                    .font(.uiFixe(11.5, .bold))
                    .foregroundStyle(complication ? Color.Contrat.crit : (dec ? Color.Contrat.warn : Color.Contrat.ink))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 4)
            .frame(height: contenu.hauteurTete)
            .background(complication ? Color.Contrat.crit.opacity(0.08) : (dec ? Color.Contrat.warn.opacity(0.12) : Color.Contrat.act.opacity(0.08)))
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(contenu.lignes.enumerated()), id: \.offset) { _, l in ligne(l) }
            }
            .padding(.vertical, Schema.hpad)
            .padding(.horizontal, 10)
            Spacer(minLength: 0)
        }
        .background(Color.Contrat.work, in: .rect(cornerRadius: 10))
        .clipShape(.rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(bord, lineWidth: 1.5))
        .overlay {
            if ici { RoundedRectangle(cornerRadius: 13).strokeBorder(Color.Contrat.act, lineWidth: 3).padding(-4) }
        }
        .overlay(alignment: .topTrailing) {
            if fait {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.Contrat.onPrimary, Color.Contrat.ok).font(.ui(Mesure.tItem, .medium, relativeTo: .body)).offset(x: 6, y: -6)
                    .accessibilityLabel("Fait")
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(ici ? "Ici" : "Voir l’aperçu")
    }

    private func bandeau(_ mot: String, _ symbole: String?, _ c: Color, plein: Bool) -> some View {
        HStack(spacing: 3) {
            if let symbole { Image(systemName: symbole) }
            Text(mot)
        }
        .font(.uiFixe(8.5, .bold))
        .foregroundStyle(plein ? Color.Contrat.onPrimary : c)
        .padding(.horizontal, 8).frame(height: 14)
        .background(plein ? c : Color.clear, in: .capsule)
        .overlay(Capsule().strokeBorder(c, lineWidth: plein ? 0 : 1.1))
    }

    @ViewBuilder
    private func ligne(_ l: Schema.Contenu.Ligne) -> some View {
        Group {
            switch l.sorte {
            case .question:
                Text(l.texte).italic().foregroundStyle(Color.Contrat.warn)
            case .option(let n):
                Text(l.premiere ? "\(n). \(l.texte)" : l.texte).foregroundStyle(Color.Contrat.warn).padding(.leading, l.premiere ? 0 : 10)
            case .etape(let n, let niv):
                Text(l.premiere ? "\(n). \(l.texte)" : l.texte)
                    .font(.uiFixe(10.5, niv == .ordinaire ? .medium : .bold))
                    .foregroundStyle(niv == .ordinaire ? Color.Contrat.ink : niv.teinte)
                    .padding(.leading, l.premiere ? 0 : 10)
            case .suite:
                Text(l.texte).foregroundStyle(Color.Contrat.ink2)
            }
        }
        .font(.uiFixe(10.5, .medium))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(height: Schema.lh, alignment: .leading)
    }
}

// MARK: - Le fil

/// LE FIL (A1206) : le parcours sur une ligne, sous la tête de la session — ce qui est fait, ICI, les suites. Toucher
/// une pastille ouvre son aperçu ; ICI ramène au bloc ; « Reprendre n » sort de la complication ; la porte de droite
/// ouvre « Tout voir ». Il ne calcule rien (`Fil`, vérifié contre la PWA).
struct FilView: View {
    let fil: Fil
    let regarde: Apercu?
    /// « 5/16 » : les étapes faites sur celles du parcours, à droite du fil.
    let compte: (faites: Int, total: Int)
    let apercu: (Apercu) -> Void
    let ici: () -> Void
    let reprendre: () -> Void
    let toutVoir: () -> Void
    /// La place d'ICI dans le fil, la largeur du fil et celle de sa vue (`caler`). Dans une boîte, pas dans des `@State` :
    /// écrites par les mesures au premier affichage, elles relançaient la mise en page de toute la session (profil
    /// Release de « Démarrer », eb8e597). Le premier affichage cale le fil sur sa fin sans rien mesurer
    /// (`defaultScrollAnchor`) ; les mesures ne font défiler que si ICI n'y tient pas.
    @State private var m = MesuresFil()
    final class MesuresFil { var iciX: CGFloat = 0; var contenu: CGFloat = 0; var vue: CGFloat = 0 }

    var body: some View {
        HStack(spacing: 8) {
            ScrollViewReader { defiler in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(Array(fil.unites.enumerated()), id: \.offset) { k, u in
                            if !estReprise(u) && !estChoixFixe(u) {
                                if k > 0 { trait }
                                if case .ici = u {
                                    unite(u).id(k)
                                        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("fil")).minX } action: { m.iciX = $0; siBesoin(defiler) }
                                } else {
                                    unite(u).id(k)
                                }
                            }
                        }
                        // La fin du fil, hors du fondu : on cale le fil sur elle (`filIciVoir`, A1222).
                        Color.clear.frame(width: 12, height: 1).id("fin")
                    }
                    .padding(.leading, 12)
                    .coordinateSpace(.named("fil"))
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { m.contenu = $0; siBesoin(defiler) }
                }
                .defaultScrollAnchor(.trailing)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { m.vue = $0; siBesoin(defiler) }
                // Un fondu aux deux bords (`.fil-r.fd-l`, A1222) : ce qui dépasse se devine au lieu d'être coupé net (une
                // troisième réponse, la première puce d'une complication).
                .mask {
                    HStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing).frame(width: 12)
                        Color.black
                        LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 12)
                    }
                }
                // Calé sur sa FIN, plus centré sur ICI : centré, une 3ᵉ réponse d'une décision restait hors de l'écran, un
                // « o » estompé après la 2ᵉ (essai iPhone, fd3cdfa). Ce qui suit ICI (une suite, un choix) est toujours la
                // dernière unité ; caler la fin garde ICI et ses suites, le passé glisse sous le fondu de gauche.
                // ICI passe d'abord (A1222) : si ICI et ce qui le suit ne tiennent pas ensemble, ICI au bord gauche.
                .onChange(of: fil) { _, _ in withAnimation { caler(defiler) } }
            }
            // « Reprendre » hors du défilement, toujours entier : au bout du fil il était coupé net (« Repre ») contre
            // « 5/12 étapes » (capture iPhone, complication de l'Anaphylaxie).
            // Les réponses d'une décision, HORS du défilement et serrées : dans le fil, la 3ᵉ restait rognée ou sous le
            // fondu, sans rien qui dise qu'elle existait (essai iPhone, debout et couché). Toujours entières, au bout.
            ForEach(Array(fil.unites.enumerated()).filter { estChoixFixe($0.element) }, id: \.offset) { _, u in
                HStack(spacing: 4) {
                    trait
                    unite(u)
                }
                .fixedSize()
            }
            ForEach(Array(fil.unites.enumerated()).filter { estReprise($0.element) }, id: \.offset) { _, u in
                unite(u).fixedSize()
            }
            if compte.total > 0 {
                Text("\(compte.faites)/\(compte.total)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                    .lineLimit(1).fixedSize()
                    .accessibilityLabel("\(compte.faites) étapes faites sur \(compte.total)")
            }
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Parcours")
    }

    /// `filIciVoir` : la fin du fil si ICI et ses suites tiennent dans la vue (le passé sous le fondu de gauche) ;
    /// sinon ICI, à 12 pt du bord gauche — ICI ne sort jamais de l'écran.
    private func caler(_ defiler: ScrollViewProxy) {
        let k = fil.unites.firstIndex { if case .ici = $0 { return true } else { return false } }
        if let k, m.vue > 0, m.contenu - m.iciX + 12 > m.vue {
            defiler.scrollTo(k, anchor: UnitPoint(x: min(0.5, 12 / m.vue), y: 0.5))
        } else {
            defiler.scrollTo("fin", anchor: .trailing)
        }
    }

    /// Après une mesure : ne défile que si ICI et ce qui le suit ne tiennent pas dans la vue (sinon la fin, déjà posée
    /// par `defaultScrollAnchor`, est juste).
    private func siBesoin(_ defiler: ScrollViewProxy) {
        guard m.vue > 0, m.contenu > 0, m.contenu - m.iciX + 12 > m.vue else { return }
        caler(defiler)
    }

    private func estReprise(_ u: Fil.Unite) -> Bool { if case .reprise = u { return true } else { return false } }
    /// Deux ou trois réponses : posées au bout, hors du défilement (au-delà, « n suites › » tient déjà dans le fil).
    private func estChoixFixe(_ u: Fil.Unite) -> Bool { if case .choix(let o) = u { return o.count >= 2 && o.count <= 3 } else { return false } }


    private var trait: some View { Capsule().fill(Color.Contrat.lineStrong).frame(width: 8, height: 2).accessibilityHidden(true) }

    @ViewBuilder
    private func unite(_ u: Fil.Unite) -> some View {
        switch u {
        case .passe(let p):
            pastille(p, etat: p.fait ? .fait : .aFaire, badge: nil) { apercu(Apercu(bloc: p.bloc, index: p.index)) }
                .accessibilityLabel("\(nom(p)), \(p.fait ? "fait" : "pas terminé") — voir l’aperçu")
        case .boucle(let de, let a, let fois, _, _):
            Label("\(de.map(String.init) ?? "⚡\u{FE0E}")→\(a.map(String.init) ?? "⚡\u{FE0E}") ×\(fois)", systemImage: "arrow.triangle.2.circlepath")
                .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                .accessibilityLabel("Boucle des blocs \(de.map(String.init) ?? "") à \(a.map(String.init) ?? ""), \(fois) fois")
        case .points(let n, _):
            // « 4 ✓ » : les passages anciens, repliés ; la vue d'ensemble les montre.
            Button(action: toutVoir) {
                HStack(spacing: 2) {
                    Text("\(n)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit()
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(Color.Contrat.ok)
                .padding(.horizontal, 8).frame(height: 32)
                .background(Color.Contrat.okSoft, in: .rect(cornerRadius: 11))
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.appui(0.9))
            .accessibilityLabel("\(n) passage\(n > 1 ? "s" : "") fait\(n > 1 ? "s" : ""), voir la vue d’ensemble")
        case .ici(let p, let rang, let total):
            pastille(p, etat: .ici, badge: total > 1 ? "×\(rang)" : nil, action: ici)
                .accessibilityLabel("Ici : \(nom(p))\(total > 1 ? ", passage \(rang) sur \(total)" : "") — revenir à sa carte")
        case .reprise(_, let n):
            // Le retour au bloc d'où l'on vient : une suite comme une autre, en pointillé ; la touche verte du panneau fait pareil.
            Button(action: reprendre) {
                HStack(spacing: 2) {
                    Image(systemName: "arrow.uturn.backward").font(.system(size: 13, weight: .semibold))
                    if let n { Text("\(n)").font(.ui(Mesure.tItem, .semibold)).monospacedDigit() }
                }
                .foregroundStyle(Color.Contrat.ok)
                .padding(.horizontal, 8).frame(minWidth: 32).frame(height: 32)
                .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(Color.Contrat.ok, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])))
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.appui(0.9))
            .accessibilityLabel("Reprendre\(n.map { " au bloc \($0)" } ?? "")")
        case .suite(let p):
            pastille(p, etat: .suite, badge: nil) { apercu(Apercu(bloc: p.bloc, index: nil)) }
                .accessibilityLabel("Suite : \(nom(p))\(p.deja ? ", déjà parcouru" : "") — voir l’aperçu")
        case .choix(let opts):
            if opts.count > 3 {
                Button("\(opts.count) suites ›", action: toutVoir).font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).buttonStyle(.pwaContour).controlSize(.small)
            } else {
                HStack(spacing: opts.count > 2 ? 2 : 4) {
                    ForEach(Array(opts.enumerated()), id: \.offset) { k, o in
                        if k > 0 { Text("ou").font(.ui(Mesure.tCap, .medium, relativeTo: .caption2)).foregroundStyle(Color.Contrat.ink2) }
                        pastille(o, etat: .suite, badge: nil, serre: opts.count > 2) { apercu(Apercu(bloc: o.bloc, index: nil)) }
                            .accessibilityLabel("Suite possible : \(nom(o))\(o.deja ? ", déjà parcouru" : "") — voir l’aperçu")
                    }
                }
            }
        }
    }

    private enum Etat { case fait, aFaire, ici, suite }

    private func nom(_ p: Fil.Pas) -> String { p.numero.map { "Bloc \($0)" } ?? "Complication" }

    /// Une pastille du fil : ICI pleine (36 pt), un passage fait en creux avec sa coche, une suite en pointillé. Une décision a
    /// deux coins ronds, une complication est ambre et porte l'éclair. 44 pt de haut au toucher.
    private func pastille(_ p: Fil.Pas, etat: Etat, badge: String?, serre: Bool = false, action: @escaping () -> Void) -> some View {
        let regardee = regarde?.bloc == p.bloc && regarde?.index == p.index
        let cote: CGFloat = etat == .ici ? 36 : 32
        let forme = p.decision
            ? UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 5, bottomTrailingRadius: 16, topTrailingRadius: 5)
            : UnevenRoundedRectangle(topLeadingRadius: 11, bottomLeadingRadius: 11, bottomTrailingRadius: 11, topTrailingRadius: 11)
        let pleine = p.complication ? Color.Contrat.warnLine : Color.Contrat.act
        return Button(action: action) {
            HStack(spacing: 2) {
                if p.deja && etat == .suite { Image(systemName: "arrow.counterclockwise").font(.system(size: 11, weight: .bold)) }
                if let n = p.numero { Text("\(n)").font(.ui(Mesure.tItem, etat == .ici ? .bold : .semibold)).monospacedDigit() }
                else { Image(systemName: "bolt.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(etat == .ici ? Color.Contrat.onPrimary : Color.Contrat.warn) }
            }
            .foregroundStyle(etat == .ici ? Color.Contrat.onPrimary : etat == .fait ? Color.Contrat.ink : Color.Contrat.ink2)
            .padding(.horizontal, serre ? 2 : 6)
            .frame(minWidth: cote, minHeight: cote)
            .background {
                switch etat {
                case .ici: forme.fill(pleine)
                case .fait: forme.fill(Color.Contrat.work).overlay(forme.strokeBorder(Color.Contrat.lineStrong, lineWidth: 1))
                case .aFaire, .suite: forme.strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if etat == .fait {
                    Image(systemName: "checkmark").font(.system(size: 8, weight: .heavy)).foregroundStyle(.white)
                        .frame(width: 16, height: 16).background(Color.Contrat.ok, in: .circle)
                        .overlay(Circle().strokeBorder(Color.Contrat.amb, lineWidth: 2))
                        .offset(x: 5, y: 5)
                }
            }
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge).font(.ui(11, .semibold)).foregroundStyle(Color.Contrat.ink).padding(.horizontal, 3)
                        .background(Color.Contrat.work, in: .capsule).offset(x: 6, y: -6)
                }
            }
            .overlay { if regardee { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.Contrat.act, lineWidth: 2).padding(-4) } }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.appui(0.9))
    }
}

// MARK: - L'aperçu

/// L'APERÇU D'UN BLOC (A1207) : regarder un autre bloc sans quitter le sien. Aucune commande — ni case, ni compte :
/// regarder ne coche rien et ne change pas le parcours. Deux sorties : « Revenir au bloc n », et, pour un bloc jamais
/// atteint, « Aller à ce bloc ».
struct ApercuView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var dismiss
    let aideId: String
    let apercu: Apercu
    /// Appelé après « Aller à ce bloc » (pour refermer aussi « Tout voir »).
    var apresAller: () -> Void = {}
    /// Appelé après « Revenir au bloc n » : ouvert depuis « Tout voir », le retour referme aussi « Tout voir » — il
    /// fallait toucher deux fois (relevé de fluidité, 7).
    var apresRetour: () -> Void = {}
    /// Posé SUR PLACE à la place du bloc (session, A1207 et A1214 : l'aperçu glisse, le fil et le quai restent) : ce qui
    /// le referme, au lieu de `dismiss` (qui fermerait la session).
    var fermeture: (() -> Void)? = nil
    private func fermer() { if let fermeture { fermeture() } else { dismiss() } }
    /// La hauteur du contenu : la feuille s'y cale (essai iPad : à `.medium`, un bloc de deux étapes laissait la moitié
    /// de la feuille vide ; un long bloc s'ouvre à `.large`).
    @State private var hContenu: CGFloat = 0

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let b = aide.bloc(apercu.bloc) {
            let s = bibliotheque.session(pour: aide)
            let plan = Plan(aide)
            let n = plan.numero(b.id)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Text("Aperçu").etiquette(fond: Color.Contrat.amb2, encre: Color.Contrat.ink)
                        Text(pourquoi(s, aide, n)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                    Text(b.titre.isEmpty ? (b.nature == .decision ? "Décision" : "Étapes") : b.titre).font(.ui(Mesure.tStepL, .bold)).foregroundStyle(Color.Contrat.ink)
                        .accessibilityAddTraits(.isHeader)
                    if b.nature == .decision { decision(b, aide, plan, s) } else { etapes(b, aide, s) }
                    VStack(spacing: 10) {
                        Button { fermer(); apresRetour() } label: {
                            Text(retour(s, aide, plan)).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.pwaPlein)
                        if let s, s.passageCourant?.bloc != b.id, !s.chemin.contains(where: { $0.bloc == b.id }), b.nature != .revue {
                            Button {
                                bibliotheque.modifier(aide) { _ = $0.allerA(b.id, aide: aide, t: .now) }
                                fermer()
                                apresAller()
                            } label: {
                                Text("Aller à ce bloc").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.pwaContour)
                        }
                    }
                    .padding(.top, 6)
                    Text("Regarder ne coche rien et ne change pas le parcours.").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .frame(maxWidth: .infinity)
                }
                .padding(16)
                .padding(.top, 4)
                .frame(maxWidth: 760).frame(maxWidth: .infinity)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hContenu = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.Contrat.amb)
            .presentationDetents(hContenu > 0 ? Set([PresentationDetent.height(max(220, hContenu)), .large]) : Set([PresentationDetent.medium, .large]))
        }
    }

    private func pourquoi(_ s: Session?, _ aide: Aide, _ n: Int?) -> String {
        var t = n.map { "Bloc \($0)\u{00A0}· " } ?? ""
        guard let s else { return t + "pas encore atteint" }
        if let i = apercu.index, s.chemin.indices.contains(i) {
            let id = s.chemin[i].bloc
            let total = s.chemin.filter { $0.bloc == id }.count, rang = s.chemin[...i].filter { $0.bloc == id }.count
            t += Fil.complet(s, aide: aide, index: i) ? "fait" : "pas terminé"
            if total > 1 { t += "\u{00A0}· passage \(rang)/\(total)" }
        } else {
            t += s.chemin.contains { $0.bloc == apercu.bloc } ? "déjà parcouru" : "pas encore atteint"
        }
        return t
    }

    private func retour(_ s: Session?, _ aide: Aide, _ plan: Plan) -> String {
        guard let p = s?.passageCourant else { return "Fermer" }
        if let n = plan.numero(p.bloc) { return "Revenir au bloc \(n)" }
        return "Revenir à « \(aide.bloc(p.bloc)?.titre ?? "l’aide") »"
    }

    /// La réponse donnée à ce passage d'une décision : le passage suivant, hors excursion (`decTaken`).
    private func prise(_ b: Bloc, _ s: Session?) -> Int? {
        guard let s, let i = apercu.index,
              let j = s.chemin.indices.first(where: { $0 > i && s.ancres[s.chemin[$0].visite] == nil }) else { return nil }
        return (b.options ?? []).firstIndex { $0.cible == s.chemin[j].bloc }
    }

    private func decision(_ b: Bloc, _ aide: Aide, _ plan: Plan, _ s: Session?) -> some View {
        let pris = prise(b, s)
        return VStack(alignment: .leading, spacing: 8) {
            if let q = b.question, !q.isEmpty { Text(Markdown.attribue(q)).font(.ui(Mesure.tStep, .regular)).foregroundStyle(Color.Contrat.ink) }
            VStack(spacing: 0) {
                ForEach(Array((b.options ?? []).enumerated()), id: \.offset) { i, o in
                    if i > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 16) }
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        if pris == i { Image(systemName: "checkmark").foregroundStyle(Color.Contrat.ok).accessibilityLabel("Réponse donnée") }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(o.libelle.isEmpty ? "Option \(i + 1)" : o.libelle).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                            Text(cible(o.cible, aide, plan)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                }
            }
            .carte()
        }
    }

    private func cible(_ c: String?, _ aide: Aide, _ plan: Plan) -> String {
        guard let c, let b = aide.bloc(c) else { return "■ fin" }
        return "→ " + (plan.numero(c).map { "bloc \($0)\u{00A0}· " } ?? "") + b.titre
    }

    private func etapes(_ b: Bloc, _ aide: Aide, _ s: Session?) -> some View {
        let p = apercu.index.flatMap { i in s.flatMap { $0.chemin.indices.contains(i) ? $0.chemin[i] : nil } }
        let l = Array(aide.items(du: b).enumerated()).filter { $0.element.revue == nil }
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(l, id: \.element.id) { i, it in
                let ok = p.map { s?.coches.contains(Session.cle($0, i)) ?? false } ?? false
                if it.id != l.first?.element.id { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 48) }
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: ok ? "checkmark.circle.fill" : "circle").font(.system(size: 20)).foregroundStyle(ok ? Color.Contrat.ok : Color.Contrat.ink3)
                        .accessibilityLabel(ok ? "Cochée" : "")
                    LigneItem(item: it)
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carte()
    }
}

// MARK: - L'exercice guidé

/// La carte du guide (A467) : où l'on en est, ce qu'il faut faire, « Suivant » ou « Passer », et la sortie.
struct CarteGuide: View {
    let guide: Guide
    let consigne: Guide.Consigne
    let etape: Guide.Etape
    let suivant: () -> Void
    let quitter: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Exercice guidé, \(guide.rang) sur \(guide.etapes.count)")
                    .font(.ui(Mesure.tBody, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                Spacer()
                Button(action: quitter) {
                    Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).frame(width: 44, height: 44).contentShape(.rect)
                }
                .accessibilityLabel("Quitter le guide")
            }
            Text(consigne.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
            Text(consigne.texte).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                if consigne.geste { Button("Passer", action: suivant).buttonStyle(.pwaContour).controlSize(.small) }
                else { Button("Suivant", action: suivant).buttonStyle(.pwaPlein).controlSize(.small) }
            }
        }
        .padding(.leading, 16).padding(.trailing, 8).padding(.bottom, 12).padding(.top, 2)
        .carte(fond: Color.Contrat.primarySoft)
    }
}

/// L'écriture d'une vue en PDF A4, découpée en pages (le compte rendu, la Page d'une aide).
enum PDFPapier {
    @MainActor
    static func ecrire<V: View>(_ vue: V, nom: String) -> URL? {
        let page = CGSize(width: 595, height: 842), marge: CGFloat = 40
        let largeur = page.width - 2 * marge, hauteurUtile = page.height - 2 * marge
        let rendu = ImageRenderer(content: vue.frame(width: largeur).environment(\.colorScheme, .light))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(nom + ".pdf")
        var boite = CGRect(origin: .zero, size: page)
        guard let ctx = CGContext(url as CFURL, mediaBox: &boite, nil) else { return nil }
        rendu.render { taille, dessiner in
            let pages = max(1, Int((taille.height / hauteurUtile).rounded(.up)))
            for k in 0..<pages {
                ctx.beginPDFPage(nil)
                ctx.saveGState()
                ctx.clip(to: CGRect(x: marge, y: marge, width: largeur, height: hauteurUtile))
                ctx.translateBy(x: marge, y: marge + hauteurUtile - taille.height + CGFloat(k) * hauteurUtile)
                dessiner(ctx)
                ctx.restoreGState()
                ctx.endPDFPage()
            }
        }
        ctx.closePDF()
        return url
    }
}
