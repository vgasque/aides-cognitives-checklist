import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// La colonne de gauche du mode crise large (`#railTk`, « Parcours ») : le plan en arbre de la Liste, ICI peint ;
/// toucher un bloc ouvre son aperçu, sans rien cocher ni déplacer le parcours (A1207).
struct ColonneParcours: View {
    let aide: Aide
    let session: Session
    let toucher: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Parcours").font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                Spacer()
                Text("\(aide.blocs.filter { Plan(aide).numero($0.id) != nil }.count)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
            }
            .padding(.horizontal, 18).padding(.vertical, 10)
            ListeAide(aide: aide, plan: Plan(aide), session: session, toucher: toucher)
        }
        .background(Color.Contrat.amb)
        .overlay(alignment: .trailing) { Rectangle().fill(Color.Contrat.line).frame(width: 1) }
    }
}

/// La colonne de droite (`.rt-dock`, Conduite compacte, A1204) : le cycle, un geste par carte, le journal, les autres
/// minuteurs, « ＋ Minuteur », « ＋ Compteur » et les jalons — la même Conduite que le plein écran du téléphone.
struct ColonneConduite: View {
    let aide: Aide
    let session: Session

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Conduite").font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink).padding(.horizontal, 4)
                    if let cy = Conduite.cycle(aide) {
                        CarteCycle(aide: aide, session: session, minuteur: cy, maintenant: ctx.date)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 10)], spacing: 10) {
                        ForEach(aide.compteurs) { c in
                            RangeeGeste(aide: aide, session: session, compteur: c, maintenant: ctx.date)
                        }
                    }
                    JournalConduite(aide: aide, session: session)
                    ConduiteSuite(aide: aide, session: session)
                }
                .padding(14)
            }
        }
        .background(Color.Contrat.amb)
        .overlay(alignment: .leading) { Rectangle().fill(Color.Contrat.line).frame(width: 1) }
    }
}
