import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Ce qui suit la carte du bloc en mode crise (`.conf-block.fold-card` de la PWA), replié d'office pour ne pas pousser
/// le bloc : « Ne pas oublier », chaque revue « à tout moment » (4H/4T…) avec son compte, puis « À vérifier ·
/// diagnostics · repères », et le contexte local, à plat. Rien ne s'ouvre seul (règle 11).
struct SousBloc: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            let memoire = aide.items.filter(\.memoire)
            if !memoire.isEmpty {
                CarteSection(titre: "Ne pas oublier", symbole: "exclamationmark", teinte: Color.Contrat.crit, fond: Color.Contrat.critSoft,
                             compte: "\(memoire.count)") { Lignes(items: memoire) }
            }
            ForEach(Session.revues(aide)) { rv in
                let e = session.etatRevue(rv.id, aide: aide)
                CarteSection(titre: rv.titre.isEmpty ? "Revue" : rv.titre, symbole: "number",
                             compte: "\(e.cochees)/\(e.total)") {
                    RevueContenu(aide: aide, session: session, revue: rv)
                }
            }
            // La PWA (A354) range « Références » dans la même carte : images, sources (les documents et « Voir aussi »
            // viendront avec les protocoles et la visionneuse PDF).
            let sources = aide.commun.sources.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            let nRefs = aide.commun.images.count + aide.commun.imagesEnAttente.count + sources.count
            let parts: [(String, String, Role?)] = [("À vérifier", "À vérifier", .surveiller),
                                                     ("diagnostics", "Diagnostics différentiels", .differentiel),
                                                     ("repères", "Repères posologiques", .repere),
                                                     ("références", "Références", nil)]
            let compte: (Role?) -> Int = { r in r.map { aide.items(role: $0).count } ?? nRefs }
            let presentes = parts.filter { compte($0.2) > 0 }
            if !presentes.isEmpty {
                let n = presentes.reduce(0) { $0 + compte($1.2) }
                let titre = presentes.enumerated().map { k, p in k == 0 ? p.1.prefix(1).uppercased() + p.0.dropFirst() : p.0 }
                CarteSection(titre: presentes.count == 1 ? presentes[0].1 : titre.joined(separator: "\u{00A0}· "),
                             symbole: "triangle", compte: "\(n)") {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(presentes, id: \.1) { p in
                            if presentes.count > 1 {
                                Text(p.1).font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink2).padding(.top, 8)
                            }
                            if let r = p.2 { Lignes(items: aide.items(role: r)) } else { References(aide: aide, sources: sources) }
                        }
                    }
                }
            }
            if !aide.local.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Contexte local").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .padding(.horizontal, Mesure.cardPad)
                    Text(aide.local).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Mesure.cardPad)
                        .carte()
                }
                .padding(.top, 4)
            }
        }
    }
}

/// Les hypothèses d'une revue, à cocher (une coche est un enregistrement, jamais une inférence — A396), et
/// « Nouvelle revue » quand elle est commencée.
struct RevueContenu: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let revue: Bloc

    var body: some View {
        let hypotheses = aide.items(du: revue)
        let e = session.etatRevue(revue.id, aide: aide)
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                ForEach(Array(hypotheses.enumerated()), id: \.element.id) { i, h in
                    let on = session.estCochee(revue: revue.id, i)
                    Button {
                        bibliotheque.modifier(aide) { $0.basculer(revue: revue.id, i, aide: aide, t: .now) }
                    } label: {
                        HStack(alignment: .top, spacing: 8) {
                            CaseRonde(cochee: on, attente: false, taille: 22)
                            VStack(alignment: .leading, spacing: 2) {
                                if let mot = h.niveau.mot {
                                    Text(mot).font(.ui(Mesure.tCap, .heavy)).textCase(.uppercase).tracking(0.84)
                                        .foregroundStyle(h.niveau == .critique ? Color.Contrat.crit : Color.Contrat.warn)
                                }
                                Text(Markdown.attribue(h.faire)).font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                                    .multilineTextAlignment(.leading).clinique()
                                    .motsEntiers(h.faire, .ui(Mesure.tBody, .bold))
                                if !h.attendu.isEmpty {
                                    Text(Markdown.insecable(h.attendu)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).clinique()
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background(on ? Color.Contrat.okSoft : Color.Contrat.amb2, in: .rect(cornerRadius: Mesure.r1))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.appui())
                    .sensoryFeedback(.selection, trigger: on)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            if e.cochees > 0 {
                Button("Nouvelle revue") {
                    bibliotheque.modifier(aide) { $0.nouvelleRevue(revue.id, t: .now) }
                }
                .font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.act)
                .frame(minHeight: 44)
                .buttonStyle(.appui())
            }
        }
        .padding(.vertical, 4)
    }
}

/// `refSheetHtml(f, true)` : « Schémas & captures » puis « Sources » (liste numérotée).
struct References: View {
    let aide: Aide
    let sources: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !aide.commun.images.isEmpty || !aide.commun.imagesEnAttente.isEmpty {
                Text("Schémas & captures").font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                Galerie(aide: aide)
            }
            if !sources.isEmpty {
                Text("Sources").font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                ForEach(Array(sources.enumerated()), id: \.offset) { k, t in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(k + 1).").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        Text(Markdown.attribue(t)).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }
}
