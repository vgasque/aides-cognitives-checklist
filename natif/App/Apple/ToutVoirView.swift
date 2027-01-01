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
                        ListeAide(aide: aide, plan: plan, session: session) { apercu = Apercu(bloc: $0, index: nil) }
                        .simultaneousGesture(MagnifyGesture().onEnded { v in
                            if session != nil && v.magnification > 1.25 { fermer() }
                        })
                    case .page:
                        PageAide(aide: aide, plan: plan, session: session) { apercu = Apercu(bloc: $0, index: nil) }
                    case .schema:
                        SchemaAide(aide: aide, session: session) { apercu = Apercu(bloc: $0, index: nil) }
                    }
                }
                // A1217 : d'une vue d'ensemble à l'autre, un fondu (`.zm-fd`), pas une coupe sèche. L'animation est sur le
                // conteneur : posée sur la vue que `.id(vue)` remplace, elle ne voyait jamais la valeur changer (films du
                // 30/12, coupe sèche). Le mouvement réduit garde un fondu court.
                .id(vue)
                .transition(.opacity)
                }
                .animation(calme ? Mouvement.calme : Mouvement.long, value: vue)
                .navigationTitle("Vue d’ensemble")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        // Une croix, comme toute feuille ; ce qu'elle fait est dit à VoiceOver.
                        Button(session.map { retour($0, aide, plan) } ?? "Fermer", systemImage: "xmark") { fermer() }
                            .labelStyle(.iconOnly)
                    }
                    ToolbarItem(placement: .primaryAction) { PartagePage(aide: aide, plan: plan) }
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    Picker("Façon de regarder l’aide entière", selection: $vue) {
                        ForEach(VueToutVoir.allCases) { Text($0.mot).tag($0) }
                    }
                    .pickerStyle(.segmented).controlSize(.large)
                    .frame(maxWidth: 728)
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 8)
                    .frame(maxWidth: .infinity)
                    .background(Color.Contrat.amb)
                }
                .sheet(item: $apercu) { a in
                    ApercuView(aideId: aideId, apercu: a, apresAller: { fermer() }, apresRetour: { fermer() })
                }
                // Rien sous les vues tant que rien ne sonne ; une alarme, elle, se voit et se coupe d'ici, avec « Vu ».
                .safeAreaInset(edge: .bottom, spacing: 0) { if let session { BandeTemps(aide: aide, session: session, alarmeSeule: true) } }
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

/// LA LISTE (A979, A2042) : une carte par bloc, son numéro, son nom et où il en est. Elle ne coche rien ; toucher une carte
/// ouvre l'aperçu, qui montre les étapes. C'est aussi la colonne du parcours en session, sur grand écran.
struct ListeAide: View {
    let aide: Aide
    let plan: Plan
    let session: Session?
    let toucher: (String) -> Void
    /// Dans la colonne de 290 pt : des marges plus serrées, le nom à 15.
    var compacte = false

    var body: some View {
        ScrollViewReader { defiler in
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(plan.ordre, id: \.self) { id in
                        if let b = aide.bloc(id) { carte(b, numero: plan.numero(id)) }
                    }
                    let horsTronc = aide.excursions.filter { plan.numero($0.cible) == nil && aide.bloc($0.cible) != nil }
                    if !horsTronc.isEmpty {
                        Text("À tout moment").font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
                            .padding(.horizontal, 4).padding(.top, 14)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(horsTronc, id: \.cible) { cx in
                            if let b = aide.bloc(cx.cible) { carte(b, numero: nil) }
                        }
                    }
                }
                .padding(.horizontal, compacte ? 12 : 16).padding(.top, compacte ? 4 : 6).padding(.bottom, 24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            // Une même taille pour tous les noms, réglée sur le mot le plus long de la liste (« Cho-quable » se coupait).
            .environment(\.motsEntiersReference, MotsEntiersVue.plusLong(aide.blocs.map(\.titre)))
            .background(Color.Contrat.amb)
            .onAppear { if let p = session?.passageCourant { defiler.scrollTo("b-" + p.bloc, anchor: .center) } }
            // Le bloc où l'on est reste en vue dans la colonne : elle suit le parcours, pas l'écran de soin.
            .onChange(of: session?.passageCourant) { _, p in
                if compacte, let p { withAnimation(Mouvement.long) { defiler.scrollTo("b-" + p.bloc) } }
            }
        }
    }

    private func carte(_ b: Bloc, numero: Int?) -> some View {
        let e = EtatBloc(b.id, session, aide), ici = e.sorte == .ici
        return Button { toucher(b.id) } label: {
            HStack(spacing: 12) {
                Group {
                    if let n = numero { Text("\(n)").monospacedDigit() } else { Image(systemName: "bolt.fill") }
                }
                .font(.uiFixe((numero ?? 0) > 99 ? 12 : 15, .bold))
                .foregroundStyle(numero == nil && e.sorte == .jamais ? Color.Contrat.warn : e.chiffre)
                .frame(width: 30, height: 30)
                .background(e.fond, in: .circle)
                .accessibilityLabel(numero.map { "Bloc \($0)" } ?? "Complication")
                VStack(alignment: .leading, spacing: 2) {
                    Text(b.titre.isEmpty ? (b.nature == .decision ? "Décision" : "Étapes") : b.titre)
                        .font(.ui(compacte ? Mesure.tItem : Mesure.tStep, .semibold)).foregroundStyle(Color.Contrat.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .motsEntiers(b.titre, .ui(compacte ? Mesure.tItem : Mesure.tStep, .semibold))
                    if let m = e.mot {
                        Text(m).font(.ui(Mesure.tBody, ici ? .semibold : .regular)).foregroundStyle(ici ? Color.Contrat.act : Color.Contrat.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink3)
                    .accessibilityHidden(true)
            }
            // Une ligne passe à la ligne, elle ne rapetisse jamais.
            .minimumScaleFactor(1)
            .padding(.horizontal, compacte ? 14 : 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .carte(bord: ici ? Color.Contrat.act : .clear, epaisseur: 3)
            .contentShape(.rect)
        }
        .buttonStyle(.appui(0.98))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Voir l’aperçu")
        .id("b-" + b.id)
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
            // « 4 ✓ » : hors du défilement, à gauche — calé sur sa fin, le fil le cachait toujours (essai iPhone, 31/12).
            ForEach(Array(fil.unites.enumerated()).filter { estPoints($0.element) }, id: \.offset) { _, u in
                unite(u).fixedSize()
            }
            ScrollViewReader { defiler in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(Array(fil.unites.enumerated()), id: \.offset) { k, u in
                            if !estReprise(u) && !estChoixFixe(u) && !estPoints(u) {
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
                // Court, il part de la gauche ; l'ancre de droite ne vaut que quand il déborde.
                .defaultScrollAnchor(.leading, for: .alignment)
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

    private func estPoints(_ u: Fil.Unite) -> Bool { if case .points = u { return true } else { return false } }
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
    @Environment(\.dynamicTypeSize) private var taille

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let b = aide.bloc(apercu.bloc) {
            let s = bibliotheque.session(pour: aide)
            let plan = Plan(aide)
            let n = plan.numero(b.id)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    let pose = taille.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 8))
                    pose {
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
                    if s != nil { Text("Regarder ne coche rien et ne change pas le parcours.").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .frame(maxWidth: .infinity) }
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
        guard let s else { return n.map { "Bloc \($0)" } ?? "À tout moment" }
        var t = n.map { "Bloc \($0)\u{00A0}· " } ?? ""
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

/// Un filet fin pour le papier : un cadre d'un point, le trait dessiné dedans. Un cadre d'un demi-point était arrondi au
/// point, donc parfois à zéro : le filet manquait entre deux lignes (essai du 31/12).
struct FiletPapier: Shape {
    var trait: CGFloat = 0.5
    func path(in r: CGRect) -> Path { Path(CGRect(x: r.minX, y: r.midY - trait / 2, width: r.width, height: trait)) }
}

extension EnvironmentValues {
    @Entry var attachesVisibles = false
}

/// Un titre ne finit jamais une page sans son contenu : sur `hauteur` points, aucune rangée n'est un vide où couper. Les
/// points ne sont dessinés que dans l'image qui sert à choisir les coupes, jamais sur le papier. Un point sur trois
/// rangées : chacune diffère d'une voisine, même posée entre deux points.
private struct Attache: ViewModifier {
    let hauteur: CGFloat
    @Environment(\.attachesVisibles) private var visibles
    func body(content: Content) -> some View {
        content.overlay(alignment: .topLeading) {
            if visibles {
                Path { p in for y in stride(from: 0, to: hauteur, by: 3) { p.addRect(CGRect(x: 0, y: y, width: 3, height: 1)) } }
                    .fill(.black).frame(width: 3, height: hauteur)
            }
        }
    }
}

extension View {
    func tenuAuSuivant(_ hauteur: CGFloat) -> some View { modifier(Attache(hauteur: hauteur)) }
}

/// L'écriture d'une vue en PDF A4, découpée en pages (le compte rendu, la Page d'une aide).
enum PDFPapier {
    @MainActor
    static func ecrire<V: View>(_ vue: V, nom: String, tete: String, detail: String) -> URL? {
        let page = CGSize(width: 595, height: 842), marge: CGFloat = 40
        let largeur = page.width - 2 * marge, hauteurUtile = page.height - 2 * marge
        let rendu = ImageRenderer(content: vue.frame(width: largeur).environment(\.colorScheme, .light))
        // Le même document avec ses attaches visibles (`tenuAuSuivant`) : il ne sert qu'à choisir les coupes.
        let repere = ImageRenderer(content: vue.frame(width: largeur).environment(\.colorScheme, .light).environment(\.attachesVisibles, true))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(nom + ".pdf")
        var boite = CGRect(origin: .zero, size: page)
        guard let ctx = CGContext(url as CFURL, mediaBox: &boite, nil) else { return nil }
        var hauts: [Int] = []
        // À peine plus long qu'une page (6 % au plus), il est réduit pour y tenir : pas de seconde page pour deux lignes.
        var reduit: CGFloat = 1
        repere.render { taille, dessiner in
            if taille.height > hauteurUtile, taille.height <= hauteurUtile / 0.94 {
                reduit = hauteurUtile / taille.height
                hauts = [0, Int(taille.height.rounded(.up))]
                return
            }
            // Le document dessiné une fois en gris, au point : on y cherche les vides où couper, jamais au milieu d'une ligne.
            let L = Int(largeur.rounded(.up)), H = max(1, Int(taille.height.rounded(.up)))
            var gris = [UInt8](repeating: 255, count: L * H)
            let vu = gris.withUnsafeMutableBytes { m -> Bool in
                guard let g = CGContext(data: m.baseAddress, width: L, height: H, bitsPerComponent: 8, bytesPerRow: L,
                                        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
                g.setFillColor(CGColor(gray: 1, alpha: 1)); g.fill(CGRect(x: 0, y: 0, width: L, height: H))
                g.translateBy(x: 0, y: CGFloat(H) - taille.height)
                dessiner(g)
                return true
            }
            hauts = CoupePages.hauts(gris: vu ? gris : [UInt8](repeating: 0, count: L * H), largeur: L, hauteur: H, page: Int(hauteurUtile))
        }
        rendu.render { taille, dessiner in
            for (i, (haut, bas)) in zip(hauts, hauts.dropFirst()).enumerated() {
                let h = CGFloat(bas - haut) * reduit
                ctx.beginPDFPage(nil)
                ctx.saveGState()
                ctx.clip(to: CGRect(x: marge, y: marge + hauteurUtile - h, width: largeur, height: h))
                ctx.translateBy(x: marge + largeur * (1 - reduit) / 2, y: marge + hauteurUtile - (taille.height - CGFloat(haut)) * reduit)
                ctx.scaleBy(x: reduit, y: reduit)
                dessiner(ctx)
                ctx.restoreGState()
                // Mélangées, les feuilles disent encore de quel document elles viennent, et leur ordre.
                if i > 0 { bandeau(tete, detail, largeur: largeur, corps: 9, filet: true, ctx: ctx, x: marge, haut: page.height - 16) }
                bandeau("", CoupePages.pied(i + 1, sur: hauts.count - 1), largeur: largeur, corps: 9, ctx: ctx, x: marge, bas: 16)
                ctx.endPDFPage()
            }
        }
        ctx.closePDF()
        return url
    }

    /// Une ligne de papier, en tête ou au pied d'une feuille : à gauche le document (écourté s'il est long), à droite le
    /// détail, toujours entier. Posée par son haut ou par son bas, en points de la page.
    @MainActor
    static func bandeau(_ gauche: String, _ droite: String, largeur: CGFloat, corps: CGFloat, filet: Bool = false,
                        ctx: CGContext, x: CGFloat, haut: CGFloat? = nil, bas: CGFloat = 0, echelle: CGFloat = 1) {
        let vue = VStack(spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(gauche).fontWeight(.bold).lineLimit(1)
                Spacer(minLength: 0)
                Text(droite).monospacedDigit().fixedSize()
            }
            if filet { FiletPapier().fill(Color.Contrat.ink2).frame(height: 1) }
        }
        .font(.uiFixe(corps, .regular)).foregroundStyle(Color.Contrat.ink2)
        .frame(width: largeur).environment(\.colorScheme, .light)
        ImageRenderer(content: vue).render { t, dessiner in
            ctx.saveGState()
            ctx.translateBy(x: x, y: haut.map { $0 - t.height * echelle } ?? bas)
            ctx.scaleBy(x: echelle, y: echelle)
            dessiner(ctx)
            ctx.restoreGState()
        }
    }
}
