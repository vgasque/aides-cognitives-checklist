import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Le compte rendu d'une session (support du débriefing) : affiché dans l'app, puis « Enregistrer en PDF » à la demande
/// (A1029) — jamais d'impression d'office. Aucune donnée patient.
struct CompteRenduView: View {
    /// « 3–5 min » ne se coupe pas après le tiret (essai iPhone) : un tiret entre deux chiffres est collé à eux.
    nonisolated static func insecable(_ t: String) -> String {
        Markdown.insecable(t)
    }

    let session: Session
    let aide: Aide?
    /// Faux à la fin d'une session, dans son propre écran : la rouvrir de là doublerait l'écran de session.
    var rouvrable = true
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @Environment(\.dismiss) private var fermer
    @State private var pdf: URL?
    /// U40 : une écriture du PDF qui échoue le dit, au lieu d'un sablier sans fin.
    @State private var echec = false
    /// Pourquoi « Rouvrir » n'a pas pu (`resumeSession` le dit aussi).
    @State private var refusRouvrir: String?
    @State private var largeur: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var tailleTexte
    /// Le bilan à gauche, la chronologie à droite, quand chacune garde la largeur d'un iPhone.
    private var deuxColonnes: Bool { largeur >= 900 && !tailleTexte.isAccessibilitySize }
    /// Sur iPhone, « Enregistrer… » est au pouce ; en large, dans la barre.
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    private var auPouce: Bool { classe == .compact }
    #else
    private var auPouce: Bool { false }
    #endif

    var body: some View {
        let r = CompteRendu(session: session, aide: aide, maintenant: .now)
        ScrollView {
            PageCompteRendu(r: r, deuxColonnes: deuxColonnes)
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 32)
                .frame(maxWidth: deuxColonnes ? 1200 : 760)
                .frame(maxWidth: .infinity)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { largeur = $0 }
        // Le fond du contrat à l'écran (le PDF, lui, reste blanc) : il était noir pur en sombre (essai iPhone).
        .background(Color.Contrat.amb)
        .navigationTitle(r.exercice ? "Compte rendu d’exercice" : "Compte rendu")
        #if os(iOS)
        // Le titre au centre, comme le contenu (en grand titre il restait collé au bord gauche sur iPad).
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            // U7 : une session terminée par erreur se rouvre (`resumeSession`), sauf si une autre vit déjà sur l'aide.
            if rouvrable, !session.estVive, bibliotheque.historique.contains(where: { $0.id == session.id }) {
                ToolbarItem(placement: .secondaryAction) {
                    Button("Rouvrir la session", systemImage: "arrow.uturn.backward") {
                        if bibliotheque.aide(session.aideId) == nil {
                            refusRouvrir = "Aide introuvable sur cet appareil."
                        } else if bibliotheque.rouvrir(session.id) {
                            fermer()
                            aig?.reprendreSession = session.aideId
                        } else {
                            refusRouvrir = "Une session est déjà en cours sur cette aide : terminez-la d’abord."
                        }
                    }
                }
            }
            if !auPouce {
                ToolbarItem(placement: .primaryAction) { enregistrer.buttonStyle(.borderedProminent).tint(Color.Contrat.act) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if auPouce {
                enregistrer.buttonStyle(.pwaPlein)
                    // Borné comme « Démarrer » : en très grand texte il couvrait le compte rendu. L'appui long l'agrandit.
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .accessibilityShowsLargeContentViewer { Label("Enregistrer…", systemImage: "square.and.arrow.up") }
                    .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 8)
                    .background {
                        // Le contenu se fond sous le bouton, comme sous « Démarrer ».
                        LinearGradient(stops: [.init(color: Color.Contrat.amb.opacity(0), location: 0), .init(color: Color.Contrat.amb, location: 0.35)],
                                       startPoint: .top, endPoint: .bottom)
                            .ignoresSafeArea(edges: .bottom).allowsHitTesting(false)
                    }
            }
        }
        .task { pdf = PDFCompteRendu.ecrire(r); echec = pdf == nil }
        .alert("Impossible de rouvrir", isPresented: Binding(get: { refusRouvrir != nil }, set: { if !$0 { refusRouvrir = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(refusRouvrir ?? "") }
    }

    @ViewBuilder private var enregistrer: some View {
        if echec {
            Label("PDF impossible à écrire", systemImage: "exclamationmark.triangle").foregroundStyle(Color.Contrat.warn)
                .frame(maxWidth: auPouce ? .infinity : nil, minHeight: 44)
        } else if let pdf {
            ShareLink(item: pdf) { Label("Enregistrer…", systemImage: "square.and.arrow.up").frame(maxWidth: auPouce ? .infinity : nil) }
        } else {
            // Le bouton est à sa place dès l'ouverture, éteint le temps d'écrire le PDF : rien ne saute.
            Button {} label: { Label("Enregistrer…", systemImage: "square.and.arrow.up").frame(maxWidth: auPouce ? .infinity : nil) }.disabled(true)
        }
    }
}

/// Une étape en deux temps : ce qu'il fallait faire, et dessous le mot du registre et la réponse attendue. Le préfixe v3
/// (« ⚠ », « △ ») devient le mot ; le séparateur « :: » ne se lit jamais brut.
private struct EtapeLue {
    let faire: String
    let dessous: String
    init(_ texte: String) {
        let niv = Etape.niveau(texte), cr = Etape.challengeReponse(Etape.sansPrefixe(texte))
        faire = CompteRenduView.insecable(cr.challenge)
        dessous = [niv == .critique ? "Critique" : niv == .vigilance ? "Vigilance" : nil, cr.reponse.map(CompteRenduView.insecable)]
            .compactMap { $0 }.joined(separator: "\u{00A0}· ")
    }
}

extension CompteRendu {
    /// Les étapes telles qu'elles se suivent, réunies tant que le bloc ne change pas.
    var groupes: [(bloc: String, etapes: [String])] {
        etapes.reduce(into: []) { L, e in
            if L.last?.bloc == e.bloc { L[L.count - 1].etapes.append(e.texte) } else { L.append((e.bloc, [e.texte])) }
        }
    }
    static func heure(_ d: Date) -> String { d.formatted(.dateTime.hour().minute().second()) }
    /// « + 5:30 », « − 0:45 » pour une heure corrigée avant le début.
    static func depuis(_ s: TimeInterval) -> String { (s <= -1 ? "−\u{00A0}" : "+\u{00A0}") + Duree.courte(abs(s)) }
    static func numero(_ t: String) -> String { t.replacing(" n° ", with: " n°\u{00A0}") }
    var jour: String { debut.formatted(date: .long, time: .omitted) }
    /// Une session passée minuit dit le jour de sa fin.
    var deA: String {
        "de \(Self.heure(debut)) à \(Self.heure(fin))" + (Calendar.current.isDate(debut, inSameDayAs: fin) ? "" : ", le \(fin.formatted(date: .long, time: .omitted))")
    }
    var mention: String {
        "Document généré par Aides cognitives le \(Date.now.formatted(date: .long, time: .shortened)). Aucune donnée patient. Relire et contextualiser avant archivage."
    }
    var suivie: [Instrument] {
        [valideLe.isEmpty ? nil : Instrument(libelle: "Validée en", valeur: AideView.moisAnnee(valideLe)),
         Instrument(libelle: "Version lue pendant le soin", valeur: revision?.formatted(date: .abbreviated, time: .shortened) ?? "non enregistrée"),
         nom.isEmpty ? nil : Instrument(libelle: exercice ? "Exercice" : "Session", valeur: nom)].compactMap { $0 }
    }
}

/// Le compte rendu à l'écran (A2055) : le bilan, la frise, la chronologie, puis le détail.
struct PageCompteRendu: View {
    let r: CompteRendu
    var deuxColonnes = false
    @Environment(\.dynamicTypeSize) private var tailleTexte
    private var tresGrand: Bool { tailleTexte.isAccessibilitySize }

    var body: some View {
        if deuxColonnes {
            HStack(alignment: .top, spacing: 28) {
                VStack(alignment: .leading, spacing: 28) { bilan; frise; instruments; mention }.frame(width: 390)
                VStack(alignment: .leading, spacing: 28) { chronologie; etapes }
            }
            .foregroundStyle(Color.Contrat.ink)
        } else {
            VStack(alignment: .leading, spacing: 28) { bilan; frise; chronologie; etapes; instruments; mention }
                .foregroundStyle(Color.Contrat.ink)
        }
    }

    private func section<C: View>(_ titre: String, compte: Int? = nil, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(titre)\(Text(compte.map { " \($0)" } ?? "").foregroundStyle(Color.Contrat.ink2))")
                .font(.ui(Mesure.tStepL, .bold)).padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
            c().frame(maxWidth: .infinity, alignment: .leading).carte().clipShape(.rect(cornerRadius: Mesure.cardR))
        }
    }
    private var filet: some View { Rectangle().fill(Color.Contrat.line).frame(height: 1) }

    // MARK: Le bilan

    private var bilan: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(r.titre).font(.ui(Mesure.tLieu, .bold)).motsEntiers(r.titre, .ui(Mesure.tLieu, .bold)).accessibilityAddTraits(.isHeader)
                Text([r.discriminant, r.jour].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                    .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .padding(.horizontal, 4)
            if r.exercice || r.partiel {
                VStack(alignment: .leading, spacing: 6) {
                    if r.exercice { Text("Exercice : répétition sans patient, aucune trace clinique.") }
                    if r.partiel { Text("△ Compte rendu partiel : la session est encore en cours.") }
                }
                .font(.ui(Mesure.tBody, .semibold)).padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading)
                .carte(rayon: Mesure.noticeR, fond: Color.Contrat.amb2)
            }
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Duree.enUnites(r.duree)).monospacedDigit().temps().font(.ui(tresGrand ? Mesure.tLieu : Mesure.tD1, .bold))
                        // Sans hauteur imposée : elle rétrécissait sous les comptes, dans les deux colonnes de l'iPad.
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel("Durée totale, \(Duree.enUnites(r.duree))")
                    Text(r.deA).monospacedDigit().font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                if !r.chiffres.isEmpty {
                    filet
                    // Deux par ligne ; en très grand texte l'un sous l'autre (« Adrénalin/e » se coupait).
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .topLeading), count: tresGrand || r.chiffres.count == 1 ? 1 : 2),
                              alignment: .leading, spacing: 16) {
                        ForEach(Array(r.chiffres.enumerated()), id: \.offset) { _, c in
                            VStack(alignment: .leading, spacing: 0) {
                                Text("\(c.valeur)").monospacedDigit().font(.ui(Mesure.tLieu, .bold))
                                Text(c.libelle).font(.ui(Mesure.tBody, .regular)).motsEntiers(c.libelle, .ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
        }
    }

    @ViewBuilder private var frise: some View {
        if let f = r.frise { section("En un coup d’œil") { FriseVue(f: f).padding(Mesure.cardPad) } }
    }

    // MARK: La chronologie

    @ViewBuilder private var chronologie: some View {
        if !r.chronologie.isEmpty {
            section("Chronologie") {
                VStack(spacing: 0) {
                    borne(r.debut, "Début de la session")
                    ForEach(Array(r.chronologie.enumerated()), id: \.offset) { i, l in
                        // L'arrêt et la reprise du cycle qui se suivent font une seule bande.
                        if !(Self.bande(l) && i > 0 && Self.bande(r.chronologie[i - 1])) { filet }
                        ligne(l)
                    }
                    if !r.partiel { filet; borne(r.fin, "Fin de la session") }
                }
            }
        }
    }

    private func rangee<A: View, B: View>(@ViewBuilder _ heure: () -> A, @ViewBuilder _ action: () -> B) -> some View {
        Group {
            if tresGrand {
                VStack(alignment: .leading, spacing: 4) { heure(); action() }.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .top, spacing: 14) {
                    // Toutes les heures dans la même colonne, à toute taille du texte : la plus grasse en donne la largeur.
                    ZStack(alignment: .topLeading) {
                        Text(CompteRendu.heure(r.debut)).monospacedDigit().font(.ui(Mesure.tItem, .semibold)).hidden()
                        heure()
                    }
                    .fixedSize()
                    action().frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    private func borne(_ d: Date, _ mot: String) -> some View {
        rangee { Text(CompteRendu.heure(d)).monospacedDigit() } _: { Text(mot) }
            .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
    }

    private func ligne(_ l: CompteRendu.Ligne) -> some View {
        let retire = l.retireLe != nil, nom = CompteRendu.numero(l.libelle)
        let police = Font.ui(l.cycle ? Mesure.tStep : Mesure.tItem, retire ? .regular : l.cycle ? .bold : .semibold)
        return rangee {
            VStack(alignment: .leading, spacing: 2) {
                Text(CompteRendu.heure(l.heure)).strikethrough(retire).font(.ui(Mesure.tItem, retire ? .regular : .semibold))
                    .foregroundStyle(retire ? Color.Contrat.ink2 : Color.Contrat.ink)
                Text(CompteRendu.depuis(l.ecoule)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    .accessibilityLabel("\(Duree.enUnites(abs(l.ecoule))) \(l.ecoule <= -1 ? "avant" : "après") le début")
            }
            .monospacedDigit()
        } _: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if l.complication { Image(systemName: "bolt.fill").font(.ui(Mesure.tBody, .semibold)).accessibilityHidden(true) }
                    Text(nom).strikethrough(retire).font(police).motsEntiers(nom, police)
                }
                .foregroundStyle(retire ? Color.Contrat.ink2 : l.complication ? Color.Contrat.warn : Color.Contrat.ink)
                if let d = Self.dessous(l) {
                    Text(d).monospacedDigit().font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { Rectangle().fill(Self.bande(l) ? Color.Contrat.amb2 : .clear) }
    }
    nonisolated static func bande(_ l: CompteRendu.Ligne) -> Bool { l.cycle && l.retireLe == nil }

    /// Ce que la ligne dit de plus, en une phrase : annulée, complication, ou le temps depuis la précédente du même nom.
    nonisolated static func dessous(_ l: CompteRendu.Ligne) -> String? {
        let cx = l.complication ? "Complication" + (l.pendant.map { ", pendant\u{00A0}: \($0)" } ?? "") : nil
        if let x = l.retireLe { return [cx, "Annulé à \(CompteRendu.heure(x))"].compactMap { $0 }.joined(separator: ". ") }
        if let cx { return cx }
        guard let e = l.ecart else { return nil }
        return "\(Duree.courte(e)) après \(l.apres.map { "«\u{00A0}\($0)\u{00A0}»" } ?? "le précédent")"
    }

    // MARK: Le détail

    private var etapes: some View {
        section("Étapes réalisées", compte: r.etapes.isEmpty ? nil : r.etapes.count) {
            if r.etapes.isEmpty {
                Text("Aucune étape cochée.").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2).padding(Mesure.cardPad)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(r.groupes.enumerated()), id: \.offset) { i, g in
                        if i > 0 { filet }
                        VStack(alignment: .leading, spacing: 12) {
                            Text(g.bloc).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).accessibilityAddTraits(.isHeader)
                            ForEach(Array(g.etapes.enumerated()), id: \.offset) { _, t in
                                let e = EtapeLue(t)
                                HStack(alignment: .firstTextBaseline, spacing: 10) {
                                    Image(systemName: "checkmark").font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ok).accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(Markdown.attribue(e.faire)).font(.ui(Mesure.tItem, .semibold)).motsEntiers(e.faire, .ui(Mesure.tItem, .semibold))
                                        if !e.dessous.isEmpty { Text(Markdown.attribue(e.dessous)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
                                    }
                                    .fixedSize(horizontal: false, vertical: true)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .padding(Mesure.cardPad)
                    }
                }
            }
        }
    }

    @ViewBuilder private var instruments: some View {
        if !r.compteurs.isEmpty { tableau("Autres compteurs", r.compteurs) }
        if !r.minuteurs.isEmpty { tableau("Minuteurs", r.minuteurs) }
        tableau("L’aide suivie", r.suivie)
    }

    private func tableau(_ titre: String, _ lignes: [CompteRendu.Instrument]) -> some View {
        section(titre) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(lignes.enumerated()), id: \.offset) { i, l in
                    if i > 0 { filet }
                    let pose = tresGrand ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))
                    pose {
                        Text(l.libelle).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                        if !tresGrand { Spacer(minLength: 0) }
                        Text(l.valeur).monospacedDigit().font(.ui(Mesure.tItem, .semibold)).multilineTextAlignment(tresGrand ? .leading : .trailing)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var mention: some View {
        Text(r.mention).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
    }
}

/// La frise (A700) : les heures de la chronologie, posées sur une ligne de temps. Encre neutre ; seule la complication est
/// ambre, et carrée. L'arrêt du cycle est une période grise, sous son mot. Aucune cible, aucun écart coloré.
private struct FriseVue: View {
    let f: CompteRendu.Frise
    /// Sur papier, le nom à gauche de sa ligne, en corps fixes ; à l'écran, au-dessus.
    var papier = false
    @Environment(\.dynamicTypeSize) private var tailleTexte
    private var rayon: CGFloat { papier ? 5 : 7 }
    private var marge: CGFloat { papier ? 128 : 0 }
    private var petit: Font { papier ? .uiFixe(9.5, .semibold) : .ui(Mesure.tMeta, .semibold) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: papier ? 3 : 8) {
                ForEach(Array(f.couloirs.enumerated()), id: \.offset) { _, c in
                    if papier {
                        HStack(spacing: 0) { nom(c).frame(width: marge, alignment: .leading); piste(c) }
                    } else {
                        VStack(alignment: .leading, spacing: 4) { nom(c); piste(c) }
                    }
                }
            }
            .padding(.top, f.zones.isEmpty ? 0 : papier ? 18 : 24).padding(.bottom, 4)
            .background(alignment: .topLeading) { zones.padding(.leading, marge) }
            // Trop larges en très grand texte, les graduations se taisent, sauf les deux bouts.
            Reparti(places: graduations.map(\.place), rayon: rayon) {
                ForEach(Array(graduations.enumerated()), id: \.offset) { _, g in Text(g.libelle).monospacedDigit().fixedSize() }
            }
            .font(petit).foregroundStyle(Color.Contrat.ink2).padding(.leading, marge)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Frise. " + (f.couloirs.map { "\($0.libelle)\u{00A0}: \($0.points.count)" } + f.zones.map(\.libelle)).joined(separator: ", ")
                            + ". Les heures sont dans la chronologie.")
    }

    private var graduations: [CompteRendu.Frise.Graduation] {
        tailleTexte.isAccessibilitySize && !papier ? [f.graduations.first, f.graduations.last].compactMap { $0 } : f.graduations
    }

    private func nom(_ c: CompteRendu.Frise.Couloir) -> some View {
        Text("\(c.libelle)\(Text(" \(c.points.count)").foregroundStyle(Color.Contrat.ink2))")
            .monospacedDigit().font(papier ? .uiFixe(10.5, .semibold) : .ui(Mesure.tBody, .semibold)).lineLimit(papier ? 1 : 2)
    }

    private func piste(_ c: CompteRendu.Frise.Couloir) -> some View {
        GeometryReader { g in
            let l = g.size.width - 2 * rayon, y = g.size.height / 2
            Capsule().fill(Color.Contrat.ink3.opacity(0.35)).frame(height: papier ? 1.5 : 2).frame(maxHeight: .infinity)
            ForEach(Array(c.points.enumerated()), id: \.offset) { _, p in
                RoundedRectangle(cornerRadius: c.complication ? 3 : rayon)
                    .fill(c.complication ? Color.Contrat.warnLine : Color.Contrat.ink)
                    .frame(width: 2 * rayon, height: 2 * rayon)
                    // Un liseré du fond : deux points qui se touchent restent deux.
                    .background(RoundedRectangle(cornerRadius: c.complication ? 5 : rayon + 2).fill(Color.Contrat.work).padding(-2))
                    .position(x: rayon + p * l, y: y)
            }
        }
        .frame(height: 2 * rayon + 6)
    }

    private var zones: some View {
        GeometryReader { g in
            let l = g.size.width - 2 * rayon
            ForEach(Array(f.zones.enumerated()), id: \.offset) { _, z in
                RoundedRectangle(cornerRadius: 6).fill(Color.Contrat.amb2)
                    .overlay(alignment: .top) {
                        // Le mot de l'auteur s'il tient ; une période trop brève garde son gris, la chronologie la nomme.
                        ViewThatFits(in: .horizontal) { Text(z.libelle).lineLimit(1).fixedSize().padding(.horizontal, 3); Color.clear.frame(width: 0, height: 0) }
                            .font(petit).foregroundStyle(Color.Contrat.ink2).padding(.top, 3)
                    }
                    .frame(width: max(3, (z.a - z.de) * l), height: g.size.height)
                    .offset(x: rayon + z.de * l)
            }
        }
    }
}

/// Des mots posés à leur place sur une ligne, centrés dessus, sans jamais dépasser les bords.
private struct Reparti: Layout {
    let places: [Double]
    let rayon: CGFloat
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let t = subviews.map { $0.sizeThatFits(.unspecified) }
        return CGSize(width: proposal.replacingUnspecifiedDimensions().width, height: t.map(\.height).max() ?? 0)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, p) in zip(subviews, places) {
            let l = v.sizeThatFits(.unspecified).width
            let x = b.minX + rayon + p * (b.width - 2 * rayon) - l / 2
            v.place(at: CGPoint(x: min(max(x, b.minX), b.maxX - l), y: b.minY), proposal: .unspecified)
        }
    }
}

/// Le même compte rendu pour l'A4 : corps fixes (la taille du texte de l'appareil ne change pas le papier), un tableau à
/// quatre colonnes, que la largeur permet ici, et les étapes par deux blocs de front.
struct PapierCompteRendu: View {
    let r: CompteRendu
    private let corps: CGFloat = 11, second: CGFloat = 10.5

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .bottom, spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.exercice ? "Compte rendu d’exercice" : "Compte rendu de session").foregroundStyle(Color.Contrat.ink2)
                        Text(r.titre).font(.uiFixe(22, .bold))
                        let sous = [r.discriminant, r.nom.isEmpty ? "" : "\(r.exercice ? "exercice" : "session") «\u{00A0}\(r.nom)\u{00A0}»"].filter { !$0.isEmpty }
                        if !sous.isEmpty { Text(sous.joined(separator: "\u{00A0}· ")).foregroundStyle(Color.Contrat.ink2) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 2) { Text(r.jour); Text(r.deA).monospacedDigit() }
                        .multilineTextAlignment(.trailing).foregroundStyle(Color.Contrat.ink2)
                }
                Rectangle().fill(Color.Contrat.ink).frame(height: 2)
            }
            if r.exercice { Text("Exercice : répétition sans patient, aucune trace clinique.").fontWeight(.semibold) }
            if r.partiel { Text("△ Compte rendu partiel : la session est encore en cours.").fontWeight(.semibold) }
            // La durée garde sa largeur ; les comptes se partagent le reste.
            HStack(alignment: .top, spacing: r.chiffres.count > 3 ? 10 : 14) {
                chiffre(Duree.enUnites(r.duree), "Durée totale").fixedSize()
                ForEach(Array(r.chiffres.enumerated()), id: \.offset) { _, c in
                    Rectangle().fill(Color.Contrat.lineStrong).frame(width: 1, height: 40)
                    chiffre("\(c.valeur)", c.libelle).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            if let f = r.frise { FriseVue(f: f, papier: true) }
            if !r.chronologie.isEmpty { chronologie }
            etapes
            if !r.compteurs.isEmpty { tableau("Autres compteurs", r.compteurs) }
            if !r.minuteurs.isEmpty { tableau("Minuteurs", r.minuteurs) }
            // La mention ne part jamais seule sur une page.
            VStack(alignment: .leading, spacing: 16) {
                tableau("L’aide suivie", r.suivie)
                Text(r.mention).font(.uiFixe(9.5, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .tenuAuSuivant(130)
        }
        .font(.uiFixe(corps, .regular)).foregroundStyle(Color.Contrat.ink)
    }

    private func titre(_ t: String) -> some View { Text(t).font(.uiFixe(14, .bold)) }
    private func filet(_ fort: Bool = false) -> some View { FiletPapier(trait: fort ? 1 : 0.5).fill(fort ? Color.Contrat.ink : Color.Contrat.lineStrong).frame(height: 1) }
    private func chiffre(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(v).font(.uiFixe(r.chiffres.count > 3 ? 20 : 24, .bold)).monospacedDigit().lineLimit(1)
            Text(l).font(.uiFixe(second, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func rang<A: View>(_ heure: String, _ depuis: String, _ ecart: String, @ViewBuilder _ action: () -> A) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            // Mesurée sur l'heure la plus large ET la plus grasse : une seule ligne, toujours.
            ZStack(alignment: .leading) {
                Text(CompteRendu.heure(r.debut)).font(.uiFixe(corps, .bold)).hidden()
                Text(heure)
            }
            .lineLimit(1).fixedSize()
            Text(depuis).frame(width: 78, alignment: .leading)
            action().frame(maxWidth: .infinity, alignment: .leading)
            Text(ecart).frame(width: 98, alignment: .leading)
        }
        .monospacedDigit().padding(.horizontal, 6).padding(.vertical, 3.5)
    }

    private var chronologie: some View {
        VStack(alignment: .leading, spacing: 0) {
            titre("Chronologie").padding(.bottom, 4)
            rang("Heure", "Depuis le début", "Depuis le précédent") { Text("Action") }.font(.uiFixe(9.5, .semibold)).foregroundStyle(Color.Contrat.ink2)
            filet(true)
            ForEach(Array(r.chronologie.enumerated()), id: \.offset) { _, l in
                let retire = l.retireLe != nil, nom = CompteRendu.numero(l.libelle)
                rang(CompteRendu.heure(l.heure), (l.ecoule <= -1 ? "−" : "") + Duree.courte(abs(l.ecoule)), l.ecart.map(Duree.courte) ?? "") {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            if l.complication { Image(systemName: "bolt.fill").font(.uiFixe(9.5)) }
                            Text(nom).strikethrough(retire).fontWeight(retire ? .regular : l.cycle ? .bold : .semibold)
                        }
                        .foregroundStyle(retire ? Color.Contrat.ink2 : l.complication ? Color.Contrat.warn : Color.Contrat.ink)
                        if l.complication || retire, let d = PageCompteRendu.dessous(l) {
                            Text(d).font(.uiFixe(second, .regular)).foregroundStyle(Color.Contrat.ink2)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(retire ? Color.Contrat.ink2 : Color.Contrat.ink)
                .fontWeight(l.cycle && !retire ? .bold : nil)
                .background(l.cycle && !retire ? Color.Contrat.amb2 : .clear)
                filet()
            }
        }
        .tenuAuSuivant(64)
    }

    /// Deux blocs de front, alignés par le haut : entre deux rangs, un vide sur toute la largeur, où la page peut se couper.
    private var etapes: some View {
        let g = r.groupes
        return VStack(alignment: .leading, spacing: 12) {
            titre("Étapes réalisées" + (r.etapes.isEmpty ? "" : "\u{00A0}· \(r.etapes.count)"))
            if g.isEmpty { Text("Aucune étape cochée.").foregroundStyle(Color.Contrat.ink2) }
            ForEach(Array(stride(from: 0, to: g.count, by: 2)), id: \.self) { i in
                HStack(alignment: .top, spacing: 24) {
                    bloc(g[i])
                    if i + 1 < g.count { bloc(g[i + 1]) } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                }
            }
        }
        .tenuAuSuivant(84)
    }

    private func bloc(_ g: (bloc: String, etapes: [String])) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(g.bloc).fontWeight(.semibold)
            filet()
            ForEach(Array(g.etapes.enumerated()), id: \.offset) { _, t in
                let e = EtapeLue(t)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: "checkmark").font(.uiFixe(9, .bold)).foregroundStyle(Color.Contrat.ok)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Markdown.attribue(e.faire)).fontWeight(.semibold)
                        if !e.dessous.isEmpty { Text(Markdown.attribue(e.dessous)).font(.uiFixe(second, .regular)).foregroundStyle(Color.Contrat.ink2) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tableau(_ t: String, _ lignes: [CompteRendu.Instrument]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titre(t).padding(.bottom, 4)
            ForEach(Array(lignes.enumerated()), id: \.offset) { _, l in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(l.libelle).frame(maxWidth: .infinity, alignment: .leading)
                    Text(l.valeur).monospacedDigit().frame(width: 200, alignment: .leading)
                }
                .padding(.horizontal, 6).padding(.vertical, 3.5)
                filet()
            }
        }
        .tenuAuSuivant(44)
    }
}

/// Le compte rendu en PDF, page A4, en vectoriel, découpé en pages.
@MainActor
enum PDFCompteRendu {
    @MainActor
    static func ecrire(_ r: CompteRendu) -> URL? {
        PDFPapier.ecrire(PapierCompteRendu(r: r), nom: (r.exercice ? "exercice" : "compte-rendu") + "-" + Echange.jour(r.debut),
                         tete: (r.exercice ? "Exercice" : "Session") + "\u{00A0}: " + r.titre,
                         detail: r.jour)
    }
}
