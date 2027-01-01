import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

/// « SUIVI » (A985, A986, redessiné en A2047) — « À faire », rangé par urgence (A851) : ce qui a dépassé sa date en tête
/// (tâches en retard et éléments à revalider), puis D'abord, Ensuite, Plus tard replié, Fait replié. Le texte d'une rangée
/// ouvre son élément (c'est là qu'on fait le travail) ; le rond la coche ; le crayon la modifie ; glisser la supprime.
/// « Veille » et « Apprendre » viendront avec le lot 10.
struct SuiviView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Compte.self) private var compte
    @State private var chemin: [String] = []
    @State private var aModifier: ElementSuivi?
    @State private var nouvelle: ElementSuivi?
    @State private var surQuoi = false
    @State private var aSupprimer: ElementSuivi?
    /// L'élément choisi pour une tâche neuve : sa feuille s'ouvre quand celle du choix est partie.
    @State private var choisi: String?
    @State private var plusTard = false
    @State private var faites = false

    var body: some View {
        NavigationStack(path: $chemin) {
            let r = bibliotheque.aFaire
            let rev = bibliotheque.aRevalider
            let ouvertes = r.enRetard.count + r.parPrio.values.reduce(0) { $0 + $1.count }
            List {
                if ouvertes == 0 && rev.isEmpty {
                    CarteVide(titre: "Rien à faire", phrase: "Une tâche s’ajoute ici, ou depuis une aide ou un protocole.") {
                        Button("Ajouter une tâche") { surQuoi = true }.buttonStyle(.pwaContour).controlSize(.small).padding(.top, 8)
                            .disabled(bibliotheque.catalogue.elements.isEmpty)
                    }
                    .rangeeNue()
                }
                if !r.enRetard.isEmpty || !rev.isEmpty {
                    Section {
                        ForEach(r.enRetard) { rangee($0) }
                        ForEach(rev) { rangeeRevalider($0) }
                    } header: { tete("△ En retard ou échu", r.enRetard.count + rev.count) }
                }
                ForEach([1, 2], id: \.self) { p in
                    let g = r.parPrio[p] ?? []
                    if !g.isEmpty {
                        Section { ForEach(g) { rangee($0) } } header: { tete(ElementSuivi.prios[p] ?? "", g.count) }
                    }
                }
                if let g = r.parPrio[3], !g.isEmpty {
                    Section { if plusTard { ForEach(g) { rangee($0) } } } header: { repli("Plus tard", g.count, $plusTard) }
                }
                if !r.faites.isEmpty {
                    Section { if faites { ForEach(r.faites.prefix(200)) { rangee($0) } } } header: { repli("Fait", r.faites.count, $faites) }
                }
            }
            .listeDeLieu()
            .hautDeLieu()
            .titreDeLieu("Suivi")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Ajouter une tâche", systemImage: "plus") { surQuoi = true }.disabled(bibliotheque.catalogue.elements.isEmpty)
                }
            }
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            .sheet(item: $aModifier) { t in FeuilleTache(tache: t, neuve: false).couvreLaFenetre() }
            .sheet(item: $nouvelle) { t in FeuilleTache(tache: t, neuve: true).couvreLaFenetre() }
        }
        .colonneDeLieu()
        .modifier(SuppressionTache(tache: $aSupprimer))
        .sheet(isPresented: $surQuoi, onDismiss: {
            if let c = choisi { choisi = nil; nouvelle = ElementSuivi(ent: c, corps: "") }
        }) {
            NavigationStack {
                ChoixElement(titre: "Sur quel élément ?") { choisi = $0; surQuoi = false }
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { surQuoi = false } } }
            }
            .couvreLaFenetre()
        }
    }

    private func tete(_ titre: String, _ n: Int) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Intertitre(titre)
            Text("\(n)").font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
        }
        .teteDeListe().accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }

    /// Un repli : l'intertitre EST le bouton, « Afficher / Masquer » à droite.
    private func repli(_ titre: String, _ n: Int, _ ouvert: Binding<Bool>) -> some View {
        Button { withAnimation(Mouvement.moyen) { ouvert.wrappedValue.toggle() } } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(titre).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
                Text("\(n)").font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                Spacer(minLength: 8)
                Text(ouvert.wrappedValue ? "Masquer" : "Afficher").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
            }
            .padding(.horizontal, 4).frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain).teteDeListe()
        .accessibilityValue(ouvert.wrappedValue ? "ouvert" : "replié")
    }

    /// `suiviTaskRowHtml` (A851) : le rond, le texte qui ouvre l'élément, l'élément et à qui elle est, l'échéance, le crayon.
    private func rangee(_ t: ElementSuivi) -> some View {
        let late = t.enRetard(aujourdhui: Suivi.aujourdhui())
        let titre = bibliotheque.element(t.ent).map { $0.commun.titre.isEmpty ? "Sans titre" : $0.commun.titre } ?? "Élément supprimé"
        let pour = t.lib.map { ", pour l’équipe " + bibliotheque.nomBibliotheque($0) } ?? ""
        let quand = t.fait > 0 ? "Fait le " + Self.jour(t.fait)
            : (t.echeance.isEmpty ? "" : (late ? "△ En retard depuis le " : "À faire avant le ") + Self.date(t.echeance))
        let peut = bibliotheque.peutModifier(t.lib)
        return HStack(alignment: .center, spacing: 8) {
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
            Button { chemin.append(t.ent) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(bibliotheque.tete(t)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(t.fait > 0 ? Color.Contrat.ink2 : Color.Contrat.ink)
                    Text(titre + pour).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    if !quand.isEmpty {
                        Text(quand).font(.ui(Mesure.tBody, late ? .semibold : .regular)).foregroundStyle(late ? Color.Contrat.warn : Color.Contrat.ink2)
                    }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(!bibliotheque.existe(t.ent))
            if peut {
                Button { aModifier = t } label: {
                    Image(systemName: "pencil").font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.ink2)
                        .frame(width: 44, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Modifier la tâche")
            }
        }
        .padding(.vertical, 4)
        .listRowInsets(EdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6))
        .rangeePWA()
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if peut { Button("Supprimer la tâche", systemImage: "trash") { aSupprimer = t }.tint(Color.Contrat.crit) }   // sans rôle : la rangée reste jusqu’à la réponse
        }
        .contextMenu {
            if peut { Button("Supprimer la tâche", systemImage: "trash", role: .destructive) { aSupprimer = t }.tint(Color.Contrat.crit) }
        }
    }

    /// `suiviDueRowHtml` : un élément validé dont la revérification est échue.
    private func rangeeRevalider(_ e: Element) -> some View {
        let c = e.commun
        let aide: Bool = { if case .aide = e { return true }; return false }()
        return NavigationLink(value: e.id) {
            VStack(alignment: .leading, spacing: 2) {
                Text(c.titre.isEmpty ? "Sans titre" : c.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text("△ À revalider, \(aide ? "validée" : "validé") \(c.valideLe.count >= 10 ? "le " + Self.date(c.valideLe) : "en " + AideView.moisAnnee(c.valideLe))")
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.warn)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44, alignment: .leading)
        }
        .rangeePWA()
    }

    /// « 3 janvier », l'année seulement quand ce n'est pas celle-ci.
    static func date(_ s: String) -> String {
        let p = s.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, let d = Calendar.current.gregorien.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) else { return s }
        return jourEnMots(d)
    }
    static func jour(_ ms: Double) -> String { jourEnMots(Date(timeIntervalSince1970: ms / 1000)) }
    private static func jourEnMots(_ d: Date) -> String {
        let f = Date.FormatStyle(locale: Locale(identifier: "fr_FR")).day().month(.wide)
        return d.formatted(Calendar.current.isDate(d, equalTo: .now, toGranularity: .year) ? f : f.year())
    }
}

/// Choisir une aide ou un protocole parmi tous, avec une recherche (A624) : l'élément d'une tâche, ou celui qu'elle vise.
struct ChoixElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let titre: String
    var sauf: String? = nil
    let choisir: (String) -> Void
    @State private var requete = ""

    var body: some View {
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let tous = bibliotheque.catalogue.elements.filter { $0.commun.supprimeLe == nil && $0.id != sauf && (q.isEmpty || Texte.replie($0.commun.titre).contains(q)) }
            .sorted { Texte.compare($0.commun.titre, $1.commun.titre) == .orderedAscending }
        let aides = tous.filter { if case .aide = $0 { true } else { false } }
        let protocoles = tous.filter { if case .protocole = $0 { true } else { false } }
        List {
            if tous.isEmpty { CarteVide(titre: q.isEmpty ? "Aucun élément" : "Aucun titre ne contient « \(requete) »") { EmptyView() }.rangeeNue() }
            if !aides.isEmpty { Section("Aides") { ForEach(aides) { rangee($0) } } }
            if !protocoles.isEmpty { Section("Protocoles") { ForEach(protocoles) { rangee($0) } } }
        }
        .listePWA()
        .searchable(text: $requete, prompt: "Chercher un titre")
        .navigationTitle(titre)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func rangee(_ e: Element) -> some View {
        Button { choisir(e.id) } label: {
            RangeeElement(element: e, montrerBibliotheque: !bibliotheque.envoi.partagees.isEmpty).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .rangeePWA()
    }
}

/// « Supprimer la tâche « … » ? » : la question de la PWA, qui dit si l'équipe la perd aussi. Rien ne la rend ensuite.
private struct SuppressionTache: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Binding var tache: ElementSuivi?
    var apres: () -> Void = {}

    func body(content: Content) -> some View {
        content.alert(titre, isPresented: Binding(get: { tache != nil }, set: { if !$0 { tache = nil } }), presenting: tache) { t in
            Button("Supprimer", role: .destructive) { bibliotheque.supprimerSuivi(t.id); apres() }
            Button("Annuler", role: .cancel) {}
        } message: { t in
            Text("La tâche disparaît" + (t.lib == nil ? "." : " pour toute l’équipe."))
        }
    }
    private var titre: String {
        let l = (tache?.corps.split(separator: "\n").first.map(String.init) ?? "").prefix(60).trimmingCharacters(in: .whitespaces)
        return "Supprimer la tâche" + (l.isEmpty ? "" : " «\u{00A0}\(l)\u{00A0}»") + "\u{00A0}?"
    }
}

/// La feuille d'une tâche (`#suiviEdModal`) : son type, son texte, sa priorité, son échéance. Neuve ou modifiée.
struct FeuilleTache: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @State var tache: ElementSuivi
    let neuve: Bool
    @State private var avecEcheance = false
    @State private var echeance = Date.now
    /// A1545 : la tâche telle qu'à l'ouverture (neuve, ou enregistrée), et l'heure d'une tâche commencée reprise.
    @State private var base: ElementSuivi?
    @State private var reprise: Double?
    @State private var choixCible = false
    @State private var aSupprimer: ElementSuivi?

    /// L'endroit de la tâche commencée : l'élément modifié, ou la tâche neuve de son aide.
    private var cle: String { neuve ? "s:\(tache.ent).task" : "s:" + tache.id }

    private var brouillon: ElementSuivi {
        var t = tache; t.echeance = avecEcheance ? Suivi.aujourdhui(echeance) : ""; return t
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                if let reprise, let base {
                    Section {
                        HStack {
                            Text("Tâche commencée à " + Date(timeIntervalSince1970: reprise / 1000).formatted(date: .omitted, time: .shortened))
                                .foregroundStyle(Color.Contrat.ink2)
                            Spacer()
                            Button(neuve ? "Repartir de zéro" : "Revenir au texte enregistré") {
                                bibliotheque.oterEbauche(cle); self.reprise = nil; tache = base; poserEcheance(base.echeance)
                            }
                        }
                        .font(.ui(Mesure.tMeta, .medium))
                    }
                }
                Section {
                    Picker("Quoi", selection: $tache.type) {
                        ForEach(ElementSuivi.TypeTache.allCases, id: \.self) { Text($0.mot).tag($0) }
                    }
                    if tache.type == .fusion || tache.type == .confronter {
                        Button { choixCible = true } label: {
                            HStack {
                                Text(tache.type == .fusion ? "Avec" : "À").foregroundStyle(Color.Contrat.ink)
                                Spacer(minLength: 8)
                                Text(bibliotheque.element(tache.ref)?.commun.titre ?? "choisir").foregroundStyle(tache.ref.isEmpty ? Color.Contrat.act : Color.Contrat.ink2)
                                    .multilineTextAlignment(.trailing)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                    if tache.type == .confronter, tache.ref.isEmpty {
                        TextField("Ou une recommandation (« RFE SFAR 2025 »)", text: $tache.refTexte)
                    }
                    TextField("Ce qu’il faut faire", text: $tache.corps, axis: .vertical).lineLimit(2...6)
                    LongueurMax(texte: tache.corps, max: 2000)
                } header: {
                    Text("Sur « \(bibliotheque.element(tache.ent)?.commun.titre ?? "Sans titre") »").textCase(nil)
                }
                Section("Priorité") {
                    Picker("Priorité", selection: $tache.prio) {
                        ForEach([1, 2, 3], id: \.self) { Text(ElementSuivi.prios[$0] ?? "").tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Toggle("Échéance", isOn: $avecEcheance)
                    if avecEcheance { DatePicker("Avant le", selection: $echeance, displayedComponents: .date) }
                }
                // Pour qui (A613) : l'équipe seulement si l'élément est dans une bibliothèque partagée où l'on écrit.
                if let equipe = tache.lib ?? bibliotheque.equipe(de: tache.ent) {
                    Section {
                        Picker("Pour", selection: $tache.lib) {
                            Text("Moi").tag(String?.none)
                            Text("L’équipe").tag(String?.some(equipe))
                        }
                        .pickerStyle(.segmented)
                    } header: { Text("Pour") } footer: {
                        Text(tache.lib == nil ? "Privée : visible par vous seulement. N’inscrivez aucune information sur un patient."
                             : "Visible des membres de « \(bibliotheque.nomBibliotheque(equipe)) », modifiable par ses éditeurs. N’inscrivez aucune information sur un patient.")
                    }
                } else {
                    Section { EmptyView() } footer: { Text("Privée : visible par vous seulement. N’inscrivez aucune information sur un patient.") }
                }
                if !neuve {
                    Section {
                        Button("Supprimer la tâche", role: .destructive) { aSupprimer = base ?? tache }
                    }
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .font(.ui(Mesure.tItem, .regular))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(neuve ? "Nouvelle tâche" : "La tâche")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationDestination(isPresented: $choixCible) {
                ChoixElement(titre: tache.type == .fusion ? "Fusionner avec" : "Confronter à", sauf: tache.ent) {
                    tache.ref = $0; tache.refTexte = ""; choixCible = false
                }
            }
            .toolbar {
                // « Annuler » est le seul geste qui jette (A1545) ; tirer la feuille vers le bas garde la tâche commencée.
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { bibliotheque.oterEbauche(cle); fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(neuve ? "Ajouter" : "Enregistrer") {
                        var t = tache
                        t.corps = String(t.corps.prefix(2000)).trimmingCharacters(in: .whitespacesAndNewlines)
                        t.refTexte = String(t.refTexte.prefix(200))
                        t.echeance = avecEcheance ? Suivi.aujourdhui(echeance) : ""
                        if t.type != .fusion && t.type != .confronter { t.ref = ""; t.refTexte = "" }
                        if neuve { bibliotheque.ajouterTache(t) } else { bibliotheque.modifierTache(t) }
                        bibliotheque.oterEbauche(cle)
                        fermer()
                    }
                    .disabled(tache.type == .fusion && tache.ref.isEmpty && tache.refTexte.isEmpty || tache.type == .autre && tache.corps.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard base == nil else { return }
                base = tache
                // De l'ébauche, les seuls champs du formulaire : le reste (fait, auteur, date) reste celui de la tâche
                // actuelle, qu'un autre appareil a pu cocher ou modifier entre-temps.
                if let e = bibliotheque.ebauche(cle) {
                    tache.type = e.tache.type; tache.ref = e.tache.ref; tache.lib = e.tache.lib; tache.refTexte = e.tache.refTexte; tache.corps = e.tache.corps
                    tache.prio = e.tache.prio; tache.echeance = e.tache.echeance
                    reprise = e.debut
                }
                poserEcheance(tache.echeance)
            }
            .onChange(of: brouillon) { _, b in
                guard let base, b != base || reprise != nil else { return }
                if b == base { bibliotheque.oterEbauche(cle) } else { bibliotheque.garderEbauche(cle, b) }
            }
        }
        .modifier(SuppressionTache(tache: $aSupprimer) { bibliotheque.oterEbauche(cle); fermer() })
        .presentationDetents([.medium, .large])
    }

    private func poserEcheance(_ s: String) {
        avecEcheance = !s.isEmpty
        let p = s.split(separator: "-").compactMap { Int($0) }
        if p.count == 3, let d = Calendar.current.gregorien.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) { echeance = d }
    }
}
