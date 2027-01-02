import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

/// L'étiquette grise « IA » (A1485) : ce qui passe par l'IA de l'utilisateur. Un signe et un mot, jamais une couleur de registre.
struct TagIA: View {
    var body: some View {
        HStack(spacing: 3) { Image(systemName: "sparkles").font(.system(size: 11, weight: .semibold)); Text("IA") }
            .etiquette(fond: Color.Contrat.amb2, encre: Color.Contrat.ink2)
            .fixedSize()
            .accessibilityElement(children: .ignore).accessibilityLabel("passe par votre IA")
    }
}

/// Un mot à dire sur l'écran qui s'ouvre après une feuille (une ligne écartée, des questions qui ne sont pas venues).
@MainActor enum MotSuivant {
    private static var mot: String?
    static func poser(_ m: String) { mot = m }
    static func prendre() -> String? { defer { mot = nil }; return mot }
}

/// Une demande prête à partir, et ce qu'on fait de sa réponse.
/// Portée par le chemin de la navigation (`Hashable`) : lue dans un état à côté, SwiftUI gardait sa première valeur, vide.
struct DemandeEnCours: Hashable {
    let id = UUID()
    static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
    enum Issue { case recue, refus(String), phrase(String) }
    let envoi: DemandeIA
    /// Après « votre consigne, » : ce qui part d'autre.
    let quoi: String
    /// Ce que le serveur ajoute, dit sous la demande dépliée.
    var joint = ""
    /// L'IA n'a rien rendu d'utilisable, et l'app sait faire sans elle : ce qu'elle fait alors.
    var repli: ((String) -> Void)?
    let recevoir: (ReponseIA) -> Issue
}

/// LA DEMANDE (A873, A874, A2203) : chez qui elle part et ce qu'elle contient, dit pendant qu'elle est en route ; la quitter
/// l'arrête. Rien n'est réessayé seul.
struct DemandeIAVue: View {
    @Environment(ServiceIA.self) private var service
    @Environment(Bibliotheque.self) private var bibliotheque
    let demande: DemandeEnCours
    @State private var essai = 0
    @State private var refus: String?
    @State private var depliee = false

    var body: some View {
        let f = service.fournisseur
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let refus {
                    Text("△ " + refus).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.warn)
                        .accessibilityIdentifier("refusIA")
                    Button("Réessayer") { self.refus = nil; essai += 1 }.buttonStyle(.pwaPlein)
                } else {
                    HStack(spacing: 12) {
                        ProgressView().controlSize(.small)
                        Text("Envoi en cours. La réponse peut prendre une minute.").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("Cette demande part chez \(f?.societe ?? "votre fournisseur"), par le serveur de l’application et avec \(service.motsCle)\u{a0}: votre consigne\(consigneEtablissement ? ", celle de votre établissement" : ""), \(demande.quoi). Jamais de donnée de patient.")
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                VStack(alignment: .leading, spacing: 8) {
                    Button { withAnimation(Mouvement.moyen) { depliee.toggle() } } label: {
                        HStack(spacing: 6) {
                            Text("Voir la demande")
                            Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold)).rotationEffect(.degrees(depliee ? 180 : 0)).accessibilityHidden(true)
                        }
                    }
                    .modifier(LienVeille()).accessibilityValue(depliee ? "ouverte" : "repliée")
                    if depliee {
                        if !demande.joint.isEmpty { Text(demande.joint).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2) }
                        Text(demande.envoi.prompt).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink).textSelection(.enabled)
                            .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20).frame(maxWidth: 738, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .navigationTitle("Demander à " + (f?.nom ?? "votre IA"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task(id: essai) { await envoyer() }
    }

    private var consigneEtablissement: Bool { !(service.regle?.consignes[demande.envoi.tache] ?? "").isEmpty }

    private func envoyer() async {
        let r = await service.demander(demande.envoi)
        guard !Task.isCancelled else { return }
        switch r {
        case .success(let x):
            switch demande.recevoir(x) {
            case .recue: if let f = service.relever { Task { _ = await f() } }   // le compte l’a tout de suite : aucun appareil ne le refait
            case .refus(let c): dire(IA.message(c, service.fournisseur))
            case .phrase(let p): dire(p)
            }
        case .failure(let e):
            if e.code == "deja", let f = service.relever { Task { _ = await f() } }
            if e.code != "annule" { dire(IA.message(e.code, service.fournisseur, max: e.max)) }
        }
    }
    private func dire(_ t: String) {
        if let repli = demande.repli { repli(t); return }
        withAnimation(Mouvement.court) { refus = t }
        AccessibilityNotification.Announcement(t).post()
    }
}

/// Une demande dans sa propre feuille (relecture, questions) ; « Annuler » l'arrête.
struct FeuilleDemande: View {
    @Environment(\.dismiss) private var fermer
    let demande: DemandeEnCours
    var body: some View {
        NavigationStack {
            DemandeIAVue(demande: demande)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
        }
    }
}
