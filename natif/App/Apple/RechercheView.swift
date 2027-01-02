import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesMoteur

/// LA RECHERCHE (A934, A2040) : l'onglet rond du système. Elle cherche PARTOUT ; ouverte depuis une bibliothèque, elle en
/// montre d'abord les réponses, et le dit par une puce qui se retire. Champ vide : les récents.
struct RechercheView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @State private var requete = ""
    @State private var ouverte = false

    var body: some View {
        let cherche = !requete.trimmingCharacters(in: .whitespaces).isEmpty
        let cx = aig?.contexteRecherche
        NavigationStack {
            List {
                if let cx {
                    Button { aig?.contexteRecherche = nil } label: {
                        HStack(spacing: 6) {
                            Text("D’abord dans \(bibliotheque.nomBibliotheque(cx.isEmpty ? nil : cx))")
                            Image(systemName: "xmark").font(.system(size: 11, weight: .bold))
                        }
                        .modifier(Puce(on: true))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Ne plus chercher d’abord dans \(bibliotheque.nomBibliotheque(cx.isEmpty ? nil : cx))")
                    .rangeeNue()
                }
                if cherche {
                    ResultatsRecherche(requete: requete, contexte: cx)
                } else {
                    let recents = bibliotheque.catalogue.recents(8)
                    if !recents.isEmpty {
                        Section {
                            ForEach(recents) { e in
                                NavigationLink(value: e.id) { RangeeElement(element: e, montrerBibliotheque: true) }
                                    .actionsElement([e.id])
                            }
                        } header: { Intertitre("Récents").teteDeListe() }
                        .rangeePWA()
                    }
                }
            }
            .listeDeLieu()
            .navigationTitle("Rechercher")
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
        }
        .colonneDeLieu()
        .searchable(text: $requete, isPresented: $ouverte, prompt: "Aides et protocoles")
        #if os(iOS)
        .textInputAutocapitalization(.never)
        #endif
        .autocorrectionDisabled()
        // ⌘F, « Rechercher » d'un menu, un lien : le champ au clavier, une fois l'onglet à l'écran (un focus posé sur une vue
        // pas encore montrée est perdu).
        .task(id: aig?.chercher ?? 0) {
            guard let aig, aig.chercher > aig.chercherPris else { return }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            ouverte = true
            aig.chercherPris = aig.chercher
        }
    }
}

/// Les réponses, en sections d'une liste : le contexte en tête, puis ailleurs ; l'extrait sous le nom.
struct ResultatsRecherche: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.choixCote) private var cote
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    let requete: String
    /// La bibliothèque montrée d'abord ("" = Perso) ; nil : tout d'un seul tenant.
    let contexte: String?

    var body: some View {
        let cat = bibliotheque.catalogue
        let directs = cat.liste(Filtre(), requete: requete)
        let correction = directs.isEmpty ? cat.correction(requete) : nil
        let res = correction.map { cat.liste(Filtre(), requete: $0) } ?? directs
        let code = Partage.codeCherche(requete)
        // Un code de session tapé ou collé (A2241, comme la PWA) : la ligne s'ajoute aux résultats, elle ne les remplace pas.
        if let code {
            Section {
                Button { aig?.rejoindre = code } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "person.2").font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.Contrat.act)
                            .frame(width: 28).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Rejoindre \(Partage.codeAffiche(code))").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.act)
                            Text("Code de session reconnu. Vous allez suivre la session d’un collègue.")
                                .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .rangeePWA()
        }
        if let correction, !res.isEmpty {
            Text("Rien pour « \(requete) ». Voici « \(correction) ».")
                .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).rangeeNue()
        }
        if res.isEmpty && code != nil {
            EmptyView()
        } else if res.isEmpty {
            CarteVide(titre: "Aucune aide ni protocole à ce nom.").rangeeNue()
        } else if let contexte {
            let nom = bibliotheque.nomBibliotheque(contexte.isEmpty ? nil : contexte)
            let ici = res.filter { ($0.element.commun.bibliotheque ?? "") == contexte }
            let ailleurs = res.filter { ($0.element.commun.bibliotheque ?? "") != contexte }
            if ici.isEmpty {
                Text("Rien dans \(nom), mais ailleurs, oui.").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).rangeeNue()
            } else {
                Section { rangees(ici) } header: { Intertitre("Dans \(nom)\u{00A0}· \(ici.count)").teteDeListe() }.rangeePWA()
            }
            if !ailleurs.isEmpty {
                Section { rangees(ailleurs) } header: { Intertitre("Ailleurs\u{00A0}· \(ailleurs.count)").teteDeListe() }.rangeePWA()
            }
        } else {
            Section { rangees(res) } header: {
                Text("\(res.count) résultat\(res.count > 1 ? "s" : "")").font(.ui(Mesure.tBody, .regular))
                    .foregroundStyle(Color.Contrat.ink2).textCase(nil)
            }
            .rangeePWA()
        }
    }

    // UNE vue par résultat, le choix entre les deux formes fait AVANT la boucle : un `if` dans la boucle obligeait la liste à
    // fabriquer toutes les rangées pour les compter, extrait compris (507 résultats : 0,4 à 0,6 s à la première lettre, A2146).
    @ViewBuilder private func rangees(_ L: [Resultat]) -> some View {
        if let cote {
            ForEach(L) { r in
                Button { cote.ouvrir(r.id) } label: { RangeeResultat(resultat: r).contentShape(.rect) }.buttonStyle(.plain)
                    .actionsElement([r.id]).glissable(r.id)
            }
        } else {
            ForEach(L) { r in
                NavigationLink(value: r.id) { RangeeResultat(resultat: r) }
                    .actionsElement([r.id]).glissable(r.id)
            }
        }
    }
}

/// L'extrait se calcule ici, dans le corps : seulement pour une rangée qui s'affiche.
private struct RangeeResultat: View {
    let resultat: Resultat
    var body: some View { RangeeElement(element: resultat.element, extrait: resultat.extrait, montrerBibliotheque: true) }
}
