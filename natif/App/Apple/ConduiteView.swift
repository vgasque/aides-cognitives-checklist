import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// LA CONDUITE (A1176-A1182, A1204, A1216) : le cycle, une rangée par geste compté, le journal. Plein écran au
/// téléphone ; « Cartes » ou « Frise » sur un grand écran, et « Lecture seule » pour un appareil posé.
///
/// Elle ne dit que la règle de l'aide appliquée aux passages et à l'horloge : aucun paramètre du patient, aucune
/// suggestion. « RACS » se MAINTIENT (0,8 s) ; « Nouvel arrêt » reste un toucher.
struct ConduiteView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @Environment(\.horizontalSizeClass) private var largeur
    let aideId: String
    @State private var vue: Vue = .cartes
    @State private var lectureSeule = false

    enum Vue: String, CaseIterable { case cartes = "Cartes", frise = "Frise" }

    var body: some View {
        if let aide = bibliotheque.aide(aideId), let s = bibliotheque.session(pour: aide) {
            NavigationStack {
                TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if vue == .frise {
                                FriseConduite(aide: aide, session: s, maintenant: ctx.date)
                            } else {
                                if let cy = Conduite.cycle(aide) {
                                    CarteCycle(aide: aide, session: s, minuteur: cy, maintenant: ctx.date)
                                }
                                ForEach(aide.compteurs) { c in
                                    RangeeGeste(aide: aide, session: s, compteur: c, maintenant: ctx.date)
                                }
                            }
                            JournalConduite(aide: aide, session: s)
                        }
                        .padding()
                        .frame(maxWidth: 820)
                        .frame(maxWidth: .infinity)
                        .disabled(lectureSeule)
                    }
                    .background(.background.secondary)
                }
                .navigationTitle(aide.titre)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Aide", systemImage: "chevron.left") { fermer() }
                            .labelStyle(.titleAndIcon)
                    }
                    ToolbarItem(placement: .principal) {
                        TimelineView(.periodic(from: .now, by: 1)) { ctx in
                            VStack(spacing: 0) {
                                Text(aide.titre).font(.headline).lineLimit(1)
                                Text(Duree.chrono(ctx.date.timeIntervalSince(s.debut))).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if largeur == .regular {
                        ToolbarItem(placement: .primaryAction) {
                            Picker("Vue", selection: $vue) { ForEach(Vue.allCases, id: \.self) { Text($0.rawValue) } }
                                .pickerStyle(.segmented)
                        }
                        ToolbarItem(placement: .primaryAction) {
                            Toggle("Lecture seule", systemImage: lectureSeule ? "lock.fill" : "lock.open", isOn: $lectureSeule)
                        }
                    }
                }
            }
        } else {
            ContentUnavailableView("Session terminée", systemImage: "checkmark.circle").onAppear { fermer() }
        }
    }
}

/// La carte du cycle : ce qui vient (« Analyse du rythme dans » et le temps restant), le bouton qui confirme, Pause,
/// « RACS » pendant que le cycle tourne, « Nouvel arrêt » quand il est arrêté, le métronome écrit par l'auteur.
struct CarteCycle: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    let maintenant: Date

    var body: some View {
        let etat = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let arrete = session.cycleArrete(minuteur.id, aide: aide)
        let mot = Conduite.motEcheance(minuteur)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cycle \(etat.cycles + 1)").font(.headline)
                if let r = session.derniereReprise(minuteur.id) {
                    Text("· \(Conduite.mots(minuteur.reprise).premier) à \(Quai.heure(r))").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                if let bpm = minuteur.metronome { BoutonMetronome(minuteur: minuteur.id, bpm: bpm, actif: etat.enMarche) }
            }
            if arrete {
                Text("\(minuteur.arret ?? "Arrêt") · arrêté depuis \(Duree.chrono(maintenant.timeIntervalSince(etat.arreteDepuis ?? maintenant)))")
                    .font(.title2.weight(.bold))
                Button {
                    bibliotheque.modifier(aide) { $0.reprendreCycle(minuteur.id, aide: aide, t: .now) }
                } label: {
                    VStack(spacing: 2) {
                        Text(Conduite.mots(minuteur.reprise).premier.isEmpty ? "Reprise" : Conduite.mots(minuteur.reprise).premier).font(.title3.weight(.bold))
                        let reste = Conduite.mots(minuteur.reprise).reste
                        if !reste.isEmpty { Text(reste).font(.caption) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                }
                .buttonStyle(.glassProminent)
            } else {
                Text(mot.isEmpty ? "Fin du cycle dans" : "\(mot) dans").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline) {
                    Text(Duree.chrono((session.restant(minuteur.id, aide: aide, t: maintenant) ?? 0).rounded(.up)))
                        .font(.system(size: 60, weight: .bold, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                    Spacer()
                    Button(etat.enMarche ? "Pause" : (etat.premierLancement == nil ? "Démarrer" : "Relancer"),
                           systemImage: etat.enMarche ? "pause.fill" : "play.fill") {
                        bibliotheque.modifier(aide) { s in
                            if etat.enMarche { s.pause(minuteur.id, t: .now) } else { s.demarrer(minuteur.id, t: .now) }
                        }
                    }
                    .buttonStyle(.glass)
                    .frame(minHeight: 44)
                }
                HStack(spacing: 10) {
                    if etat.enMarche {
                        Button {
                            bibliotheque.modifier(aide) { $0.cycleSuivant(minuteur.id, t: .now) }
                        } label: {
                            Text(mot.isEmpty ? "Cycle suivant" : "✓ \(mot)").font(.title3.weight(.bold)).frame(maxWidth: .infinity, minHeight: 56)
                        }
                        .buttonStyle(.glassProminent)
                        .accessibilityHint("Le cycle repart de zéro, un cycle de plus")
                        if let arret = minuteur.arret {
                            BoutonMaintenu(titre: arret) {
                                bibliotheque.modifier(aide) { $0.arreterCycle(minuteur.id, aide: aide, t: .now) }
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(.background, in: .rect(cornerRadius: 22))
    }
}

/// Le métronome : une cadence écrite par l'auteur sur le minuteur, jamais réglée en session.
struct BoutonMetronome: View {
    let minuteur: String
    let bpm: Int
    let actif: Bool
    @State private var marche = false

    var body: some View {
        Button {
            marche.toggle()
            if marche && actif { Son.partage.battre(minuteur, bpm: bpm) } else { Son.partage.arreterMetronome() }
        } label: {
            Label("Métronome \(bpm)", systemImage: marche ? "metronome.fill" : "metronome")
                .font(.subheadline.weight(.semibold))
                .symbolEffect(.pulse, isActive: marche && actif)
        }
        .buttonStyle(.glass)
        .accessibilityValue(marche ? "en marche" : "arrêté")
        .onChange(of: actif) { _, a in
            if marche && a { Son.partage.battre(minuteur, bpm: bpm) } else if !a { Son.partage.arreterMetronome() }
        }
        .onAppear { marche = Son.partage.metronome?.minuteur == minuteur }
    }
}

/// Une rangée de geste (A1176, A1204) : le compte, le nom, « C'est le moment » / « Pas encore », « il y a mm:ss · 1 fois
/// sur N », et le bouton qui coche l'étape du bloc qui compte ce geste.
struct RangeeGeste: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let compteur: Compteur
    let maintenant: Date

    var body: some View {
        let parts = Libelle.parties(compteur.libelle)
        let etat = session.etatGeste(compteur.id, aide: aide)
        HStack(spacing: 14) {
            Text("\(session.compteurs[compteur.id] ?? compteur.depart)")
                .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                .frame(minWidth: 56)
                .contentTransition(.numericText())
            VStack(alignment: .leading, spacing: 4) {
                Text(parts.nom.isEmpty ? "Compteur" : parts.nom).font(.headline)
                // La pastille et la ligne restent chacune sur une ligne : côte à côte si elles tiennent, sinon l'une sous l'autre.
                let pastille = etat.map { e in
                    PastilleMoment(etiquette: Etiquette(mot: e.mot, registre: e.pret ? .moment : .neutre, enAttente: !e.pret)).fixedSize()
                }
                let texte = ligne.font(.subheadline.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { pastille; texte.fixedSize() }
                    VStack(alignment: .leading, spacing: 4) { pastille; texte.minimumScaleFactor(0.8) }
                }
            }
            Spacer(minLength: 0)
            Button {
                bibliotheque.modifier(aide) { $0.noterGeste(compteur.id, aide: aide, t: .now) }
            } label: {
                Text("＋ \(compteur.pas)\(parts.precision.isEmpty || parts.precision.count > 6 ? "" : " " + parts.precision)")
                    .font(.title3.weight(.bold))
                    .frame(minWidth: 72, minHeight: 56)
            }
            .buttonStyle(.glassProminent)
            .accessibilityLabel("Noter — \(compteur.libelle)")
        }
        .padding(14)
        .background(.background, in: .rect(cornerRadius: 22))
        .overlay {
            if etat?.pret == true { RoundedRectangle(cornerRadius: 22).strokeBorder(.green.opacity(0.6), lineWidth: 2) }
        }
    }

    private var ligne: Text {
        var morceaux: [String] = []
        if let p = session.prochain(compteur.id, aide: aide, t: maintenant) {
            if let d = p.dans { morceaux.append((p.approche ? "vers " : "dans ") + Duree.chrono(d)) }
            else if let n = p.passages { morceaux.append(n == 1 ? "au prochain passage" : "dans \(n) passages") }
        } else if let t = session.dernierGeste(compteur.id) {
            morceaux.append("il y a " + Duree.chrono(maintenant.timeIntervalSince(t)))
        }
        if case .unPassageSur(let n) = Conduite.rythme(compteur, aide: aide) { morceaux.append("1 fois sur \(n)") }
        return Text(morceaux.joined(separator: " · "))
    }
}

/// « Journal » : les quatre repères vivants les plus récents, chacun avec son heure et son T+, et « Retirer ».
struct JournalConduite: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    @State private var aNommer: Evenement?
    @State private var nom = ""

    var body: some View {
        let reperes = session.derniersReperes()
        if !reperes.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Journal").font(.headline)
                ForEach(reperes) { e in
                    let cycle: Bool = { switch e.ref { case .arretCycle, .repriseCycle: true; default: false } }()
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(Quai.heure(e.t)).font(.subheadline.monospacedDigit())
                            Text("T+" + Duree.chrono(e.t.timeIntervalSince(session.debut))).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                        .frame(width: 84, alignment: .leading)
                        // Toucher le libellé le nomme (le nom donné à la main reste sur l'appareil, règle 15).
                        Button {
                            nom = e.libelle ?? ""
                            aNommer = e
                        } label: {
                            Text(e.libelle ?? CompteRendu.libelle(e, aide: aide) ?? "Heure notée")
                                .font(.body.weight(cycle ? .bold : .regular))
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Touchez pour nommer ce repère")
                        Button("Retirer", systemImage: "xmark") {
                            bibliotheque.modifier(aide) { $0.annuler(e.id, aide: aide, t: .now) }
                        }
                        .labelStyle(.iconOnly)
                        .frame(width: 44, height: 44)
                        .accessibilityLabel("Retirer — \(Quai.heure(e.t))")
                    }
                }
            }
            .padding(14)
            .background(.background, in: .rect(cornerRadius: 22))
            .alert("Nommer ce repère", isPresented: Binding(get: { aNommer != nil }, set: { if !$0 { aNommer = nil } })) {
                TextField("Nom", text: $nom)
                Button("Enregistrer") {
                    if let e = aNommer { bibliotheque.modifier(aide) { $0.renommer(e.id, nom) } }
                    aNommer = nil
                }
                Button("Annuler", role: .cancel) { aNommer = nil }
            } message: {
                if let e = aNommer { Text("Noté à \(Quai.heure(e.t)). Laissez vide pour reprendre le libellé d’origine.") }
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
        let fin = Swift.max(maintenant, debut.addingTimeInterval(60))
        VStack(alignment: .leading, spacing: 10) {
            ForEach(aide.compteurs) { c in
                let points = session.journal.filter { $0.annuleLe == nil && $0.ref == .compteur(c.id) }.map(\.t)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(Libelle.parties(c.libelle).nom).font(.subheadline.weight(.semibold))
                        Text("· \(points.count)").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Canvas { ctx, taille in
                        let x: (Date) -> CGFloat = { CGFloat($0.timeIntervalSince(debut) / fin.timeIntervalSince(debut)) * taille.width }
                        var axe = Path(); axe.move(to: CGPoint(x: 0, y: taille.height / 2)); axe.addLine(to: CGPoint(x: taille.width, y: taille.height / 2))
                        ctx.stroke(axe, with: .color(.secondary.opacity(0.4)), lineWidth: 1)
                        for t in points {
                            let r = CGRect(x: x(t) - 5, y: taille.height / 2 - 5, width: 10, height: 10)
                            ctx.fill(Path(ellipseIn: r), with: .color(.accentColor))
                        }
                        if let p = session.prochain(c.id, aide: aide, t: maintenant), let d = p.dans {
                            let t = maintenant.addingTimeInterval(d)
                            if t <= fin {
                                let r = CGRect(x: x(t) - 6, y: taille.height / 2 - 6, width: 12, height: 12)
                                ctx.stroke(Path(ellipseIn: r), with: .color(.secondary), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                            }
                        }
                    }
                    .frame(height: 22)
                    .accessibilityLabel("\(points.count) repères")
                }
            }
            HStack {
                Text("0:00"); Spacer(); Text(Duree.chrono(fin.timeIntervalSince(debut)))
            }
            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            Text("Chaque point est un repère horodaté ; un cercle tireté, la prochaine fois selon la règle de l’aide.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.background, in: .rect(cornerRadius: 22))
        if let cy = Conduite.cycle(aide) {
            CarteCycle(aide: aide, session: session, minuteur: cy, maintenant: maintenant)
        }
    }
}
