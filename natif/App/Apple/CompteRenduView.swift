import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Le compte rendu d'une session (support du débriefing) : affiché dans l'app, puis « Enregistrer en PDF » à la demande
/// (A1029) — jamais d'impression d'office. Aucune donnée patient.
struct CompteRenduView: View {
    /// « 3–5 min » ne se coupe pas après le tiret (essai iPhone) : un tiret entre deux chiffres est collé à eux.
    static func insecable(_ t: String) -> String {
        Markdown.insecable(t)
    }

    let session: Session
    let aide: Aide?
    /// Faux à la fin d'une session, dans son propre écran : la rouvrir de là doublerait l'écran de session.
    var rouvrable = true
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @Environment(\.dismiss) private var fermer
    @State private var pdf: URL?
    /// U40 : une écriture du PDF qui échoue le dit, au lieu d'un sablier sans fin.
    @State private var echec = false
    /// Pourquoi « Rouvrir » n'a pas pu (`resumeSession` le dit aussi).
    @State private var refusRouvrir: String?

    var body: some View {
        let r = CompteRendu(session: session, aide: aide, maintenant: .now)
        ScrollView {
            PageCompteRendu(r: r).padding()
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
        }
        // Le fond du contrat à l'écran (le PDF, lui, reste blanc) : il était noir pur en sombre (essai iPhone).
        .background(Color.Contrat.amb)
        .navigationTitle(r.exercice ? "Compte rendu d’exercice" : "Compte rendu")
        #if os(iOS)
        // Le titre au centre, comme le contenu (en grand titre il restait collé au bord gauche sur iPad).
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            // U7 : une session terminée par erreur se rouvre (`resumeSession`), sauf si une autre vit déjà sur l'aide.
            if rouvrable, !session.estVive, bibliotheque.historique.contains(where: { $0.id == session.id }) {
                ToolbarItem(placement: .secondaryAction) {
                    Button("Rouvrir la session", systemImage: "arrow.uturn.backward") {
                        if bibliotheque.aide(session.aideId) == nil {
                            refusRouvrir = "Aide introuvable sur cet appareil."
                        } else if bibliotheque.rouvrir(session.id) {
                            fermer()
                            aig?.reprendreSession = session.aideId
                        } else {
                            refusRouvrir = "Une session est déjà en cours sur cette aide : terminez-la d’abord."
                        }
                    }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                if let pdf {
                    ShareLink(item: pdf) { Label("Enregistrer…", systemImage: "square.and.arrow.up") }
                } else if echec {
                    Label("PDF impossible à écrire", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Color.Contrat.warn)
                } else {
                    ProgressView()
                }
            }
        }
        .task { pdf = PDFCompteRendu.ecrire(r); echec = pdf == nil }
        .alert("Impossible de rouvrir", isPresented: Binding(get: { refusRouvrir != nil }, set: { if !$0 { refusRouvrir = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(refusRouvrir ?? "") }
    }
}

/// La page : cartouche, tête de bilan, chronologie, étapes, complications, compteurs et minuteurs.
struct PageCompteRendu: View {
    let r: CompteRendu
    var papier = false
    @Environment(\.dynamicTypeSize) private var tailleTexte

    var body: some View {
        // Les chiffres clés côte à côte, sauf en très grand texte : l'un sous l'autre (« Adrénalin/e » se coupait).
        let chiffresDispo = tailleTexte.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(r.exercice ? "COMPTE RENDU D’EXERCICE" : "COMPTE RENDU DE SESSION").font(.ui(Mesure.tMeta, .bold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                Text(r.titre).font(.titre(Mesure.tStepL, relativeTo: .largeTitle))
                if !r.valideLe.isEmpty { Text("Validation : \(AideView.moisAnnee(r.valideLe))").font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2) }
            }
            Divider().overlay(Color.Contrat.ink).frame(height: 2)
            if r.exercice { Text("Exercice — répétition sans patient, aucune trace clinique").font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline)) }
            if r.partiel { Text("△ Compte rendu partiel — la session est encore en cours.").font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)) }
            Text("\(r.exercice ? "Exercice" : "Session") « \(r.nom.isEmpty ? "sans nom" : r.nom) »\u{00A0}· début \(r.debut.formatted(date: .numeric, time: .standard))")
                .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
            Text(r.revision.map { "Révision de l’aide lue pendant le soin : \($0.formatted(date: .numeric, time: .shortened))" }
                 ?? "Révision de l’aide lue pendant le soin : non enregistrée")
                .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)

            chiffresDispo {
                VStack(alignment: .leading) {
                    Text(Duree.chrono(r.duree)).temps().font(.mono(Mesure.tVal, .bold, relativeTo: .title))
                    Text("Durée totale").font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                }
                ForEach(Array(r.chiffres.enumerated()), id: \.offset) { _, c in
                    VStack(alignment: .leading) {
                        Text("\(c.valeur)").font(.mono(Mesure.tVal, .bold, relativeTo: .title))
                        Text(c.libelle).font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if !r.chronologie.isEmpty {
                Text("Chronologie des actions").font(.ui(Mesure.tStep, .bold, relativeTo: .title3))
                if tailleTexte.isAccessibilitySize {
                    // Très grand texte : quatre colonnes coupaient « Heu/re », « Éco/ulé », « Actio/n » à la lettre (essai
                    // iPhone). Une ligne par action : l'heure et l'écoulé, puis l'action dessous.
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(r.chronologie.enumerated()), id: \.offset) { _, l in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(l.heure.formatted(.dateTime.hour().minute().second()))\u{00A0}· \(Duree.signee(l.ecoule))")
                                    .monospacedDigit().font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                                if let x = l.retireLe {
                                    Text("\(Text(l.libelle).strikethrough())\(Text(" — annulé à \(x.formatted(.dateTime.hour().minute().second()))").foregroundStyle(Color.Contrat.ink2))")
                                } else {
                                    Text(l.libelle).fontWeight(l.cycle ? .bold : .regular)
                                }
                            }
                            .font(.ui(Mesure.tItem, .medium, relativeTo: .callout))
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                } else {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                    GridRow {
                        Text("Heure").bold(); Text("Écoulé").bold(); Text("Écart").bold(); Text("Action").bold()
                    }
                    .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption))
                    ForEach(Array(r.chronologie.enumerated()), id: \.offset) { _, l in
                        GridRow {
                            Text(l.heure.formatted(.dateTime.hour().minute().second())).monospacedDigit()
                            Text(Duree.signee(l.ecoule)).monospacedDigit()
                            Text(l.ecart.map { "+" + Duree.chrono($0) } ?? "—").monospacedDigit()
                            if let x = l.retireLe {
                                Text("\(Text(l.libelle).strikethrough())\(Text(" — annulé à \(x.formatted(.dateTime.hour().minute().second()))").foregroundStyle(Color.Contrat.ink2))")
                            } else {
                                Text(l.libelle).fontWeight(l.cycle ? .bold : .regular)
                            }
                        }
                        .font(.ui(Mesure.tItem, .medium, relativeTo: .callout))
                    }
                }
                }
            }

            Text("Étapes réalisées\(r.etapes.isEmpty ? "" : "\u{00A0}· \(r.etapes.count)")").font(.ui(Mesure.tStep, .bold, relativeTo: .title3))
            if r.etapes.isEmpty {
                Text("Aucune étape cochée.").foregroundStyle(Color.Contrat.ink2)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(r.etapes.enumerated()), id: \.offset) { _, e in
                        // « faire :: attendu » se lit « faire → attendu » (stepCR) : jamais le séparateur brut.
                        // Le préfixe v3 (« ⚠ », « △ ») devient le mot du registre : pas d'emoji de couleur, comme la PWA.
                        let niv = Etape.niveau(e.texte)
                        let cr = Etape.challengeReponse(Etape.sansPrefixe(e.texte))
                        let mot = niv == .critique ? "Critique\u{00A0}· " : (niv == .vigilance ? "Vigilance\u{00A0}· " : "")
                        Text("\(Text(e.bloc + " — ").foregroundStyle(Color.Contrat.ink2))\(Text(mot).fontWeight(.heavy).foregroundStyle(papier ? Color.black : niv.teinte))\(Text(Markdown.attribue(CompteRenduView.insecable(cr.challenge))))\(Text(cr.reponse.map { " → " + CompteRenduView.insecable($0) } ?? "").foregroundStyle(Color.Contrat.ink2))").font(.ui(Mesure.tItem, .medium, relativeTo: .callout))
                    }
                }
            }
            if !r.complications.isEmpty {
                Label("Complications", systemImage: "bolt.fill").font(.ui(Mesure.tStep, .bold, relativeTo: .title3))
                ForEach(Array(r.complications.enumerated()), id: \.offset) { _, c in
                    Text("\(c.heure.formatted(.dateTime.hour().minute().second())) — \(c.titre)\(c.pendant.map { " (pendant : \($0))" } ?? "")").font(.ui(Mesure.tItem, .medium, relativeTo: .callout))
                }
            }
            if !r.compteurs.isEmpty { tableau("Compteurs", r.compteurs) }
            if !r.minuteurs.isEmpty { tableau("Minuteurs", r.minuteurs) }
            Text("Document généré par Aides cognitives le \(Date.now.formatted(date: .numeric, time: .shortened)). Aucune donnée patient. Relire et contextualiser avant archivage.")
                .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2).padding(.top, 8)
        }
        .foregroundStyle(papier ? Color.black : Color.Contrat.ink)
    }

    private func tableau(_ titre: String, _ lignes: [CompteRendu.Instrument]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titre).font(.ui(Mesure.tStep, .bold, relativeTo: .title3))
            ForEach(Array(lignes.enumerated()), id: \.offset) { _, l in
                HStack { Text(l.libelle); Spacer(); Text(l.valeur).monospacedDigit() }.font(.ui(Mesure.tItem, .medium, relativeTo: .callout))
            }
        }
    }
}

/// Le compte rendu en PDF, page A4 : la même vue, rendue en vectoriel et découpée en pages.
@MainActor
enum PDFCompteRendu {
    @MainActor
    static func ecrire(_ r: CompteRendu) -> URL? {
        PDFPapier.ecrire(PageCompteRendu(r: r, papier: true), nom: (r.exercice ? "exercice" : "compte-rendu") + "-" + Echange.jour(r.debut),
                         tete: (r.exercice ? "Exercice" : "Session") + "\u{00A0}: " + r.titre,
                         detail: ["début " + r.debut.formatted(date: .numeric, time: .shortened), r.valideLe.isEmpty ? "" : "validation " + AideView.moisAnnee(r.valideLe)]
                             .filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
    }
}
