import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// La colonne de gauche du mode crise large (`#railTk`, « Parcours ») : le plan en arbre de la Liste, ICI peint ;
/// toucher un bloc ouvre son aperçu, sans rien cocher ni déplacer le parcours (A1207).
struct ColonneParcours: View {
    let aide: Aide
    /// nil avant la session (l'entrée d'une aide en trois colonnes) : le plan seul, « Aperçu — se déroule après le démarrage ».
    let session: Session?
    let toucher: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Parcours").font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
                Spacer()
                // En session, les étapes faites sur celles du parcours ; avant, le nombre de blocs.
                if let session {
                    let e = session.etapesFaites(aide)
                    Text("\(e.faites)/\(e.total)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                        .accessibilityLabel("\(e.faites) étapes faites sur \(e.total)")
                } else {
                    Text("\(aide.blocs.filter { Plan(aide).numero($0.id) != nil }.count)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                }
            }
            // La tête à la hauteur de celle de la Conduite (44 pt, 14 pt du haut) : les deux colonnes commencent à la même
            // ligne (essai iPad).
            .frame(minHeight: 44)
            .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, session == nil ? 0 : 4)
            if session == nil {
                Text("Aperçu — se déroule après le démarrage").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .padding(.horizontal, 18).padding(.bottom, 8)
            }
            ListeAide(aide: aide, plan: Plan(aide), session: session, toucher: toucher, compacte: true)
        }
        .background(Color.Contrat.amb)
        // Une colonne étroite n'a pas la largeur du très grand texte (essai iPad : « RAC/S », « Reconna/issance ») :
        // on la borne comme la Conduite du téléphone. Le bloc du milieu, lui, suit la taille choisie.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// La colonne de droite : la même Conduite que le panneau du téléphone, toujours dépliée — le cycle, un geste par carte, le
/// journal, les minuteurs et les jalons.
struct ColonneConduite: View {
    let aide: Aide
    let session: Session
    /// La porte des vues « Cartes · Frise » et de « Lecture seule ».
    let pleinEcran: () -> Void

    var body: some View {
        TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
            DefileurConduite {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Text("Conduite").font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
                        Spacer(minLength: 0)
                        Button(action: pleinEcran) {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 14, weight: .semibold))
                                Text("Plein écran").font(.ui(Mesure.tBody, .semibold)).lineLimit(1)
                            }
                            .foregroundStyle(Color.Contrat.act)
                            .padding(.horizontal, 16).frame(minHeight: 44)
                            .background(Color.Contrat.work, in: .capsule)
                            .contentShape(.capsule)
                        }
                        .buttonStyle(.appui(0.96))
                    }
                    .padding(.leading, 4)
                    CarteCycle(aide: aide, session: session, maintenant: ctx.date)
                    ConduiteGestes(aide: aide, session: session, t: ctx.date)
                }
                .padding(14)
            }
        }
        .background(Color.Contrat.amb)
        // Une colonne étroite n'a pas la largeur du très grand texte (essai iPad : « RAC/S ») : bornée comme la Conduite du
        // téléphone. Le bloc du milieu, lui, suit la taille choisie.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
