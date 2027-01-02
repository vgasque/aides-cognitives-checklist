import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

extension EnvironmentValues {
    /// « Lecture seule » : l'appareil posé en vue de tous montre tout et n'offre aucun geste.
    @Entry var lectureSeule = false
}

/// LA CONDUITE EN PLEIN ÉCRAN (A1204) : grand écran seulement, l'appareil posé au pied du lit. « Cartes » (le cycle et les
/// gestes à gauche, le journal à droite) ou « Frise » ; « Lecture seule » retire tous les boutons. « Côte à côte » ramène
/// aux trois colonnes. Au téléphone, la Conduite est le panneau de session déplié : il n'y a pas d'autre écran.
///
/// Elle ne dit que la règle de l'aide appliquée aux passages et à l'horloge : aucun paramètre du patient, aucune suggestion.
struct ConduiteView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var dismiss
    let aideId: String
    /// Ouverte SUR PLACE dans la session : ce qui la referme, au lieu de `dismiss` (qui fermerait la session).
    var fermeture: (() -> Void)? = nil
    private func fermer() { if let fermeture { fermeture() } else { dismiss() } }
    @State private var vue: Vue = .cartes
    @State private var lectureSeule = false

    enum Vue: String, CaseIterable { case cartes = "Cartes", frise = "Frise" }

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            TimelineView(.periodic(from: s.debut, by: 0.5)) { ctx in
                DefileurConduite {
                    Group {
                        if vue == .frise {
                            VStack(alignment: .leading, spacing: 16) {
                                CarteCycle(aide: aide, session: s, maintenant: ctx.date, corps: Mesure.tD3)
                                FriseConduite(aide: aide, session: s, maintenant: ctx.date)
                            }
                        } else {
                            HStack(alignment: .top, spacing: 16) {
                                VStack(spacing: 14) {
                                    CarteCycle(aide: aide, session: s, maintenant: ctx.date, corps: Mesure.tD3, boutonsMax: 360)
                                    GrilleGestes(aide: aide, session: s, t: ctx.date, enLigne: true)
                                }
                                .frame(maxWidth: .infinity)
                                VStack(spacing: 14) {
                                    JournalConduite(aide: aide, session: s)
                                    ConduiteSuite(aide: aide, session: s, pleinEcran: true)
                                    if let cy = Conduite.cycle(aide), let bpm = cy.metronome {
                                        BoutonMetronome(minuteur: cy.id, bpm: bpm, actif: s.minuteurs[cy.id]?.enMarche == true)
                                    }
                                }
                                .frame(maxWidth: 340)
                            }
                        }
                    }
                    .frame(maxWidth: 1100).frame(maxWidth: .infinity)   // la colonne des autres pages (A2056)
                    .padding(20)
                }
                .background(Color.Contrat.amb)
            }
            .environment(\.lectureSeule, lectureSeule)
            .safeAreaInset(edge: .top, spacing: 0) { tete(aide, s) }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if lectureSeule {
                    Text("Lecture seule : aucun geste ne se touche.").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                }
            }
        } else {
            Color.clear.onAppear { fermer() }
        }
    }

    private func tete(_ aide: Aide, _ s: Session) -> some View {
        HStack(spacing: 12) {
            Button(action: fermer) {
                Label("Côte à côte", systemImage: "chevron.left").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .padding(.horizontal, 16).frame(minHeight: 44)
                    .glassEffect(.regular.interactive(), in: .capsule)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Revient au bloc et à ses colonnes")
            VStack(alignment: .leading, spacing: 0) {
                Text(aide.titre).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).lineLimit(2)
                TimelineView(.periodic(from: s.debut, by: 1)) { ctx in
                    Text("\(s.exercice ? "Exercice" : "Session")\u{00A0}· \(mmss(ctx.date.timeIntervalSince(s.debut)))").monospacedDigit()
                        .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
            }
            Spacer(minLength: 8)
            Picker("Vue", selection: $vue) { ForEach(Vue.allCases, id: \.self) { Text($0.rawValue) } }
                .pickerStyle(.segmented).frame(maxWidth: 220)
            Button { lectureSeule.toggle() } label: {
                Label(lectureSeule ? "Rendre la main" : "Lecture seule", systemImage: lectureSeule ? "lock.fill" : "lock.open")
                    .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(lectureSeule ? Color.Contrat.act : Color.Contrat.ink)
                    .padding(.horizontal, 16).frame(minHeight: 44)
                    .glassEffect(.regular.interactive(), in: .capsule)
            }
            .buttonStyle(.plain)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, 20).padding(.vertical, 8)
        .background(Color.Contrat.amb.ignoresSafeArea(edges: .top))
    }
}

/// La carte du cycle, sur un grand écran : ce que compte le temps, le temps en grand, la pause, la jauge, les boutons.
struct CarteCycle: View {
    @Environment(\.lectureSeule) private var lecture
    let aide: Aide
    let session: Session
    let maintenant: Date
    var corps: CGFloat = Mesure.tD2
    var boutonsMax: CGFloat = .infinity

    var body: some View {
        if let m = Meneur.minuteur(aide, session, t: maintenant) {
            VStack(alignment: .leading, spacing: 10) {
                LigneMeneur(aide: aide, session: session, minuteur: m, t: maintenant)
                HStack(alignment: .center, spacing: 8) {
                    TempsMeneur(aide: aide, session: session, minuteur: m, t: maintenant, corps: corps)
                        .minimumScaleFactor(0.5).lineLimit(1)
                    Spacer(minLength: 0)
                    if !lecture { BoutonPause(aide: aide, session: session, minuteur: m) }
                }
                .modifier(ActionsMinuteur(aide: aide, session: session, minuteur: m, actif: !lecture))
                JaugeMeneur(aide: aide, session: session, minuteur: m, t: maintenant)
                if !lecture && ControlesCycle.utile(m, aide: aide, session: session) {
                    ControlesCycle(aide: aide, session: session, minuteur: m).frame(maxWidth: boutonsMax).padding(.top, 4)
                }
            }
            .padding(16)
            .carte(bord: Meneur.enAlarme(m, session, aide) ? Color.Contrat.warnLine : .clear, epaisseur: 2)
        }
    }
}

/// Maintenir un temps : « Remettre à zéro », et « Retirer ce minuteur » pour un minuteur ajouté pendant la session. Une feuille
/// de choix, pas un `contextMenu` : l'écran se redessine deux fois par seconde et le menu se refermait aussitôt.
struct ActionsMinuteur: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    var actif = true
    @State private var menu = false
    @Environment(Nommage.self) private var nommage: Nommage?

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .onLongPressGesture(minimumDuration: 0.5) { if actif { menu = true } }
            .confirmationDialog(minuteur.libelle, isPresented: $menu, titleVisibility: .visible) {
                Button("Remettre à zéro", systemImage: "arrow.counterclockwise") {
                    bibliotheque.modifier(aide) { $0.remettre(minuteur.id) }
                }
                if session.adHoc.minuteurs.contains(where: { $0.id == minuteur.id }) {
                    Button("Nommer…", systemImage: "pencil") { nommage?.demander(minuteur.id, minuteur.libelle) }
                    Button("Retirer ce minuteur", systemImage: "xmark", role: .destructive) {
                        bibliotheque.modifier(aide) { $0.retirerAdHoc(minuteur.id, t: .now) }
                    }.tint(Color.Contrat.crit)
                }
                Button("Annuler", role: .cancel) {}
            }
            .accessibilityAction(named: "Remettre à zéro") { if actif { bibliotheque.modifier(aide) { $0.remettre(minuteur.id) } } }
    }
}

/// Le métronome : une cadence écrite par l'auteur sur le minuteur, jamais réglée en session. Une rangée à interrupteur.
struct BoutonMetronome: View {
    @Environment(\.accessibilityReduceMotion) private var calme
    @Environment(\.lectureSeule) private var lecture
    let minuteur: String
    let bpm: Int
    let actif: Bool
    @State private var marche = false
    @State private var depart = Date.now

    var body: some View {
        Toggle(isOn: Binding(get: { marche }, set: { regler($0) })) {
            HStack(spacing: 10) {
                Text("Métronome, \(bpm)/min").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                // Le point bat au rythme choisi (F11) — jamais sous « Réduire les animations ».
                if marche && actif && !calme && bpm > 0 {
                    TimelineView(.periodic(from: depart, by: 60 / Double(bpm))) { ctx in
                        Circle().fill(Color.Contrat.ok).frame(width: 10, height: 10)
                            .phaseAnimator([1.0, 1.5], trigger: ctx.date) { v, k in v.scaleEffect(k) } animation: { k in
                                k == 1.5 ? .easeOut(duration: 0.06) : .easeIn(duration: 0.14)
                            }
                    }
                }
            }
        }
        .tint(Color.Contrat.ok)
        .disabled(lecture)
        .padding(.horizontal, 16).frame(minHeight: Mesure.rowH)
        .carte()
        .accessibilityLabel("Métronome \(bpm)")
        .onChange(of: actif) { _, a in
            if marche && a { Son.partage.battre(minuteur, bpm: bpm) } else if !a { Son.partage.arreterMetronome() }
        }
        .onAppear { marche = Son.partage.metronome?.minuteur == minuteur }
    }

    private func regler(_ v: Bool) {
        marche = v
        depart = .now
        if v && actif { Son.partage.battre(minuteur, bpm: bpm) } else { Son.partage.arreterMetronome() }
    }
}

/// Un geste compté : son nom, le compte en grand, l'état dit par la règle de l'aide, et le bouton qui l'ajoute, teinté
/// quand c'est le moment. La place de l'état et du temps écoulé est toujours tenue : les cartes ne changent pas de
/// hauteur sous le doigt.
struct RangeeGeste: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.lectureSeule) private var lecture
    let aide: Aide
    let session: Session
    let compteur: Compteur
    let maintenant: Date
    var corps: CGFloat = Mesure.tD1
    /// Conduite en plein écran : le bouton à droite du compte, à sa largeur.
    var enLigne = false
    @State private var menu = false
    /// Les « + n » touchés ici : le compte fait le `cnPop` de la PWA et la main sent le pas (audit F9) — jamais quand le
    /// compte change par une étape cochée ou un partage.
    @State private var notes = 0
    @Environment(Nommage.self) private var nommage: Nommage?

    private var adHoc: Bool { session.adHoc.compteurs.contains { $0.id == compteur.id } }

    var body: some View {
        let parts = Libelle.parties(compteur.libelle)
        let nom = parts.nom.isEmpty ? "Compteur" : parts.nom
        let etat = session.etatGeste(compteur.id, aide: aide)
        let pret = etat?.pret == true
        let compte = session.compteurs[compteur.id] ?? compteur.depart
        let mot = rappel(pret, seul: (etat?.mot ?? "").isEmpty)
        let depuis = session.dernierGeste(compteur.id).map { "il y a " + mmss(maintenant.timeIntervalSince($0)) }
        let etatDit: String = ((etat?.mot ?? "") + mot).trimmingCharacters(in: .whitespacesAndNewlines)
        let dit: String = [String(compte), etatDit, depuis ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .lineLimit(2).motsEntiers(nom, .ui(Mesure.tBody, .semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(compte)")
                        .font(.system(size: corps, weight: .bold)).monospacedDigit()
                        .foregroundStyle(Color.Contrat.ink)
                        .contentTransition(.numericText())
                        .animation(Mouvement.moyen, value: session.compteurs[compteur.id])
                        .modifier(PopCompte(coups: notes))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(Text(etat?.mot ?? "").fontWeight(.semibold).foregroundStyle(pret ? Color.Contrat.act : Color.Contrat.ink))\(mot)")
                            .lineLimit(2)
                        Text(depuis ?? " ").monospacedDigit()
                    }
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                // VoiceOver lit la carte d'un seul tenant : trois textes de 18 points et des lignes vides gardées pour la hauteur
                // se touchaient un par un (A2156).
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(nom)
                .accessibilityValue(dit)
                .accessibilityAddTraits([.isStaticText, .updatesFrequently])
                .accessibilityAction(named: "Retirer \(compteur.pas)") { if !lecture { bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) } } }
                if !enLigne {
                    Spacer(minLength: 6)
                    if !lecture { bouton(parts.precision, pret) }
                }
            }
            if enLigne && !lecture { bouton(parts.precision, pret).fixedSize() }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .carte()
        // Maintenir la carte : retirer un pas, ou le compteur ajouté pendant la session.
        .contentShape(.rect)
        .onLongPressGesture(minimumDuration: 0.5) { if !lecture { menu = true } }
        .confirmationDialog(compteur.libelle, isPresented: $menu, titleVisibility: .visible) {
            Button("Retirer \(compteur.pas)", systemImage: "minus") {
                bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) }
            }
            if adHoc {
                Button("Nommer…", systemImage: "pencil") { nommage?.demander(compteur.id, compteur.libelle) }
                Button("Retirer ce compteur", systemImage: "xmark", role: .destructive) {
                    bibliotheque.modifier(aide) { $0.retirerAdHoc(compteur.id, t: .now) }
                }.tint(Color.Contrat.crit)
            }
            Button("Annuler", role: .cancel) {}
        }
        .accessibilityElement(children: .contain)
    }

    /// « · 1 fois sur 2 » : le rythme écrit par l'auteur, dit quand ce n'est pas encore le moment.
    private func rappel(_ pret: Bool, seul: Bool) -> String {
        guard !pret, case .unPassageSur(let n) = Conduite.rythme(compteur, aide: aide) else { return seul ? " " : "" }   // une ligne gardée : la carte ne change pas de hauteur
        return (seul ? "" : "\u{00A0}· ") + "1 fois sur \(n)"
    }

    private func bouton(_ unite: String, _ pret: Bool) -> some View {
        Button {
            notes += 1
            Retour.jouer(.plus)
            bibliotheque.modifier(aide) { $0.noterGeste(compteur.id, aide: aide, t: .now) }
        } label: {
            Text("＋ \(compteur.pas)\(unite.isEmpty || unite.count > 6 ? "" : " " + unite)")
                .lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: enLigne ? nil : .infinity)
        }
        .buttonStyle(BoutonPWA(plein: false, trait: true, teinte: pret))
        .accessibilityLabel("Noter — \(compteur.libelle)")
    }
}

/// « Journal » : les quatre repères vivants les plus récents (« Tout afficher » donne les autres), chacun avec son heure et son
/// T+, et « Retirer ». Toucher une ligne ouvre le repère : corriger son heure, le nommer (`RepereFeuille`).
struct JournalConduite: View {
    @Environment(\.feuillesOuvertes) private var feuilles
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.lectureSeule) private var lecture
    let aide: Aide
    let session: Session
    @State private var ouvert: Evenement?
    @State private var tout = false

    /// « Choc n° 3 » : le nom court du geste, sur une ligne ; le compte rendu garde le libellé entier.
    private func mot(_ e: Evenement) -> String {
        if let l = e.libelle { return l }
        if case .compteur(let id) = e.ref, let n = e.valeur, let c = aide.compteurs.first(where: { $0.id == id }) {
            let p = Libelle.parties(c.libelle)
            let unite = !p.precision.isEmpty && p.nom.lowercased().hasPrefix(p.precision.lowercased())
            let nom = unite ? p.precision.prefix(1).uppercased() + p.precision.dropFirst() : c.court ?? p.nom
            return "\(nom.isEmpty ? "Compteur" : nom) n°\u{00A0}\(n)"
        }
        return CompteRendu.libelle(e, aide: aide) ?? "Heure notée"
    }

    var body: some View {
        let total = session.derniersReperes(.max)
        let reperes = tout ? total : Array(total.prefix(4))
        if !reperes.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Journal").font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).padding(.horizontal, 4).padding(.top, 6)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(Array(reperes.enumerated()), id: \.element.id) { k, e in
                        let cycle: Bool = { switch e.ref { case .arretCycle, .repriseCycle: true; default: false } }()
                        if k > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
                        HStack(spacing: 10) {
                            Button { ouvert = e } label: {
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(Quai.heure(e.t)).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(lecture ? Color.Contrat.ink : Color.Contrat.act)
                                        Text(e.tOrigine == nil ? "T+" + mmss(e.t.timeIntervalSince(session.debut)) : "corrigée")
                                            .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                                    }
                                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                                    .frame(width: 74, alignment: .leading)
                                    Text(mot(e))
                                        .font(.ui(Mesure.tItem, cycle ? .semibold : .regular)).foregroundStyle(Color.Contrat.ink)
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                }
                                .contentShape(.rect)
                            }
                            .buttonStyle(.appui())
                            .disabled(lecture)
                            .accessibilityHint("Touchez pour corriger l’heure ou nommer ce repère")
                            if !lecture { Button {
                                bibliotheque.modifier(aide) { $0.annuler(e.id, aide: aide, t: .now) }
                            } label: {
                                Text("Retirer").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                                    .padding(.horizontal, 4).frame(minHeight: 44).contentShape(.rect)
                            }
                            .buttonStyle(.appui())
                            .accessibilityLabel("Retirer — \(Quai.heure(e.t))") }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 6)
                    }
                }
                // F14 : une ligne retirée ou ajoutée glisse au lieu de recomposer la liste d'un coup.
                .animation(Mouvement.moyen, value: reperes.map(\.id))
                .carte()
                if total.count > 4 {
                    Button(tout ? "Réduire le journal" : "Tout le journal\u{00A0}· \(total.count)") { withAnimation(Mouvement.moyen) { tout.toggle() } }
                        .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                        .buttonStyle(.appui()).padding(.horizontal, 4).frame(minHeight: 44)
                }
            }
            .sheet(item: $ouvert) { RepereFeuille(aide: aide, repere: $0).tientLaPage(feuilles) }
        }
    }
}

/// LA FRISE (A1204, A1234) : le temps depuis le début de la session, une ligne par chose qui tourne. Ce que le modèle ne date
/// pas n'est pas tracé (A700) : point = arrivé, plein = daté, tireté = projeté selon la règle de l'aide.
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
        let duree = max(480, ecoule + max(max(240, 0.2 * ecoule), prochaine + 30))
        VStack(alignment: .leading, spacing: 0) {
            if let cy = Conduite.cycle(aide) {
                ligne("Cycles", duree, ecoule) { ctx, x, h in cycles(cy, ctx, x, h, duree) }
                    .accessibilityLabel("Cycle \((session.minuteurs[cy.id]?.cycles ?? 0) + 1) en cours")
            }
            ForEach(aide.compteurs) { c in
                let points = session.journal.filter { $0.annuleLe == nil && $0.ref == .compteur(c.id) }.map(\.t)
                ligne(Libelle.parties(c.libelle).nom, duree, ecoule) { ctx, x, h in
                    for (k, t) in points.enumerated() {
                        let cx = x(t.timeIntervalSince(debut))
                        ctx.fill(Path(ellipseIn: CGRect(x: cx - 8, y: h / 2 - 18, width: 16, height: 16)), with: .color(Color.Contrat.act))
                        // L'heure d'un point ne s'écrit que si elle ne recouvre pas la précédente.
                        if k == 0 || cx - x(points[k - 1].timeIntervalSince(debut)) > 46 || k == points.count - 1 && points.count < 2 {
                            ctx.draw(Text(t.formatted(date: .omitted, time: .shortened)).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2),
                                     at: CGPoint(x: cx, y: h / 2 + 12))
                        }
                    }
                    if let d = session.prochain(c.id, aide: aide, t: maintenant)?.dans {
                        let r = CGRect(x: x(ecoule + d) - 8, y: h / 2 - 18, width: 16, height: 16)
                        ctx.stroke(Path(ellipseIn: r), with: .color(Color.Contrat.ink2), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                    }
                }
                .accessibilityLabel("\(Libelle.parties(c.libelle).nom), \(points.count) fois")
            }
            HStack(spacing: 0) {
                Color.clear.frame(width: 126, height: 1)
                Canvas { ctx, taille in
                    let pas: Double = duree > 3600 ? 900 : duree > 1200 ? 300 : 120
                    for k in 0...Int(min(max(0, duree / pas), 200)) {
                        let x = Double(k) * pas / duree * taille.width
                        ctx.draw(Text("\(Int(Double(k) * pas / 60)) min").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2),
                                 at: CGPoint(x: min(max(x, 18), taille.width - 22), y: taille.height / 2))
                    }
                }
                .frame(height: 30)
                .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .carte()
    }

    private func ligne(_ nom: String, _ duree: Double, _ ecoule: Double,
                       _ dessin: @escaping (GraphicsContext, (Double) -> CGFloat, CGFloat) -> Void) -> some View {
        HStack(spacing: 0) {
            Text(nom).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2).minimumScaleFactor(0.8)
                .frame(width: 118, alignment: .leading).padding(.trailing, 8)
            Canvas { ctx, taille in
                // Une heure corrigée avant le début se pose au bord gauche, jamais hors du dessin.
                let x: (Double) -> CGFloat = { CGFloat(max(0, $0) / duree) * taille.width }
                dessin(ctx, x, taille.height)
                let n = x(ecoule)
                ctx.fill(Path(CGRect(x: n - 1, y: 0, width: 2, height: taille.height)), with: .color(Color.Contrat.ink))
            }
            .frame(height: 78)
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 126) }
        .accessibilityElement(children: .ignore)
    }

    /// Le cycle en cours, depuis son départ daté, puis ce qu'il en reste et le suivant, en tireté.
    private func cycles(_ m: Minuteur, _ ctx: GraphicsContext, _ x: (Double) -> CGFloat, _ h: CGFloat, _ duree: Double) {
        guard let e = session.minuteurs[m.id], e.premierLancement != nil else { return }
        let ici = maintenant.timeIntervalSince(session.debut)
        let depart = max(0, ici - session.ecoule(m.id, t: maintenant))
        func barre(_ a: Double, _ b: Double) -> Path {
            Path(roundedRect: CGRect(x: x(a), y: h / 2 - 13, width: max(3, x(min(b, duree)) - x(a) - 2), height: 26), cornerRadius: 8)
        }
        // A1234 : les cycles passés restent, à leur heure, et « RACS » ne les efface pas.
        for c in e.cyclesPasses(periode: Double(m.secondes), t: maintenant) {
            let a = c.de.timeIntervalSince(session.debut), z = c.a.timeIntervalSince(session.debut)
            ctx.fill(barre(a, z), with: .color(Color.Contrat.act.opacity(0.35)))
            if x(z) - x(a) > (c.n > 9 ? 22 : 14) {
                ctx.draw(Text("\(c.n)").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2), at: CGPoint(x: x(a) + 6, y: h / 2 + 24))
            }
        }
        guard !session.cycleArrete(m.id, aide: aide), e.enMarche || e.debuts?.isEmpty != false else { return }
        ctx.fill(barre(depart, ici), with: .color(Color.Contrat.act))
        ctx.draw(Text("\(e.cycles + 1)").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2), at: CGPoint(x: x(depart) + 6, y: h / 2 + 24))
        guard e.enMarche, let r = session.restant(m.id, aide: aide, t: maintenant), r > 0 else { return }
        let tirets = StrokeStyle(lineWidth: 1.5, dash: [4, 3])
        ctx.stroke(barre(ici, ici + r), with: .color(Color.Contrat.ctlLine), style: tirets)
        if ici + r < duree { ctx.stroke(barre(ici + r, ici + r + Double(m.secondes)), with: .color(Color.Contrat.ctlLine), style: tirets) }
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
