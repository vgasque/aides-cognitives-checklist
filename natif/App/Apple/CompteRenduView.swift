import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Le compte rendu d'une session (support du débriefing) : affiché dans l'app, puis « Enregistrer en PDF » à la demande
/// (A1029) — jamais d'impression d'office. Aucune donnée patient.
struct CompteRenduView: View {
    let session: Session
    let aide: Aide?
    @State private var pdf: URL?

    var body: some View {
        let r = CompteRendu(session: session, aide: aide, maintenant: .now)
        ScrollView {
            PageCompteRendu(r: r).padding()
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
        }
        .navigationTitle(r.exercice ? "Compte rendu d’exercice" : "Compte rendu")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if let pdf {
                    ShareLink(item: pdf) { Label("Enregistrer…", systemImage: "square.and.arrow.up") }
                } else {
                    ProgressView()
                }
            }
        }
        .task { pdf = PDFCompteRendu.ecrire(r) }
    }
}

/// La page : cartouche, tête de bilan, chronologie, étapes, complications, compteurs et minuteurs.
struct PageCompteRendu: View {
    let r: CompteRendu
    var papier = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(r.exercice ? "COMPTE RENDU D’EXERCICE" : "COMPTE RENDU DE SESSION").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                Text(r.titre).font(.system(.largeTitle, design: .serif).weight(.semibold))
                if !r.valideLe.isEmpty { Text("Validation : \(r.valideLe)").font(.caption).foregroundStyle(.secondary) }
            }
            Divider().overlay(Color.primary).frame(height: 2)
            if r.exercice { Text("Exercice — répétition sans patient, aucune trace clinique").font(.subheadline.weight(.semibold)) }
            if r.partiel { Text("△ Compte rendu partiel — la session est encore en cours.").font(.subheadline) }
            Text("\(r.exercice ? "Exercice" : "Session") « \(r.nom.isEmpty ? "sans nom" : r.nom) » · début \(r.debut.formatted(date: .numeric, time: .standard))")
                .font(.subheadline).foregroundStyle(.secondary)
            Text(r.revision.map { "Révision de l’aide lue pendant le soin : \($0.formatted(date: .numeric, time: .shortened))" }
                 ?? "Révision de l’aide lue pendant le soin : non enregistrée")
                .font(.subheadline).foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading) {
                    Text(Duree.chrono(r.duree)).font(.system(.title, design: .monospaced).weight(.bold))
                    Text("Durée totale").font(.caption).foregroundStyle(.secondary)
                }
                ForEach(r.chiffres, id: \.libelle) { c in
                    VStack(alignment: .leading) {
                        Text("\(c.valeur)").font(.system(.title, design: .monospaced).weight(.bold))
                        Text(c.libelle).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                    }
                }
            }

            if !r.chronologie.isEmpty {
                Text("Chronologie des actions").font(.title3.bold())
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                    GridRow {
                        Text("Heure").bold(); Text("Écoulé").bold(); Text("Écart").bold(); Text("Action").bold()
                    }
                    .font(.caption)
                    ForEach(Array(r.chronologie.enumerated()), id: \.offset) { _, l in
                        GridRow {
                            Text(l.heure.formatted(.dateTime.hour().minute().second())).monospacedDigit()
                            Text("+" + Duree.chrono(l.ecoule)).monospacedDigit()
                            Text(l.ecart.map { "+" + Duree.chrono($0) } ?? "—").monospacedDigit()
                            if let x = l.retireLe {
                                Text("\(Text(l.libelle).strikethrough())\(Text(" — annulé à \(x.formatted(.dateTime.hour().minute().second()))").foregroundStyle(.secondary))")
                            } else {
                                Text(l.libelle).fontWeight(l.cycle ? .bold : .regular)
                            }
                        }
                        .font(.callout)
                    }
                }
            }

            Text("Étapes réalisées\(r.etapes.isEmpty ? "" : " · \(r.etapes.count)")").font(.title3.bold())
            if r.etapes.isEmpty {
                Text("Aucune étape cochée.").foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(r.etapes.enumerated()), id: \.offset) { _, e in
                        // « faire :: attendu » se lit « faire → attendu » (stepCR) : jamais le séparateur brut.
                        let cr = Etape.challengeReponse(e.texte)
                        Text("\(Text(e.bloc + " — ").foregroundStyle(.secondary))\(Text(Markdown.attribue(cr.challenge)))\(Text(cr.reponse.map { " → " + $0 } ?? "").foregroundStyle(.secondary))").font(.callout)
                    }
                }
            }
            if !r.complications.isEmpty {
                Label("Complications", systemImage: "bolt.fill").font(.title3.bold())
                ForEach(Array(r.complications.enumerated()), id: \.offset) { _, c in
                    Text("\(c.heure.formatted(.dateTime.hour().minute().second())) — \(c.titre)\(c.pendant.map { " (pendant : \($0))" } ?? "")").font(.callout)
                }
            }
            if !r.compteurs.isEmpty { tableau("Compteurs", r.compteurs) }
            if !r.minuteurs.isEmpty { tableau("Minuteurs", r.minuteurs) }
            Text("Document généré par Aides cognitives le \(Date.now.formatted(date: .numeric, time: .shortened)). Aucune donnée patient. Relire et contextualiser avant archivage.")
                .font(.caption).foregroundStyle(.secondary).padding(.top, 8)
        }
        .foregroundStyle(papier ? Color.black : Color.primary)
    }

    private func tableau(_ titre: String, _ lignes: [CompteRendu.Instrument]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titre).font(.title3.bold())
            ForEach(Array(lignes.enumerated()), id: \.offset) { _, l in
                HStack { Text(l.libelle); Spacer(); Text(l.valeur).monospacedDigit() }.font(.callout)
            }
        }
    }
}

/// Le compte rendu en PDF, page A4 : la même vue, rendue en vectoriel et découpée en pages.
@MainActor
enum PDFCompteRendu {
    @MainActor
    static func ecrire(_ r: CompteRendu) -> URL? {
        PDFPapier.ecrire(PageCompteRendu(r: r, papier: true), nom: (r.exercice ? "exercice" : "compte-rendu") + "-" + r.debut.formatted(.iso8601.year().month().day()))
    }
}
