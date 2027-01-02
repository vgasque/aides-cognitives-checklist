import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// LE PANNEAU DE SESSION (A2038) : tout ce qui sert pendant qu'on lit le bloc, sous le pouce, en une seule pièce de verre.
/// Replié : le cycle et ce qui presse, puis trois touches. Tiré vers le haut, ou touché, il devient la Conduite SUR PLACE :
/// les gestes, le métronome, les minuteurs, le journal. Les trois touches ne bougent pas. « Terminer » n'y est plus : il
/// est dans le menu ⋯ et au bout de l'algorithme, loin d'un pouce qui va vite.
struct PanneauSession: View {
    @Environment(\.accessibilityReduceMotion) private var calme
    let aide: Aide
    let session: Session
    /// La hauteur de la fenêtre : déplié, le panneau s'arrête à 90 %.
    let hauteur: CGFloat
    /// Très grand texte : le panneau replié rend quelques points au bloc.
    var serre = false
    @Binding var deplie: Bool
    let toutVoir: () -> Void
    /// La hauteur du panneau replié, à chaque mesure.
    var replie: (CGFloat) -> Void = { _ in }
    /// Le doigt qui tire (vers le haut : négatif).
    @State private var tirage: CGFloat = 0
    @State private var hContenu: CGFloat = 420
    @State private var hTete: CGFloat = 200

    private var plafond: CGFloat { max(160, hauteur * 0.9 - hTete) }
    private var cible: CGFloat { min(hContenu, plafond) }
    private var hSuite: CGFloat { max(0, min(cible, (deplie ? cible : 0) - tirage)) }

    private var ouvert: Bool { deplie || tirage != 0 }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Capsule().fill(Color.Contrat.lineStrong).frame(width: 38, height: 5).padding(.vertical, serre && !ouvert ? 4 : 8)
                    .accessibilityHidden(true)
                TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
                    TeteConduite(aide: aide, session: session, t: ctx.date, ouverte: deplie, basculer: basculer)
                        // Le temps est déjà grand : ses mots plafonnent, sans quoi le panneau replié prenait la place de l'étape
                        // suivante en très grand texte (iPhone, 30/12). L'étape, elle, suit la taille choisie.
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                }
            }
            .padding(.horizontal, 20)
            .contentShape(.rect)
            // Prioritaire sur le bouton de la ligne, et seulement ici : un doigt qui bouge en maintenant « RACS » ne tire rien.
            .highPriorityGesture(tirer)
            TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
                BandeControles(aide: aide, session: session, t: ctx.date, ouverte: deplie)
            }
            .padding(.horizontal, 14)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hTete = 180 + $0 }
            if ouvert {
                DefileurConduite {
                    TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
                        ConduiteGestes(aide: aide, session: session, t: ctx.date)
                    }
                    .padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 12)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hContenu = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: hSuite)
                .clipped()
                // Son propre groupe. Jamais de `contentShape(.accessibility)` ici : il rend « Démarrer » et « RACS » non touchables (essai).
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Gestes, minuteurs et journal")
                // Ce qui défile s'efface avant les boutons du minuteur : « Journal » passait collé sous « RACS ».
                .overlay(alignment: .top) {
                    LinearGradient(colors: [Color.Contrat.amb, Color.Contrat.amb.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: min(12, hSuite)).allowsHitTesting(false).accessibilityHidden(true)
                }
                .padding(.top, min(10, hSuite))
                .transition(.opacity)
            }
            TouchesSession(aide: aide, session: session, toutVoir: toutVoir)
                .padding(.horizontal, 14).padding(.top, serre && !ouvert ? 4 : 8).padding(.bottom, serre && !ouvert ? 10 : 14)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Touches de la session")
                .zIndex(1)
        }
        .background { if ouvert { Color.Contrat.amb } }
        .clipShape(.rect(cornerRadius: 40))
        // Le verre du système, teinté de la matière des cartes : un temps ou une dose se lisent quoi qu'il passe dessous.
        .glassEffect(.regular.tint(Color.Contrat.work.opacity(0.72)), in: .rect(cornerRadius: 40))
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in if !ouvert { replie(h) } }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Conduite")
        .accessibilityAction(.escape) { if deplie { basculer() } }
    }

    private func basculer() {
        withAnimation(calme ? Mouvement.calme : .smooth(duration: 0.35)) { deplie.toggle(); tirage = 0 }
    }

    private var tirer: some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .global)
            .onChanged { v in tirage = deplie ? max(0, v.translation.height) : min(0, v.translation.height) }
            .onEnded { v in
                let loin = abs(v.translation.height) > 60 || abs(v.predictedEndTranslation.height) > 180
                withAnimation(calme ? Mouvement.calme : .smooth(duration: 0.35)) {
                    if loin { deplie = v.translation.height < 0 }
                    tirage = 0
                }
            }
    }
}

/// Ce qui mène la session : une alarme pas encore vue, sinon le cycle, sinon le minuteur qui finit le premier.
enum Meneur {
    static func enAlarme(_ m: Minuteur, _ s: Session, _ aide: Aide) -> Bool {
        s.estEchu(m.id, aide: aide) && !(s.minuteurs[m.id]?.vu ?? false)
    }
    static func minuteur(_ aide: Aide, _ s: Session, t: Date) -> Minuteur? {
        if let a = aide.minuteurs.first(where: { enAlarme($0, s, aide) }) { return a }
        if let c = Conduite.cycle(aide) { return c }
        let enMarche = aide.minuteurs.filter { s.minuteurs[$0.id]?.enMarche == true }
        if let m = enMarche.min(by: { (s.restant($0.id, aide: aide, t: t) ?? .infinity) < (s.restant($1.id, aide: aide, t: t) ?? .infinity) }) { return m }
        return aide.minuteurs.first { $0.nature == .cycle } ?? aide.minuteurs.first
    }
    static func nom(_ m: Minuteur) -> String { m.court ?? Libelle.court(m.libelle) }
}

/// La tête du panneau : le mot qui dit ce que compte le temps, le temps en grand, ce qui presse à droite, la jauge.
struct TeteConduite: View {
    let aide: Aide
    let session: Session
    let t: Date
    let ouverte: Bool
    let basculer: () -> Void

    var body: some View {
        let m = Meneur.minuteur(aide, session, t: t)
        VStack(spacing: 0) {
            Button(action: basculer) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    LigneMeneur(aide: aide, session: session, minuteur: m, t: t)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .rotationEffect(.degrees(ouverte ? 180 : 0))
                }
                // 44 pt à toucher, sans déplacer la ligne : la zone n'en faisait que 18 (contrôle d'accessibilité, A2123).
                .padding(.vertical, 13).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(.vertical, -13)
            .accessibilityLabel(ouverte ? "Replier la Conduite" : "Ouvrir la Conduite")
            if let m {
                HStack(alignment: .bottom, spacing: 8) {
                    TempsMeneur(aide: aide, session: session, minuteur: m, t: t, corps: ouverte ? Mesure.tD2 : Mesure.tD1)
                    Spacer(minLength: 0)
                    if ouverte { BoutonPause(aide: aide, session: session, minuteur: m) } else { mini(aligne: .trailing) }
                }
                .contentShape(.rect)
                .onTapGesture(perform: basculer)
                .modifier(ActionsMinuteur(aide: aide, session: session, minuteur: m))
                .padding(.top, 2)
                JaugeMeneur(aide: aide, session: session, minuteur: m, t: t).padding(.top, 8)
            } else if !aide.compteurs.isEmpty {
                mini(aligne: .leading).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.bottom, 4)
    }

    /// « 3 chocs » · « Adrénaline : maintenant » : le compte de chaque geste, et en bleu celui dont c'est le moment.
    @ViewBuilder private func mini(aligne: HorizontalAlignment) -> some View {
        let l = aide.compteurs
        if !l.isEmpty {
            VStack(alignment: aligne, spacing: 1) {
                ForEach(l.prefix(2)) { c in
                    let nom = c.court ?? Libelle.parties(c.libelle).nom
                    if session.etatGeste(c.id, aide: aide)?.pret == true {
                        Text("\(nom)\u{00A0}: maintenant").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                    } else {
                        Text("\(Text("\(session.compteurs[c.id] ?? c.depart)").fontWeight(.semibold).foregroundStyle(Color.Contrat.ink)) \(nom)")
                            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).monospacedDigit()
                    }
                }
                if l.count > 2 {
                    Text("et \(l.count - 2) autre\(l.count > 3 ? "s" : "")").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
            }
            .lineLimit(1).minimumScaleFactor(0.8)
            .accessibilityElement(children: .combine)
        }
    }
}

/// Les boutons du minuteur qui mène : dépliés, ou d'office quand ils servent (échéance, fin de cycle, cycle arrêté).
struct BandeControles: View {
    @Environment(\.accessibilityReduceMotion) private var calme
    let aide: Aide
    let session: Session
    let t: Date
    let ouverte: Bool

    var body: some View {
        let m = Meneur.minuteur(aide, session, t: t)
        let montre = m.map { ControlesCycle.utile($0, aide: aide, session: session) && (ouverte || ControlesCycle.presse($0, aide: aide, session: session, t: t)) } ?? false
        VStack(spacing: 0) {
            if let m, montre {
                ControlesCycle(aide: aide, session: session, minuteur: m).padding(.top, 8)
                    .transition(.asymmetric(insertion: .opacity, removal: .identity))
            }
        }
        .frame(maxWidth: .infinity)
        .clipped()
        // Ils viennent en fondu et partent d'un coup : les trois touches prennent leur place dans la même image, et ceux qui
        // s'effaçaient encore se voyaient derrière elles, même coupés (filmé, 31/12, A2089).
        .animation(montre ? (calme ? Mouvement.calme : Mouvement.long) : nil, value: montre)
    }
}

/// Le temps qui mène, au bas d'une feuille ouverte pendant la session : jamais un temps ni une alarme cachés.
struct BandeTemps: View {
    let aide: Aide
    let session: Session
    /// Ne se montre que quand un minuteur sonne : la vue d'ensemble garde sa place pour l'aide.
    var alarmeSeule = false

    var body: some View {
        TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
            if let m = Meneur.minuteur(aide, session, t: ctx.date), session.minuteurs[m.id]?.premierLancement != nil,
               !alarmeSeule || Meneur.enAlarme(m, session, aide) {
                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        LigneMeneur(aide: aide, session: session, minuteur: m, t: ctx.date)
                        Spacer(minLength: 0)
                        TempsMeneur(aide: aide, session: session, minuteur: m, t: ctx.date, corps: Mesure.tStepL)
                    }
                    if Meneur.enAlarme(m, session, aide) { ControlesCycle(aide: aide, session: session, minuteur: m) }
                }
                .padding(.horizontal, 20).padding(.vertical, 12)
                .glassEffect(.regular.tint(Color.Contrat.work.opacity(0.72)), in: .rect(cornerRadius: 28))
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .frame(maxWidth: 560)
                .padding(.horizontal, 12).padding(.bottom, 8)
            }
        }
    }
}

/// « Cycle 3 · Analyse du rythme dans » : ce que compte le temps d'en dessous.
struct LigneMeneur: View {
    @Environment(Horloge.self) private var horloge: Horloge?
    let aide: Aide
    let session: Session
    let minuteur: Minuteur?
    let t: Date

    var body: some View {
        mot.foregroundStyle(Color.Contrat.ink2).font(.ui(Mesure.tBody, .regular))
            .lineLimit(2).multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func fort(_ s: String) -> Text { Text(s).fontWeight(.semibold).foregroundStyle(Color.Contrat.ink) }

    private var mot: Text {
        guard let m = minuteur else { return fort("Conduite") }
        let e = session.minuteurs[m.id] ?? EtatMinuteur()
        let nom = Meneur.nom(m), ech = Conduite.motEcheance(m), boucle = m.boucle && m.nature == .cycle
        if session.cycleArrete(m.id, aide: aide) { return Text("\(fort(Conduite.mots(m.arret).premier)) depuis") }
        if session.estEchu(m.id, aide: aide) {
            return Text("△ " + (ech.isEmpty ? nom : ech)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.warnLine)
        }
        if horloge?.vientDeSonner(session, m, t: t) == true {
            return Text("△ " + (ech.isEmpty ? "Cycle \(e.cycles) terminé" : ech)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.warnLine)
        }
        let tete = boucle ? "Cycle \(e.cycles + 1)" : nom
        if e.enMarche {
            if m.nature != .cycle { return fort(nom) }
            if !boucle { return m.nommeParSaDuree ? fort(nom) : Text("\(fort(nom)) dans") }
            return Text("\(fort(tete))\u{00A0}· \(ech.isEmpty ? "fin dans" : ech + " dans")")
        }
        if e.entame { return Text("\(fort(tete))\u{00A0}· en pause") }
        // Remis à zéro : l'étape qui le lance est peut-être déjà cochée, elle ne le relancera pas.
        let parGeste = e.premierLancement == nil && aide.items.contains { $0.lance == m.id }
        return Text("\(fort(boucle ? "Cycle prêt" : nom))\(parGeste ? ", part avec le geste coché" : boucle ? "" : ", prêt")")
    }
}

struct TempsMeneur: View {
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    let t: Date
    var corps: CGFloat = Mesure.tD1

    var body: some View {
        let e = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let arrete = session.cycleArrete(minuteur.id, aide: aide)
        let echu = session.estEchu(minuteur.id, aide: aide)
        let v = arrete ? mmss(t.timeIntervalSince(e.arreteDepuis ?? t))
            : session.restant(minuteur.id, aide: aide, t: t).map { mmss($0.rounded(.up)) } ?? mmss(session.ecoule(minuteur.id, t: t))
        Text(v).temps()
            .font(.system(size: corps, weight: .bold)).monospacedDigit()
            .foregroundStyle(echu ? Color.Contrat.warnLine : e.enMarche || arrete ? Color.Contrat.ink : Color.Contrat.ink2)
            .contentTransition(.numericText())
    }
}

struct JaugeMeneur: View {
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    let t: Date
    var body: some View {
        let echu = session.estEchu(minuteur.id, aide: aide)
        let r = session.restant(minuteur.id, aide: aide, t: t) ?? 0
        let vide = minuteur.secondes <= 0 || session.cycleArrete(minuteur.id, aide: aide) || session.minuteurs[minuteur.id]?.premierLancement == nil
        Jauge(part: echu ? 1 : vide ? 0 : 1 - r / Double(minuteur.secondes), pas: 0.5, fond: Color.Contrat.lineStrong.opacity(0.55),
              encre: echu ? Color.Contrat.warnLine : Color.Contrat.act, hauteur: 4)
            .accessibilityHidden(true)
    }
}

/// La pause n'existe que pendant que le temps court.
struct BoutonPause: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    var body: some View {
        if session.minuteurs[minuteur.id]?.enMarche == true {
            Button { bibliotheque.modifier(aide) { $0.pause(minuteur.id, t: .now) } } label: {
                Image(systemName: "pause.fill").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.Contrat.ink)
                    .frame(width: 48, height: 48).background(Color.Contrat.amb2, in: .circle)
            }
            .buttonStyle(.appui(0.96))
            .accessibilityLabel("Pause")
        }
    }
}

/// Les boutons du minuteur qui mène : « Vu » quand il sonne, « Démarrer », « ✓ Analyse du rythme » et « RACS » (maintenu),
/// « Nouvel arrêt » quand le cycle est arrêté. Même hauteur d'un état à l'autre : rien ne bouge sous le doigt.
struct ControlesCycle: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    /// Apparus d'office sous un doigt qui allait cocher une étape, ils restent sourds 0,6 s. Et après chaque appui, et quand un
    /// autre minuteur prend la place (A2099) : « Vu » touché deux fois tombait sur « ✓ Analyse du rythme » et comptait un cycle.
    @State private var sourd = true
    @State private var appuis = 0

    /// Les boutons se montrent sans déplier le panneau : une échéance, les quinze dernières secondes d'un cycle et
    /// jusqu'à trente après sa fin, ou le cycle arrêté (« Nouvel arrêt » à portée immédiate).
    static func presse(_ m: Minuteur, aide: Aide, session s: Session, t: Date) -> Bool {
        if Meneur.enAlarme(m, s, aide) || s.cycleArrete(m.id, aide: aide) { return true }
        // Prêt, et aucune étape ne le lance : son bouton est là d'emblée. En pause : de quoi le relancer.
        let e = s.minuteurs[m.id] ?? EtatMinuteur()
        if !e.enMarche && !s.estEchu(m.id, aide: aide) { return e.premierLancement != nil || !aide.items.contains { $0.lance == m.id } }
        guard m.boucle, e.enMarche, let r = s.restant(m.id, aide: aide, t: t) else { return false }
        // Et juste après l'échéance, tant que l'analyse n'est pas dite : ils partaient à l'instant où l'on en a besoin (A2089).
        return r <= 15 || s.analyseAttendue(m.id, aide: aide, t: t)
    }

    /// Y a-t-il un bouton à montrer ? Un minuteur simple en marche n'en a pas (la pause est à côté du temps).
    static func utile(_ m: Minuteur, aide: Aide, session s: Session) -> Bool {
        s.minuteurs[m.id]?.enMarche != true || m.boucle
    }

    /// Sourd par le geste, jamais par `allowsHitTesting` : l'accessibilité gardait le bouton « non touchable » après les
    /// 0,6 s (fil Xcode, 12ff55a), et VoiceOver l'aurait manqué.
    private func agir(_ f: (inout Session) -> Void) {
        guard !sourd else { return }
        sourd = true; appuis += 1
        bibliotheque.modifier(aide, f)
    }
    /// Ce qui est sous le doigt ; un cycle qui repart seul n'y change rien.
    private var place: String { "\(minuteur.id)|\(Meneur.enAlarme(minuteur, session, aide))|\(appuis)" }

    var body: some View {
        let e = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let arrete = session.cycleArrete(minuteur.id, aide: aide)
        HStack(spacing: 10) {
            if arrete {
                let r = Conduite.mots(minuteur.reprise)
                Button { agir { $0.reprendreCycle(minuteur.id, aide: aide, t: .now) } } label: {
                    HStack(spacing: 6) {
                        Text(r.premier.isEmpty ? "Reprise" : r.premier)
                        if !r.reste.isEmpty { Text(r.reste).font(.ui(Mesure.tBody, .regular)) }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.pwaPlein)
            } else if Meneur.enAlarme(minuteur, session, aide) {
                Button { agir { $0.acquitter(minuteur.id) } } label: {
                    Label("Vu", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(.pwaPlein)
                .accessibilityHint("L’échéance est vue : l’alarme se tait")
            } else if !e.enMarche {
                Button {
                    agir { s in
                        if s.estEchu(minuteur.id, aide: aide) { s.remettre(minuteur.id) }
                        s.demarrer(minuteur.id, t: .now)
                    }
                } label: {
                    Label(e.entame ? "Relancer" : "Démarrer", systemImage: "play.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.pwaContour)
            } else if minuteur.boucle {
                let mot = Conduite.motEcheance(minuteur)
                Button { agir { $0.analyseFaite(minuteur.id, aide: aide, t: .now) } } label: {
                    Label(mot.isEmpty ? "Cycle suivant" : mot, systemImage: "checkmark")
                        .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.pwaPlein)
                .accessibilityHint("Le cycle repart de zéro")
                if let arret = minuteur.arret {
                    BoutonMaintenu(titre: arret, plein: true) {
                        agir { $0.arreterCycle(minuteur.id, aide: aide, t: .now) }
                    }
                    .fixedSize(horizontal: true, vertical: false)
                }
            }
        }
        .task(id: place) {
            sourd = true
            try? await Task.sleep(for: .milliseconds(600))
            if !Task.isCancelled { sourd = false }
        }
    }
}

/// Ce que le panneau déplié ajoute : les gestes, le métronome, les minuteurs et les jalons, le journal.
struct ConduiteGestes: View {
    let aide: Aide
    let session: Session
    let t: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GrilleGestes(aide: aide, session: session, t: t)
            if let cy = Conduite.cycle(aide), let bpm = cy.metronome {
                BoutonMetronome(minuteur: cy.id, bpm: bpm, actif: session.minuteurs[cy.id]?.enMarche == true)
            }
            JournalConduite(aide: aide, session: session)
            ConduiteSuite(aide: aide, session: session)
        }
    }
}

struct GrilleGestes: View {
    let aide: Aide
    let session: Session
    let t: Date
    var corps: CGFloat = Mesure.tD1
    /// Conduite en plein écran : des cartes basses, leur bouton à droite, deux par ligne dès que 300 pt leur restent.
    var enLigne = false
    @Environment(\.dynamicTypeSize) private var taille
    var body: some View {
        if !aide.compteurs.isEmpty {
            let une = taille >= .xxLarge
            LazyVGrid(columns: une ? [GridItem(.flexible())] : enLigne ? [GridItem(.adaptive(minimum: 300), spacing: 10)]
                      : [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(aide.compteurs) { c in
                    RangeeGeste(aide: aide, session: session, compteur: c, maintenant: t, corps: corps, enLigne: enLigne)
                }
            }
        }
    }
}

/// LES TROIS TOUCHES (54 pt) : la complication, l'heure, la vue d'ensemble. Toujours au même endroit.
struct TouchesSession: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.horizontalSizeClass) private var classe
    let aide: Aide
    let session: Session
    /// Téléphone couché : l'une sous l'autre.
    var enColonne = false
    let toutVoir: () -> Void
    @State private var note: Date?
    @State private var largeur: CGFloat = 0
    /// Les heures qu'on nomme le plus : maintenir « Horodater » les propose. Un toucher simple note l'heure tout de suite,
    /// elle se nomme après, dans le journal.
    static let noms = ["Intubation", "Voie veineuse", "Arrivée du renfort"]

    var body: some View {
        let pose = enColonne ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        pose {
            complication
            Menu {
                Section("Noter l’heure de") {
                    ForEach(Self.noms, id: \.self) { n in Button(n) { noter(n) } }
                }
            } label: {
                touche(note.map { "✓ " + Quai.heure($0) } ?? "Horodater", "clock")
            } primaryAction: { noter(nil) }
            .menuStyle(.button).buttonStyle(.appui(0.96))
            .accessibilityLabel("Horodater — noter l’heure")
            .accessibilityValue(session.horodatages > 0 ? "\(session.horodatages) heure\(session.horodatages > 1 ? "s" : "") notée\(session.horodatages > 1 ? "s" : "")" : "")
            Button(action: toutVoir) { touche("Vue d’ensemble", "list.bullet.rectangle", lignes: 1) }
                .buttonStyle(.appui(0.96))
                .accessibilityLabel("Vue d’ensemble — l’aide entière, puis retour au bloc")
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { largeur = $0 }
        // Trois mots courts sous le pouce : bornés, ils tiennent ; l'appui long les agrandit (visionneuse du système).
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .task(id: note) {
            guard note != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            withAnimation(Mouvement.moyen) { note = nil }
        }
    }

    private func noter(_ nom: String?) {
        Retour.jouer(.plus)
        bibliotheque.modifier(aide) { $0.horodater(nom, t: .now) }
        withAnimation(Mouvement.moyen) { note = .now }
    }

    @ViewBuilder private var complication: some View {
        if session.dansUneComplication {
            let n = session.passageCourant.flatMap { session.ancres[$0.visite] }.flatMap { Plan(aide).numero($0) }
            Button { Appui.change { bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) } } } label: {
                touche(n.map { "Retour bloc\u{00A0}\($0)" } ?? "Reprendre", "arrow.uturn.backward", encre: Color.Contrat.ok, fond: Color.Contrat.okSoft)
            }
            .buttonStyle(.appui(0.96))
        } else if aide.excursions.count == 1, let cx = aide.excursions.first {
            Button { ouvrir(cx) } label: { touche(court(cx), "bolt.fill", encre: Color.Contrat.warn, lignes: court(cx).contains(where: \.isWhitespace) ? 2 : 1) }
                .buttonStyle(.appui(0.96))
                .accessibilityLabel("Complication — \(cx.libelle)")
        } else if !aide.excursions.isEmpty {
            Menu {
                ForEach(aide.excursions, id: \.cible) { cx in Button(cx.libelle, systemImage: "bolt.fill") { ouvrir(cx) } }
            } label: { touche("Complication", "bolt.fill", encre: Color.Contrat.warn) }
            .menuStyle(.button).buttonStyle(.appui(0.96))
        } else {
            // La place reste vide : « Horodater » est au même endroit dans toutes les aides (A2153).
            Color.clear.frame(maxWidth: .infinity, minHeight: 54, maxHeight: 54).accessibilityHidden(true)
        }
    }

    private func ouvrir(_ cx: Excursion) {
        Appui.change { bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(cx.cible, aide: aide, t: .now) } }
    }

    /// Le nom court de l'auteur, sinon le nom sans sa précision entre parenthèses.
    private func court(_ cx: Excursion) -> String {
        if let c = cx.court { return c }
        let n = Libelle.parties(cx.libelle).nom
        return Libelle.courtTete(n.isEmpty ? cx.libelle : n)
    }

    private func touche(_ mot: String, _ symbole: String, encre: Color = Color.Contrat.ink, fond: Color = Color.Contrat.amb2, lignes: Int = 2) -> some View {
        // Le signe à côté du mot seulement si « Vue d'ensemble » y tient entier : la colonne du milieu d'un iPad debout est
        // étroite, et « Horodater » s'y coupait en deux (A2117). Sinon dessus, comme au téléphone.
        let cote = classe == .regular && !enColonne && (largeur - 16) / 3 >= 180
        let pose = cote ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 3))
        return pose {
            Image(systemName: symbole).font(.system(size: 19, weight: .medium)).accessibilityHidden(true)
            Text(mot).font(.ui(cote ? Mesure.tBody : Mesure.tMeta, .semibold)).monospacedDigit()
                .lineLimit(lignes).multilineTextAlignment(.center).minimumScaleFactor(lignes == 1 ? 0.8 : 0.85)
        }
        .foregroundStyle(encre)
        .padding(.horizontal, 6).padding(.vertical, 5)
        .frame(maxWidth: .infinity, minHeight: 54)
        .background(fond, in: .rect(cornerRadius: 26))
        .contentShape(.rect(cornerRadius: 26))
        .accessibilityShowsLargeContentViewer { Label(mot, systemImage: symbole) }
    }
}

/// Téléphone couché : la même Conduite en colonne à droite, les touches d'abord, le reste en défilant.
struct PanneauLateral: View {
    let aide: Aide
    let session: Session
    let toutVoir: () -> Void
    @State private var ouverte = false

    var body: some View {
        DefileurConduite {
            VStack(spacing: 10) {
                TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
                    VStack(spacing: 0) {
                        TeteConduite(aide: aide, session: session, t: ctx.date, ouverte: ouverte) { withAnimation(Mouvement.long) { ouverte.toggle() } }
                            .padding(.horizontal, 8)
                        BandeControles(aide: aide, session: session, t: ctx.date, ouverte: ouverte)
                    }
                }
                .padding(.top, 10)
                TouchesSession(aide: aide, session: session, enColonne: true, toutVoir: toutVoir)
                if ouverte {
                    TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in ConduiteGestes(aide: aide, session: session, t: ctx.date) }
                }
            }
            .padding(8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 240)
        .background(Color.Contrat.work, in: .rect(cornerRadius: 30))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
