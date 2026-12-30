import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// LA CONDUITE (A1176-A1182, A1204, A1216) : le cycle en grand, un geste par carte, le journal, le quai toujours là.
/// Plein écran au téléphone ; « Cartes » ou « Frise » sur un grand écran, et « Lecture seule » pour un appareil posé.
/// Direction A (A1535) : le dessin de la PWA — « ‹ Aide », le titre, « DURÉE », le fil et le métronome.
///
/// Elle ne dit que la règle de l'aide appliquée aux passages et à l'horloge : aucun paramètre du patient, aucune
/// suggestion. « RACS » se MAINTIENT (0,8 s) ; « Nouvel arrêt » reste un toucher.
struct ConduiteView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var largeur
    /// La fenêtre entière, pour le téléphone couché (A1135 : le quai en colonne à droite, comme en session).
    @State private var fenetre: CGSize = FenetreConnue.taille
    private var lateral: Bool { fenetre.width < 1000 && fenetre.height > 0 && fenetre.height < 420 && fenetre.width > fenetre.height }
    let aideId: String
    /// « Fin » du quai : la Conduite se ferme et l'écran de session demande « Terminer la session ? ».
    var fin: () -> Void = {}
    /// « Tout voir » depuis le fil.
    var toutVoir: () -> Void = {}
    /// Ouverte SUR PLACE dans la session : ce qui la referme, au lieu de `dismiss` (qui fermerait la session).
    var fermeture: (() -> Void)? = nil
    private func fermer() { if let fermeture { fermeture() } else { dismiss() } }
    @State private var vue: Vue = .cartes
    @State private var lectureSeule = false

    enum Vue: String, CaseIterable { case cartes = "Cartes", frise = "Frise" }

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            NavigationStack {
                TimelineView(.periodic(from: s.debut, by: 0.5)) { ctx in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            if vue == .frise {
                                FriseConduite(aide: aide, session: s, maintenant: ctx.date)
                            } else {
                                if let cy = Conduite.cycle(aide) {
                                    CarteCycle(aide: aide, session: s, minuteur: cy, maintenant: ctx.date, avecReprise: false)
                                }
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                                    ForEach(aide.compteurs) { c in
                                        RangeeGeste(aide: aide, session: s, compteur: c, maintenant: ctx.date)
                                    }
                                }
                            }
                            JournalConduite(aide: aide, session: s)
                            ConduiteSuite(aide: aide, session: s)
                            Text("Maintenir un minuteur : réarmer ou remettre à zéro")
                                .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                                .padding(.horizontal, 4)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .frame(maxWidth: 820)
                        .frame(maxWidth: .infinity)
                        .disabled(lectureSeule)
                    }
                    .background(Color.Contrat.cdBg)
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    VStack(spacing: 8) {
                        tete(aide, s)
                        HStack(spacing: 8) {
                            FilView(fil: Fil(session: s, aide: aide), regarde: nil,
                                    apercu: { _ in toutVoir(); fermer() }, ici: { fermer() },   // U30 : une pastille du fil montre « Tout voir »
                                    reprendre: { bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) } },
                                    toutVoir: { toutVoir(); fermer() })
                                .disabled(lectureSeule)
                            if let cy = Conduite.cycle(aide), let bpm = cy.metronome {
                                BoutonMetronome(minuteur: cy.id, bpm: bpm, actif: s.minuteurs[cy.id]?.enMarche == true)
                                    .disabled(lectureSeule)   // U29 : en lecture seule, ni le fil ni le métronome ne répondent
                            }
                        }
                        .padding(.horizontal, 14)
                        if largeur == .regular {
                            HStack {
                                Picker("Vue", selection: $vue) { ForEach(Vue.allCases, id: \.self) { Text($0.rawValue) } }
                                    .pickerStyle(.segmented).frame(maxWidth: 260)
                                Spacer()
                                Toggle("Lecture seule", systemImage: lectureSeule ? "lock.fill" : "lock.open", isOn: $lectureSeule)
                                    .toggleStyle(.button)
                            }
                            .padding(.horizontal, 18)
                        }
                    }
                    .padding(.bottom, 4)
                    .background(Color.Contrat.cdBg.ignoresSafeArea(edges: .top))   // jusque sous l'heure (essai iPad couché)
                }
                .safeAreaInset(edge: .trailing, spacing: 0) {
                    if lateral {
                        // A1135 : couché, le quai en colonne à droite, comme en session.
                        Quai(aide: aide, session: s, conduite: .constant(false),
                             confirmerFin: Binding(get: { false }, set: { if $0 { fin(); fermer() } }),
                             toutVoir: .constant(false),
                             numero: s.passageCourant.flatMap { Plan(aide).numero($0.bloc) },
                             retour: { fermer() }, lateral: true)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                            .padding(.vertical, 6).padding(.trailing, 6)
                            .background(Color.Contrat.cdBg.ignoresSafeArea())
                            .disabled(lectureSeule)
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !lateral {
                    // Le quai reste là (A1216) : « Bloc n », en vert, ramène au bloc ; « Fin » demande la fin de session.
                    Quai(aide: aide, session: s, conduite: .constant(false),
                         confirmerFin: Binding(get: { false }, set: { if $0 { fin(); fermer() } }),
                         toutVoir: .constant(false),
                         numero: s.passageCourant.flatMap { Plan(aide).numero($0.bloc) },
                         retour: { fermer() })
                        .padding(.horizontal, 14)
                        .padding(.bottom, 6)
                        // Comme le quai du bloc (SessionView) : au même endroit, à la même largeur — la Conduite s'ouvre
                        // sur place et le quai ne bouge pas.
                        .frame(maxWidth: fenetre.width >= 700 ? .infinity : 560)
                        .frame(maxWidth: .infinity)
                        .background {
                            LinearGradient(colors: [Color.Contrat.cdBg.opacity(0), Color.Contrat.cdBg], startPoint: .top, endPoint: .center)
                                .ignoresSafeArea(edges: .bottom)
                        }
                        .disabled(lectureSeule)
                    }
                }
                .navigationTitle(aide.titre)
                #if os(iOS)
                .toolbar(.hidden, for: .navigationBar)
                #endif
            }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { n in
                if abs(fenetre.width - n.width) > 0.5 || abs(fenetre.height - n.height) > 0.5 { fenetre = n }
            }
        } else {
            ContentUnavailableView("Session terminée", systemImage: "checkmark.circle").onAppear { fermer() }
        }
    }

    /// « ‹ Aide » · le titre · « DURÉE 00:04 ».
    private func tete(_ aide: Aide, _ s: Session) -> some View {
        HStack(spacing: 12) {
            Button { fermer() } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left").font(.system(size: 14, weight: .bold)).accessibilityHidden(true)
                    Text("Aide").font(.ui(Mesure.tBody, .heavy))
                }
                .foregroundStyle(Color.Contrat.act)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Color.Contrat.work, in: .capsule)
                .overlay(Capsule().strokeBorder(Color.Contrat.workLine, lineWidth: 1))
            }
            .buttonStyle(.appui(0.96))
            VStack(alignment: .leading, spacing: 2) {
                Text(aide.titre).font(.ui(Mesure.tItem, .bold, relativeTo: .headline)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(2)
                // `cdSubTxt` : la tête dit la dernière reprise du cycle (« Nouvel arrêt à 10:19:58 »). Sa ligne est
                // réservée dès que l'aide a une reprise : la noter ne fait plus descendre la carte du cycle ni ses
                // boutons (essai iPhone, fd3cdfa — la carte grandissait de 21 pt).
                if let cy = Conduite.cycle(aide), cy.reprise != nil {
                    let r = s.derniereReprise(cy.id)
                    Text(r.map { "\(Conduite.mots(cy.reprise).premier) à \(Quai.heure($0))" } ?? " ")
                        .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2).lineLimit(1)
                        .accessibilityHidden(r == nil)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 0) {
                Text("Durée").font(.ui(Mesure.tCap, .heavy, relativeTo: .caption)).textCase(.uppercase).tracking(0.84)
                    .foregroundStyle(Color.Contrat.ink2)
                TimelineView(.periodic(from: s.debut, by: 1)) { ctx in
                    Text(mmss(ctx.date.timeIntervalSince(s.debut))).temps().font(.mono(Mesure.tStep, .semibold, relativeTo: .title3))
                        .foregroundStyle(Color.Contrat.ink)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }
}

/// La carte du cycle : « CYCLE n · Analyse du rythme dans », le temps restant en grand (60 pt, `--t-d2`), Pause en
/// rond, la jauge, puis le bouton qui confirme et « RACS » maintenu ; « Nouvel arrêt » quand le cycle est arrêté.
struct CarteCycle: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    let maintenant: Date
    /// Faux dans la Conduite plein écran : la reprise y est dite dans la tête.
    var avecReprise = true

    @ViewBuilder private func tete(_ etat: EtatMinuteur, arrete: Bool, mot: String) -> some View {
        Text("Cycle \(etat.cycles + 1)").font(.ui(Mesure.tCap, .heavy, relativeTo: .caption)).textCase(.uppercase).tracking(0.84)
            .foregroundStyle(Color.Contrat.ink2)
        if arrete {
            Text("· \(minuteur.arret ?? "Arrêt")\u{00A0}· arrêté depuis \(mmss(maintenant.timeIntervalSince(etat.arreteDepuis ?? maintenant)))")
                .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
        } else {
            Text("· " + (mot.isEmpty ? "Fin du cycle dans" : "\(mot) dans")).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
        }
    }

    /// La dernière reprise, sur sa ligne, réservée dès que le minuteur a une reprise (Conduite compacte : sans tête).
    @ViewBuilder private var reprise: some View {
        if minuteur.reprise != nil {
            let r = session.derniereReprise(minuteur.id)
            Text(r.map { "\(Conduite.mots(minuteur.reprise).premier) à \(Quai.heure($0))" } ?? " ")
                .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                .accessibilityHidden(r == nil)
        }
    }

    var body: some View {
        let etat = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let arrete = session.cycleArrete(minuteur.id, aide: aide)
        let mot = Conduite.motEcheance(minuteur)
        let reste = session.restant(minuteur.id, aide: aide, t: maintenant) ?? Double(minuteur.secondes)
        VStack(alignment: .leading, spacing: 10) {
            // La ligne du cycle, seule sur sa ligne ; la dernière reprise dessous, à place réservée, sans « · » en tête —
            // ou dans la tête de la Conduite plein écran (`cdSubTxt`), où `avecReprise` est faux (essai iPhone, fd3cdfa).
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) { tete(etat, arrete: arrete, mot: mot) }
                if avecReprise { reprise }
            }
            .lineLimit(1)
            // Relevé de fluidité : « RACS » et « Nouvel arrêt » changeaient la carte d'environ 62 pt d'un coup, et les
            // gestes de dessous bougeaient sous le doigt. Les deux états se superposent : la carte garde la hauteur du plus
            // haut, et « Reprise » tombe à la place du bouton du cycle.
            ZStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center) {
                            Text(mmss(reste.rounded(.up))).temps()
                                .font(.mono(Mesure.tD2, .semibold, relativeTo: .largeTitle)).tracking(-1.2)
                                .foregroundStyle(Color.Contrat.ink)
                                .contentTransition(.numericText())
                                .minimumScaleFactor(0.6).lineLimit(1)
                            Spacer()
                            // La pause n'existe que pendant que le cycle tourne ; prêt ou en pause, c'est « Démarrer » plein, en
                            // bas de la carte (`.tm-big` de la PWA) — un petit rond ▶ se manquait.
                            if etat.enMarche { Button {
                                bibliotheque.modifier(aide) { $0.pause(minuteur.id, t: .now) }
                            } label: {
                                Image(systemName: etat.enMarche ? "pause.fill" : "play.fill").font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color.Contrat.ink)
                                    .frame(width: 48, height: 48)
                                    .background(Color.Contrat.work, in: .circle)
                                    .overlay(Circle().strokeBorder(Color.Contrat.ctlLine, lineWidth: 1))
                            }
                            .buttonStyle(.appui(0.96))
                            .accessibilityLabel("Pause") }
                        }
                        // La jauge du cycle : ce qui reste.
                        Jauge(part: minuteur.secondes > 0 ? reste / Double(minuteur.secondes) : 0, pas: 0.5,
                              fond: Color.Contrat.lineStrong, encre: Color.Contrat.act, hauteur: 4)
                        HStack(spacing: 10) {
                            if !etat.enMarche {
                                Button {
                                    bibliotheque.modifier(aide) { $0.demarrer(minuteur.id, t: .now) }
                                } label: {
                                    Label(etat.premierLancement == nil ? "Démarrer" : "Relancer", systemImage: "play.fill")
                                        .font(.ui(Mesure.tStep, .heavy, relativeTo: .title3))
                                        .foregroundStyle(Color.Contrat.onPrimary)
                                        .frame(maxWidth: .infinity, minHeight: 56)
                                        .background(Color.Contrat.act, in: .rect(cornerRadius: Mesure.r3))
                                }
                                .buttonStyle(.appui(0.96))
                            } else {
                                // « ✓ Analyse du rythme » et « RACS » côte à côte s'ils tiennent sur une ligne chacun ;
                                // sinon l'un sous l'autre — dans la colonne de 330 pt, « Analyse / du rythme » était
                                // serré contre « RACS » (essai iPad).
                                ViewThatFits(in: .horizontal) {
                                    HStack(spacing: 10) { boutonsCycle(mot, uneLigne: true) }
                                    VStack(spacing: 10) { boutonsCycle(mot, uneLigne: false) }
                                }
                            }
                        }
                }
                .opacity(arrete ? 0 : 1)
                .allowsHitTesting(!arrete)
                .accessibilityHidden(arrete)
                if arrete {
                    Button {
                        bibliotheque.modifier(aide) { $0.reprendreCycle(minuteur.id, aide: aide, t: .now) }
                    } label: {
                        VStack(spacing: 2) {
                            Text(Conduite.mots(minuteur.reprise).premier.isEmpty ? "Reprise" : Conduite.mots(minuteur.reprise).premier)
                                .font(.ui(Mesure.tStep, .heavy))
                            let suite = Conduite.mots(minuteur.reprise).reste
                            if !suite.isEmpty { Text(suite).font(.ui(Mesure.tMeta, .semibold)) }
                        }
                        .foregroundStyle(Color.Contrat.onPrimary)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Color.Contrat.act, in: .rect(cornerRadius: Mesure.r3))
                    }
                    .buttonStyle(.appui(0.96))
                }
            }
        }
        .padding(16)
        .carte()
    }

    @ViewBuilder private func boutonsCycle(_ mot: String, uneLigne: Bool) -> some View {
        Button {
            bibliotheque.modifier(aide) { $0.cycleSuivant(minuteur.id, t: .now) }
        } label: {
            Label(mot.isEmpty ? "Cycle suivant" : mot, systemImage: "checkmark")
                .font(.ui(Mesure.tStep, .heavy, relativeTo: .title3))
                .foregroundStyle(Color.Contrat.onPrimary)
                .lineLimit(uneLigne ? 1 : 2).multilineTextAlignment(.center)
                .fixedSize(horizontal: uneLigne, vertical: false)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Color.Contrat.act, in: .rect(cornerRadius: Mesure.r3))
        }
        .buttonStyle(.appui(0.96))
        .accessibilityHint("Le cycle repart de zéro, un cycle de plus")
        if let arret = minuteur.arret {
            BoutonMaintenu(titre: arret, plein: true) {
                bibliotheque.modifier(aide) { $0.arreterCycle(minuteur.id, aide: aide, t: .now) }
            }
        }
    }
}

/// Le métronome : une cadence écrite par l'auteur sur le minuteur, jamais réglée en session.
struct BoutonMetronome: View {
    let minuteur: String
    let bpm: Int
    let actif: Bool
    /// Dans la tête de la colonne de l'iPad : « ○ 110 » seul, comme la PWA (A1221) ; le mot partait sur deux lignes.
    var compact = false
    @State private var marche = false
    @State private var depart = Date.now
    @Environment(\.accessibilityReduceMotion) private var calme

    var body: some View {
        Button {
            marche.toggle()
            depart = .now
            if marche && actif { Son.partage.battre(minuteur, bpm: bpm) } else { Son.partage.arreterMetronome() }
        } label: {
            HStack(spacing: 8) {
                // F11 : le point bat au rythme choisi (`cdBeat`, 1,5 puis 1) — `.symbolEffect` n'agit pas sur un cercle.
                let point = Circle().strokeBorder(Color.Contrat.ink, lineWidth: 2)
                    .background(Circle().fill(marche ? Color.Contrat.ok : Color.clear))
                    .frame(width: 12, height: 12)
                if marche && actif && !calme && bpm > 0 {
                    TimelineView(.periodic(from: depart, by: 60 / Double(bpm))) { ctx in
                        point.phaseAnimator([1.0, 1.5], trigger: ctx.date) { v, k in v.scaleEffect(k) } animation: { k in
                            k == 1.5 ? .easeOut(duration: 0.06) : .easeIn(duration: 0.14)
                        }
                    }
                    .frame(width: 12, height: 12)
                } else {
                    point
                }
                if compact {
                    Text("\(bpm)").font(.mono(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Métronome").font(.ui(Mesure.tMeta, .semibold))
                        Text("\(bpm)").font(.mono(Mesure.tBody, .bold))
                    }
                    .foregroundStyle(Color.Contrat.ink)
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .carte(rayon: Mesure.r3)
        }
        .buttonStyle(.appui(0.96))
        .accessibilityLabel("Métronome \(bpm)")
        .accessibilityValue(marche ? "en marche" : "arrêté")
        .onChange(of: actif) { _, a in
            if marche && a { Son.partage.battre(minuteur, bpm: bpm) } else if !a { Son.partage.arreterMetronome() }
        }
        .onAppear { marche = Son.partage.metronome?.minuteur == minuteur }
    }
}

/// Une carte de geste (A1176, A1204) : le NOM en capitales, le compte en grand (48 pt, `--t-d1`), « il y a mm:ss · 1 fois
/// sur N » ou le mot du moment, et le bouton qui coche l'étape du bloc qui compte ce geste.
struct RangeeGeste: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let compteur: Compteur
    let maintenant: Date
    /// Dans la colonne de l'iPad (`.rt-dock`) : un geste par ligne, pleine largeur — le compte, le nom, le bouton.
    var enLigne = false
    @State private var menu = false
    /// Les « + n » touchés ici : le compte fait le `cnPop` de la PWA (1 → 1,09 → 1) et la main sent le pas (audit F9) —
    /// jamais quand le compte change par une étape cochée ou un partage.
    @State private var notes = 0

    private var adHoc: Bool { session.adHoc.compteurs.contains { $0.id == compteur.id } }

    var body: some View {
        if enLigne { ligneCompacte } else { carteGeste }
    }

    private var ligneCompacte: some View {
        let parts = Libelle.parties(compteur.libelle)
        let etat = session.etatGeste(compteur.id, aide: aide)
        return HStack(spacing: 12) {
            Text("\(session.compteurs[compteur.id] ?? compteur.depart)")
                .font(.mono(Mesure.tVal, .bold, relativeTo: .title))
                .foregroundStyle(Color.Contrat.ink).contentTransition(.numericText())
                .animation(Mouvement.moyen, value: session.compteurs[compteur.id])
                .modifier(PopCompte(coups: notes))
                .frame(minWidth: 34, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                nomGeste(parts)
                if let e = etat {
                    PastilleMoment(etiquette: Etiquette(mot: e.mot, registre: e.pret ? .moment : .neutre, enAttente: !e.pret)).fixedSize()
                }
                ligne.font(.ui(Mesure.tMeta, .medium)).monospacedDigit().foregroundStyle(Color.Contrat.ink2).lineLimit(2)
            }
            Spacer(minLength: 4)
            boutonNoter(parts, compact: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .carte(bord: etat?.pret == true ? Color.Contrat.ok : Color.Contrat.workLine, epaisseur: etat?.pret == true ? 2 : 1)
    }

    private var carteGeste: some View {
        let parts = Libelle.parties(compteur.libelle)
        let etat = session.etatGeste(compteur.id, aide: aide)
        return VStack(alignment: .leading, spacing: 6) {
            nomGeste(parts)
            Text("\(session.compteurs[compteur.id] ?? compteur.depart)")
                .font(.mono(Mesure.tD1, .bold, relativeTo: .largeTitle))
                .foregroundStyle(Color.Contrat.ink)
                .contentTransition(.numericText())
                .animation(Mouvement.moyen, value: session.compteurs[compteur.id])
                .modifier(PopCompte(coups: notes))
            // La place de la pastille est toujours tenue : les cartes voisines gardent la même hauteur (7 pt d'écart après une
            // dose, essai iPhone).
            Group {
                if let e = etat {
                    PastilleMoment(etiquette: Etiquette(mot: e.mot, registre: e.pret ? .moment : .neutre, enAttente: !e.pret)).fixedSize()
                } else {
                    PastilleMoment(etiquette: Etiquette(mot: "Pas encore", registre: .neutre, enAttente: true)).fixedSize()
                        .hidden().accessibilityHidden(true)
                }
            }
            ligne.font(.ui(Mesure.tBody, .medium)).monospacedDigit().foregroundStyle(Color.Contrat.ink).lineLimit(1).minimumScaleFactor(0.8)
            boutonNoter(parts, compact: false)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .carte(bord: etat?.pret == true ? Color.Contrat.ok : Color.Contrat.workLine, epaisseur: etat?.pret == true ? 2 : 1)
    }

    private func boutonNoter(_ parts: (nom: String, precision: String), compact: Bool) -> some View {
        Button {
            notes += 1
            bibliotheque.modifier(aide) { $0.noterGeste(compteur.id, aide: aide, t: .now) }
        } label: {
            Text("+ \(compteur.pas)\(parts.precision.isEmpty || parts.precision.count > 6 ? "" : " " + parts.precision)")
                .font(.ui(Mesure.tBody, .heavy, relativeTo: .headline))
                .foregroundStyle(Color.Contrat.act)
                .lineLimit(1).fixedSize()
                .padding(.horizontal, compact ? 14 : 0)
                .frame(maxWidth: compact ? nil : .infinity, minHeight: compact ? 44 : 56)
                .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r4))
                .overlay(RoundedRectangle(cornerRadius: Mesure.r4).strokeBorder(Color.Contrat.act, lineWidth: 2))
        }
        .buttonStyle(.appui(0.96))
        .sensoryFeedback(.increase, trigger: notes)
        .accessibilityLabel("Noter — \(compteur.libelle)")
    }

    private func nomGeste(_ parts: (nom: String, precision: String)) -> some View {
        Group {
            // Maintenir le nom ouvre « Retirer 1 » et, pour un compteur ajouté en session, « Retirer ce compteur » : la
            // carte de la Conduite est le seul lieu où il est toujours là (la capsule le fait céder au « +n », celle de
            // l'iPad en trois colonnes n'a pas de compteurs).
            Text(parts.nom.isEmpty ? "Compteur" : parts.nom)
                .font(.ui(Mesure.tCap, .heavy, relativeTo: .caption)).textCase(.uppercase).tracking(0.84)
                .foregroundStyle(Color.Contrat.ink2).lineLimit(2)
                .motsEntiers((parts.nom.isEmpty ? "Compteur" : parts.nom).uppercased(), .ui(Mesure.tCap, .heavy, relativeTo: .caption))
                .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading).contentShape(.rect)
                .onLongPressGesture(minimumDuration: 0.5) { menu = true }
                .confirmationDialog(compteur.libelle, isPresented: $menu, titleVisibility: .visible) {
                    Button("Retirer \(compteur.pas)", systemImage: "minus") {
                        bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) }
                    }
                    if adHoc {
                        Button("Retirer ce compteur", systemImage: "xmark", role: .destructive) {
                            bibliotheque.modifier(aide) { $0.retirerAdHoc(compteur.id, t: .now) }
                        }
                    }
                    Button("Annuler", role: .cancel) {}
                }
                .accessibilityAddTraits(.isHeader)
                .accessibilityAction(named: "Retirer \(compteur.pas)") { bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) } }
                .accessibilityActions {
                    if adHoc {
                        Button("Retirer ce compteur") { bibliotheque.modifier(aide) { $0.retirerAdHoc(compteur.id, t: .now) } }
                    }
                }
        }
    }

    /// La carte d'un geste dit l'état (la pastille) et « il y a mm:ss », rien d'autre (A1204, choix de l'auteur,
    /// `gestRow`) : l'échéance chiffrée est dans la capsule et sur la Frise.
    private var ligne: Text {
        var morceaux: [String] = []
        if let t = session.dernierGeste(compteur.id) {
            morceaux.append("il y a " + mmss(maintenant.timeIntervalSince(t)))
        }
        if case .unPassageSur(let n) = Conduite.rythme(compteur, aide: aide) { morceaux.append("1 fois sur \(n)") }
        return Text(morceaux.isEmpty ? " " : morceaux.joined(separator: "\u{00A0}· "))
    }
}

/// « Journal » : les quatre repères vivants les plus récents, chacun avec son heure et son T+, et « Retirer ».
struct JournalConduite: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    /// Dans la colonne de l'iPad : l'heure au-dessus du libellé, « Retirer » en icône — le libellé passait sur trois lignes.
    var compact = false
    @State private var aNommer: Evenement?
    @State private var nom = ""

    var body: some View {
        let reperes = session.derniersReperes()
        if !reperes.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Journal").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                VStack(spacing: 0) {
                    ForEach(Array(reperes.enumerated()), id: \.element.id) { k, e in
                        let cycle: Bool = { switch e.ref { case .arretCycle, .repriseCycle: true; default: false } }()
                        if k > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(Quai.heure(e.t)).font(.mono(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                                Text("T+" + mmss(e.t.timeIntervalSince(session.debut))).temps().font(.mono(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                            }
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .frame(width: compact ? 74 : 88, alignment: .leading)
                            // Toucher le libellé le nomme (le nom donné à la main reste sur l'appareil, règle 15).
                            Button {
                                nom = e.libelle ?? ""
                                aNommer = e
                            } label: {
                                Text(e.libelle ?? CompteRendu.libelle(e, aide: aide) ?? "Heure notée")
                                    .font(.ui(compact ? Mesure.tBody : Mesure.tItem, cycle ? .heavy : .medium)).foregroundStyle(Color.Contrat.ink)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.appui())
                            .accessibilityHint("Touchez pour nommer ce repère")
                            Button {
                                bibliotheque.modifier(aide) { $0.annuler(e.id, aide: aide, t: .now) }
                            } label: {
                                Group {
                                    if compact { Image(systemName: "arrow.uturn.backward").font(.system(size: 14, weight: .bold)) }
                                    else { Text("Retirer").font(.ui(Mesure.tBody, .bold)) }
                                }
                                .foregroundStyle(Color.Contrat.ink)
                                    .padding(.horizontal, compact ? 0 : 14).frame(minWidth: compact ? 40 : nil, minHeight: 40)
                                    .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r3))
                                    .overlay(RoundedRectangle(cornerRadius: Mesure.r3).strokeBorder(Color.Contrat.ctlLine, lineWidth: 1))
                            }
                            .buttonStyle(.appui())
                            .accessibilityLabel("Retirer — \(Quai.heure(e.t))")
                        }
                        .padding(.horizontal, compact ? 10 : 14).padding(.vertical, 6)
                    }
                }
                // F14 : une ligne retirée ou ajoutée glisse au lieu de recomposer la liste d'un coup.
                .animation(Mouvement.moyen, value: reperes.map(\.id))
                .carte()
            }
            .alert("Nommer ce repère", isPresented: Binding(get: { aNommer != nil }, set: { if !$0 { aNommer = nil } }), presenting: aNommer) { e in
                TextField("Nom", text: $nom)
                Button("Enregistrer") {
                    bibliotheque.modifier(aide) { $0.renommer(e.id, nom) }
                    aNommer = nil
                }
                Button("Annuler", role: .cancel) { aNommer = nil }
            } message: { e in
                Text("Noté à \(Quai.heure(e.t)). Laissez vide pour reprendre le libellé d’origine.")
            }
        }
    }
}

/// LA FRISE (A1204, A1234) : l'axe du temps depuis le début de la session, une ligne par chose qui tourne. Ce que le
/// modèle ne date pas n'est pas tracé (A700) : point = arrivé, plein = daté, tireté = projeté.
struct FriseConduite: View {
    let aide: Aide
    let session: Session
    let maintenant: Date

    var body: some View {
        let debut = session.debut
        // U27 : l'axe montre de l'avenir — au moins 4 min (ou 20 % du temps écoulé) après maintenant, et 30 s après la
        // prochaine fois projetée : un cercle tireté ne tombe plus hors de l'axe, le présent n'est plus collé au bord.
        let ecoule = maintenant.timeIntervalSince(debut)
        let prochaine = aide.compteurs.compactMap { c in session.prochain(c.id, aide: aide, t: maintenant)?.dans }.max() ?? 0
        let fin = maintenant.addingTimeInterval(Swift.max(Swift.max(240, 0.2 * ecoule), prochaine + 30))
        VStack(alignment: .leading, spacing: 10) {
            ForEach(aide.compteurs) { c in
                let points = session.journal.filter { $0.annuleLe == nil && $0.ref == .compteur(c.id) }.map(\.t)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(Libelle.parties(c.libelle).nom).font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline))
                        Text("· \(points.count)").font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                    }
                    Canvas { ctx, taille in
                        let x: (Date) -> CGFloat = { CGFloat($0.timeIntervalSince(debut) / fin.timeIntervalSince(debut)) * taille.width }
                        var axe = Path(); axe.move(to: CGPoint(x: 0, y: taille.height / 2)); axe.addLine(to: CGPoint(x: taille.width, y: taille.height / 2))
                        ctx.stroke(axe, with: .color(Color.Contrat.ink2.opacity(0.4)), lineWidth: 1)
                        for t in points {
                            let r = CGRect(x: x(t) - 5, y: taille.height / 2 - 5, width: 10, height: 10)
                            ctx.fill(Path(ellipseIn: r), with: .color(Color.Contrat.act))
                        }
                        if let p = session.prochain(c.id, aide: aide, t: maintenant), let d = p.dans {
                            let t = maintenant.addingTimeInterval(d)
                            if t <= fin {
                                let r = CGRect(x: x(t) - 6, y: taille.height / 2 - 6, width: 12, height: 12)
                                ctx.stroke(Path(ellipseIn: r), with: .color(Color.Contrat.ink2), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                            }
                        }
                    }
                    .frame(height: 22)
                    .accessibilityLabel("\(points.count) repères")
                }
            }
            HStack {
                Text("0:00"); Spacer(); Text(Duree.chrono(fin.timeIntervalSince(debut))).temps()
            }
            .font(.mono(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
            Text("Chaque point est un repère horodaté ; un cercle tireté, la prochaine fois selon la règle de l’aide.")
                .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
        }
        .padding(14)
        .carte()
        if let cy = Conduite.cycle(aide) {
            CarteCycle(aide: aide, session: session, minuteur: cy, maintenant: maintenant)
        }
    }
}


/// `cnPop` : le compte grossit à 1,09 puis revient, 200 ms, au geste seulement ; rien sous « Réduire les animations ».
struct PopCompte: ViewModifier {
    let coups: Int
    @Environment(\.accessibilityReduceMotion) private var calme
    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 1.0, trigger: calme ? 0 : coups) { v, k in v.scaleEffect(k) } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(1.09, duration: 0.08)
                CubicKeyframe(1.0, duration: 0.12)
            }
        }
    }
}
