import SwiftUI
import AidesBibliotheque
import AidesModele

/// « SUIVI » (A985, A986) — le quatrième lieu, au dessin de la PWA : « À faire », rangé par urgence (A851).
/// Ce qui a dépassé sa date passe en tête (tâches en retard et éléments à revalider), puis D'abord, Ensuite, Plus tard
/// replié, Fait replié. Le texte d'une rangée ouvre son élément (c'est là qu'on fait le travail) ; la case la coche ;
/// le crayon la modifie. « Veille » et « Apprendre » viendront au lot 10, l'équipe avec la synchro (lot 8).
struct SuiviView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var aModifier: ElementSuivi?
    @State private var plusTard = false
    @State private var faites = false

    var body: some View {
        NavigationStack {
            let r = bibliotheque.aFaire
            let rev = bibliotheque.aRevalider
            let ouvertes = r.enRetard.count + (r.parPrio.values.reduce(0) { $0 + $1.count })
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                    Text("Suivi").font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                        .foregroundStyle(Color.Contrat.ink)
                        .padding(.top, 8)
                    if ouvertes == 0 && rev.isEmpty {
                        // L'état vide de la PWA : une carte tiretée, le texte centré.
                        VStack(spacing: 6) {
                            Text("Rien à faire").font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                            Text("Une tâche s’ajoute depuis une aide ou un protocole : menu ⋯ › « Ajouter une tâche… ».")
                                .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 40).padding(.horizontal, 24)
                        .frame(maxWidth: .infinity)
                        .background(Color.Contrat.work.opacity(0.5), in: .rect(cornerRadius: Mesure.cardR))
                        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR)
                            .strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
                    }
                    if !r.enRetard.isEmpty || !rev.isEmpty {
                        groupe("△ En retard ou échu", r.enRetard.count + rev.count, retard: true) {
                            ForEach(r.enRetard) { t in rangee(t) }
                            ForEach(rev) { e in rangeeRevalider(e) }
                        }
                    }
                    ForEach([1, 2], id: \.self) { p in
                        let g = r.parPrio[p] ?? []
                        if !g.isEmpty {
                            groupe(ElementSuivi.prios[p] ?? "", g.count) { ForEach(g) { t in rangee(t) } }
                        }
                    }
                    if let g = r.parPrio[3], !g.isEmpty {
                        repli("Plus tard", g.count, ouvert: $plusTard) { ForEach(g) { t in rangee(t) } }
                    }
                    if !r.faites.isEmpty {
                        repli("Fait", r.faites.count, ouvert: $faites) { ForEach(r.faites.prefix(200)) { t in rangee(t) } }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .background(Color.Contrat.amb)
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            .sheet(item: $aModifier) { t in FeuilleTache(tache: t, neuve: false).couvreLaFenetre() }
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
        }
    }

    /// L'intertitre 13,5/600 et son compte (`.su-gh`), puis la carte des rangées (`.su-card`).
    private func groupe<C: View>(_ titre: String, _ n: Int, retard: Bool = false, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: Mesure.gapLie) {
            HStack {
                Text(titre).font(.ui(Mesure.tBody, retard ? .bold : .semibold))
                    .foregroundStyle(retard ? Color.Contrat.warn : Color.Contrat.ink2)
                Spacer()
                Text("\(n)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
            }
            .padding(.horizontal, Mesure.cardPad)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { contenu() }
                .padding(.horizontal, Mesure.cardPad)
                .carte()
        }
    }

    /// Un repli : le titre de groupe EST le bouton, « Afficher / Masquer » à droite (constat 8 de l'audit, PWA).
    private func repli<C: View>(_ titre: String, _ n: Int, ouvert: Binding<Bool>, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: Mesure.gapLie) {
            Button { withAnimation(.snappy) { ouvert.wrappedValue.toggle() } } label: {
                HStack {
                    Text(titre).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    Text("\(n)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                    Spacer()
                    Text(ouvert.wrappedValue ? "Masquer" : "Afficher").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                }
                .padding(.horizontal, Mesure.cardPad).frame(minHeight: 32).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(ouvert.wrappedValue ? "ouvert" : "replié")
            if ouvert.wrappedValue {
                VStack(spacing: 0) { contenu() }
                    .padding(.horizontal, Mesure.cardPad)
                    .carte()
            }
        }
    }

    /// `suiviTaskRowHtml` (A851) : la case, le texte qui ouvre l'élément, la sous-ligne (élément · échéance), le crayon.
    private func rangee(_ t: ElementSuivi) -> some View {
        let j = Suivi.aujourdhui()
        let late = t.enRetard(aujourdhui: j)
        let titre = bibliotheque.element(t.ent).map { $0.commun.titre.isEmpty ? "Sans titre" : $0.commun.titre } ?? "Élément supprimé"
        let sous: String = {
            var m = [titre]
            if t.fait > 0 { m.append("Fait le " + Self.jour(t.fait)) }
            else if !t.echeance.isEmpty { m.append(late ? "△ en retard depuis le \(Self.date(t.echeance))" : "△ avant le \(Self.date(t.echeance))") }
            return m.joined(separator: " · ")
        }()
        return HStack(alignment: .center, spacing: 10) {
            Button { bibliotheque.basculerFait(t.id) } label: {
                Image(systemName: t.fait > 0 ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(t.fait > 0 ? Color.Contrat.ok : Color.Contrat.ctlLine)
                    .frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t.fait > 0 ? "Rouvrir" : "Marquer comme fait")
            NavigationLink(value: t.ent) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.tete + " ›").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        .strikethrough(t.fait > 0, color: Color.Contrat.ink2)
                        .multilineTextAlignment(.leading)
                    Text(sous).font(.ui(Mesure.tMeta, .medium))
                        .foregroundStyle(late ? Color.Contrat.warn : Color.Contrat.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(!bibliotheque.existe(t.ent))
            Button { aModifier = t } label: {
                Image(systemName: "pencil").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                    .frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Modifier la tâche")
        }
        .padding(.vertical, 4)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.leading, 54) }
        .contextMenu {
            Button("Supprimer la tâche", systemImage: "trash", role: .destructive) { bibliotheque.supprimerSuivi(t.id) }
        }
    }

    /// `suiviDueRowHtml` : un élément validé dont la revérification est échue.
    private func rangeeRevalider(_ e: Element) -> some View {
        let c = e.commun
        let aide: Bool = { if case .aide = e { return true }; return false }()
        return NavigationLink(value: e.id) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle").font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.Contrat.warn).frame(width: 44, height: 44).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text((c.titre.isEmpty ? "Sans titre" : c.titre) + " ›").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text("À revalider · \(aide ? "Aide" : "Protocole") · \(aide ? "validée" : "validé") \(AideView.moisAnnee(c.valideLe))")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    static func date(_ s: String) -> String {
        let p = s.split(separator: "-"); return p.count == 3 ? "\(p[2])/\(p[1])/\(p[0])" : s
    }
    static func jour(_ ms: Double) -> String {
        Date(timeIntervalSince1970: ms / 1000).formatted(date: .numeric, time: .omitted)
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
                    Picker("Type", selection: $tache.type) {
                        ForEach(ElementSuivi.TypeTache.allCases, id: \.self) { Text($0.mot).tag($0) }
                    }
                    if tache.type == .fusion || tache.type == .confronter {
                        TextField("Avec quoi ?", text: $tache.refTexte)
                    }
                    TextField("Ce qu’il faut faire", text: $tache.corps, axis: .vertical).lineLimit(2...6)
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
                if !neuve {
                    Section {
                        Button("Supprimer la tâche", role: .destructive) { bibliotheque.supprimerSuivi(tache.id); fermer() }
                    }
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .font(.ui(Mesure.tItem, .medium))
            .navigationTitle(neuve ? "Nouvelle tâche" : "Tâche")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                // « Annuler » est le seul geste qui jette (A1545) ; tirer la feuille vers le bas garde la tâche commencée.
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { bibliotheque.oterEbauche(cle); fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(neuve ? "Ajouter" : "Enregistrer") {
                        var t = tache
                        t.corps = String(t.corps.prefix(2000)).trimmingCharacters(in: .whitespacesAndNewlines)
                        t.refTexte = String(t.refTexte.prefix(200))
                        t.echeance = avecEcheance ? Suivi.aujourdhui(echeance) : ""
                        if neuve { bibliotheque.ajouterTache(t) } else { bibliotheque.modifierTache(t) }
                        bibliotheque.oterEbauche(cle)
                        fermer()
                    }
                    .disabled(tache.type == .autre && tache.corps.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                guard base == nil else { return }
                base = tache
                // De l'ébauche, les seuls champs du formulaire : le reste (fait, auteur, date) reste celui de la tâche
                // actuelle, qu'un autre appareil a pu cocher ou modifier entre-temps.
                if let e = bibliotheque.ebauche(cle) {
                    tache.type = e.tache.type; tache.refTexte = e.tache.refTexte; tache.corps = e.tache.corps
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
        .presentationDetents([.medium, .large])
    }

    private func poserEcheance(_ s: String) {
        avecEcheance = !s.isEmpty
        let p = s.split(separator: "-").compactMap { Int($0) }
        if p.count == 3, let d = Calendar.current.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) { echeance = d }
    }
}
