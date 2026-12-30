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
    /// Fait avancer les minuteurs jusqu'à l'heure donnée ; rend ceux qui viennent d'arriver au bout.
    let avancer: (Date) -> [String]
    /// L'empreinte d'un minuteur à l'heure du geste (ce que le geste a vu).
    let empreinte: (String, Date) -> String
    let faire: (GesteMontre, Date) -> Void

    enum Page: Hashable { case temps, etapes, gestes, parcours }
    @State private var page: Page = .etapes
    @State private var posee = false
    /// Un cycle qui repart seul n'est jamais « échu » : son échéance se dit ici, jusqu'à « Vu » ou 20 s.
    @State private var annonce: Annonce?
    @State private var prevenus: Set<String> = []
    /// « Bloquer les appuis » (A2062) : des gouttes, du sang. Le temps et les alarmes continuent, l'écran ne répond plus.
    @State private var bloque = false

    struct Annonce: Equatable { let minuteur: String; let t: Date }

    var body: some View {
        let o = CoupDOeil(session, aide: aide, t: .now)
        let du = o.echeance ?? (annonce.flatMap { $0.minuteur == o.minuteur && o.phase == .marche ? $0.t : nil })
        TabView(selection: $page) {
            if o.phase != .sans {
                PageTemps(o: o, du: du, horsPortee: horsPortee, minuteur: minuteur, vu: { vu(o) }).tag(Page.temps)
            }
            PageEtapes(aide: aide, session: session, o: o, du: du, geste: geste).tag(Page.etapes)
            PageGestes(aide: aide, session: session, o: o, du: du, geste: geste, minuteur: minuteur, bloquer: { Poignet.jouer(.click); bloque = true }).tag(Page.gestes)
            // Un bloc seul n'a pas de parcours ; la page ne va et ne vient jamais pendant une session.
            if aide.blocs.count > 1 { PageParcours(p: Parcours(session, aide: aide), o: o, du: du).tag(Page.parcours) }
        }
        .tabViewStyle(.verticalPage)
        .allowsHitTesting(!bloque)
        .overlay(alignment: .bottom) { if bloque { Verrou { bloque = false } } }
        // Bloqué, on ne change plus de page : celle du temps, où l'échéance s'affiche.
        .onChange(of: bloque) { _, v in if v && o.phase != .sans { page = .temps } }
        .navigationTitle(aide.commun.code.isEmpty ? aide.titre : aide.commun.code)
        .navigationBarTitleDisplayMode(.inline)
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

    /// L'horloge du poignet : l'échéance se sent, le signal d'avant aussi (une fois par passage, A1548).
    private func battre(_ t: Date) {
        let echus = avancer(t)
        if !echus.isEmpty {
            Poignet.jouer(.notification)
            if let id = echus.first(where: { id in aide.minuteurs.first { $0.id == id }?.boucle == true }) { annonce = Annonce(minuteur: id, t: t) }
        }
        if let a = annonce, t.timeIntervalSince(a.t) > 20 { annonce = nil }
        for m in aide.minuteurs where m.nature == .cycle {
            guard let pre = m.signalAvant, m.secondes > pre, session.minuteurs[m.id]?.enMarche == true,
                  let r = session.restant(m.id, aide: aide, t: t) else { continue }
            if r > Double(pre) { if prevenus.contains(m.id) { prevenus.remove(m.id) } }
            else if r > 0, !prevenus.contains(m.id) { prevenus.insert(m.id); Poignet.jouer(.directionUp) }
        }
    }

    // Le retour part AVANT l'action : l'action peut retirer la vue touchée, et `.sensoryFeedback` a planté l'app de
    // l'iPhone dans ce cas (`Retour`, InstrumentsView.swift).
    private func geste(_ g: GesteMontre) { Poignet.jouer(.click); faire(g, .now) }
    private func minuteur(_ id: String, _ f: (String, String) -> GesteMontre) {
        let t = Date.now
        Poignet.jouer(.click)
        annonce = nil
        faire(f(id, empreinte(id, t)), t)
    }
    private func vu(_ o: CoupDOeil) {
        guard let id = o.minuteur else { return }
        if o.echeance != nil { minuteur(id) { .acquitter(minuteur: $0, vu: $1) } } else { Poignet.jouer(.click); annonce = nil }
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
            Text("△ C’est l’heure").font(.footnote.weight(.semibold))
            Spacer(minLength: 0)
            Text(o.mot.isEmpty ? o.tete : o.mot).font(.title2.weight(.bold)).multilineTextAlignment(.center)
                .minimumScaleFactor(0.7).lineLimit(3)
            if !o.suite.isEmpty { Text(o.suite).font(.footnote).multilineTextAlignment(.center).lineLimit(2) }
            HStack(spacing: 4) { Text("depuis"); Text(du, style: .timer).monospacedDigit().fixedSize() }
                .font(.footnote.weight(.semibold))
            Spacer(minLength: 0)
            if !veille {
                Button(action: vu) { 
                    Label("Vu", systemImage: "checkmark").font(.title3.weight(.bold)).foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 64).background(Color.Contrat.warnLine, in: .rect(cornerRadius: 30))
                }
                    .buttonStyle(.plain)
                    .handGestureShortcut(.primaryAction)
                    .accessibilityHint("L’échéance est vue : l’alarme se tait")
            }
        }
        .foregroundStyle(Color.Contrat.warnLine)
    }

    private var enCours: some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let d = min(g.size.width, g.size.height)
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    ZStack {
                        AnneauSession(part: part(ctx.date), taille: d, logo: true, vide: true)
                        VStack(spacing: 0) {
                            if o.phase == .arrete { Text("depuis").font(.caption2).foregroundStyle(Color.Contrat.ink2) }
                            TempsOeil(o: o).font(.system(size: d * 0.27, weight: .bold)).monospacedDigit()
                                .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.5)
                                .foregroundStyle(o.phase == .pause || o.phase == .pret ? Color.Contrat.ink2 : Color.Contrat.ink)
                            Text(sous).font(.system(size: max(11, d * 0.085), weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                        }
                        .frame(width: d * 0.68)
                        // Le centre de l'anneau n'est pas celui de son cadre (le poussoir est au-dessus).
                        .offset(x: -d * 0.032, y: d * 0.048)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .accessibilityElement(children: .combine)
            if horsPortee {
                Label("iPhone hors de portée", systemImage: "iphone.slash").font(.caption2.weight(.semibold)).foregroundStyle(Color.Contrat.warnLine)
                    .accessibilityHint("Les gestes partiront au retour")
            }
            if !veille, let id = o.minuteur { boutons(id) }
        }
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
        case .marche: o.mot.isEmpty ? o.tete : o.mot
        case .arrete: o.arret
        case .echu: "△ passé"
        case .pause: "en pause"
        case .pret, .chrono, .sans: o.boucle ? "Cycle prêt" : o.tete
        }
    }

    @ViewBuilder private func boutons(_ id: String) -> some View {
        HStack(spacing: 6) {
            switch o.phase {
            case .marche where o.boucle:
                Button { minuteur(id) { .cycleSuivant(minuteur: $0, vu: $1) } } label: {
                    Label(o.mot.isEmpty ? "Cycle suivant" : String(o.mot.split(separator: " ").first ?? ""), systemImage: "checkmark")
                        .font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75).foregroundStyle(Color.Contrat.onPrimary)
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
    let action: () -> Void
    @State private var rempli: CGFloat = 0
    @State private var appui: Date?
    @State private var bref = false

    var body: some View {
        VStack(spacing: 0) {
            Text(titre).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            if bref { Text("maintenir").font(.system(size: 11)).foregroundStyle(Color.Contrat.ink2) }
        }
        .frame(minWidth: 62, minHeight: 52)
        .padding(.horizontal, 6)
        .background {
            ZStack(alignment: .leading) {
                Color.Contrat.amb2
                GeometryReader { g in Color.Contrat.doneLine.frame(width: g.size.width * rempli) }
            }
            .clipShape(.capsule)
        }
        .contentShape(.capsule)
        .onLongPressGesture(minimumDuration: 60) {} onPressingChanged: { p in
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

/// Les appuis bloqués : la couronne débloque, seule commande qu'une goutte ou un gant mouillé ne touche pas par erreur. Un
/// petit coup de manche ne suffit pas, et un tour abandonné revient à zéro.
private struct Verrou: View {
    let debloquer: () -> Void
    @State private var tour = 0.0
    @State private var fait = false
    @FocusState private var couronne: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
            Text("Tournez la couronne").lineLimit(2).minimumScaleFactor(0.8)
        }
        .font(.footnote.weight(.semibold)).foregroundStyle(Color.Contrat.ink)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background {
            ZStack(alignment: .leading) {
                Color.Contrat.amb2
                GeometryReader { g in Color.Contrat.doneLine.frame(width: g.size.width * min(1, abs(tour))) }
            }
            .clipShape(.capsule)
        }
        .background(.black)
        .focusable()
        .focused($couronne)
        .digitalCrownRotation($tour, from: -1, through: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
        .onAppear { couronne = true }
        .onChange(of: tour) { _, v in
            guard !fait, abs(v) >= 0.98 else { return }
            fait = true
            Poignet.jouer(.success)
            debloquer()
        }
        .task(id: tour) {
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled && !fait && tour != 0 { tour = 0 }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Appuis bloqués")
        .accessibilityAction(named: "Débloquer") { debloquer() }
    }
}

// MARK: - Le temps, en haut des autres pages

private struct BandeauTemps: View {
    let o: CoupDOeil
    let du: Date?

    var body: some View {
        if o.phase != .sans {
            HStack(spacing: 6) {
                if du != nil {
                    Text("△ \(o.mot.isEmpty ? o.tete : o.mot)").font(.footnote.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                } else {
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        AnneauSession(part: o.phase == .marche && o.duree > 0 ? o.fin.map { $0.timeIntervalSince(ctx.date) / o.duree } : nil, taille: 22, logo: true)
                    }
                    TempsOeil(o: o).font(.headline).monospacedDigit().lineLimit(1)
                }
                Spacer(minLength: 0)
                if du == nil {
                    Text(o.phase == .arrete ? o.arret : o.phase == .pret ? "prêt" : o.phase == .pause ? "en pause" : o.tete)
                        .font(.caption2.weight(.semibold)).foregroundStyle(Color.Contrat.ink2).lineLimit(1)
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
                        if !fait { PastilleNiveau(it.niveau) }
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(o.gestes) { g in
                    Button { geste(.compter(compteur: g.id, avant: g.compte)) } label: {
                        HStack(spacing: 6) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(g.nom).font(.body.weight(.semibold)).lineLimit(2).minimumScaleFactor(0.8)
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
            }
        }
        .safeAreaInset(edge: .top, spacing: 4) { BandeauTemps(o: o, du: du) }
    }

    @ViewBuilder private func quand(_ g: CoupDOeil.Geste) -> some View {
        Group {
            if g.pret {
                Text("maintenant").fontWeight(.bold).foregroundStyle(Color.Contrat.act)
            } else if let a = g.attendu, a > .now {
                Text("dans \(Text(timerInterval: Date.now...a, countsDown: true))").foregroundStyle(Color.Contrat.ink2)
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
            .padding(.horizontal, 2).padding(.bottom, 8)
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
