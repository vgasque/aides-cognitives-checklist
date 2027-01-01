import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

extension EnvironmentValues {
    /// Amener à l'écran une partie de la Conduite, par son nom.
    @Entry var amener: Amener? = nil
}

/// Ce qui défile la Conduite, où qu'elle soit : panneau, colonne, plein écran.
struct Amener {
    let defileur: ScrollViewProxy
    @MainActor func callAsFunction(_ nom: String) { defileur.scrollTo(nom, anchor: .bottom) }
}

/// Le défilement de la Conduite : ce qui s'ouvre sous le bord s'amène à l'écran (« Minuteur » ouvrait ses durées sous le bas
/// du panneau — iPhone, 31/12).
struct DefileurConduite<Contenu: View>: View {
    @ViewBuilder let contenu: Contenu
    var body: some View {
        ScrollViewReader { p in ScrollView { contenu.environment(\.amener, Amener(defileur: p)) } }
    }
}

/// Le bas de la Conduite : les autres minuteurs (ceux qui ne sont pas le cycle, et
/// ceux ajoutés pendant la session), « Ajouter pour cette session » : minuteur (la durée se choisit ensuite), compteur (créé à 1), puis
/// les jalons de l'aide et où l'on en est (« ○○● 1/3 »). Ce qu'on ajoute vit dans la SESSION, jamais dans l'aide.
struct ConduiteSuite: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    /// La Conduite en plein écran : les seuls minuteurs lancés ; « Ajouter » y tient sur une ligne basse (A2056).
    var pleinEcran = false
    @State private var durees = false
    @Environment(\.amener) private var amener
    @Environment(\.accessibilityReduceMotion) private var calme
    @Environment(\.lectureSeule) private var lecture
    @Environment(\.dynamicTypeSize) private var corps
    private var grand: Bool { corps.isAccessibilitySize }

    var body: some View {
        // Sans cycle et avec un seul minuteur, il est déjà en grand en tête de la Conduite : pas deux fois.
        let cycle = Conduite.cycle(aide)?.id ?? (aide.minuteurs.count == 1 ? aide.minuteurs[0].id : nil)
        let autres = aide.minuteurs.filter { $0.id != cycle && (!pleinEcran || session.minuteurs[$0.id]?.premierLancement != nil) }
        VStack(alignment: .leading, spacing: 10) {
            if !autres.isEmpty {
                Text("Minuteurs").font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink).padding(.horizontal, 4)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                    ForEach(autres) { m in
                        TuileMinuteur(aide: aide, session: session, minuteur: m)
                    }
                }
                .animation(Mouvement.moyen, value: autres.map(\.id))   // F14
            }
            if !lecture {
                let rang = grand ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
                Text("Ajouter pour cette session").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4).padding(.top, 6)
                rang {
                    Button(action: basculerDurees) { ajout("Minuteur", "timer") }
                        .accessibilityHint("La durée se choisit ensuite")
                    Button { bibliotheque.modifier(aide) { _ = $0.ajouterCompteur(aide: aide, t: .now) } } label: { ajout("Compteur", "plus.forwardslash.minus") }
                        .accessibilityHint("Créé à 1 : le premier geste est déjà compté")
                }
                .buttonStyle(.appui())
            }
            if durees && !lecture {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Choisir la durée").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                        ForEach(Session.dureesAdHoc, id: \.self) { sec in
                            Button {
                                bibliotheque.modifier(aide) { _ = $0.ajouterMinuteur(secondes: sec, t: .now) }
                                durees = false
                            } label: {
                                Text(mmss(Double(sec))).temps().font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(Color.Contrat.work, in: .capsule)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 4)
                .id("durees")
            }
            let jalons = session.jalonsSuivis(aide)
            if !jalons.isEmpty {
                Text("Jalons").font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
                    .padding(.horizontal, 4).padding(.top, 6)
                VStack(spacing: 0) {
                    ForEach(Array(jalons.enumerated()), id: \.element.id) { k, j in
                        if k > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
                        ligneJalon(j)
                    }
                }
                .padding(.horizontal, Mesure.cardPad)
                .carte()
            }
        }
    }

    /// Le panneau grandit d'abord, puis les durées viennent se poser entières au-dessus de son bord.
    private func basculerDurees() {
        let ouvre = !durees
        withAnimation(.snappy) { durees = ouvre }
        guard ouvre else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            if let amener { withAnimation(calme ? Mouvement.calme : Mouvement.moyen) { amener("durees") } }
        }
    }

    private func ajout(_ mot: String, _ signe: String) -> some View {
        let pose = pleinEcran ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 4))
        return pose {
            Image(systemName: signe).font(.system(size: pleinEcran ? 16 : 18, weight: .semibold)).accessibilityHidden(true)
            Text(mot).font(.ui(Mesure.tBody, .semibold)).lineLimit(1).minimumScaleFactor(0.85)
        }
        .foregroundStyle(Color.Contrat.act)
        .padding(.vertical, 8).padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: pleinEcran ? 48 : 60)
        .carte()
        .contentShape(.rect)
    }

    private func ligneJalon(_ j: Session.JalonSuivi) -> some View {
        let nom: String = {
            if j.jalon.mesure == .compte, let c = aide.compteurs.first(where: { $0.id == j.jalon.compteur }) {
                return "\(c.court ?? Libelle.parties(c.libelle).nom) ≥ \(j.jalon.n)"
            }
            return "Au \(j.jalon.n)ᵉ passage"
        }()
        let n = max(1, j.jalon.n)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(nom).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                if !j.jalon.texte.isEmpty {
                    Text(Markdown.attribue(j.jalon.texte)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
            }
            Spacer(minLength: 8)
            if n <= 8 {
                HStack(spacing: 3) {
                    ForEach(0..<n, id: \.self) { i in
                        Circle().fill(i < min(j.valeur, n) ? Color.Contrat.warn : .clear)
                            .overlay(Circle().strokeBorder(i < min(j.valeur, n) ? Color.Contrat.warn : Color.Contrat.ctlLine, lineWidth: 1.5))
                            .frame(width: 9, height: 9)
                    }
                }
                .accessibilityHidden(true)
            }
            Text("\(min(j.valeur, n))/\(n)").font(.mono(Mesure.tBody, .bold))
                .foregroundStyle(j.atteint ? Color.Contrat.warn : Color.Contrat.ink2)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
        .accessibilityValue(j.atteint ? "atteint" : "\(j.valeur) sur \(n)")
    }
}
