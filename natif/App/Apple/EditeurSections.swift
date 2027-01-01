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
    /// Le brouillon neuf dont le curseur se pose ici à l'arrivée, UNE fois : tenu par la rangée, il revenait chaque fois
    /// qu'elle reparaissait dans la liste, et la frappe d'une étape partait dans le nom (essai iPad, 31/12).
    var neuf: String?
    @State private var local = ""
    @FocusState private var actif: Bool

    var body: some View {
        TextField(invite, text: $local, axis: .vertical)
            .focused($actif)
            .submitLabel(.done)
            .onAppear {
                local = texte
                if let neuf, TitreDejaVise.premiereFois(neuf) { actif = true }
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

/// `_edTitreFoc` (A1273) : le brouillon dont le titre a déjà reçu le curseur. Repris depuis l'accueil, il s'ouvre sans clavier :
/// celui-ci couvrait la suite de l'aide (essai iPhone, 31/12).
@MainActor enum TitreDejaVise {
    private static var dernier: String?
    static func premiereFois(_ id: String) -> Bool { defer { dernier = id }; return dernier != id }
}

struct IdFeuille: Identifiable, Hashable { let id: String }

// MARK: - Identité

struct EditeurIdentite: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let ed: EditeurAide

    var body: some View {
        let c = ed.brouillon.commun
        Form {
            Group {
            Section("Titre") {
                ChampUneLigne(invite: "Ce qu’on cherchera dans l’urgence", texte: ed.texte("titre", { $0.commun.titre }, { $0.commun.titre = String(uneLigne($1).prefix(200)) }))
                    .accessibilityLabel("Titre")
            }
            Section("Pour qui") {
                TextField("Pour qui", text: ed.texte("disc", { $0.commun.discriminant }, { $0.commun.discriminant = String($1.prefix(60)) }), prompt: Text("Adulte, enfant…").foregroundStyle(Color.Contrat.ink2)).accessibilityLabel("Pour qui")
            }
            Section("Rangement") {
                if c.bibliotheque != nil { LabeledContent("Bibliothèque", value: bibliotheque.nomBibliotheque(c.bibliotheque)) }
                Picker("Catégorie", selection: ed.valeur({ $0.commun.categorie }, { $0.commun.categorie = $1 })) {
                    Text("Sans catégorie").tag("")
                    ForEach(bibliotheque.categories(de: c.bibliotheque, avec: c.categorie)) { c in Text(c.nom).tag(c.id) }
                }
                LabeledContent("Code") {
                    TextField("Code", text: ed.texte("code", { $0.commun.code }, { $0.commun.code = String($1.prefix(24)) }), prompt: Text("Facultatif").foregroundStyle(Color.Contrat.ink2)).accessibilityLabel("Code")
                        .multilineTextAlignment(.trailing)
                        #if os(iOS)
                        .textInputAutocapitalization(.characters)
                        #endif
                }
            }
            Section {
                Picker("État", selection: ed.valeur({ $0.commun.statut }, { $0.commun.statut = $1 })) {
                    ForEach([Statut.brouillon, .aRelire, .validee], id: \.self) { Text($0.mot).tag($0) }
                }
                LabeledContent("Validée le") {
                    TextField("Validée le (AAAA-MM)", text: ed.texte("val", { $0.commun.valideLe }, { $0.commun.valideLe = String($1.prefix(10)) }), prompt: Text("AAAA-MM").foregroundStyle(Color.Contrat.ink2)).accessibilityLabel("Validée le, année et mois")
                        .multilineTextAlignment(.trailing)
                        #if os(iOS)
                        .keyboardType(.numbersAndPunctuation)
                        #endif
                }
                Picker("À revérifier", selection: ed.valeur({ $0.commun.revoirTousLes }, { $0.commun.revoirTousLes = $1 })) {
                    ForEach(EditeurOutils.avec([12, 24, 36], c.revoirTousLes), id: \.self) { Text("tous les \($0) mois").tag($0) }
                }
                RangeeVeilleEditeur(id: ed.brouillon.id)
            } header: { Text("Validation") } footer: {
                Text("Une aide à relire ou en brouillon le dit quand on l’ouvre.")
            }
        }
            .rangeePWA()
        }
        .formStyle(.grouped)
    }
}

// MARK: - Les listes hors bloc

/// Le texte a atteint la longueur que l'application garde : ce qui suit n'entre pas, et on le dit sous le champ (A2083).
struct LongueurMax: View {
    let texte: String
    let max: Int
    var body: some View {
        if texte.utf16.count >= max - 1 {
            Text("△ Longueur maximale atteinte, \(max) caractères\u{00A0}: la suite n’est pas gardée.")
                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.warn).fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Longueur maximale atteinte, \(max) caractères. La suite n’est pas gardée.")
        }
    }
}

/// Un champ qui a reçu plus que ce qui est gardé montre ce qui est gardé (A2085). La liaison rend la même valeur qu'avant la
/// frappe : le champ, qui ne voit rien changer, gardait 588 caractères à l'écran pour 500 enregistrés. Il passe donc par ce
/// qu'il a reçu, le temps d'un tour, puis revient au texte gardé.
@MainActor func recalerTrop(_ v: String, _ trop: Binding<String?>, max: Int = Aide.etapeMax) {
    guard v.utf16.count > max, !v.contains(where: \.isNewline) else { if trop.wrappedValue != nil { trop.wrappedValue = nil }; return }
    trop.wrappedValue = v
    Task { @MainActor in await Task.yield(); trop.wrappedValue = nil }
}

/// Une ligne d'une liste hors bloc : le texte sur place, Entrée ouvre la ligne suivante.
struct LigneListe: View {
    let ed: EditeurAide
    let liste: Liste
    let id: String
    var focus: FocusState<String?>.Binding
    var avecValeur = false
    @State private var coupe: Task<Void, Never>?
    @State private var selection: TextSelection?
    @State private var trop: String?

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
                .font(.ui(Mesure.tItem, .regular))
            LongueurMax(texte: ed.texteDe(id), max: Aide.etapeMax)
            if avecValeur {
                TextField("Valeur (seuil, points, tranche)", text: ed.item(id, { $0.attendu }, defaut: "", { $0.attendu = String($1.prefix(200)) }, cle: "v:" + id), prompt: Text("Valeur (seuil, points, tranche)").foregroundStyle(Color.Contrat.ink2))
                    .font(.ui(Mesure.tBody, .regular))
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
        Binding(get: { trop ?? ed.texteDe(id) }, set: { [liste, id] v in
            recalerTrop(v, $trop)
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

    private var ajout: String {
        switch liste {
        case .criteres: "Ajouter un critère"
        case .nePasOublier: "Ajouter un rappel"
        case .surveiller: "Ajouter un point"
        case .reperes: "Ajouter un repère"
        case .differentiels: "Ajouter un diagnostic"
        }
    }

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
            } label: { Label(ajout, systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
                .foregroundStyle(Color.Contrat.act)
        } header: { TeteListe(titre: liste == .nePasOublier ? "Rappels" : liste.titre, compte: L.count) } footer: {
            // La règle du statut (§ 2) dite là où l'on écrit une dose.
            if liste == .reperes { Text("Un repère se recopie tel quel en session. L’app ne calcule aucune dose.") }
        }
    }
}

/// « À ne pas oublier » ; « Repères » et « À surveiller » ; ou les images, les références et le contexte local.
struct PageListes: View {
    let ed: EditeurAide
    let listes: [Liste]
    var avecReferences = false
    @State private var images = EtatImages()
    @FocusState private var focus: String?

    var body: some View {
        List {
            Group {
            ForEach(listes, id: \.self) { l in SectionListe(ed: ed, liste: l, focus: $focus) }
            if avecReferences {
                SectionImages(ed: ed, etat: $images)
                Section {
                    let S = ed.brouillon.commun.sources
                    ForEach(S.indices, id: \.self) { i in
                        ChampUneLigne(invite: "Référence (recommandation, article)", texte: ed.texte("src\(i)", { $0.commun.sources.indices.contains(i) ? $0.commun.sources[i] : "" },
                                                                                       { a, v in if a.commun.sources.indices.contains(i) { a.commun.sources[i] = String(uneLigne(v).prefix(500)) } }))
                    }
                    .onMove { de, vers in ed.modifier(nil) { $0.commun.sources.deplacerSur(de, vers: vers) } }
                    .onDelete { idx in ed.modifier(nil) { $0.commun.sources.retirerSur(idx) } }
                    Button { ed.modifier(nil) { $0.commun.sources.append("") } } label: { Label("Ajouter une référence", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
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
        .modifier(PresenterImages(ed: ed, etat: $images))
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
            } header: { TeteListe(titre: "Critères", compte: G.n) } footer: {
                Text(G.groupes.isEmpty
                     ? "Un critère par ligne, sa valeur dessous. L’app recopie la règle d’un groupe, elle ne coche ni n’additionne rien."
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

// MARK: - Un bloc dans une liste

/// Une rangée de bloc hors du parcours (complication, revue) : son nom et ce qu'il porte.
struct RangeeBloc: View {
    let aide: Aide
    let bloc: Bloc
    let ouvrir: (CibleEditeur) -> Void
    var body: some View {
        let n = aide.items(du: bloc).filter(\.ecrit).count
        RangeeSommaire(titre: nomDeBloc(bloc), valeur: n == 0 ? "vide" : (n > 1 ? "\(n) étapes" : "1 étape")) { ouvrir(.bloc(bloc.id)) }
    }
}

// MARK: - À tout moment

struct EditeurAToutMoment: View {
    let ed: EditeurAide
    let ouvrir: (CibleEditeur) -> Void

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
                            Button("Écrire ce bloc") { ouvrir(.bloc(x.cible)) }.buttonStyle(.plain).foregroundStyle(Color.Contrat.act).frame(minHeight: 44)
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
                } label: { Label("Ajouter une complication", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
                    .foregroundStyle(Color.Contrat.act)
                    .disabled(a.excursions.count >= Migration.excursionsMax)   // au-delà, la relecture les retirerait (A2083)
            } header: { TeteListe(titre: "Complications", compte: a.excursions.count) } footer: {
                Text(a.excursions.count >= Migration.excursionsMax ? "\(Migration.excursionsMax) complications au plus. Pour en ajouter une, retirez-en une." : "Toujours à un toucher pendant la session, puis retour au bloc interrompu.")
            }
            let revues = a.blocs.filter { $0.nature == .revue }
            Section {
                ForEach(revues) { b in RangeeBloc(aide: a, bloc: b, ouvrir: ouvrir) }
                    .onDelete { idx in ed.modifier(nil) { x in for i in idx where revues.indices.contains(i) { x.supprimerBloc(revues[i].id) } } }
                Button { ed.modifier(nil) { $0.ajouterBloc(.revue) } } label: { Label("Ajouter une revue", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
                    .foregroundStyle(Color.Contrat.act)
            } header: { TeteListe(titre: "Revues", compte: revues.count) } footer: {
                Text("Une liste qu’on relit quand on veut, comme les causes réversibles.")
            }
            let hors = a.blocs.filter { a.horsParcours.contains($0.id) }
            if !hors.isEmpty {
                Section("Blocs des complications") {
                    ForEach(hors) { b in RangeeBloc(aide: a, bloc: b, ouvrir: ouvrir) }
                }
            }
        }
            .rangeePWA()
        }
    }
}

// MARK: - Minuteurs et compteurs

struct EditeurOutils: View {
    @Environment(\.feuillesOuvertes) private var feuilles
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
                .onDelete { idx in ed.modifier(nil) { x in for i in idx.sorted(by: >) where a.minuteurs.indices.contains(i) { x.supprimerMinuteur(a.minuteurs[i].id) } } }
                Menu {
                    Button("Minuteur (compte à rebours)", systemImage: "timer") { ouvrirNeuf(.cycle) }
                    Button("Chronomètre", systemImage: "stopwatch") { ouvrirNeuf(.chronometre) }
                } label: {
                    // Un Menu en rangée de List ne répond que sur son libellé : toute la largeur, comme un bouton.
                    Label("Ajouter un minuteur", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                }
                .foregroundStyle(Color.Contrat.act)
            } header: { TeteListe(titre: "Minuteurs", compte: a.minuteurs.count) }
            Section {
                ForEach(a.compteurs) { c in
                    Button { compteur = IdFeuille(id: c.id) } label: {
                        RangeeOutil(titre: c.libelle.isEmpty ? "Sans nom" : c.libelle, resume: resume(c, a))
                    }
                }
                .onDelete { idx in ed.modifier(nil) { x in for i in idx.sorted(by: >) where a.compteurs.indices.contains(i) { x.supprimerCompteur(a.compteurs[i].id) } } }
                Button {
                    var nid = ""
                    ed.modifier(nil) { nid = $0.ajouterCompteur() }
                    compteur = IdFeuille(id: nid)
                } label: { Label("Ajouter un compteur", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
                .foregroundStyle(Color.Contrat.act)
                .disabled(a.compteurs.count >= Migration.compteursMax)
            } header: { TeteListe(titre: "Compteurs", compte: a.compteurs.count) } footer: {
                Text("C’est une étape qui lance un minuteur ou qui compte, quand on la coche.")
            }
        }
            .rangeePWA()
        }
        .sheet(item: $minuteur) { f in FeuilleMinuteur(ed: ed, id: f.id).tientLaPage(feuilles) }
        .sheet(item: $compteur) { f in FeuilleCompteur(ed: ed, id: f.id).tientLaPage(feuilles) }
    }

    private func ouvrirNeuf(_ n: Minuteur.Nature) {
        var nid = ""
        ed.modifier(nil) { nid = $0.ajouterMinuteur(n) }
        minuteur = IdFeuille(id: nid)
    }

    /// `tmResume` : « 2 min, se relance », « Chronomètre ».
    static func resume(_ m: Minuteur) -> String {
        guard m.nature == .cycle else { return "Chronomètre" }
        return duree(m.secondes) + (m.boucle ? ", se relance" : ", une fois")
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
        let n = a.items.filter { $0.compte == c.id }.count
        let r = a.minuteurs.first { $0.id == c.relance }
        return (n == 0 ? "Aucune étape ne le compte" : "Compté par " + (n > 1 ? "\(n) étapes" : "1 étape")) + (r.map { ", relance « \($0.libelle) »" } ?? "")
    }
}

struct RangeeOutil: View {
    let titre: String
    let resume: String
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(resume).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }
}
