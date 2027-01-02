import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

/// Une tâche, partout où elle se lit (`suiviTaskRowHtml`, A851) : le rond la coche, le texte, l'échéance, le crayon. Dans
/// « Suivi », le texte ouvre l'élément et la seconde ligne le nomme ; sur la page de l'élément, il ouvre la tâche.
struct RangeeTache: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Compte.self) private var compte
    let tache: ElementSuivi
    /// Nommer l'élément : dans « Suivi » rangé par urgence, et pour une tâche liée depuis un autre élément.
    var nommer = true
    var ouvrir: (() -> Void)?
    let modifier: () -> Void

    var body: some View {
        let t = tache
        let late = t.enRetard(aujourdhui: Suivi.aujourdhui())
        let titre = bibliotheque.element(t.ent).map { $0.commun.titre.isEmpty ? "Sans titre" : $0.commun.titre } ?? "Élément supprimé"
        let pour = t.lib.map { "pour l’équipe " + bibliotheque.nomBibliotheque($0) } ?? ""
        let sous = [nommer ? titre : "", pour].filter { !$0.isEmpty }.joined(separator: ", ")
        let par = t.fait > 0 && t.lib != nil && !t.par.isEmpty && t.par != "moi" ? " par " + t.par : ""
        let quand = t.fait > 0 ? "Fait le " + SuiviView.jour(t.fait) + par
            : (t.echeance.isEmpty ? "" : (late ? "△ En retard depuis le " : "À faire avant le ") + SuiviView.date(t.echeance))
        let peut = bibliotheque.peutModifier(t.lib)
        HStack(alignment: .center, spacing: 8) {
            Button {
                withAnimation(Mouvement.moyen) { bibliotheque.basculerFait(t.id, par: compte.session?.email ?? "") }
            } label: {
                Image(systemName: t.fait > 0 ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24, weight: .regular))
                    .foregroundStyle(t.fait > 0 ? Color.Contrat.ok : Color.Contrat.ctlLine)
                    .frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(.plain).disabled(!peut)
            .accessibilityLabel(t.fait > 0 ? "Rouvrir" : "Marquer comme fait")
            Button { if let ouvrir { ouvrir() } else if peut { modifier() } } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(bibliotheque.tete(t)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(t.fait > 0 ? Color.Contrat.ink2 : Color.Contrat.ink)
                    if !sous.isEmpty { Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
                    if !quand.isEmpty {
                        Text(quand).font(.ui(Mesure.tBody, late ? .semibold : .regular)).foregroundStyle(late ? Color.Contrat.warn : Color.Contrat.ink2)
                    }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(ouvrir != nil ? !bibliotheque.existe(t.ent) : !peut)
            if peut {
                Button(action: modifier) {
                    Image(systemName: "pencil").font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.ink2)
                        .frame(width: 44, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Modifier la tâche")
            }
        }
        .padding(.vertical, 4)
    }
}

/// LE SUIVI D'UN ÉLÉMENT, au pied de sa page (`suiviBlockHtml`, A613, A943) : ses tâches, celles d'un autre élément qui le
/// visent (A624), les faites repliées, ses notes. Sans rien à suivre, il tient en une ligne : « Suivi », ＋ Note, ＋ Tâche.
/// Jamais pendant une session.
struct BlocSuivi: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dynamicTypeSize) private var corps
    let ent: String
    @State private var neuf: ElementSuivi?
    @State private var aModifier: ElementSuivi?
    @State private var faitesOuvertes = false

    var body: some View {
        let ouvertes = bibliotheque.taches(de: ent), liees = bibliotheque.liees(a: ent)
        let faites = bibliotheque.faites(de: ent), notes = bibliotheque.notes(de: ent)
        VStack(alignment: .leading, spacing: 10) {
            let mise = corps.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
            mise {
                Intertitre("Suivi")
                Button { neuf = .note(ent: ent) } label: { Label("Note", systemImage: "plus") }
                    .accessibilityLabel("Ajouter une note")
                Button { neuf = ElementSuivi(ent: ent, corps: "") } label: { Label("Tâche", systemImage: "plus") }
                    .accessibilityLabel("Ajouter une tâche")
            }
            .buttonStyle(.pwaContour).controlSize(.small)
            if !ouvertes.isEmpty { groupe("Tâches", ouvertes) { x in RangeeTache(tache: x, nommer: false, modifier: { aModifier = x }) } }
            if !liees.isEmpty { groupe("Liées depuis d’autres éléments", liees) { x in RangeeTache(tache: x, modifier: { aModifier = x }) } }
            if !faites.isEmpty {
                VStack(spacing: 0) {
                    Button { withAnimation(Mouvement.moyen) { faitesOuvertes.toggle() } } label: {
                        HStack {
                            Text("Faites · \(faites.count)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                            Spacer(minLength: 8)
                            Text(faitesOuvertes ? "Masquer" : "Afficher").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                        }
                        .padding(.horizontal, Mesure.cardPad).frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(.appui())
                    .accessibilityValue(faitesOuvertes ? "ouvert" : "replié")
                    if faitesOuvertes { rangees(faites) { x in RangeeTache(tache: x, nommer: false, modifier: { aModifier = x }) } }
                }
                .carte()
            }
            if !notes.isEmpty { groupe("Notes", notes) { note($0) } }
        }
        .sheet(item: $neuf) { FeuilleTache(tache: $0, neuve: true).couvreLaFenetre() }
        .sheet(item: $aModifier) { FeuilleTache(tache: $0, neuve: false).couvreLaFenetre() }
    }

    private func groupe<C: View>(_ titre: String, _ L: [ElementSuivi], @ViewBuilder _ rangee: @escaping (ElementSuivi) -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(titre) · \(L.count)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
            VStack(spacing: 0) { rangees(L, rangee) }.carte()
        }
    }

    private func rangees<C: View>(_ L: [ElementSuivi], @ViewBuilder _ rangee: @escaping (ElementSuivi) -> C) -> some View {
        ForEach(Array(L.enumerated()), id: \.element.id) { k, x in
            if k > 0 { FiletRangee() }
            rangee(x).padding(.horizontal, 6)
        }
    }

    /// `suiviNoteHtml` : qui la lit, qui l'a écrite, le texte tel quel, « Modifier ».
    private func note(_ x: ElementSuivi) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: x.lib == nil ? "person" : "person.2").font(.system(size: 13, weight: .medium)).accessibilityHidden(true)
                Text(x.lib.map { "Équipe · " + bibliotheque.nomBibliotheque($0) + (x.auteur.isEmpty ? "" : " · \(x.auteur), \(SuiviView.jour(x.a))") } ?? "Moi · privée")
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if bibliotheque.peutModifier(x.lib) {
                    Button("Modifier") { aModifier = x }.buttonStyle(.plain).foregroundStyle(Color.Contrat.act)
                        .frame(minHeight: 44).contentShape(.rect).accessibilityLabel("Modifier la note")
                }
            }
            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
            Text(x.corps).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Mesure.cardPad - 6).padding(.top, 4).padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
