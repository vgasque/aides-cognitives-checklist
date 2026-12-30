import SwiftUI
import AidesModele
import AidesBibliotheque

// LES PAGES DE SECTION DE L'ÉDITEUR D'AIDE (lot natif 4). Des listes d'iOS (glisser pour réordonner, balayer pour
// supprimer, ↶ pour revenir) aux couleurs et polices de la PWA. Chaque ligne s'écrit sur place ; Entrée en fin de ligne
// ouvre la suivante, Entrée au milieu coupe (A1269), une liste collée devient une ligne par élément (`stepLignes`).

/// Une feuille ouverte sur un minuteur, un compteur ou une étape, par son identité.
/// Un champ qui tient en une valeur (nom, titre de groupe, référence, question) : Entrée n'y laisse pas de saut de
/// ligne, comme dans la PWA. Le champ est vertical pour passer à la ligne à l'affichage, pas pour en garder une.
func uneLigne(_ v: String) -> String {
    guard v.contains(where: \.isNewline) else { return v }
    return v.split(whereSeparator: \.isNewline).joined(separator: " ")
}

/// Un champ à une valeur qui passe à la ligne à l'affichage (nom, titres, question, référence). Entrée QUITTE le champ
/// et le retour disparaît aussi de l'écran : corriger la seule liaison ne suffisait pas, le champ ne se relit pas tant
/// que la valeur lue n'a pas changé (essai iPhone : une ligne vide affichée, le titre d'un groupe effacé jusqu'à la
/// lettre suivante). Le champ tient donc son propre texte, qu'on réécrit, et suit le modèle (↶, synchro) quand il change.
struct ChampUneLigne: View {
    let invite: String
    @Binding var texte: String
    var focusAuDebut = false
    @State private var local = ""
    @FocusState private var actif: Bool

    var body: some View {
        TextField(invite, text: $local, axis: .vertical)
            .focused($actif)
            .submitLabel(.done)
            .onAppear {
                local = texte
                if focusAuDebut { actif = true }
            }
            .onChange(of: local) { avant, v in
                if v.contains(where: \.isNewline) {
                    // Entrée tapée (un seul caractère de plus) : le retour part sans rien laisser — au milieu d'un nom, une
                    // espace s'y glissait (« Anaphylaxie ( choc »). Un collage de plusieurs lignes, lui, les joint d'une espace.
                    let tape = v.count == avant.count + 1 && v.filter(\.isNewline).count == 1
                    local = tape ? v.filter { !$0.isNewline } : uneLigne(v)
                    actif = false
                    return   // le changement de `local` repasse ici et écrit la valeur propre
                }
                if v != texte { texte = v }
            }
            .onChange(of: texte) { _, v in if v != local { local = v } }
    }
}

struct IdFeuille: Identifiable, Hashable { let id: String }

// MARK: - Identité

struct EditeurIdentite: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let ed: EditeurAide

    var body: some View {
        Form {
            Group {
            Section {
                ChampUneLigne(invite: "Nom de l’aide", texte: ed.texte("titre", { $0.commun.titre }, { $0.commun.titre = String(uneLigne($1).prefix(200)) }))
                TextField("Précision (adulte, enfant…)", text: ed.texte("disc", { $0.commun.discriminant }, { $0.commun.discriminant = String($1.prefix(80)) }), prompt: Text("Précision (adulte, enfant…)").foregroundStyle(Color.Contrat.ink2))
                TextField("Code", text: ed.texte("code", { $0.commun.code }, { $0.commun.code = String($1.prefix(24)) }), prompt: Text("Code").foregroundStyle(Color.Contrat.ink2))
                    #if os(iOS)
                    .textInputAutocapitalization(.characters)
                    #endif
            } footer: { Text("Le nom suffit pour enregistrer. Le code se lit dans les listes et sur la Page.") }
            Section("Catégorie") {
                Picker("Catégorie", selection: ed.valeur({ $0.commun.categorie }, { $0.commun.categorie = $1 })) {
                    Text("Sans catégorie").tag("")
                    ForEach(bibliotheque.categories) { c in Text(c.nom).tag(c.id) }
                }
            }
            Section {
                Picker("État", selection: ed.valeur({ $0.commun.statut }, { $0.commun.statut = $1 })) {
                    ForEach([Statut.brouillon, .aRelire, .validee], id: \.self) { Text($0.mot).tag($0) }
                }
                .pickerStyle(.segmented)
                TextField("Validée le (AAAA-MM)", text: ed.texte("val", { $0.commun.valideLe }, { $0.commun.valideLe = String($1.prefix(10)) }), prompt: Text("Validée le (AAAA-MM)").foregroundStyle(Color.Contrat.ink2))
                    #if os(iOS)
                    .keyboardType(.numbersAndPunctuation)
                    #endif
                Picker("Revérifier tous les", selection: ed.valeur({ $0.commun.revoirTousLes }, { $0.commun.revoirTousLes = $1 })) {
                    ForEach(EditeurOutils.avec([12, 24, 36], ed.brouillon.commun.revoirTousLes), id: \.self) { Text("\($0) mois").tag($0) }
                }
            } header: { Text("État") } footer: {
                Text("Une aide « à relire » ou en brouillon le dit à l’entrée. La date de validation fixe la prochaine revérification.")
            }
        }
            .rangeePWA()
        }
    }
}

// MARK: - Les listes hors bloc

/// Une ligne d'une liste hors bloc : le texte sur place, Entrée ouvre la ligne suivante.
struct LigneListe: View {
    let ed: EditeurAide
    let liste: Liste
    let id: String
    var focus: FocusState<String?>.Binding
    var avecValeur = false
    @State private var coupe: Task<Void, Never>?
    @State private var selection: TextSelection?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(invite, text: texte, selection: $selection, axis: .vertical)
                .focused(focus, equals: id)
                .accessibilityLabel(invite)
                .onChange(of: focus.wrappedValue, initial: true) { old, new in
                    if old == id, new != id { coupe?.cancel(); ed.couperEnAttente(id) }
                    if new == id, let p = ed.prendreCurseur(id) {
                        let t0 = ed.texteDe(id)
                        selection = curseurA(p, dans: t0)
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(60))
                            guard ed.texteDe(id) == t0 else { return }   // une lettre tapée entre-temps reste devant
                            selection = curseurA(p, dans: t0)
                        }
                    }
                }
                .font(.ui(Mesure.tItem, .medium))
            if avecValeur {
                TextField("Valeur (seuil, points, tranche)", text: ed.item(id, { $0.attendu }, defaut: "", { $0.attendu = String($1.prefix(200)) }, cle: "v:" + id), prompt: Text("Valeur (seuil, points, tranche)").foregroundStyle(Color.Contrat.ink2))
                    .font(.ui(Mesure.tBody, .medium))
                    .foregroundStyle(Color.Contrat.ink2)
            }
        }
        .padding(.vertical, 2)
    }

    private var invite: String {
        switch liste {
        case .criteres: "Critère"
        case .nePasOublier: "Point à ne pas oublier"
        case .surveiller: "À surveiller"
        case .reperes: "Repère (dose, dilution, seuil)"
        case .differentiels: "Diagnostic différentiel"
        }
    }

    private var texte: Binding<String> {
        Binding(get: { ed.texteDe(id) }, set: { [liste, id] v in
            // Comme une étape : Entrée coupe à la première pause de la frappe (`differer`), jamais au milieu.
            let neuf = ed.ecrireLigne(id, v, cle: "l:" + id, differer: true) { a, lignes in
                guard let k = a.items(de: liste).firstIndex(where: { $0.id == id }) else { return nil }
                return a.inserer(liste, apres: k, lignes).last
            }
            if let neuf, focus.wrappedValue != neuf { focus.wrappedValue = neuf }
            coupe?.cancel()
            if ed.texteDe(id).contains(where: \.isNewline) {
                coupe = Task { @MainActor in
                    try? await Task.sleep(for: EditeurAide.pauseCoupe)
                    guard !Task.isCancelled, let n = ed.couperEnAttente(id, curseur: positionCurseur(selection, dans: ed.texteDe(id)))
                    else { return }
                    focus.wrappedValue = n
                }
            }
        })
    }
}

/// Une liste hors bloc en section de liste : réordonner, supprimer, « ＋ Ajouter ».
struct SectionListe: View {
    let ed: EditeurAide
    let liste: Liste
    var focus: FocusState<String?>.Binding

    var body: some View {
        let L = ed.brouillon.items(de: liste)
        Section {
            ForEach(L) { it in LigneListe(ed: ed, liste: liste, id: it.id, focus: focus) }
                .onMove { de, vers in
                    guard let f = de.first else { return }
                    ed.modifier(nil) { $0.deplacer(liste, de: f, vers: vers > f ? vers - 1 : vers) }
                }
                .onDelete { idx in ed.modifier(nil) { a in for i in idx.sorted(by: >) { a.retirer(liste, i) } } }
            Button {
                var nid = ""
                ed.modifier(nil) { nid = $0.ajouter(liste) }
                focus.wrappedValue = nid
            } label: { Label("Ajouter", systemImage: "plus") }
                .foregroundStyle(Color.Contrat.act)
        } header: { Text(liste.titre) }
    }
}

/// « Ne pas oublier », « À surveiller », « Repères » ; et, pour la dernière section, les références et le contexte local.
struct PageListes: View {
    let ed: EditeurAide
    let listes: [Liste]
    var avecReferences = false
    @FocusState private var focus: String?

    var body: some View {
        List {
            Group {
            ForEach(listes, id: \.self) { l in SectionListe(ed: ed, liste: l, focus: $focus) }
            if avecReferences {
                SectionImages(ed: ed)
                Section {
                    let S = ed.brouillon.commun.sources
                    ForEach(S.indices, id: \.self) { i in
                        ChampUneLigne(invite: "Référence (recommandation, article)", texte: ed.texte("src\(i)", { $0.commun.sources.indices.contains(i) ? $0.commun.sources[i] : "" },
                                                                                       { a, v in if a.commun.sources.indices.contains(i) { a.commun.sources[i] = String(uneLigne(v).prefix(500)) } }))
                    }
                    .onMove { de, vers in ed.modifier(nil) { $0.commun.sources.move(fromOffsets: de, toOffset: vers) } }
                    .onDelete { idx in ed.modifier(nil) { $0.commun.sources.remove(atOffsets: idx) } }
                    Button { ed.modifier(nil) { $0.commun.sources.append("") } } label: { Label("Ajouter une référence", systemImage: "plus") }
                        .foregroundStyle(Color.Contrat.act)
                } header: { Text("Références") }
                Section {
                    TextField("Téléphones, matériel, organisation du service", text: ed.texte("local", { $0.local }, { $0.local = String($1.prefix(4000)) }), prompt: Text("Téléphones, matériel, organisation du service").foregroundStyle(Color.Contrat.ink2), axis: .vertical)
                        .lineLimit(3...12)
                } header: { Text("Contexte local") } footer: { Text("Ce qui ne vaut qu’ici : il se lit en pied de l’aide.") }
            }
        }
            .rangeePWA()
        }
    }
}

// MARK: - Quand l'utiliser (critères en groupes, A1305-A1313)

struct EditeurCriteres: View {
    let ed: EditeurAide
    @FocusState private var focus: String?

    var body: some View {
        let L = ed.brouillon.items(de: .criteres)
        let G = Aide.groupes(L)
        List {
            Group {
            Section {
                ForEach(Array(L.enumerated()), id: \.element.id) { i, it in
                    if let g = it.groupe {
                        TeteGroupe(ed: ed, tete: it, regle: g, criteres: G.groupes.first { $0.tete.id == it.id }?.criteres.count ?? 0,
                                   degrouper: { ed.modifier(nil) { $0.reordonner(.criteres, Aide.degrouper($0.items(de: .criteres), i)) } })
                    } else {
                        LigneListe(ed: ed, liste: .criteres, id: it.id, focus: $focus, avecValeur: true)
                            .padding(.leading, dansUnGroupe(L, i) ? 16 : 0)
                            .contextMenu { menuDeplacer(L, it) }
                    }
                }
                .onMove { de, vers in
                    guard let f = de.first else { return }
                    ed.modifier(nil) { a in
                        let L = a.items(de: .criteres)
                        if L.indices.contains(f), L[f].groupe != nil {
                            a.reordonner(.criteres, Aide.deplacerEtendue(L, de: f, n: Aide.etendue(L, f), vers: vers))
                        } else {
                            a.deplacer(.criteres, de: f, vers: vers > f ? vers - 1 : vers)
                        }
                    }
                }
                .onDelete { idx in ed.modifier(nil) { a in for i in idx.sorted(by: >) { a.retirer(.criteres, i) } } }
                Button {
                    var nid = ""
                    ed.modifier(nil) { nid = $0.ajouter(.criteres) }
                    focus = nid
                } label: { Label("Ajouter un critère", systemImage: "plus") }
                .foregroundStyle(Color.Contrat.act)
                Button {
                    var nid = ""
                    ed.modifier(nil) { a in a.ajouterGroupe(.tous); nid = a.ajouter(.criteres) }
                    focus = nid
                } label: { Label(G.groupes.isEmpty ? "Grouper les critères" : "Ajouter un groupe « ou »", systemImage: "square.stack.3d.up") }
            } header: { Text("Critères") } footer: {
                Text(G.groupes.isEmpty
                     ? "Un critère par ligne ; sa valeur (seuil, points) à droite. Un groupe dit sa règle en mots : l’app la recopie, elle ne coche ni n’additionne rien."
                     : "Deux groupes se lisent « ou ». Maintenez un critère pour le déplacer vers un autre groupe.")
            }
            SectionListe(ed: ed, liste: .differentiels, focus: $focus)
        }
            .rangeePWA()
        }
    }

    private func dansUnGroupe(_ L: [Item], _ i: Int) -> Bool { L[..<i].contains { $0.groupe != nil } }

    /// « Déplacer vers… » (`entryVers`) : à la fin d'un groupe, de « Sans groupe », ou dans un groupe neuf.
    @ViewBuilder
    private func menuDeplacer(_ L: [Item], _ it: Item) -> some View {
        Menu("Déplacer vers") {
            Button("Sans groupe") { ed.modifier(nil) { a in a.reordonner(.criteres, Aide.versGroupe(a.items(de: .criteres), [it], nil)) } }
            ForEach(L.filter { $0.groupe != nil }) { h in
                Button(Aide.nomDuGroupe(L, h)) { ed.modifier(nil) { a in a.reordonner(.criteres, Aide.versGroupe(a.items(de: .criteres), [it], h)) } }
            }
            Button("Nouveau groupe") {
                ed.modifier(nil) { a in
                    let hid = a.ajouterGroupe(.tous)
                    let L2 = a.items(de: .criteres)
                    if let h = L2.first(where: { $0.id == hid }) { a.reordonner(.criteres, Aide.versGroupe(L2, [it], h)) }
                }
            }
        }
    }
}

/// L'en-tête d'un groupe : son titre facultatif, sa règle en mots, « Dégrouper ».
struct TeteGroupe: View {
    let ed: EditeurAide
    let tete: Item
    let regle: RegleGroupe
    let criteres: Int
    let degrouper: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ChampUneLigne(invite: "Titre du groupe (facultatif)", texte: ed.item(tete.id, { $0.faire }, defaut: "", { $0.faire = String(uneLigne($1).prefix(200)) }, cle: "g:" + tete.id))
                .accessibilityLabel("Titre du groupe")
                .font(.ui(Mesure.tItem, .bold))
            HStack(spacing: 8) {
                Menu {
                    Button("Tous") { poser(.tous) }
                    Button("Un seul suffit") { poser(.unSeul) }
                    Button("Au moins … parmi les critères") { poser(.auMoins(2)) }
                    Button("Selon la tranche") { poser(.selonTranche) }
                    Button("Score") { poser(.score(seuil: nil)) }
                } label: {
                    Text(Aide.regleEnMots(regle, criteres))
                        .font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.act)
                        .padding(.horizontal, 10).frame(minHeight: Mesure.chipH)
                        .overlay(Capsule().strokeBorder(Color.Contrat.ctlLine, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("regleGroupe")   // l'essai distingue le bouton d'un groupe des entrées de son menu
                if case .auMoins(let n) = regle {
                    Stepper("Au moins \(n)", value: Binding(get: { n }, set: { poser(.auMoins(Swift.max(1, Swift.min(20, $0)))) }), in: 1...20)
                        .labelsHidden()
                }
                Spacer(minLength: 0)
                Button("Dégrouper", action: degrouper).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    .buttonStyle(.plain)
            }
            if case .score(let s) = regle {
                TextField("Seuil (« ≥ 4 »)", text: Binding(get: { s ?? "" }, set: { v in
                    let t = String(v.prefix(60))
                    ed.modifier("s:" + tete.id) { $0.modifierItem(tete.id) { $0.groupe = .score(seuil: t.isEmpty ? nil : t) } }
                }), prompt: Text("Seuil (« ≥ 4 »)").foregroundStyle(Color.Contrat.ink2))
                .font(.ui(Mesure.tBody, .medium))
            }
        }
        .padding(.vertical, 4)
    }

    private func poser(_ r: RegleGroupe) { ed.modifier(nil) { $0.modifierItem(tete.id) { $0.groupe = r } } }
}

// MARK: - Parcours

/// Une rangée de bloc : son nom, ce qu'il porte, « Départ » et ⚡ quand une complication l'ouvre.
struct RangeeBloc: View {
    let aide: Aide
    let bloc: Bloc
    var body: some View {
        let n = bloc.nature == .decision ? (bloc.options ?? []).count : aide.items(du: bloc).filter(\.ecrit).count
        let mot = bloc.nature == .decision ? "réponse" : "étape"
        HStack(spacing: 10) {
            Image(systemName: bloc.nature == .decision ? "arrow.triangle.branch" : (bloc.nature == .revue ? "arrow.clockwise" : "list.bullet"))
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.act).frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(nomDeBloc(bloc)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2)
                HStack(spacing: 6) {
                    if aide.ciblesDesComplications.contains(bloc.id) { Text("⚡\u{FE0E} complication") }
                    Text("\(n) \(mot)\(n > 1 ? "s" : "")")
                }
                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            Spacer(minLength: 6)
            if aide.depart == bloc.id { Text("Départ").etiquette(fond: Color.Contrat.primarySoft, encre: Color.Contrat.act) }
        }
        .padding(.vertical, 4)
    }
}

struct EditeurParcours: View {
    let ed: EditeurAide

    var body: some View {
        let a = ed.brouillon
        let hors = a.horsParcours
        let P = a.blocs.filter { $0.nature != .revue && !hors.contains($0.id) }
        List {
            Group {
            Section {
                ForEach(P) { b in
                    NavigationLink(value: CibleBloc(id: b.id)) { RangeeBloc(aide: a, bloc: b) }
                        .contextMenu {
                            if a.depart != b.id {
                                Button("Commencer ici", systemImage: "flag") { ed.modifier(nil) { $0.depart = b.id } }
                            }
                        }
                }
                .onMove { de, vers in
                    guard let f = de.first, P.indices.contains(f) else { return }
                    let id = P[f].id
                    let cible = vers < P.count ? a.index(du: P[vers].id) ?? a.blocs.count : (a.index(du: P[P.count - 1].id) ?? a.blocs.count - 1) + 1
                    ed.modifier(nil) { $0.deplacerBloc(id, vers: cible) }
                }
                .onDelete { idx in ed.modifier(nil) { x in for i in idx { x.supprimerBloc(P[i].id) } } }
            } header: { Text("Blocs, dans l’ordre du parcours") } footer: {
                Text("Maintenez un bloc pour le choisir comme départ. La suite d’un bloc et les réponses d’une décision se règlent dans le bloc.")
            }
            Section {
                Button { ed.modifier(nil) { $0.ajouterBloc(.faire) } } label: { Label("Bloc d’étapes", systemImage: "plus") }
                    .foregroundStyle(Color.Contrat.act)
                Button { ed.modifier(nil) { $0.ajouterBloc(.decision) } } label: { Label("Décision", systemImage: "arrow.triangle.branch") }
                    .foregroundStyle(Color.Contrat.act)
            } header: { Text("Ajouter") }
        }
            .rangeePWA()
        }
    }
}

// MARK: - À tout moment

struct EditeurAToutMoment: View {
    let ed: EditeurAide

    var body: some View {
        let a = ed.brouillon
        let cibles = a.blocs.filter { $0.nature != .revue }
        List {
            Group {
            Section {
                ForEach(Array(a.excursions.enumerated()), id: \.offset) { i, x in
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Nom de la complication", text: ed.texte("cx\(i)", { $0.excursions.indices.contains(i) ? $0.excursions[i].libelle : "" },
                                                                          { a, v in if a.excursions.indices.contains(i) { a.excursions[i].libelle = String(v.prefix(120)) } }), prompt: Text("Nom de la complication").foregroundStyle(Color.Contrat.ink2))
                            .font(.ui(Mesure.tItem, .semibold))
                        Picker("Ouvre", selection: ed.valeur({ $0.excursions.indices.contains(i) ? $0.excursions[i].cible : "" },
                                                             { a, v in if a.excursions.indices.contains(i) { a.excursions[i].cible = v } })) {
                            Text("Choisir un bloc").tag("")
                            ForEach(cibles) { b in Text(nomDeBloc(b)).tag(b.id) }
                        }
                        if !x.cible.isEmpty, a.bloc(x.cible) != nil {
                            NavigationLink(value: CibleBloc(id: x.cible)) { Text("Écrire ce bloc").foregroundStyle(Color.Contrat.act) }
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onDelete { idx in ed.modifier(nil) { x in for i in idx.sorted(by: >) { x.supprimerComplication(i) } } }
                Button {
                    ed.modifier(nil) { x in
                        let b = x.ajouterBlocDetache(titre: "")
                        x.ajouterComplication("", cible: b)
                    }
                } label: { Label("Ajouter une complication", systemImage: "bolt") }
                    .foregroundStyle(Color.Contrat.act)
            } header: { Text("Complications") } footer: {
                Text("Une complication s’ouvre à tout moment de la session par la touche ⚡\u{FE0E} ; « Reprendre » ramène là où l’on était.")
            }
            let revues = a.blocs.filter { $0.nature == .revue }
            Section {
                ForEach(revues) { b in NavigationLink(value: CibleBloc(id: b.id)) { RangeeBloc(aide: a, bloc: b) } }
                    .onDelete { idx in ed.modifier(nil) { x in for i in idx { x.supprimerBloc(revues[i].id) } } }
                Button { ed.modifier(nil) { $0.ajouterBloc(.revue) } } label: { Label("Ajouter une revue", systemImage: "arrow.clockwise") }
                    .foregroundStyle(Color.Contrat.act)
            } header: { Text("Revues « à tout moment »") }
            let hors = a.blocs.filter { a.horsParcours.contains($0.id) }
            if !hors.isEmpty {
                Section("Blocs des complications") {
                    ForEach(hors) { b in NavigationLink(value: CibleBloc(id: b.id)) { RangeeBloc(aide: a, bloc: b) } }
                }
            }
        }
            .rangeePWA()
        }
    }
}

// MARK: - Minuteurs et compteurs

struct EditeurOutils: View {
    let ed: EditeurAide
    @State private var minuteur: IdFeuille?
    @State private var compteur: IdFeuille?

    var body: some View {
        let a = ed.brouillon
        List {
            Group {
            Section {
                ForEach(a.minuteurs) { m in
                    Button { minuteur = IdFeuille(id: m.id) } label: {
                        RangeeOutil(titre: m.libelle.isEmpty ? "Sans nom" : m.libelle, resume: Self.resume(m))
                    }
                }
                .onDelete { idx in ed.modifier(nil) { x in for i in idx.sorted(by: >) { x.supprimerMinuteur(a.minuteurs[i].id) } } }
                Menu {
                    Button("Minuteur (compte à rebours)", systemImage: "timer") { ouvrirNeuf(.cycle) }
                    Button("Chronomètre", systemImage: "stopwatch") { ouvrirNeuf(.chronometre) }
                } label: {
                    // Un Menu en rangée de List ne répond que sur son libellé : toute la largeur, comme un bouton.
                    Label("Ajouter un minuteur", systemImage: "plus").frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                }
                .foregroundStyle(Color.Contrat.act)
            } header: { Text("Minuteurs") }
            Section {
                ForEach(a.compteurs) { c in
                    Button { compteur = IdFeuille(id: c.id) } label: {
                        RangeeOutil(titre: c.libelle.isEmpty ? "Sans nom" : c.libelle, resume: resume(c, a))
                    }
                }
                .onDelete { idx in ed.modifier(nil) { x in for i in idx.sorted(by: >) { x.supprimerCompteur(a.compteurs[i].id) } } }
                Button {
                    var nid = ""
                    ed.modifier(nil) { nid = $0.ajouterCompteur() }
                    compteur = IdFeuille(id: nid)
                } label: { Label("Ajouter un compteur", systemImage: "plus") }
                .foregroundStyle(Color.Contrat.act)
            } header: { Text("Compteurs") } footer: {
                Text("Une étape lance un minuteur ou compte un geste depuis ses réglages. Supprimer un minuteur retire ce qui le lançait.")
            }
        }
            .rangeePWA()
        }
        .sheet(item: $minuteur) { f in FeuilleMinuteur(ed: ed, id: f.id) }
        .sheet(item: $compteur) { f in FeuilleCompteur(ed: ed, id: f.id) }
    }

    private func ouvrirNeuf(_ n: Minuteur.Nature) {
        var nid = ""
        ed.modifier(nil) { nid = $0.ajouterMinuteur(n) }
        minuteur = IdFeuille(id: nid)
    }

    /// `tmResume` : « Compte à rebours · 2 min · se relance », « Chronomètre ».
    static func resume(_ m: Minuteur) -> String {
        guard m.nature == .cycle else { return "Chronomètre" }
        return ["Compte à rebours", Self.duree(m.secondes), m.boucle ? "se relance" : ""].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
    }
    /// Une liste de choix qui garde la valeur courante quand elle n'en fait pas partie (venue de la PWA ou d'un import).
    static func avec(_ choix: [Int], _ courant: Int?) -> [Int] {
        guard let c = courant, c > 0, !choix.contains(c) else { return choix }
        return (choix + [c]).sorted()
    }
    static func duree(_ s: Int) -> String {
        if s <= 0 { return "" }
        if s % 60 == 0 { return "\(s / 60) min" }
        return s < 60 ? "\(s) s" : "\(s / 60) min \(s % 60) s"
    }
    private func resume(_ c: Compteur, _ a: Aide) -> String {
        let r = a.minuteurs.first { $0.id == c.relance }
        return ["pas de \(Swift.max(1, c.pas))", r.map { "relance « \($0.libelle) »" } ?? ""].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
    }
}

struct RangeeOutil: View {
    let titre: String
    let resume: String
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(resume).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }
}
