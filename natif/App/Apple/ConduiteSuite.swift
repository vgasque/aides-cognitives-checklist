import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Le bas de la Conduite, au dessin de la PWA (`.rt-dock`) : les autres minuteurs (ceux qui ne sont pas le cycle, et
/// ceux ajoutés pendant la session), « ＋ Minuteur » (la durée se choisit ensuite) et « ＋ Compteur » (créé à 1), puis
/// les jalons de l'aide et où l'on en est (« ○○● 1/3 »). Ce qu'on ajoute vit dans la SESSION, jamais dans l'aide.
struct ConduiteSuite: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    @State private var durees = false

    var body: some View {
        let cycle = Conduite.cycle(aide)?.id
        let autres = aide.minuteurs.filter { $0.id != cycle }
        VStack(alignment: .leading, spacing: 10) {
            if !autres.isEmpty {
                Text("Minuteurs").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                    ForEach(autres) { m in
                        TuileMinuteur(aide: aide, session: session, minuteur: m)
                    }
                }
                .animation(Mouvement.moyen, value: autres.map(\.id))   // F14
            }
            HStack(spacing: 8) {
                Button { withAnimation(.snappy) { durees.toggle() } } label: { ligneAjout("Minuteur") }
                    .buttonStyle(.plain)
                    .accessibilityHint("La durée se choisit ensuite")
                Button {
                    bibliotheque.modifier(aide) { _ = $0.ajouterCompteur(aide: aide, t: .now) }
                } label: { ligneAjout("Compteur") }
                .buttonStyle(.plain)
                .accessibilityHint("Créé à 1 : le premier geste est déjà compté")
            }
            if durees {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Choisir la durée").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                        ForEach(Session.dureesAdHoc, id: \.self) { sec in
                            Button {
                                bibliotheque.modifier(aide) { _ = $0.ajouterMinuteur(secondes: sec, t: .now) }
                                durees = false
                            } label: {
                                Text(mmss(Double(sec))).temps().font(.mono(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r1))
                                    .overlay(RoundedRectangle(cornerRadius: Mesure.r1).strokeBorder(Color.Contrat.ctlLine, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
            let jalons = session.jalonsSuivis(aide)
            if !jalons.isEmpty {
                Text("Jalons").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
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

    private func ligneAjout(_ mot: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "plus").font(.system(size: 14, weight: .bold)).accessibilityHidden(true)
            Text(mot).font(.ui(Mesure.tBody, .bold))
        }
        .foregroundStyle(Color.Contrat.act)
        .frame(maxWidth: .infinity, minHeight: 44)
        // Une porte d'ajout, pas une carte : un filet tireté (`.cd-add`, P2-4).
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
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
                Text(nom).font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                if !j.jalon.texte.isEmpty {
                    Text(Markdown.attribue("→ " + j.jalon.texte)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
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
