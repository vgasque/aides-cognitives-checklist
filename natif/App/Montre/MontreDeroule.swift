import SwiftUI
import WatchKit
import AidesModele
import AidesMoteur
import AidesBibliotheque

/// Une session au poignet (A2061), en quatre pages verticales : le TEMPS, les ÉTAPES, les GESTES, le PARCOURS. Le temps qui mène reste
/// en haut de chacune. Chaque toucher est un geste (`GesteMontre`) ; le même écran sert la session de l'iPhone et celle
/// de la montre.
struct MontreDeroule: View {
    let aide: Aide
    let session: Session
    var horsPortee = false
    /// Session de la montre, notifications refusées ou pas encore autorisées (A2144).
    var sansAlerte = false
    /// Session de la montre : elle se termine ici. Celle de l'iPhone se termine sur l'iPhone.
    var terminer: (() -> Void)?
    /// Relit la session VIVANTE et avance ses minuteurs jusqu'à l'heure donnée. La boucle de `.task` garde la vue de
    /// l'ouverture : elle ne lit jamais `session` ni `aide`, seulement ce que ceci lui rend.
    let battement: (Date) -> BattementMontre?
    /// L'empreinte d'un minuteur à l'heure du geste (ce que le geste a vu).
    let empreinte: (String, Date) -> String
    let faire: (GesteMontre, Date) -> Void

    enum Page: Hashable { case temps, etapes, gestes, parcours }
    @State private var page: Page = .etapes
    @State private var posee = false
    /// Un cycle qui repart seul n'est jamais « échu » : son échéance se dit ici, jusqu'à « Vu » ou 20 s.
    @State private var annonce: Annonce?
    @State private var echeancier = Echeancier()
    /// « Bloquer les appuis » (A2062) : des gouttes, du sang. Le temps et les alarmes continuent, l'écran ne répond plus.
    @State private var bloque = false
    /// Juste après le déblocage : la couronne tourne encore. Une seule page, déjà utilisable, pour qu'elle n'ait rien à
    /// tourner ; les autres reviennent 1,5 s après.
    @State private var sortie = false

    struct Annonce: Equatable { let echeance: Echeancier.Echeance; let vueLe: Date }

    var body: some View {
        let o = CoupDOeil(session, aide: aide, t: .now)
        let du = o.echeance ?? annonce.flatMap { a in
            a.echeance.minuteur == o.minuteur && o.phase == .marche && o.cycle == a.echeance.cycles + 1 ? a.echeance.t : nil
        }
        ZStack {
            // Bloqué, une seule page, sans rien à toucher : dans la pile de pages, c'est elle qui prend la couronne.
            if bloque { verrouille(o, du) } else { pages(o, du) }
        }
        .onChange(of: bloque) { _, _ in page = o.phase == .sans ? .etapes : .temps }
        .onChange(of: NotificationsMontre.partage.versTemps) { _, _ in if o.phase != .sans { page = .temps } }
        .task(id: sortie) {
            guard sortie else { return }
            try? await Task.sleep(for: .milliseconds(1500))
            if !Task.isCancelled { sortie = false }
        }
        .navigationTitle(session.exercice ? "Exercice" : aide.commun.code.isEmpty ? aide.titre : aide.commun.code)
        .navigationBarTitleDisplayMode(.inline)
        .environment(\.iPhoneLoin, horsPortee)
        .onAppear {
            guard !posee else { return }
            posee = true
            // Le temps court déjà : c'est lui qu'on vient lire. Sinon, la première étape.
            if o.phase != .sans && o.phase != .pret { page = .temps }
        }
        .task {
            while !Task.isCancelled {
                battre(.now)
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    private func pages(_ o: CoupDOeil, _ du: Date?) -> some View {
        TabView(selection: $page) {
            if o.phase != .sans {
                PageTemps(o: o, du: du, horsPortee: horsPortee, sansAlerte: sansAlerte, minuteur: minuteur, vu: { vu(o) }).tag(Page.temps)
            }
            if !sortie || o.phase == .sans { PageEtapes(aide: aide, session: session, o: o, du: du, geste: geste).tag(Page.etapes) }
            if !sortie { PageGestes(aide: aide, session: session, o: o, du: du, geste: geste, minuteur: minuteur, bloquer: { Poignet.jouer(.click); bloque = true }, terminer: terminer).tag(Page.gestes) }
            // Un bloc seul n'a pas de parcours ; la page ne va et ne vient jamais pendant une session.
            if !sortie && aide.blocs.count > 1 { PageParcours(p: Parcours(session, aide: aide), o: o, du: du).tag(Page.parcours) }
        }
        .tabViewStyle(.verticalPage)
    }

    private func verrouille(_ o: CoupDOeil, _ du: Date?) -> some View {
        Group {
            if o.phase != .sans {
                PageTemps(o: o, du: du, horsPortee: horsPortee, sansAlerte: sansAlerte, bloque: true, minuteur: minuteur, vu: {})
            } else {
                Text(o.bloc).font(.headline).multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .disabled(true)
        .safeAreaInset(edge: .bottom, spacing: 4) { Verrou { sortie = true; bloque = false } }
        .background((du == nil ? Color.black : Color.Contrat.warnSoft).ignoresSafeArea())
    }

    /// L'horloge du poignet : l'échéance se sent, le signal d'avant aussi (une fois par passage, A1548).
    private func battre(_ t: Date) {
        guard let b = battement(t) else { return }
        let pas = echeancier.battre(avant: b.avant, apres: b.apres, aide: b.aide, t: t)
        // A2087 : un cycle déjà reparti, constaté au réveil de l'app, ne se dit plus.
        let dites = pas.echeances.filter { !$0.boucle || AnnonceCycle.vive($0.t, t: t) }
        if !dites.isEmpty { Poignet.jouer(.notification) } else if !pas.bientot.isEmpty { Poignet.jouer(.directionUp) }
        if let e = dites.first(where: \.boucle) { annonce = Annonce(echeance: e, vueLe: t) }
        if let a = annonce, t.timeIntervalSince(a.vueLe) > 20 { annonce = nil }
    }

    // Le retour part AVANT l'action : l'action peut retirer la vue touchée, et `.sensoryFeedback` a planté l'app de
    // l'iPhone dans ce cas (`Retour`, InstrumentsView.swift).
    private func geste(_ g: GesteMontre) {
        switch g {
        // A2107 : touché ailleurs (page des gestes), le nouveau bloc se lit tout de suite, comme au téléphone.
        case .choisir, .continuer, .reprendre, .complication: Appui.change { Poignet.jouer(.click); faire(g, .now); page = .etapes }
        case .cocher(let p, let i, _): Appui.surPlace("\(p.visite)|\(i)") { Poignet.jouer(.click); faire(g, .now) }
        default: Poignet.jouer(.click); faire(g, .now)
        }
    }
    private func minuteur(_ id: String, _ f: (String, String) -> GesteMontre) {
        // « Pause » prend la place de « Démarrer », « ✓ Analyse » celle de « Vu » : un double appui défaisait le premier.
        Appui.change {
            let t = Date.now
            Poignet.jouer(.click)
            annonce = nil
            faire(f(id, empreinte(id, t)), t)
        }
    }
    private func vu(_ o: CoupDOeil) {
        guard let id = o.minuteur else { return }
        if o.echeance != nil { minuteur(id) { .acquitter(minuteur: $0, vu: $1) } } else { Appui.change { Poignet.jouer(.click); annonce = nil } }
    }
}

@MainActor enum Poignet {
    static func jouer(_ h: WKHapticType) { WKInterfaceDevice.current().play(h) }
}

typealias GesteMinuteur = (String, (String, String) -> GesteMontre) -> Void

// MARK: - Le temps

/// Le temps en énorme dans l'anneau de la marque, et le bouton du moment. À l'échéance, la page passe à l'ambre : ce qu'il
/// faut faire en grand, et « Vu » (un toucher, ou deux pincements des doigts). Les deux autres pages gardent la main.
private struct PageTemps: View {
    @Environment(\.isLuminanceReduced) private var veille
    let o: CoupDOeil
    let du: Date?
    let horsPortee: Bool
    var sansAlerte = false
    /// Appuis bloqués : le temps seul, sans bouton.
    var bloque = false
    let minuteur: GesteMinuteur
    let vu: () -> Void

    var body: some View {
        Group {
            if let du { echeance(du) } else { enCours }
        }
        .containerBackground(du == nil ? Color.black : Color.Contrat.warnSoft, for: .tabView)
    }

    private func echeance(_ du: Date) -> some View {
        VStack(spacing: 4) {
            // « C'est l'heure » et « Vu » d'abord : le bouton prend sa place, les mots se partagent le reste. En très grand texte, la
            // taille se borne à la place qui reste, et le libellé passe à la ligne plutôt que de se couper ; les mots de l'auteur ne se retirent jamais.
            ViewThatFits(in: .vertical) {
                mots(du, .title3)
                mots(du, .title3).dynamicTypeSize(...DynamicTypeSize.large)
                mots(du, .headline).dynamicTypeSize(...DynamicTypeSize.large)
                mots(du, .footnote).dynamicTypeSize(...DynamicTypeSize.large)
                // Un long libellé sur 40 mm : « depuis » rejoint la première ligne, et rend la sienne aux mots de l'auteur.
                mots(du, .footnote, serre: true).dynamicTypeSize(...DynamicTypeSize.large)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !veille && !bloque {
                Button(action: vu) { 
                    Label("Vu", systemImage: "checkmark").font(.title3.weight(.bold)).foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 64).background(Color.Contrat.warnLine, in: .rect(cornerRadius: 30))
                }
                    .buttonStyle(.plain)
                    .handGestureShortcut(.primaryAction)
                    .accessibilityHint("L’échéance est vue : l’alarme se tait")
                    .layoutPriority(1)
            }
        }
        .foregroundStyle(Color.Contrat.warnLine)
    }

    private func mots(_ du: Date, _ police: Font, serre: Bool = false) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                Text("△ C’est l’heure").lineLimit(1).minimumScaleFactor(0.8)
                if serre { depuis(du) }
            }
            .font(.footnote.weight(.semibold))
            Spacer(minLength: 0)
            // Les marges : les bords arrondis de l'écran, et les points de page à droite.
            Text(o.mot.isEmpty ? o.tete : o.mot).font(police.weight(.bold)).multilineTextAlignment(.center)
                .minimumScaleFactor(0.7).lineLimit(serre ? 6 : 3).padding(.horizontal, serre ? 8 : 14)
                // Servis avant les vides : à priorité égale, la pile partage la hauteur avec eux, et le libellé se coupait à deux
                // lignes alors que la troisième avait sa place.
                .layoutPriority(2)
            if !o.suite.isEmpty { Text(o.suite).font(.footnote).multilineTextAlignment(.center).lineLimit(2).padding(.horizontal, 14).layoutPriority(1) }
            if !serre { HStack(spacing: 4) { Text("depuis"); depuis(du) }.font(.footnote.weight(.semibold)) }
            Spacer(minLength: 0)
        }
    }

    /// Le temps passé depuis l'échéance, et le signe quand l'iPhone est loin, sur une ligne qui existe déjà.
    @ViewBuilder private func depuis(_ du: Date) -> some View {
        Text(du, style: .timer).monospacedDigit().fixedSize()
        if horsPortee { Image(systemName: "iphone.slash").accessibilityLabel(IPhoneLoin.dit) }
    }

    private var enCours: some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let d = min(g.size.width, g.size.height)
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    ZStack {
                        AnneauSession(part: part(ctx.date), taille: d, logo: true, vide: true)
                        VStack(spacing: 0) {
                            TempsOeil(o: o).font(.system(size: d * 0.27, weight: .bold)).monospacedDigit()
                                .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.5)
                                .frame(maxWidth: d * 0.62)
                                .foregroundStyle(o.phase == .pause || o.phase == .pret ? Color.Contrat.ink2 : Color.Contrat.ink)
                                // Au-dessus du temps, posé sans rien pousser vers l'arc : « depuis » après un arrêt, ou le signe quand
                                // l'iPhone est loin (les mots n'y tiennent pas sur 40 mm ; les autres pages et la liste les disent).
                                .overlay(alignment: .top) {
                                    if horsPortee {
                                        Image(systemName: "iphone.slash").font(.system(size: max(10, d * 0.085), weight: .semibold))
                                            .foregroundStyle(Color.Contrat.warnLine).offset(y: -d * (heures(ctx.date) ? 0.14 : 0.11))   // avec des heures, les chiffres rapetissent et montent
                                            .accessibilityLabel(IPhoneLoin.dit)
                                    } else if o.phase == .arrete {
                                        Text("depuis").font(.system(size: max(10, d * 0.075))).foregroundStyle(Color.Contrat.ink2)
                                            .lineLimit(1).fixedSize().offset(y: -d * 0.085)
                                    }
                                }
                            Text(sous).font(.system(size: max(11, d * 0.085), weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                                .lineLimit(1).minimumScaleFactor(0.7)
                                // Plus bas que le temps, l'arc se resserre : la ligne tient dans sa corde.
                                .frame(maxWidth: d * (o.phase == .arrete ? 0.46 : 0.54))
                        }
                        // Le centre de l'anneau n'est pas celui de son cadre (le poussoir est au-dessus).
                        .offset(x: -d * 0.032, y: d * 0.048)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .accessibilityElement(children: .combine)
            // Les mots de l'auteur sous l'anneau, à pleine largeur ; ceux du cycle sont sur son bouton.
            if !nom.isEmpty {
                Text(nom).font(.footnote.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                    .padding(.horizontal, 12)
            }
            if sansAlerte {
                Text("△ Poignet levé seulement").font(.caption2.weight(.semibold)).foregroundStyle(Color.Contrat.warnLine)
                    .accessibilityLabel("Alertes non autorisées : poignet baissé, la montre ne prévient pas")
            }
            if !veille && !bloque, let id = o.minuteur { boutons(id) }
        }
    }

    private func heures(_ t: Date) -> Bool {
        o.duree >= 3600 || o.depuis.map { t.timeIntervalSince($0) >= 3600 } ?? false
    }

    private func part(_ t: Date) -> Double? {
        guard o.duree > 0 else { return nil }
        switch o.phase {
        case .marche: return o.fin.map { $0.timeIntervalSince(t) / o.duree }
        case .pause: return o.fige / o.duree
        default: return nil
        }
    }

    private var sous: String {
        switch o.phase {
        case .marche: o.boucle ? o.tete : "restant"
        case .arrete: o.arret
        case .echu: "△ passé"
        case .pause: "en pause"
        case .pret: o.boucle ? "Cycle prêt" : "prêt"
        case .chrono: "écoulé"
        case .sans: ""
        }
    }

    /// Ce que le temps compte. Un cycle l'a sur son bouton, sauf quand le bouton n'est pas là.
    private var nom: String {
        let quoi = o.mot.isEmpty ? o.tete : o.mot
        if o.boucle { return o.phase == .marche && (veille || bloque) && !o.mot.isEmpty ? quoi : "" }
        return quoi
    }

    @ViewBuilder private func boutons(_ id: String) -> some View {
        HStack(spacing: 6) {
            switch o.phase {
            case .marche where o.boucle:
                Button { minuteur(id) { .cycleSuivant(minuteur: $0, vu: $1) } } label: {
                    MotCycle(mot: o.mot.isEmpty ? "Cycle suivant" : o.mot).padding(.horizontal, 6).foregroundStyle(Color.Contrat.onPrimary)
                        .frame(maxWidth: .infinity, minHeight: 52).background(Color.Contrat.act, in: .capsule)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(o.mot.isEmpty ? "Cycle suivant" : "\(o.mot) fait, cycle suivant")
                if !o.arret.isEmpty { Maintenu(titre: o.arret) { minuteur(id) { .arreterCycle(minuteur: $0, vu: $1) } } }
            case .arrete:
                action(o.reprise.isEmpty ? "Reprise" : o.reprise, "arrow.clockwise") { minuteur(id) { .reprendreCycle(minuteur: $0, vu: $1) } }
            case .pret, .pause, .echu:
                action(o.phase == .pret ? "Démarrer" : "Relancer", "play.fill") { minuteur(id) { .lancer(minuteur: $0, vu: $1) } }
            case .marche, .chrono:
                action("Pause", "pause.fill", discret: true) { minuteur(id) { .pause(minuteur: $0, vu: $1) } }
            case .sans: EmptyView()
            }
        }
    }

    private func action(_ mot: String, _ signe: String, discret: Bool = false, _ f: @escaping () -> Void) -> some View {
        Button(action: f) {
            Label(mot, systemImage: signe).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
                .foregroundStyle(discret ? Color.Contrat.ink : Color.Contrat.onPrimary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(discret ? Color.Contrat.amb2 : Color.Contrat.act, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

/// « RACS » se maintient 0,8 s, la jauge verte se remplit ; un appui bref dit « maintenir » et ne fait rien (A1181).
private struct Maintenu: View {
    let titre: String
    var large = false
    let action: () -> Void
    @State private var rempli: CGFloat = 0
    @State private var appui: Date?
    @State private var bref = false

    var body: some View {
        VStack(spacing: 0) {
            Text(titre).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            if bref { Text("maintenir").font(.system(size: 11)).foregroundStyle(Color.Contrat.ink2) }
        }
        .frame(minWidth: 62, maxWidth: large ? .infinity : nil, minHeight: 52)
        .padding(.horizontal, 6)
        .background {
            ZStack(alignment: .leading) {
                Color.Contrat.amb2
                GeometryReader { g in Color.Contrat.doneLine.frame(width: g.size.width * rempli) }
            }
            .clipShape(.capsule)
        }
        .contentShape(.capsule)
        // A2099 : un doigt ganté ou pressé glisse ; le système lâchait l'appui au-delà de 10 points, sans rien faire.
        .onLongPressGesture(minimumDuration: 60, maximumDistance: 30) {} onPressingChanged: { p in
            if p {
                let d = Date.now
                appui = d
                withAnimation(.linear(duration: 0.8)) { rempli = 1 }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(800))
                    guard appui == d else { return }
                    appui = nil
                    rempli = 0
                    Poignet.jouer(.success)
                    action()
                }
            } else {
                if appui != nil {
                    bref = true
                    Task { @MainActor in try? await Task.sleep(for: .seconds(2)); bref = false }
                }
                appui = nil
                withAnimation(.easeOut(duration: 0.15)) { rempli = 0 }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titre)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
    }
}

/// Les appuis bloqués : la couronne débloque, ce qu'une goutte ou un gant mouillé ne fait pas par erreur. Un petit coup de
/// manche ne suffit pas, et un tour abandonné revient à zéro. La couronne peut ne jamais répondre (le système donne le
/// focus à autre chose) : maintenir 3 s débloque aussi, toujours, et c'est écrit. Personne ne reste enfermé.
private struct Verrou: View {
    let debloquer: () -> Void
    @State private var tour = 0.0
    @State private var fait = false
    @State private var tenu: CGFloat = 0
    @FocusState private var couronne: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
            VStack(alignment: .leading, spacing: 0) {
                Text("Tournez la couronne").font(.footnote.weight(.semibold))
                Text("ou maintenez 3 s").font(.caption2)
            }
            .lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(Color.Contrat.ink)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background {
            ZStack(alignment: .leading) {
                Color.Contrat.amb2
                GeometryReader { g in Color.Contrat.doneLine.frame(width: g.size.width * max(tenu, min(1, abs(tour)))) }
            }
            .clipShape(.capsule)
        }
        .background(.black)
        .focusable()
        .focused($couronne)
        .digitalCrownRotation($tour, from: -1, through: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
        .contentShape(.capsule)
        .onLongPressGesture(minimumDuration: 3, maximumDistance: 30) { ouvrir() } onPressingChanged: { p in
            withAnimation(p ? .linear(duration: 3) : .easeOut(duration: 0.15)) { tenu = p ? 1 : 0 }
        }
        // Demandé dès l'apparition, le focus est refusé : la vue n'est pas encore posée (essai 42 mm).
        .task {
            for d in [300, 700, 1500] {
                try? await Task.sleep(for: .milliseconds(d))
                if Task.isCancelled { return }
                if !couronne { couronne = true }
            }
        }
        .onChange(of: tour) { _, v in if abs(v) >= 0.98 { ouvrir() } }
        .task(id: tour) {
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled && !fait && tour != 0 { tour = 0 }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Appuis bloqués")
        .accessibilityAction(named: "Débloquer") { ouvrir() }
    }

    private func ouvrir() {
        guard !fait else { return }
        fait = true
        Poignet.jouer(.success)
        debloquer()
    }
}

/// L'iPhone est hors de portée (A2151) : ce que la montre montre peut dater, et poignet baissé elle ne prévient plus, l'iPhone sonne
/// seul. Dit sur chaque page et dans la liste, en ambre, sans fenêtre (règle 11). Court pendant la session : jamais aux dépens du temps.
struct IPhoneLoin: View {
    static let dit = "iPhone hors de portée. La montre n’est pas à jour. Vos gestes partiront au retour."
    var court = false
    var body: some View {
        Group {
            if court {
                Text("iPhone loin").lineLimit(1).minimumScaleFactor(0.7)
            } else {
                Label("iPhone loin · pas à jour", systemImage: "iphone.slash").fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.caption2.weight(.semibold)).foregroundStyle(Color.Contrat.warnLine)
        .accessibilityLabel(Self.dit)
    }
}

extension EnvironmentValues { @Entry var iPhoneLoin = false }

// MARK: - Le temps, en haut des autres pages

private struct BandeauTemps: View {
    let o: CoupDOeil
    let du: Date?
    @Environment(\.iPhoneLoin) private var loin
    private var droite: String { o.phase == .arrete ? o.arret : o.phase == .pret ? "prêt" : o.phase == .pause ? "en pause" : o.tete }

    var body: some View {
        if o.phase == .sans {
            if loin { IPhoneLoin(court: true).padding(.horizontal, 8).padding(.vertical, 2).background(.black, in: .capsule) }
        } else {
            ligne
        }
    }

    /// À droite du temps, dans la même bande : elle ne grandit pas, rien de ce qui défile n'est masqué. Ce que le temps compte
    /// reste au-dessus s'il tient ; en très grand texte, le signe seul.
    private var mention: some View {
        ViewThatFits(in: .horizontal) {
            VStack(alignment: .trailing, spacing: 0) { Text(droite).lineLimit(1).foregroundStyle(Color.Contrat.ink2); Text("iPhone loin").lineLimit(1) }
            VStack(alignment: .trailing, spacing: 0) { Text(Libelle.court(droite)).lineLimit(1).foregroundStyle(Color.Contrat.ink2); Text("iPhone loin").lineLimit(1) }
            Text("iPhone loin").lineLimit(1)
            Image(systemName: "iphone.slash")
        }
        .font(.caption2.weight(.semibold)).foregroundStyle(Color.Contrat.warnLine)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(droite). \(IPhoneLoin.dit)")
    }

    @ViewBuilder private var ligne: some View {
        if o.phase != .sans {
            HStack(spacing: 6) {
                if du != nil {
                    Text("△ \(o.mot.isEmpty ? o.tete : o.motBref)").font(.footnote.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                } else {
                    // iPhone loin : l'anneau laisse sa place aux mots, sur 40 mm les deux ne tiennent pas.
                    if !loin { TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        AnneauSession(part: o.phase == .marche && o.duree > 0 ? o.fin.map { $0.timeIntervalSince(ctx.date) / o.duree } : nil, taille: 22, logo: true)
                    } }
                    TempsOeil(o: o).font(.headline).monospacedDigit().lineLimit(1)
                        .fixedSize(horizontal: loin, vertical: false)   // entier avant la mention : un minuteur prend toute la place offerte
                }
                Spacer(minLength: 0)
                if loin && du != nil {
                    Image(systemName: "iphone.slash").font(.caption2.weight(.semibold)).accessibilityLabel(IPhoneLoin.dit)
                } else if loin {
                    mention
                } else if du == nil {
                    // Le nom entier, sinon le nom court, sinon deux lignes : jamais « Réévaluati… ».
                    ViewThatFits(in: .horizontal) {
                        Text(droite).lineLimit(1)
                        Text(Libelle.court(droite)).lineLimit(1)
                        Text(Libelle.deuxLignes(Libelle.court(droite))).lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.trailing)
                    }
                    .font(.caption2.weight(.semibold)).foregroundStyle(Color.Contrat.ink2)
                    .accessibilityLabel(droite)
                }
            }
            .foregroundStyle(du != nil ? Color.Contrat.warnLine : o.phase == .marche || o.phase == .arrete ? Color.Contrat.ok : Color.Contrat.ink)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(du != nil ? Color.Contrat.warnSoft : .black, in: .capsule)
            .accessibilityElement(children: .combine)
        }
    }
}

private extension View {
    func carte(_ fond: Color = Color.Contrat.work, haut: CGFloat = 60) -> some View {
        padding(.horizontal, 11).padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: haut, alignment: .leading)
            .background(fond, in: .rect(cornerRadius: 16))
            .contentShape(.rect(cornerRadius: 16))
    }
}

// MARK: - Les étapes

private struct PageEtapes: View {
    let aide: Aide
    let session: Session
    let o: CoupDOeil
    let du: Date?
    let geste: (GesteMontre) -> Void

    var body: some View {
        ScrollViewReader { defile in
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if let b = session.blocCourant(aide), let p = session.passageCourant {
                        Text(b.titre).font(.footnote.weight(.semibold)).foregroundStyle(Color.Contrat.ink2)
                            .padding(.horizontal, 6).id("tete").accessibilityAddTraits(.isHeader)
                        if b.nature == .decision { decision(b, p) } else { etapes(b, p) }
                    }
                }
            }
            // Un autre bloc : on le lit depuis son début.
            .onChange(of: session.passageCourant) { _, _ in defile.scrollTo("tete", anchor: .top) }
        }
        .safeAreaInset(edge: .top, spacing: 4) { BandeauTemps(o: o, du: du) }
    }

    @ViewBuilder private func decision(_ b: Bloc, _ p: Session.Passage) -> some View {
        Text(b.question ?? "").font(.headline).padding(.horizontal, 6).padding(.bottom, 2)
        ForEach(Array((b.options ?? []).enumerated()), id: \.offset) { i, r in
            Button { geste(.choisir(passage: p, option: i)) } label: { Text(r.libelle).font(.body.weight(.semibold)).carte(haut: 64) }
                .buttonStyle(.plain).padding(.bottom, 4)   // deux réponses : l'écart d'un doigt ganté
        }
        if session.dansUneComplication { reprendre(p) }
    }

    @ViewBuilder private func etapes(_ b: Bloc, _ p: Session.Passage) -> some View {
        ForEach(Array(aide.items(du: b).enumerated()), id: \.element.id) { i, it in
            let fait = session.estCochee(i)
            Button { geste(.cocher(passage: p, index: i, coche: !fait)) } label: {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: fait ? "checkmark.circle.fill" : "circle").font(.title3)
                        .foregroundStyle(fait ? Color.Contrat.ok : Color.Contrat.ink2)
                    VStack(alignment: .leading, spacing: 1) {
                        if !fait { PastilleNiveau(it.niveau); moment(it, i) }
                        Text(Markdown.attribue(it.faire)).font(.body.weight(.semibold))
                            .foregroundStyle(fait ? Color.Contrat.ink2 : Color.Contrat.ink)
                        // La dose, le réglage : jamais coupés, jamais retirés.
                        if !it.attendu.isEmpty { Text(Markdown.attribue(it.attendu)).font(.footnote).foregroundStyle(fait ? Color.Contrat.ink2 : Color.Contrat.ink) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .carte()
            }
            .buttonStyle(.plain)
            .accessibilityValue(fait ? "faite" : "à faire")
        }
        if session.dansUneComplication && b.suivant == nil {
            reprendre(p)
        } else if b.suivant != nil {
            // La règle de l'iPhone : « Continuer » attend les étapes nécessaires (A972, A1534).
            let reste = session.restantes(aide)
            if reste > 0 {
                Text(reste > 1 ? "\(reste) étapes restantes" : "1 étape restante")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Color.Contrat.ink2)
                    .frame(maxWidth: .infinity, minHeight: 32)
            } else {
                plein("Continuer") { geste(.continuer(passage: p)) }
            }
        }
    }

    /// A2128 : le moment de l'étape, les mots de l'iPhone. Sans lui, une étape prévue plus tard ressemblait à une étape à faire.
    @ViewBuilder private func moment(_ it: Item, _ i: Int) -> some View {
        if let m = session.moment(i, aide: aide), let e = Etiquette.de(it, moment: m, aide: aide) {
            Text(e.mot).font(.caption2.weight(.semibold))
                .foregroundStyle(e.registre == .faite ? Color.Contrat.ok : e.enAttente ? Color.Contrat.ink2 : Color.Contrat.act)
        }
    }

    private func reprendre(_ p: Session.Passage) -> some View {
        plein("Reprendre" + (session.retours.last.flatMap { aide.bloc($0.bloc) }.map { " · " + $0.titre } ?? "")) { geste(.reprendre(passage: p)) }
    }

    private func plein(_ mot: String, _ f: @escaping () -> Void) -> some View {
        Button(action: f) {
            Text(mot).font(.body.weight(.semibold)).foregroundStyle(Color.Contrat.onPrimary).multilineTextAlignment(.center)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 48).background(Color.Contrat.act, in: .rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Les gestes

private struct PageGestes: View {
    let aide: Aide
    let session: Session
    let o: CoupDOeil
    let du: Date?
    let geste: (GesteMontre) -> Void
    let minuteur: GesteMinuteur
    let bloquer: () -> Void
    var terminer: (() -> Void)?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(o.gestes) { g in
                    Button { geste(.compter(compteur: g.id, avant: g.compte)) } label: {
                        HStack(spacing: 6) {
                            VStack(alignment: .leading, spacing: 0) {
                                NomGeste(nom: g.nom)
                                quand(g)
                            }
                            Spacer(minLength: 0)
                            Text("\(g.compte)").font(.title.weight(.bold)).monospacedDigit()
                            Image(systemName: "plus").font(.title3.weight(.bold)).foregroundStyle(Color.Contrat.onPrimary)
                                .frame(width: 44, height: 44).background(Color.Contrat.act, in: .circle)
                        }
                        .carte(g.pret ? Color.Contrat.primarySoft : Color.Contrat.work, haut: 84)
                    }
                    .buttonStyle(.plain).padding(.bottom, 8)
                    .accessibilityLabel("Compter : \(g.nom), \(g.compte)\(g.pret ? ", maintenant" : "")")
                }
                // Les autres minuteurs : celui qui mène a sa page.
                ForEach(aide.minuteurs.filter { $0.id != o.minuteur }) { m in autre(m) }
                complications
                Button { geste(.horodater) } label: { Label("Noter l’heure", systemImage: "clock").font(.body.weight(.semibold)).carte() }
                    .buttonStyle(.plain)
                Button(action: bloquer) { Label("Bloquer les appuis", systemImage: "lock").font(.body.weight(.semibold)).carte() }
                    .buttonStyle(.plain)
                    .accessibilityHint("Pluie, sang sur l’écran. La couronne débloque.")
                // Maintenu, comme « Fin » au téléphone : tout en bas, un appui bref ne termine rien.
                if let terminer { Maintenu(titre: "Terminer", large: true, action: terminer).padding(.top, 8) }
            }
        }
        .safeAreaInset(edge: .top, spacing: 4) { BandeauTemps(o: o, du: du) }
    }

    @ViewBuilder private func quand(_ g: CoupDOeil.Geste) -> some View {
        Group {
            if g.pret {
                Text("maintenant").fontWeight(.bold).foregroundStyle(Color.Contrat.act)
            } else if let a = g.attendu, a > .now {
                Text("dans \(Text(timerInterval: min(Date.now, a)...a, countsDown: true))").foregroundStyle(Color.Contrat.ink2)
            } else if let d = g.dernier {
                Text("il y a \(Text(d, style: .timer))").foregroundStyle(Color.Contrat.ink2)
            } else {
                Text("pas encore").foregroundStyle(Color.Contrat.ink2)
            }
        }
        .font(.footnote).monospacedDigit().lineLimit(1)
    }

    private func autre(_ m: Minuteur) -> some View {
        let e = session.minuteurs[m.id] ?? EtatMinuteur()
        let echu = session.estEchu(m.id, aide: aide)
        let alarme = echu && !e.vu
        return Button {
            if alarme { minuteur(m.id) { .acquitter(minuteur: $0, vu: $1) } }
            else if e.enMarche { minuteur(m.id) { .pause(minuteur: $0, vu: $1) } }
            else { minuteur(m.id) { .lancer(minuteur: $0, vu: $1) } }
        } label: {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(m.court ?? Libelle.parties(m.libelle).nom).font(.footnote.weight(.semibold)).foregroundStyle(Color.Contrat.ink2)
                            .lineLimit(2)
                        Text(duree(m.nature == .cycle ? (session.restant(m.id, aide: aide, t: ctx.date) ?? 0).rounded(.up) : session.ecoule(m.id, t: ctx.date)))
                            .font(.title3.weight(.bold)).monospacedDigit()
                    }
                    Spacer(minLength: 0)
                    if echu { Text(alarme ? "△ Vu ?" : "△ passé").font(.footnote.weight(.bold)) }
                    else { Image(systemName: e.enMarche ? "pause.fill" : "play.fill").foregroundStyle(Color.Contrat.act) }
                }
            }
            .foregroundStyle(echu ? Color.Contrat.warnLine : Color.Contrat.ink)
            .carte(alarme ? Color.Contrat.warnSoft : Color.Contrat.work)
        }
        .buttonStyle(.plain)
        .accessibilityHint(alarme ? "Marquer l’échéance comme vue" : e.enMarche ? "Mettre en pause" : "Lancer")
    }

    @ViewBuilder private var complications: some View {
        if let p = session.passageCourant {
            // En sortir à tout moment, comme la touche verte du téléphone (A2106) : la page des étapes n'offre « Reprendre »
            // qu'au bout, et une complication à plusieurs blocs ouverte par erreur demandait d'en cocher les étapes.
            if session.dansUneComplication, let r = session.retours.last.flatMap({ aide.bloc($0.bloc) }) {
                Button { geste(.reprendre(passage: p)) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.uturn.backward").foregroundStyle(Color.Contrat.ok)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Reprendre").font(.caption2).foregroundStyle(Color.Contrat.ink2)
                            Text(r.titre).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                        }
                    }
                    .carte()
                }
                .buttonStyle(.plain)
            }
            ForEach(aide.excursions, id: \.cible) { x in
                let ici = p.bloc == x.cible
                Button { geste(.complication(cible: x.cible, passage: p)) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "bolt.fill").foregroundStyle(Color.Contrat.bolt)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(ici ? "Vous y êtes" : "Complication").font(.caption2).foregroundStyle(Color.Contrat.ink2)
                            Text(x.libelle).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                        }
                    }
                    .carte()
                }
                .buttonStyle(.plain).disabled(ici)
            }
        }
    }
}

/// Ce que confirme le bouton du cycle, à côté de « RACS » : deux lignes, un cran plus petit, puis le nom court (A462) plutôt
/// qu'un mot coupé (« Rééva-luation… », essai 40 mm). Le libellé entier est à l'échéance, et se lit à voix haute.
private struct MotCycle: View {
    let mot: String

    var body: some View {
        let deux = Libelle.deuxLignes(mot), bref = Conduite.motBref(mot)
        let nom = Libelle.deuxLignes(bref), court = Libelle.deuxLignes(Libelle.court(Libelle.parties(bref).nom))
        ViewThatFits(in: .horizontal) {
            ligne(mot, .footnote)
            ligne(deux, .footnote)
            ligne(deux, .system(size: 11))
            ligne(nom, .footnote)
            ligne(nom, .system(size: 11))
            ligne(court, .footnote)
            ligne(court, .system(size: 11))
            Text(court).font(.footnote.weight(.semibold)).lineLimit(2).minimumScaleFactor(0.7)
        }
        .multilineTextAlignment(.center)
    }
    private func ligne(_ t: String, _ police: Font) -> some View {
        HStack(spacing: 4) { Image(systemName: "checkmark"); Text(t).lineLimit(2) }.font(police.weight(.semibold))
    }
}

/// Le nom d'un geste : un cran plus petit plutôt qu'un mot coupé (« Adréna-line », essai 42 mm).
private struct NomGeste: View {
    let nom: String

    var body: some View {
        let deux = Libelle.deuxLignes(nom)
        ViewThatFits(in: .horizontal) {
            Text(nom).font(.body.weight(.semibold)).lineLimit(1)
            Text(deux).font(.body.weight(.semibold)).lineLimit(2)
            Text(deux).font(.callout.weight(.semibold)).lineLimit(2)
            Text(deux).font(.footnote.weight(.semibold)).lineLimit(2)
            Text(nom).font(.footnote.weight(.semibold)).lineLimit(3).minimumScaleFactor(0.8)
        }
        .accessibilityLabel(nom)
    }
}

// MARK: - Le parcours

/// Le petit schéma (A2063) : le bloc d'avant, celui où l'on est, et chaque suite avec la réponse qui y mène. Il se lit et
/// ne se touche pas : répondre reste à la page des étapes. Les titres passent à la ligne, jamais coupés.
private struct PageParcours: View {
    let p: Parcours
    let o: CoupDOeil
    let du: Date?
    private let trait = Color.Contrat.ink2.opacity(0.7)

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if let a = p.avant {
                    Text((a.fait ? "✓ " : "○ ") + a.titre).font(.footnote.weight(.semibold))
                        .foregroundStyle(a.fait ? Color.Contrat.ok : Color.Contrat.ink2)
                        .boite(bord: a.fait ? Color.Contrat.ok : trait)
                        .accessibilityLabel("Avant : \(a.titre)\(a.fait ? "" : ", incomplet")")
                    fleche
                }
                VStack(spacing: 0) {
                    Text(p.ici).font(.body.weight(.bold))
                    if p.passage > 1 { Text("\(p.passage)e passage").font(.caption2.weight(.semibold)) }
                }
                .foregroundStyle(Color.Contrat.onPrimary)
                .boite(fond: Color.Contrat.act)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Vous êtes ici : \(p.ici)")
                let L = p.suites + (p.retour.map { [Parcours.Suite(reponse: "Reprendre", titre: $0, deja: true)] } ?? [])
                if L.count == 1, let x = L.first {
                    fleche
                    suite(x.reponse, x.titre, retour: x.deja)
                } else {
                    branches(L)
                }
            }
            .padding(.horizontal, 2).padding(.top, 8).padding(.bottom, 8)   // en haut : le bloc bleu ne touche pas la ligne du temps
        }
        .safeAreaInset(edge: .top, spacing: 4) { BandeauTemps(o: o, du: du) }
    }

    /// Une décision : un tronc à gauche, une branche par réponse, toutes pareilles.
    private func branches(_ L: [Parcours.Suite]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(L.enumerated()), id: \.offset) { i, x in
                HStack(spacing: 0) {
                    Branche(derniere: i == L.count - 1).stroke(trait, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .frame(width: 18).accessibilityHidden(true)
                    suite(x.reponse, x.titre, retour: x.deja).padding(.top, 8)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var fleche: some View {
        Image(systemName: "arrow.down").font(.system(size: 12, weight: .bold)).foregroundStyle(trait)
            .frame(height: 18).accessibilityHidden(true)
    }

    private func suite(_ reponse: String, _ titre: String, retour: Bool) -> some View {
        VStack(spacing: 1) {
            if !reponse.isEmpty { Text(reponse).font(.footnote.weight(.bold)).foregroundStyle(Color.Contrat.ink) }
            Text((retour ? "↻ " : "") + titre).font(reponse.isEmpty ? .footnote.weight(.semibold) : .caption2)
                .foregroundStyle(reponse.isEmpty ? Color.Contrat.ink : Color.Contrat.ink2)
        }
        .boite(bord: trait)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((reponse.isEmpty ? "Ensuite : " : reponse + " : ") + titre + (retour ? ", retour" : ""))
    }
}

/// Le coude d'une branche : le tronc descend jusqu'à la suivante, s'arrête à la dernière.
private struct Branche: Shape {
    let derniere: Bool
    func path(in r: CGRect) -> Path {
        let x = r.minX + 6, y = r.midY + 4   // la boîte commence 8 pt plus bas que sa rangée
        var p = Path()
        p.move(to: CGPoint(x: x, y: r.minY)); p.addLine(to: CGPoint(x: x, y: derniere ? y : r.maxY))
        p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: r.maxX, y: y))
        return p
    }
}

private extension View {
    func boite(fond: Color = Color.Contrat.work, bord: Color = .clear) -> some View {
        multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 8).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 32)
            .background(fond, in: .rect(cornerRadius: 13))
            .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(bord, lineWidth: 1.5) }
    }
}
