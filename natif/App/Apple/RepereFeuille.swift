import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// UN REPÈRE DU JOURNAL (A2039, J118 de la PWA) : son nom et son heure, dans la même feuille courte. Le cas réel est un geste
/// noté en retard : reculer d'une, deux ou cinq minutes tient en un toucher, l'heure exacte se choisit au-dessous. L'heure
/// d'origine reste écrite et l'on peut y revenir ; une heure pas encore passée se refuse. Corriger ne bouge aucun minuteur.
struct RepereFeuille: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let aide: Aide
    let repere: Evenement
    @State private var nom: String
    @State private var heure: Date

    init(aide: Aide, repere: Evenement) {
        self.aide = aide
        self.repere = repere
        _nom = State(initialValue: repere.libelle ?? "")
        _heure = State(initialValue: repere.t)
    }

    private var future: Bool { heure > .now }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Heure") {
                        Text(Quai.heure(heure)).font(.ui(Mesure.tVal, .bold)).monospacedDigit().foregroundStyle(Color.Contrat.ink)
                            .contentTransition(.numericText())
                    }
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { reculs }
                        VStack(spacing: 8) { reculs }
                    }
                    .listRowSeparator(.hidden, edges: .top)
                    DatePicker("Heure exacte", selection: choix, displayedComponents: .hourAndMinute)
                } header: {
                    Text("Noté en retard\u{00A0}?")
                } footer: {
                    if future {
                        Text("△ Cette heure n’est pas encore passée.").foregroundStyle(Color.Contrat.warn)
                    }
                }
                if let o = repere.tOrigine ?? (heure == repere.t ? nil : repere.t), o != heure {
                    Section {
                        Button("Revenir à \(Quai.heure(o))", systemImage: "arrow.uturn.backward") { withAnimation(Mouvement.moyen) { heure = o } }
                    } footer: { Text("L’heure notée au départ est gardée.") }
                }
                Section("Nom") {
                    TextField(CompteRendu.libelle(repere, aide: aide) ?? "Heure notée", text: $nom)
                        .accessibilityLabel("Nom")
                }
            }
            .formStyle(.grouped)
            // Jamais un temps ni une alarme cachés par une feuille ouverte en session (A2038).
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let a = bibliotheque.aideEnSession(aide.id), let s = bibliotheque.session(pour: a) { BandeTemps(aide: a, session: s) }
            }
            .navigationTitle("Heure notée")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) { Button("Enregistrer") { enregistrer() }.disabled(future) }
            }
        }
        // Assez haute pour montrer l'heure ET le nom dès l'ouverture (essai du 30/12, iPhone).
        .presentationDetents([.height(620), .large])
    }

    @ViewBuilder private var reculs: some View {
        ForEach([1, 2, 5], id: \.self) { n in
            Button {
                withAnimation(Mouvement.moyen) { heure = heure.addingTimeInterval(Double(-60 * n)) }
            } label: { Text("−\(n)\u{00A0}min").frame(maxWidth: .infinity) }
            .buttonStyle(.pwaTrait)
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Reculer de \(n) minute\(n > 1 ? "s" : "")")
        }
    }

    /// Le sélecteur ne connaît qu'une heure et une minute : le jour le plus proche de l'heure notée s'en déduit (minuit, A661).
    private var choix: Binding<Date> {
        Binding(get: { heure }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            heure = Session.heureProche(heure, heure: c.hour ?? 0, minute: c.minute ?? 0)
        })
    }

    private func enregistrer() {
        bibliotheque.modifier(aide) { s in
            if heure == repere.tOrigine { s.retablirHeure(repere.id, maintenant: .now) }
            else { s.corrigerHeure(repere.id, a: heure, maintenant: .now) }
            if nom != (repere.libelle ?? "") { s.renommer(repere.id, nom) }
        }
        fermer()
    }
}

/// Le minuteur ou le compteur ajouté pendant la session qu'on est en train de nommer.
@MainActor @Observable
final class Nommage {
    struct Cible: Equatable { let id: String; let actuel: String }
    var cible: Cible?
    /// Demandé depuis une feuille de choix : elle part d'abord.
    func demander(_ id: String, _ actuel: String) { apresLaFeuille { self.cible = Cible(id: id, actuel: actuel) } }
}

/// « Nommer… » un minuteur ou un compteur ajouté pendant la session. L'alerte est portée par l'ÉCRAN, jamais par la tuile :
/// la Conduite se redessine deux fois par seconde, et l'alerte se refermait toute seule (iPhone, 31/12).
struct NommerInstruments: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    @State private var nommage = Nommage()
    @State private var nom = ""

    func body(content: Content) -> some View {
        content
            .environment(nommage)
            .onChange(of: nommage.cible) { _, c in if let c { nom = c.actuel } }
            .alert("Nommer pour cette session",
                   isPresented: Binding(get: { nommage.cible != nil }, set: { if !$0 { nommage.cible = nil } }),
                   presenting: nommage.cible) { c in
                TextField("Nom", text: $nom)
                Button("Enregistrer") { bibliotheque.modifier(aide) { $0.nommerAdHoc(c.id, nom, t: .now) } }
                Button("Annuler", role: .cancel) {}
            }
    }
}
