import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur
#if os(iOS)
import UIKit
#endif

/// LE MODE CRISE. Rien ne l'interrompt (règle 11) : aucune fenêtre d'office, aucune synchro, aucun défilement imposé.
/// Le bloc courant au centre ; en bas, la capsule (minuteurs, compteurs) puis le quai (Horodater, complications,
/// Conduite, Fin), sous le pouce.
struct SessionView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @Environment(\.scenePhase) private var phase
    @Environment(Horloge.self) private var horloge
    let aideId: String
    /// L'exercice guidé (A467) : lancé depuis l'écran d'entrée.
    var guide = false
    @State private var confirmerFin = false
    @State private var conduite = false
    @State private var compteRendu: Session?
    @State private var toutVoir = false
    @State private var pinceFait = false
    @State private var apercu: Apercu?
    @State private var leGuide: Guide?
    @State private var nommer = false
    @State private var nomSession = ""
    @AppStorage("ecranAllume") private var ecranAllume = true
    /// La hauteur de la vue : sous 560 pt (téléphone couché, iPad mini en paysage clavier ouvert), instruments
    /// et quai tiennent sur UNE rangée serrée, pour laisser au bloc la place de « Continuer ».
    @State private var hauteur: CGFloat = 1000

    var body: some View {
        if let aide = bibliotheque.aide(aideId), let s = bibliotheque.session(pour: aide) {
            NavigationStack {
                ScrollViewReader { defiler in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            if s.exercice { BandeauExercice() }
                            if s.dansUneComplication { bandeauComplication(aide) }
                            if let bloc = s.blocCourant(aide) {
                                BlocView(aide: aide, session: s, bloc: bloc) { i in
                                    withAnimation { defiler.scrollTo(i, anchor: .center) }
                                }
                            } else {
                                ContentUnavailableView("Fin du parcours", systemImage: "flag.checkered")
                            }
                        }
                        .padding()
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                    }
                }
                // A1218 : rapprocher deux doigts sur le bloc ouvre « Tout voir ».
                // Le seuil se lit PENDANT le geste : dans un ScrollView, le défilement peut annuler le pincer avant sa fin, et
                // `onEnded` ne venait jamais (essai sur iPhone et iPad). Un pincer ne bascule qu'une fois.
                .simultaneousGesture(MagnifyGesture()
                    .onChanged { v in
                        if v.magnification < 0.8 && !pinceFait { pinceFait = true; toutVoir = true }
                    }
                    .onEnded { _ in pinceFait = false })
                .safeAreaInset(edge: .top, spacing: 0) {
                    VStack(spacing: 8) {
                        FilView(fil: Fil(session: s, aide: aide), regarde: apercu,
                                apercu: { apercu = $0 },
                                ici: { apercu = nil },
                                reprendre: { bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) } },
                                toutVoir: { toutVoir = true })
                        if let g = leGuide, let e = g.courante {
                            CarteGuide(guide: g, consigne: g.consigne(e, s, aide), etape: e,
                                       suivant: { leGuide?.suivant(); leGuide?.suivre(s, aide: aide) },
                                       quitter: { leGuide = nil })
                                .padding(.horizontal)
                        }
                    }
                    .padding(.bottom, 6)
                    .background(.bar)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    // Le quai de session est OPAQUE (A1314-A1332) : rien du bloc ne se lit à travers les touches.
                    let quai = Quai(aide: aide, session: s, conduite: $conduite, confirmerFin: $confirmerFin, toutVoir: $toutVoir,
                                    numero: s.passageCourant.flatMap { Plan(aide).numero($0.bloc) })
                    Group {
                        if hauteur < 560 {
                            HStack(spacing: 8) {
                                InstrumentsView(aide: aide, session: s)
                                quai.frame(maxWidth: 420)
                            }
                        } else {
                            VStack(spacing: 6) {
                                InstrumentsView(aide: aide, session: s)
                                quai
                            }
                        }
                    }
                    .environment(\.quaiSerre, hauteur < 700)
                    .padding(.top, 6)
                    .padding(.bottom, 4)
                    .frame(maxWidth: .infinity)
                    .background {
                        Rectangle().fill(.background).ignoresSafeArea(edges: .bottom)
                            .overlay(alignment: .top) { Divider() }
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hauteur = $0 }
                .navigationTitle(aide.titre)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar { barre(aide, s) }
            }
            .alert("Nommer la session", isPresented: $nommer) {
                TextField("Nom", text: $nomSession)
                Button("Enregistrer") {
                    let n = String(nomSession.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
                    bibliotheque.modifier(aide) { $0.nom = n }
                }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Le nom se lit dans l’historique et le compte rendu. Aucune donnée patient.")
            }
            .sheet(isPresented: $confirmerFin) {
                FinSession(aide: aide, session: s) { confirmerFin = false; terminer(aide) }
                    .presentationDetents([.medium])
            }
            .sheet(item: $apercu) { a in ApercuView(aideId: aideId, apercu: a).presentationDetents([.medium, .large]) }
            .onAppear { if guide && s.exercice && leGuide == nil { leGuide = Guide(aide); leGuide?.suivre(s, aide: aide) } }
            .onChange(of: s) { _, n in leGuide?.suivre(n, aide: aide); if apercu != nil && apercu?.index == nil && n.passageCourant?.bloc == apercu?.bloc { apercu = nil } }
            .sensoryFeedback(.warning, trigger: horloge.alarmes)
            .task { ActiviteEnDirect.demarrer(aideId: aide.id, titre: aide.titre) }
            .onAppear { garderEcran(true) }
            .onDisappear { garderEcran(false); Son.partage.arreterMetronome() }
            .onChange(of: phase) { _, _ in
                // Les notifications d'arrière-plan sont posées par l'horloge de l'app, pour toutes les sessions vives.
                ActiviteEnDirect.mettreAJour(s, aide: aide)
            }
            #if os(iOS)
            .fullScreenCover(isPresented: $conduite) { ConduiteView(aideId: aideId) }
            .fullScreenCover(isPresented: $toutVoir) { ToutVoirView(aideId: aideId) }
            #else
            .sheet(isPresented: $toutVoir) { ToutVoirView(aideId: aideId).frame(minWidth: 760, minHeight: 680) }
            .sheet(isPresented: $conduite) { ConduiteView(aideId: aideId).frame(minWidth: 760, minHeight: 680) }
            #endif
        } else if let s = compteRendu {
            NavigationStack {
                CompteRenduView(session: s, aide: bibliotheque.aide(s.aideId))
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fermer") { fermer() } } }
            }
        } else {
            ContentUnavailableView("Session terminée", systemImage: "checkmark.circle")
                .onAppear { fermer() }
        }
    }

    private func terminer(_ aide: Aide) {
        let id = bibliotheque.session(pour: aide)?.id
        bibliotheque.terminer(aide)
        leGuide = nil
        Son.partage.arreterMetronome()
        if let id { Alarmes.annuler(id) }
        ActiviteEnDirect.finir()
        compteRendu = bibliotheque.historique.first { $0.id == id }
    }

    private func garderEcran(_ oui: Bool) {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = oui && ecranAllume
        #endif
    }

    @ToolbarContentBuilder
    private func barre(_ aide: Aide, _ s: Session) -> some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Accueil", systemImage: "chevron.down") { fermer() }
        }
        ToolbarItem(placement: .primaryAction) {
            Menu("Plus", systemImage: "ellipsis") {
                ForEach(Session.revues(aide)) { rv in
                    let e = s.etatRevue(rv.id, aide: aide)
                    Button("Nouvelle revue · \(rv.titre)", systemImage: "square.grid.3x3") {
                        bibliotheque.modifier(aide) { $0.nouvelleRevue(rv.id, t: .now) }
                    }
                    .disabled(e.cochees == 0)
                }
                Button(s.nom.isEmpty ? "Nommer la session…" : "Renommer « \(s.nom) »…", systemImage: "pencil") {
                    nomSession = s.nom
                    nommer = true
                }
                #if os(iOS)
                Toggle("Garder l’écran allumé", systemImage: "sun.max", isOn: $ecranAllume)
                    .onChange(of: ecranAllume) { _, v in garderEcran(v) }
                #endif
                Divider()
                Button("Terminer la session…", systemImage: "stop.fill", role: .destructive) { confirmerFin = true }
            }
        }
    }

    private func bandeauComplication(_ aide: Aide) -> some View {
        HStack {
            Label("Complication", systemImage: "bolt.fill").font(.headline)
            Spacer()
            Button("Reprendre", systemImage: "arrow.uturn.backward") {
                bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) }
            }
            .buttonStyle(.glassProminent)
        }
        .padding()
        .glassEffect(.regular.tint(.orange.opacity(0.25)), in: .rect(cornerRadius: 20))
    }
}

/// « ▲ Exercice » : répétition sans patient, dit en tête de la session et du compte rendu.
struct BandeauExercice: View {
    var body: some View {
        Label("Exercice — répétition sans patient, aucune trace clinique", systemImage: "graduationcap.fill")
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .glassEffect(.regular.tint(.blue.opacity(0.15)), in: .rect(cornerRadius: 16))
    }
}

/// LE QUAI : les gestes de la session, toujours au même endroit. « Fin » demande confirmation.
struct Quai: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.quaiSerre) private var serre
    let aide: Aide
    let session: Session
    @Binding var conduite: Bool
    @Binding var confirmerFin: Bool
    @Binding var toutVoir: Bool
    /// Le numéro du bloc courant (la touche dit « Bloc n », A1208) ; nil hors du parcours.
    let numero: Int?
    @State private var note: Date?

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    bibliotheque.modifier(aide) { $0.horodater(t: .now) }
                    note = .now
                } label: {
                    touche(note.map { "✓ " + Self.heure($0) } ?? "Horodater", "clock.badge.checkmark")
                }
                .accessibilityLabel("Horodater — noter l’heure")
                if aide.excursions.count == 1, let cx = aide.excursions.first {
                    // Une seule complication : la touche l'ouvre d'un toucher, sans menu à traverser.
                    Button {
                        bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(cx.cible, aide: aide, t: .now) }
                    } label: {
                        // A1103, A1259 : le nom de la complication garde son mot ; les autres touches cèdent leur largeur.
                        touche(nomCourt(cx.court ?? cx.libelle), "bolt.fill", large: true)
                    }
                    .accessibilityLabel("Complication — \(cx.libelle)")
                } else if !aide.excursions.isEmpty {
                    Menu {
                        ForEach(aide.excursions, id: \.cible) { cx in
                            Button(cx.libelle, systemImage: "bolt.fill") {
                                bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(cx.cible, aide: aide, t: .now) }
                            }
                        }
                    } label: {
                        touche("Complication", "bolt.fill", large: true)
                    }
                }
                if Conduite.disponible(aide) {
                    Button { conduite = true } label: { touche("Conduite", "waveform.path.ecg") }
                }
                Button { toutVoir = true } label: { touche(numero.map { "Bloc \($0)" } ?? "Tout voir", "list.bullet.rectangle") }
                    .accessibilityLabel("Tout voir — l’aide entière, puis retour au bloc")
                Button(role: .destructive) { confirmerFin = true } label: { touche("Fin", "stop.fill") }
            }
            .padding(.horizontal)
        }
        .task(id: note) {
            guard note != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            note = nil
        }
    }

    /// Le nom sans sa précision entre parenthèses (comme `cnTile`, A1225) : « FV réfractaire », pas « FV réfractaire (… ».
    private func nomCourt(_ s: String) -> String {
        let n = Libelle.parties(s).nom
        return n.isEmpty ? s : n
    }

    private func touche(_ mot: String, _ symbole: String, large: Bool = false) -> some View {
        VStack(spacing: serre ? 0 : 2) {
            Image(systemName: symbole).font(serre ? .body : .title3)
            Text(mot).font(.caption.weight(.semibold))
                .lineLimit(large ? 2 : 1).minimumScaleFactor(large ? 0.75 : 0.8)
                .multilineTextAlignment(.center)
        }
        .frame(minWidth: 44, maxWidth: large ? .infinity : 78, minHeight: serre ? 44 : 52)
        .layoutPriority(large ? 1 : 0)
        .padding(.horizontal, 4)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 18))
    }

    static func heure(_ d: Date) -> String { d.formatted(.dateTime.hour().minute().second()) }
}

/// Le bloc courant : ses étapes à cocher (avec leur moment), sa revue, sa bande des repères — ou sa question.
struct BlocView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let bloc: Bloc
    let montrer: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !bloc.phase.isEmpty {
                Text(bloc.phase.uppercased()).font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            Text(bloc.titre).font(.title.bold())

            ForEach(session.jalonsAtteints(aide), id: \.self) { j in
                HStack(alignment: .top) {
                    Image(systemName: "flag.fill")
                    Text(Markdown.attribue(j.texte))
                    Spacer(minLength: 0)
                    if !j.renvoi.isEmpty {
                        Button("Ouvrir", systemImage: "bolt.fill") {
                            bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(j.renvoi, aide: aide, t: .now) }
                        }
                        .buttonStyle(.glass)
                    }
                }
                .foregroundStyle(.orange)
                .padding()
                .glassEffect(.regular.tint(.orange.opacity(0.15)), in: .rect(cornerRadius: 16))
            }

            if bloc.nature == .decision { decision } else { etapes }
        }
    }

    private var decision: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(bloc.question ?? "").font(.title2.weight(.semibold))
            ForEach(Array((bloc.options ?? []).enumerated()), id: \.offset) { i, o in
                Button {
                    bibliotheque.modifier(aide) { _ = $0.choisir(i, aide: aide, t: .now) }
                } label: {
                    HStack {
                        Text(o.libelle).font(.title3.weight(.semibold)).multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                }
                .buttonStyle(.glass)
                .disabled(o.cible == nil)
            }
            // A1174 : où en est chaque geste « un passage sur N » dont c'est le prochain passage.
            let prochains = session.auProchainPassage(aide)
            if !prochains.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(prochains) { it in
                        HStack {
                            Text(Etape.challengeReponse(it.faire).challenge).font(.subheadline.weight(.semibold))
                            Text("au prochain passage").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private var etapes: some View {
        let items = aide.items(du: bloc)
        let reste = session.restantes(aide)
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                Group {
                    if let rv = it.revue, let rb = aide.bloc(rv) {
                        EtapeRevue(aide: aide, session: session, item: it, revue: rb)
                    } else {
                        let mo = session.moment(i, aide: aide)
                        EtapeRangee(item: it, cochee: session.estCochee(i),
                                    etiquette: Etiquette.de(it, moment: mo, aide: aide)) {
                            bibliotheque.modifier(aide) { $0.basculer(i, aide: aide, t: .now) }
                        }
                    }
                }
                .id(i)
            }
            if session.dansUneComplication && bloc.suivant == nil {
                // Fin d'une complication : le retour est toujours actif — on reprend quand l'évènement est maîtrisé,
                // pas quand toutes les cases sont cochées (v4.26.0).
                Button {
                    bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) }
                } label: {
                    Label("Reprendre", systemImage: "arrow.uturn.backward")
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.glassProminent)
            } else if bloc.suivant != nil || !session.algorithmeTermine {
                if reste > 0 {
                    // A1236 : tant qu'une étape nécessaire reste, « Continuer » n'existe pas (`contCtlHtml`) ; le bouton
                    // gris montre la première étape à faire, sans rien cocher.
                    Button {
                        if let i = session.suivanteARetenir(aide) { montrer(i) }
                    } label: {
                        Text("\(reste) étape\(reste > 1 ? "s" : "") restante\(reste > 1 ? "s" : "") · Voir la suivante ↓")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.glass)
                    .padding(.top, 6)
                } else if let suite = bloc.suivant {
                    // « Continuer — X → » : X est la destination écrite par l'auteur, sinon le titre du bloc suivant.
                    let x = bloc.libelleSuivant.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
                        ?? aide.bloc(suite).map(\.titre).flatMap { $0.isEmpty ? nil : $0 } ?? "suite"
                    Button {
                        bibliotheque.modifier(aide) { _ = $0.continuer(aide: aide, t: .now) }
                    } label: {
                        Text("Continuer — \(x) →")
                            .font(.title3.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.glassProminent)
                } else {
                    Button {
                        bibliotheque.modifier(aide) { _ = $0.terminerAlgorithme(aide: aide, t: .now) }
                    } label: {
                        Text("Terminer l’algorithme ✓")
                            .font(.title3.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.green)
                }
            }
            if session.algorithmeTermine {
                Label("Algorithme terminé — surveillance en cours", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .glassEffect(.regular.tint(.green.opacity(0.2)), in: .rect(cornerRadius: 16))
            }
            BandeReperes(reperes: session.reperes(aide))
        }
    }
}

/// Une étape : toute la rangée se coche (cible ≥ 44 pt), le registre est dit en mot. Une étape qui attend son moment
/// est estompée, en pointillé, sans registre CRITIQUE/VIGILANCE (A398) : seule sa règle se lit.
struct EtapeRangee: View {
    let item: Item
    let cochee: Bool
    var etiquette: Etiquette? = nil
    let basculer: () -> Void

    var body: some View {
        let attente = !cochee && (etiquette?.enAttente ?? false)
        Button(action: basculer) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: cochee ? "checkmark.circle.fill" : (attente ? "circle.dashed" : "circle"))
                    .font(.title2)
                    .foregroundStyle(cochee ? Color.green : Color.secondary)
                    .contentTransition(.symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        if !attente { PastilleNiveau(item.niveau) }
                        if let e = etiquette { PastilleMoment(etiquette: e) }
                    }
                    Text(Markdown.attribue(item.faire))
                        .font(.title3.weight(item.niveau == .ordinaire || attente ? .regular : .semibold))
                        .strikethrough(cochee && item.niveau == .ordinaire, color: .secondary)
                        .multilineTextAlignment(.leading)
                    if !item.attendu.isEmpty {
                        Text(item.attendu).font(.callout.monospaced()).foregroundStyle(.secondary)
                    }
                    if item.doubleControle {
                        Label("Double contrôle", systemImage: "person.2.fill").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .opacity(attente ? 0.6 : 1)
        .background(.background.secondary, in: .rect(cornerRadius: 16))
        .overlay {
            if attente {
                RoundedRectangle(cornerRadius: 16).strokeBorder(.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            } else if item.niveau != .ordinaire {
                RoundedRectangle(cornerRadius: 16).strokeBorder(item.niveau.couleur.opacity(0.6), lineWidth: 2)
            }
        }
        .accessibilityAddTraits(cochee ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: cochee)
    }
}

/// Le mot du moment, avec un glyphe : jamais la couleur seule.
struct PastilleMoment: View {
    let etiquette: Etiquette
    var body: some View {
        let (symbole, couleur): (String, Color) = switch etiquette.registre {
        case .neutre: ("clock", .secondary)
        case .atteint: ("checkmark", .green)
        case .moment: ("arrow.right.circle.fill", .green)
        case .besoin: ("hand.raised", .secondary)
        }
        Label(etiquette.mot, systemImage: symbole)
            .font(.caption.weight(.bold))
            .foregroundStyle(couleur)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(couleur.opacity(etiquette.registre == .moment ? 0.15 : 0.08), in: .capsule)
    }
}

/// L'étape-revue (A396) : la porte de la revue. Un toucher déplie la grille DANS sa boîte ; la revue est faite quand
/// toutes ses hypothèses sont cochées (la case se remplit d'elle-même). Elle ne retient jamais « Continuer ».
struct EtapeRevue: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let item: Item
    let revue: Bloc
    @State private var ouverte = false

    var body: some View {
        let e = session.etatRevue(revue.id, aide: aide)
        let hypotheses = aide.items(du: revue)
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation(.snappy) { ouverte.toggle() } } label: {
                HStack(spacing: 14) {
                    Image(systemName: e.faite ? "checkmark.square.fill" : "square.dashed")
                        .font(.title2)
                        .foregroundStyle(e.faite ? Color.green : Color.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(revue.titre.isEmpty ? item.faire : revue.titre).font(.title3)
                        Text(e.faite ? "Revue faite · \(e.cochees)/\(e.total)" : (e.cochees > 0 ? "En cours · \(e.cochees)/\(e.total)" : "À faire · \(e.total)"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").rotationEffect(.degrees(ouverte ? 180 : 0)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            if ouverte {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                    ForEach(Array(hypotheses.enumerated()), id: \.element.id) { i, h in
                        let on = session.estCochee(revue: revue.id, i)
                        Button {
                            bibliotheque.modifier(aide) { $0.basculer(revue: revue.id, i, aide: aide, t: .now) }
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Color.green : Color.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    PastilleNiveau(h.niveau)
                                    Text(Markdown.attribue(h.faire)).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                                    if !h.attendu.isEmpty { Text(h.attendu).font(.caption).foregroundStyle(.secondary) }
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .background(.background.tertiary, in: .rect(cornerRadius: 12))
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .sensoryFeedback(.selection, trigger: on)
                    }
                }
            }
        }
        .padding(14)
        .background(.background.secondary, in: .rect(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.secondary.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])) }
    }
}

/// « Repères de ce bloc » (A397) : un repère par étape liée, son mot venu de la coche (fait · à faire · à préparer).
/// Repliable, dépliée d'office ; un toucher sur une ligne ouvre son détail.
struct BandeReperes: View {
    let reperes: [Repere]
    @State private var ouverte = true
    @State private var detail: String?

    var body: some View {
        if !reperes.isEmpty {
            DisclosureGroup(isExpanded: $ouverte) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(reperes) { r in
                        Button { detail = detail == r.id ? nil : r.id } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Image(systemName: "pills")
                                    Text(r.nom.isEmpty ? "Repère" : r.nom.uppercased()).font(.subheadline.weight(.bold))
                                    Spacer()
                                    Text(r.etat.rawValue).font(.caption.weight(.semibold))
                                        .foregroundStyle(r.etat == .fait ? Color.green : (r.etat == .aFaire ? Color.orange : Color.secondary))
                                    if !r.note.isEmpty { Image(systemName: "chevron.down").rotationEffect(.degrees(detail == r.id ? 180 : 0)) }
                                }
                                Text(Markdown.attribue(r.corps)).font(.callout.monospaced())
                                if detail == r.id, !r.note.isEmpty {
                                    Text(Markdown.attribue(r.note)).font(.callout).foregroundStyle(.secondary).padding(.top, 4)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 6)
            } label: {
                let fait = reperes.filter { $0.etat == .fait }.count, aFaire = reperes.filter { $0.etat == .aFaire }.count
                HStack {
                    Text("Repères de ce bloc").font(.headline)
                    if !ouverte { Text("· \(fait) fait · \(aFaire) à faire").font(.subheadline).foregroundStyle(.secondary) }
                }
            }
            .padding(14)
            .background(.background.secondary, in: .rect(cornerRadius: 16))
        }
    }
}

extension EnvironmentValues {
    /// Quai et instruments serrés quand la hauteur manque (paysage) : cibles à 44 pt, jamais moins (règle 9).
    @Entry var quaiSerre: Bool = false
}

/// « Terminer la session ? » (`confirmEndSession`) : la durée, ce qui reste ouvert (étapes critiques non cochées,
/// minuteurs qui tournent) — dit, jamais interdit — et « Terminer » qui se MAINTIENT 1,2 s (A346) : « Fin » vit dans
/// le quai, zone de toucher fréquente. Fermer la feuille vaut « Poursuivre », jamais « Terminer ».
struct FinSession: View {
    @Environment(\.dismiss) private var fermer
    let aide: Aide
    let session: Session
    let terminer: () -> Void
    @State private var appui = false

    var body: some View {
        let r = session.resteOuvert(aide)
        VStack(alignment: .leading, spacing: 14) {
            Text(session.exercice ? "Terminer l’exercice ?" : "Terminer la session ?").font(.title2.bold())
            Text("\(aide.titre) — durée \(duree(Date.now.timeIntervalSince(session.debut)))")
                .font(.subheadline).foregroundStyle(.secondary)
            if !r.vide {
                VStack(alignment: .leading, spacing: 6) {
                    if r.critiques > 0 {
                        Label {
                            Text("\(r.critiques) étape\(r.critiques > 1 ? "s vitales non cochées" : " vitale non cochée")" + (r.ou.isEmpty ? "" : " — \(r.ou)"))
                        } icon: { PastilleNiveau(.critique) }
                    }
                    if r.minuteurs > 0 {
                        Label("\(r.minuteurs) minuteur\(r.minuteurs > 1 ? "s" : "") en cours", systemImage: "stopwatch")
                    }
                }
                .font(.subheadline.weight(.semibold))
            }
            Text("Tout s’arrête ; le compte rendu horodaté reste dans l’historique. Maintenez « Terminer » pour confirmer.")
                .font(.subheadline)
            HStack(spacing: 12) {
                Button { fermer() } label: {
                    Text("Poursuivre").font(.headline).frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.glass)
                VStack(spacing: 0) {
                    Text("Terminer").font(.headline)
                    Text("maintenir 1,2 s").font(.caption)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(appui ? Color.red.opacity(0.7) : Color.red, in: .rect(cornerRadius: 18))
                .onLongPressGesture(minimumDuration: 1.2) { terminer() } onPressingChanged: { appui = $0 }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Maintenez pour terminer")
                .accessibilityAction { terminer() }
            }
        }
        .padding(24)
    }
}
