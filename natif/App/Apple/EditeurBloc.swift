import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesMoteur

// UN BLOC DANS L'ÉDITEUR (lot natif 4) : son titre, ses étapes (ou sa question et ses réponses), sa suite. Une étape
// s'écrit sur place ; ses réglages ouvrent la feuille de l'étape, écrite en phrases (A1199, A2046). Les feuilles du minuteur et du compteur suivent (A1227).

struct EditeurBloc: View {
    @Environment(\.feuillesOuvertes) private var feuilles
    let ed: EditeurAide
    let blocId: String
    let ouvrir: (CibleEditeur) -> Void
    /// Quitter la page d'un bloc supprimé.
    let retour: () -> Void
    @FocusState private var focus: String?
    @State private var reglages: IdFeuille?
    @State private var reordonne = false

    var body: some View {
        let a = ed.brouillon
        if let b = a.bloc(blocId) {
            List {
                Group {
                Section("Titre du bloc") {
                    ChampUneLigne(invite: b.nature == .decision ? "Ce qu’on décide ici" : "Ce qu’on fait ici",
                              texte: ed.bloc(blocId, { $0.titre }, defaut: "", { $0.titre = String(uneLigne($1).prefix(200)) }, cle: "bt:" + blocId))
                        .accessibilityLabel("Titre du bloc")
                }
                if b.nature == .decision { decision(a, b) } else { etapes(a, b) }
                if b.nature == .faire { suite(a, b) }
                // Comme la PWA (A383) : les jalons seulement si le bloc se répète, ou s'ils sont déjà posés.
                if b.nature != .revue, !b.jalons.isEmpty || Session.dansUneBoucle(blocId, aide: a) { jalons(a, b) }
                let duParcours = a.blocsDuParcours.contains { $0.id == blocId }
                Section {
                    if duParcours, a.depart != blocId {
                        Button("Commencer l’aide par ce bloc") { ed.modifier(nil) { $0.depart = blocId } }.foregroundStyle(Color.Contrat.act)
                    }
                    Button("Supprimer ce bloc", role: .destructive) {
                        ed.modifier(nil) { $0.supprimerBloc(blocId) }
                        retour()
                    }
                    // Le rouge du contrat (`--crit`), pas celui du système (relevé sur images fixes de l'éditeur).
                    .foregroundStyle(Color.Contrat.crit)
                }
            }
                .rangeePWA()
            }
            .modifier(ModeReordre(actif: reordonne))
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .largeurBornee(700)
            .background(Color.Contrat.amb)
            .font(.ui(Mesure.tItem, .regular))
            .sheet(item: $reglages) { f in FeuilleEtape(ed: ed, id: f.id).tientLaPage(feuilles) }
        } else {
            CarteVide(titre: "Ce bloc n’existe plus") { EmptyView() }.carteVidePosee()
        }
    }

    // MARK: Étapes

    @ViewBuilder
    private func etapes(_ a: Aide, _ b: Bloc) -> some View {
        let L = a.items(du: b)
        Section {
            ForEach(Array(L.enumerated()), id: \.element.id) { i, it in
                if reordonne {
                    Text(it.faire.isEmpty ? "Étape vide" : it.faire).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    LigneEtape(ed: ed, blocId: blocId, rang: i, item: it, aide: a, focus: $focus) { reglages = IdFeuille(id: it.id) }
                }
            }
            .onMove { de, vers in
                ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in bl.items?.deplacerSur(de, vers: vers) } }
            }
            .onDelete { idx in ed.modifier(nil) { x in for i in idx.sorted(by: >) { x.retirerEtape(blocId, i) } } }
            .deleteDisabled(reordonne)
            if !reordonne {
                Button {
                    var nid: String?
                    ed.modifier(nil) { nid = $0.ajouterEtape(blocId, L.count) }
                    if let nid { focus = nid }
                } label: { Label("Ajouter une étape", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
                    .foregroundStyle(Color.Contrat.act)
            }
        } header: {
            TeteListe(titre: b.nature == .revue ? "Points de la revue" : "Étapes", compte: L.count, reordonne: L.count > 1 ? $reordonne : nil)
        } footer: {
            Text("Entrée ouvre l’étape suivante. Une liste collée devient une étape par ligne.")
        }
    }

    // MARK: Décision

    @ViewBuilder
    private func decision(_ a: Aide, _ b: Bloc) -> some View {
        let cibles = a.blocs.filter { $0.nature != .revue && $0.id != blocId }
        Section("Question") {
            ChampUneLigne(invite: "La question posée (« Rythme choquable ? »)", texte: ed.bloc(blocId, { $0.question ?? "" }, defaut: "", { $0.question = String(uneLigne($1).prefix(300)) }, cle: "q:" + blocId))
        }
        Section {
            ForEach(Array((b.options ?? []).enumerated()), id: \.offset) { i, o in
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Réponse", text: ed.bloc(blocId, { let o = $0.options ?? []; return o.indices.contains(i) ? o[i].libelle : "" }, defaut: "",
                                                      { bl, v in if (bl.options ?? []).indices.contains(i) { bl.options?[i].libelle = String(v.prefix(120)) } }, cle: "o\(i):" + blocId), prompt: Text("Réponse").foregroundStyle(Color.Contrat.ink2))
                        .font(.ui(Mesure.tItem, .semibold))
                    Picker("Mène à", selection: Binding(get: { o.cible ?? "" }, set: { v in
                        ed.modifier(nil) { x in
                            var c: String? = v.isEmpty ? nil : v
                            if v == "__neuf" { c = x.ajouterBlocDetache(titre: o.libelle) }
                            x.modifierBloc(blocId) { bl in if (bl.options ?? []).indices.contains(i) { bl.options?[i].cible = c } }
                        }
                    })) {
                        Text("Choisir un bloc").tag("")
                        ForEach(cibles) { c in Text(nomDeBloc(c)).tag(c.id) }
                        Text("＋ Nouveau bloc « \(o.libelle.isEmpty ? "réponse" : o.libelle) »").tag("__neuf")
                    }
                    if let c = o.cible, a.bloc(c) != nil {
                        Button("Écrire ce bloc") { ouvrir(.bloc(c)) }.buttonStyle(.plain).foregroundStyle(Color.Contrat.act).frame(minHeight: 44)
                    }
                }
                .padding(.vertical, 2)
            }
            .onMove { de, vers in ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in bl.options?.deplacerSur(de, vers: vers) } } }
            .onDelete { idx in ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in bl.options?.retirerSur(idx) } } }
            Button {
                ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in bl.options = (bl.options ?? []) + [Option(libelle: "", cible: nil)] } }
            } label: { Label("Ajouter une réponse", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
                .foregroundStyle(Color.Contrat.act)
        } header: { TeteListe(titre: "Réponses", compte: (b.options ?? []).count) } footer: { Text("Une réponse sans libellé n’est pas gardée.") }
    }

    // MARK: Jalons de boucle

    /// `jalonEditor` : ce que compte le jalon (passages du bloc ou un compteur), le seuil, la phrase mise en avant au seuil,
    /// et, s'il y a des complications, un renvoi. Trois au plus ; le bouton disparaît au plafond (aucun bouton mort).
    @ViewBuilder
    private func jalons(_ a: Aide, _ b: Bloc) -> some View {
        Section {
            ForEach(Array(b.jalons.enumerated()), id: \.offset) { i, j in
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Ce qui compte", selection: Binding(get: { j.mesure == .compte ? j.compteur : "" }, set: { v in
                            ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in
                                guard bl.jalons.indices.contains(i) else { return }
                                if v.isEmpty { bl.jalons[i].mesure = .passage; bl.jalons[i].compteur = "" }
                                else { bl.jalons[i].mesure = .compte; bl.jalons[i].compteur = v }
                            } }
                        })) {
                            Text("Passages du bloc").tag("")
                            ForEach(a.compteurs) { c in Text(Libelle.parties(c.libelle).nom.isEmpty ? "Compteur" : Libelle.parties(c.libelle).nom).tag(c.id) }
                        }
                    Stepper("Seuil : ≥ \(j.n)", value: Binding(get: { j.n }, set: { v in
                            ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in if bl.jalons.indices.contains(i) { bl.jalons[i].n = max(1, min(99, v)) } } }
                        }), in: 1...99)
                    ChampUneLigne(invite: "ex. 3 CEE sans RACS — envisager une FV réfractaire",
                                  texte: ed.bloc(blocId, { $0.jalons.indices.contains(i) ? $0.jalons[i].texte : "" }, defaut: "",
                                                 { bl, v in if bl.jalons.indices.contains(i) { bl.jalons[i].texte = String(uneLigne(v).prefix(140)) } }, cle: "jl\(i):" + blocId))
                        .accessibilityLabel("Texte du jalon")
                    if !a.excursions.isEmpty {
                        // Le nom d'une complication peut être long : l'intitulé au-dessus, le choix à gauche dessous,
                        // pour qu'il ne passe pas à la ligne décalé à droite au téléphone.
                        Text("Renvoi").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        // Un Menu à libellé nu plutôt qu'un Picker : le menu système ajoute ~18 pt de marge à gauche.
                        let renvoi = Binding(get: { let J = a.bloc(blocId)?.jalons ?? []; return J.indices.contains(i) ? J[i].renvoi : "" },
                                             set: { v in ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in if bl.jalons.indices.contains(i) { bl.jalons[i].renvoi = v } } } })
                        let nomRenvoi: (String) -> String = { c in
                            guard !c.isEmpty else { return "Sans renvoi" }
                            let l = a.excursions.first { $0.cible == c }?.libelle ?? ""
                            return "⚡\u{FE0E} " + (l.isEmpty ? "Complication" : l)
                        }
                        Menu {
                            Picker("Renvoi", selection: renvoi) {
                                Text("Sans renvoi").tag("")
                                ForEach(a.excursions, id: \.cible) { x in Text(nomRenvoi(x.cible)).tag(x.cible) }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(nomRenvoi(renvoi.wrappedValue)).multilineTextAlignment(.leading)
                                Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .semibold))
                            }
                            .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.act)
                            .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                        }
                        .accessibilityLabel("Renvoi")
                    }
                    // « Si » pour un compteur seulement : « Si à partir du 2ᵉ passage » ne se dit pas.
                    let cond = a.conditionJalon(j)
                    Text(Markdown.attribue((j.mesure == .compte ? "Si " + cond : cond.prefix(1).uppercased() + cond.dropFirst())
                                           + (j.texte.isEmpty ? "" : " : " + j.texte)))
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 2)
            }
            .onDelete { idx in ed.modifier(nil) { x in x.modifierBloc(blocId) { bl in bl.jalons.retirerSur(idx) } } }
            if b.jalons.count < Migration.jalonsMax {
                Button { ed.modifier(nil) { $0.ajouterJalon(blocId) } } label: { Label("Ajouter un jalon", systemImage: "plus").font(.ui(Mesure.tItem, .semibold)) }
                    .foregroundStyle(Color.Contrat.act)
            }
        } header: { Text("Jalons de boucle") } footer: {
            Text("Au seuil, la phrase est mise en avant en ambre dans la Conduite. L’app recopie la règle écrite, elle ne déduit rien. Un jalon sans texte n’est pas gardé.")
        }
    }

    // MARK: Suite

    @ViewBuilder
    private func suite(_ a: Aide, _ b: Bloc) -> some View {
        let cibles = a.blocs.filter { $0.nature != .revue && $0.id != blocId }
        Section {
            Picker("Mène à", selection: ed.bloc(blocId, { $0.suivant ?? "" }, defaut: "", { $0.suivant = $1.isEmpty ? nil : $1 })) {
                Text("Fin de l’algorithme").tag("")
                ForEach(cibles) { c in Text(nomDeBloc(c)).tag(c.id) }
            }
            if b.suivant != nil {
                TextField("Mot du bouton (« Continuer »)", text: ed.bloc(blocId, { $0.libelleSuivant ?? "" }, defaut: "", { $0.libelleSuivant = String($1.prefix(60)) }, cle: "nl:" + blocId), prompt: Text("Mot du bouton (« Continuer »)").foregroundStyle(Color.Contrat.ink2))
            }
            if !a.minuteurs.isEmpty {
                Picker("Lance en entrant", selection: ed.bloc(blocId, { $0.minuteur ?? "" }, defaut: "", { $0.minuteur = $1.isEmpty ? nil : $1 })) {
                    Text("rien").tag("")
                    ForEach(a.minuteurs) { m in Text(m.libelle.isEmpty ? "Sans nom" : m.libelle).tag(m.id) }
                }
            }
        } header: { Text("Ensuite") }
    }
}

/// Une étape : son registre en mot, le texte sur place, ce qu'elle fait en une phrase, ses réglages au bout.
struct LigneEtape: View {
    let ed: EditeurAide
    let blocId: String
    let rang: Int
    let item: Item
    let aide: Aide
    var focus: FocusState<String?>.Binding
    let ouvrirReglages: () -> Void
    @State private var selection: TextSelection?
    /// La coupe différée d'Entrée (`EditeurAide.lignesEnAttente`) : faite à la première pause de la frappe.
    @State private var coupe: Task<Void, Never>?
    @State private var trop: String?

    var body: some View {
        // Une étape seule est centrée sur sa rangée ; dès qu'elle porte autre chose, le réglage suit sa première ligne.
        let nue = item.niveau.mot == nil && item.attendu.isEmpty && marques.isEmpty
        HStack(alignment: nue ? .center : .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                // Le registre en mot et en signe, au-dessus de l'étape comme en session (règle 8).
                if let mot = item.niveau.mot {
                    Text((item.niveau == .critique ? "▲ " : "△ ") + mot).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(item.niveau.teinte)
                        .accessibilityLabel(mot)
                }
                TextField("Étape", text: texte, selection: $selection, axis: .vertical)
                    .focused(focus, equals: item.id)
                    // Effacer au début d'une étape nue : elle rejoint la précédente (A1269, `recollerEtape`). Au clavier
                    // physique (iPad, Mac) ; au clavier de l'écran, iOS ne signale pas l'effacement d'un champ au début.
                    .onKeyPress(.delete) { auDebut ? recoller() : .ignored }
                    // Rempli, le champ ne dit plus son invite : VoiceOver lirait le texte sans dire ce qu'il est.
                    .accessibilityLabel("Étape \(rang + 1)")
                    // Quitter le champ coupe ce qui attend, sans voler le focus au champ choisi.
                    .onChange(of: focus.wrappedValue, initial: true) { old, new in
                        if old == item.id, new != item.id { coupe?.cancel(); ed.couperEnAttente(item.id) }
                        // Ligne neuve (`initial` : la rangée peut naître avec le focus déjà posé) d'une coupe : le curseur là où il était, pas après la première lettre.
                        if new == item.id, let p = ed.prendreCurseur(item.id) { poserCurseur(p) }
                    }
                    .font(.ui(Mesure.tItem, .semibold))
                LongueurMax(texte: item.faire, max: Aide.etapeMax)
                if !item.attendu.isEmpty {
                    Text(item.attendu).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
                }
                let marques = self.marques
                if !marques.isEmpty {
                    Text(marques).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.act)
                        .fixedSize(horizontal: false, vertical: true)   // entier, sur plusieurs lignes (« compte « Adrénaline IM (… » coupé)
                }
                // `stepNote` : la remarque sous la ligne qu'elle vise (ambre = « on risque de se tromper »), jamais bloquante.
                // Comme `.li.ed-on .li-note` : seulement sur l'étape qu'on écrit.
                if focus.wrappedValue == item.id, let note = Relecture.noteEtape(item.faire) {
                    Text("△ Relecture — " + note).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.warn)
                        .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.Contrat.warnSoft)
                        .overlay(alignment: .leading) { Rectangle().fill(Color.Contrat.warnLine).frame(width: 3) }
                }
            }
            Button(action: ouvrirReglages) {
                Image(systemName: "slider.horizontal.3").font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.ink2)
                    .frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Réglages de l’étape")
        }
        .padding(.vertical, 2)
    }

    /// Ce que l'étape porte, en mots : ×2, ★, la coche qui compte ou lance, quand elle revient.
    private var marques: String {
        var m: [String] = []
        if item.doubleControle { m.append("×2 double contrôle") }
        if item.memoire { m.append("★ à ne pas oublier") }
        if let c = item.compte, let x = aide.compteurs.first(where: { $0.id == c }) { m.append("compte +\(Swift.max(1, x.pas)) \(x.libelle)") }
        if let t = item.lance, let x = aide.minuteurs.first(where: { $0.id == t }) { m.append("lance « \(x.libelle) »") }
        if let f = item.aPartirDe, let x = aide.compteurs.first(where: { $0.id == f.compteur }) { m.append("à partir de \(f.n) \(x.libelle)") }
        if let r = item.repetition { m.append(FeuilleEtape.motRepetition(r, item.tousLes)) }
        return m.joined(separator: ", ")
    }

    private var auDebut: Bool {
        if item.faire.isEmpty { return true }
        guard case .selection(let r)? = selection?.indices else { return false }
        return r.isEmpty && r.lowerBound == item.faire.startIndex
    }

    private func recoller() -> KeyPress.Result {
        var r: (rang: Int, curseur: Int)?
        let bloc = blocId, i = rang
        ed.modifier(nil) { r = $0.recollerEtape(bloc, i) }
        guard let r, let ids = ed.brouillon.bloc(bloc)?.items, ids.indices.contains(r.rang) else { return .ignored }
        focus.wrappedValue = ids[r.rang]
        return .handled
    }

    /// Poser le curseur maintenant, puis une fois encore après le système (qui place le sien au focus).
    private func poserCurseur(_ p: Int) {
        let t0 = ed.texteDe(item.id)
        selection = curseurA(p, dans: t0)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(60))
            // Seulement si rien n'a été tapé entre-temps : sinon la lettre passerait derrière le curseur.
            guard ed.texteDe(item.id) == t0 else { return }
            selection = curseurA(p, dans: t0)
        }
    }

    /// Le texte de l'étape. Entrée à la fin ouvre une étape vide dessous ; au milieu, la suite part dans l'étape neuve
    /// (`couperEtape`) ; un collage de plusieurs lignes en fait une étape par ligne (`stepLignes`).
    private var texte: Binding<String> {
        let id = item.id, bloc = blocId, i = rang
        return Binding(get: { trop ?? ed.texteDe(id) }, set: { v in
            recalerTrop(v, $trop)
            // Entrée ne change pas de champ pendant la frappe : la coupe et le focus d'un coup, à la première pause
            // (`differer`, essai iPad « Posvoie »). Le filet de `ecrireLigne` reste pour la touche qui tombe sur la coupe.
            let neuf = ed.ecrireLigne(id, v, cle: "e:" + id, differer: true) { a, lignes in
                var r = i, dernier: String?
                for l in lignes { r += 1; if let n = a.ajouterEtape(bloc, r, l) { dernier = n } }
                return dernier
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

// MARK: - La feuille de l'étape

/// LES RÉGLAGES D'UNE ÉTAPE SE LISENT COMME DES PHRASES (A1199) : « Cette étape est critique », « La cocher compte +1
/// Adrénaline », « On la propose un passage sur 2 ». Toucher une phrase ouvre ses choix sous elle ; choisir la referme.
/// Le rare est en pastilles « ＋ » : posé, il devient une rangée qu'on peut retirer.
struct FeuilleEtape: View {
    @Environment(\.dismiss) private var fermer
    @Environment(\.accessibilityReduceMotion) private var calme
    let ed: EditeurAide
    let id: String
    @State private var ouverte: Phrase?
    /// Les réglages rares demandés mais pas encore remplis.
    @State private var demandes: Set<Rare> = []

    enum Phrase { case importance, coche, moment }
    enum Rare: CaseIterable { case double, memoire, repere, revue, note }

    static func motRepetition(_ r: Repetition?, _ n: Int?) -> String {
        switch r {
        case nil: "à chaque passage"
        case .aEcheance: "à l’échéance d’un minuteur"
        case .uneFois: "une seule fois"
        case .auBesoin: "au besoin"
        case .unPassageSurN: "un passage sur \(n ?? 2)"
        }
    }

    var body: some View {
        let a = ed.brouillon
        NavigationStack {
            Form {
                Group {
                    if let it = a.item(id) { reglages(a, it) } else { Text("Cette étape n’existe plus.") }
                }
                .rangeePWA()
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.Contrat.amb)
            .font(.ui(Mesure.tItem, .regular))
            .navigationTitle("L’étape")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
        }
        .presentationDetents([.large])
    }

    /// Où est l'étape : son bloc et son rang.
    private func place(_ a: Aide) -> (String, Int)? { a.blocs.lazy.compactMap({ b in b.items?.firstIndex(of: id).map { (b.id, $0) } }).first }

    @ViewBuilder private func reglages(_ a: Aide, _ it: Item) -> some View {
        let ou = place(a)
        Section {
            TextField("Étape", text: ed.item(id, { $0.faire }, defaut: "", { $0.faire = $1 }, cle: "e:" + id), prompt: Text("Étape").foregroundStyle(Color.Contrat.ink2), axis: .vertical)
                .font(.ui(Mesure.tItem, .semibold))
            LongueurMax(texte: it.faire, max: Aide.etapeMax)
            TextField("Réponse attendue (facultative)", text: ed.item(id, { $0.attendu }, defaut: "", { $0.attendu = $1 }, cle: "ea:" + id), prompt: Text("Réponse attendue (facultative)").foregroundStyle(Color.Contrat.ink2), axis: .vertical)
            LongueurMax(texte: it.attendu, max: Aide.reponseMax)
        }
        // « Régler comme… » (A1199) : une étape du même nom ailleurs, réglée autrement, prête ses réglages.
        if let ou, let j = a.jumelle(ou.0, ou.1) {
            Section {
                Button {
                    ed.modifier(nil) { $0.reglerComme(ou.0, ou.1, source: j.item.id) }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Régler comme dans « \(j.bloc.titre.isEmpty ? "sans titre" : j.bloc.titre) »")
                            .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.act)
                        Text(Aide.Reglages(j.item).mots).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        Section {
            phrase(.importance, "Cette étape est", it.niveau == .critique ? "▲ critique" : (it.niveau == .vigilance ? "△ une vigilance" : "normale"))
            if ouverte == .importance {
                choix("normale", it.niveau == .ordinaire) { regler { $0.niveau = .ordinaire } }
                choix("△ une vigilance, là où l’on se trompe", it.niveau == .vigilance) { regler { $0.niveau = .vigilance } }
                choix("▲ critique, ce qui tue si on l’oublie", it.niveau == .critique) { regler { $0.niveau = .critique } }
            }
            if !a.minuteurs.isEmpty || !a.compteurs.isEmpty {
                phrase(.coche, "La cocher", cocheTexte(a, it))
                if ouverte == .coche {
                    choix("ne fait rien d’autre", it.lance == nil && it.compte == nil) { regler { $0.lance = nil; $0.compte = nil } }
                    ForEach(a.compteurs) { c in
                        let r = a.minuteurs.first { $0.id == c.relance }
                        choix("compte +\(Swift.max(1, c.pas)) \(Self.nom(c.libelle))" + (r.map { " et relance « \(Self.nom($0.libelle)) »" } ?? ""), it.compte == c.id) {
                            regler { $0.compte = c.id; $0.lance = nil }
                        }
                    }
                    ForEach(a.minuteurs) { m in
                        choix("lance « \(Self.nom(m.libelle)) »", it.lance == m.id) { regler { $0.lance = m.id; $0.compte = nil } }
                    }
                }
            }
            phrase(.moment, "On la propose", momentTexte(a, it))
            if ouverte == .moment { moment(a, it) }
        }
        rares(a, it)
        if let ou {
            Section {
                Button("Supprimer l’étape", role: .destructive) {
                    ed.modifier(nil) { $0.retirerEtape(ou.0, ou.1) }
                    fermer()
                }
                .foregroundStyle(Color.Contrat.crit)
            }
        }
    }

    // MARK: Les phrases

    private func phrase(_ p: Phrase, _ debut: String, _ fin: String) -> some View {
        Button { ouvrir(ouverte == p ? nil : p) } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(debut).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    Text(fin).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: ouverte == p ? "chevron.up" : "chevron.down").font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
            }
            .frame(minHeight: 48).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(debut + " " + fin)
        .accessibilityValue(ouverte == p ? "ouvert" : "")
    }

    /// Un choix sous sa phrase. `garde` : la phrase reste ouverte, un nombre se règle encore dessous.
    private func choix(_ mot: String, _ pris: Bool, garde: Bool = false, _ geste: @escaping () -> Void) -> some View {
        Button { geste(); if !garde { ouvrir(nil) } } label: {
            HStack(spacing: 8) {
                Text(mot).foregroundStyle(pris ? Color.Contrat.act : Color.Contrat.ink).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if pris { Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.act).accessibilityHidden(true) }
            }
            .padding(.leading, 14).frame(minHeight: 36).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(pris ? .isSelected : [])
    }

    private func ouvrir(_ p: Phrase?) { withAnimation(Mouvement.ou(Mouvement.moyen, calme: calme)) { ouverte = p } }
    private func regler(_ geste: @escaping (inout Item) -> Void) { ed.modifier(nil) { $0.modifierItem(id, geste) } }
    private static func nom(_ l: String) -> String { l.isEmpty ? "Sans nom" : l }

    @ViewBuilder private func moment(_ a: Aide, _ it: Item) -> some View {
        choix("à chaque passage", it.repetition == nil) { regler { $0.repetition = nil } }
        choix("un passage sur \(it.tousLes ?? 2)", it.repetition == .unPassageSurN, garde: true) {
            regler { $0.repetition = .unPassageSurN; if $0.tousLes == nil { $0.tousLes = 2 } }
        }
        if it.repetition == .unPassageSurN {
            Stepper("Un passage sur \(it.tousLes ?? 2)", value: ed.item(id, { $0.tousLes ?? 2 }, defaut: 2, { $0.tousLes = Swift.max(2, Swift.min(9, $1)) }), in: 2...9)
                .padding(.leading, 14)
        }
        choix("une seule fois", it.repetition == .uneFois) { regler { $0.repetition = .uneFois } }
        choix("au besoin", it.repetition == .auBesoin) { regler { $0.repetition = .auBesoin } }
        choix("à l’échéance d’un minuteur", it.repetition == .aEcheance) { regler { $0.repetition = .aEcheance } }
        if !a.compteurs.isEmpty {
            Picker("À partir de", selection: ed.item(id, { $0.aPartirDe?.compteur ?? "" }, defaut: "", { it, v in
                it.aPartirDe = v.isEmpty ? nil : Seuil(compteur: v, n: it.aPartirDe?.n ?? 3)
            })) {
                Text("la 1ʳᵉ fois").tag("")
                ForEach(a.compteurs) { c in Text(Self.nom(c.libelle)).tag(c.id) }
            }
            .padding(.leading, 14)
            if let s = it.aPartirDe {
                Stepper("quand il atteint \(s.n)", value: ed.item(id, { $0.aPartirDe?.n ?? 1 }, defaut: 1, { it, v in
                    if let c = it.aPartirDe?.compteur { it.aPartirDe = Seuil(compteur: c, n: Swift.max(1, Swift.min(99, v))) }
                }), in: 1...99)
                .padding(.leading, 14)
            }
        }
    }

    private func momentTexte(_ a: Aide, _ it: Item) -> String {
        let r = Self.motRepetition(it.repetition, it.tousLes)
        guard let s = it.aPartirDe, let c = a.compteurs.first(where: { $0.id == s.compteur }) else { return r }
        return "quand « \(Self.nom(c.libelle)) » atteint \(s.n), puis \(r)"
    }

    /// `sstCocheTxt` : ce que fait la coche, en mots.
    private func cocheTexte(_ a: Aide, _ it: Item) -> String {
        var mots: [String] = []
        if let c = it.compte, let n = a.compteurs.first(where: { $0.id == c }) {
            mots.append("compte +\(Swift.max(1, n.pas)) \(Self.nom(n.libelle))")
            if let r = a.minuteurs.first(where: { $0.id == n.relance }) { mots.append("relance « \(Self.nom(r.libelle)) »") }
        }
        if let t = it.lance, let m = a.minuteurs.first(where: { $0.id == t }) {
            mots.append("lance « \(Self.nom(m.libelle)) »" + (m.nature == .cycle ? ", \(EditeurOutils.duree(m.secondes))" : ""))
        }
        return mots.isEmpty ? "ne fait rien d’autre" : mots.joined(separator: " et ")
    }

    // MARK: Le rare

    private func pose(_ r: Rare, _ it: Item) -> Bool {
        if demandes.contains(r) { return true }
        return switch r {
        case .double: it.doubleControle
        case .memoire: it.memoire
        case .repere: it.repereLie != nil
        case .revue: it.revue != nil
        case .note: !it.note.isEmpty
        }
    }

    @ViewBuilder private func rares(_ a: Aide, _ it: Item) -> some View {
        let reperes = a.items(de: .reperes).filter(\.ecrit), revues = a.blocs.filter { $0.nature == .revue }
        let possibles = Rare.allCases.filter { ($0 != .repere || !reperes.isEmpty) && ($0 != .revue || !revues.isEmpty) }
        let la = possibles.filter { pose($0, it) }, reste = possibles.filter { !pose($0, it) }
        if !la.isEmpty {
            Section {
                ForEach(la, id: \.self) { r in
                    HStack(spacing: 8) {
                        switch r {
                        case .double: Text("×2 À vérifier à deux, l’un annonce, l’autre répond").frame(maxWidth: .infinity, alignment: .leading)
                        case .memoire: Text("★ Rappelée dans « À ne pas oublier »").frame(maxWidth: .infinity, alignment: .leading)
                        case .repere:
                            Picker("Rappelle", selection: ed.item(id, { $0.repereLie ?? "" }, defaut: "", { $0.repereLie = $1.isEmpty ? nil : $1 })) {
                                Text("à choisir").tag("")
                                ForEach(reperes) { x in Text(x.faire).tag(x.id) }
                            }
                        case .revue:
                            Picker("Ouvre la revue", selection: ed.item(id, { $0.revue ?? "" }, defaut: "", { $0.revue = $1.isEmpty ? nil : $1 })) {
                                Text("à choisir").tag("")
                                ForEach(revues) { b in Text(nomDeBloc(b)).tag(b.id) }
                            }
                        case .note:
                            TextField("Note", text: ed.item(id, { $0.note }, defaut: "", { $0.note = $1 }, cle: "en:" + id), prompt: Text("Une précision lue sous l’étape").foregroundStyle(Color.Contrat.ink2), axis: .vertical).accessibilityLabel("Note")
                            LongueurMax(texte: it.note, max: Aide.noteMax)
                        }
                        Button { retirer(r) } label: {
                            Image(systemName: "xmark.circle.fill").font(.system(size: 18)).foregroundStyle(Color.Contrat.ink3)
                                .frame(width: 44, height: 44).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Retirer ce réglage")
                    }
                }
            }
        }
        if !reste.isEmpty {
            Section {
                ALaLigne(ecart: 8) {
                    ForEach(reste, id: \.self) { r in
                        Button { ajouter(r) } label: { Label(motDuRare(r), systemImage: "plus") }
                            .buttonStyle(.pwaContour).controlSize(.small)
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
    }

    private func motDuRare(_ r: Rare) -> String {
        switch r {
        case .double: "À vérifier à deux"
        case .memoire: "À ne pas oublier"
        case .repere: "Rappeler un repère"
        case .revue: "Ouvrir une revue"
        case .note: "Une note"
        }
    }
    private func ajouter(_ r: Rare) {
        switch r {
        case .double: regler { $0.doubleControle = true }
        case .memoire: regler { $0.memoire = true }
        default: demandes.insert(r)
        }
    }
    private func retirer(_ r: Rare) {
        demandes.remove(r)
        switch r {
        case .double: regler { $0.doubleControle = false }
        case .memoire: regler { $0.memoire = false }
        case .repere: regler { $0.repereLie = nil }
        case .revue: regler { $0.revue = nil }
        case .note: regler { $0.note = "" }
        }
    }
}

/// Des pastilles l'une après l'autre, qui passent à la ligne.
struct ALaLigne: Layout {
    var ecart: CGFloat = 8

    private func rangs(_ largeur: CGFloat, _ s: Subviews) -> (cadres: [CGRect], taille: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, h: CGFloat = 0, l: CGFloat = 0, out: [CGRect] = []
        for v in s {
            let t = v.sizeThatFits(ProposedViewSize(width: largeur, height: nil))
            if x > 0, x + t.width > largeur { x = 0; y += h + ecart; h = 0 }
            out.append(CGRect(x: x, y: y, width: Swift.min(t.width, largeur), height: t.height))
            x += t.width + ecart; h = Swift.max(h, t.height); l = Swift.max(l, x - ecart)
        }
        return (out, CGSize(width: Swift.min(l, largeur), height: y + h))
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews s: Subviews, cache _: inout ()) -> CGSize {
        rangs(p.width ?? .infinity, s).taille
    }
    func placeSubviews(in b: CGRect, proposal _: ProposedViewSize, subviews s: Subviews, cache _: inout ()) {
        for (v, r) in zip(s, rangs(b.width, s).cadres) {
            v.place(at: CGPoint(x: b.minX + r.minX, y: b.minY + r.minY), proposal: ProposedViewSize(width: r.width, height: r.height))
        }
    }
}

// MARK: - Les feuilles du minuteur et du compteur

extension EditeurAide {
    func minuteur<T: Sendable>(_ id: String, _ lire: @escaping @Sendable (Minuteur) -> T, defaut: T, _ ecrire: @escaping @Sendable (inout Minuteur, T) -> Void, cle: String? = nil) -> Binding<T> {
        Binding(get: { self.brouillon.minuteurs.first { $0.id == id }.map(lire) ?? defaut },
                set: { v in self.modifier(cle) { a in if let k = a.minuteurs.firstIndex(where: { $0.id == id }) { ecrire(&a.minuteurs[k], v) } } })
    }
    func compteur<T: Sendable>(_ id: String, _ lire: @escaping @Sendable (Compteur) -> T, defaut: T, _ ecrire: @escaping @Sendable (inout Compteur, T) -> Void, cle: String? = nil) -> Binding<T> {
        Binding(get: { self.brouillon.compteurs.first { $0.id == id }.map(lire) ?? defaut },
                set: { v in self.modifier(cle) { a in if let k = a.compteurs.firstIndex(where: { $0.id == id }) { ecrire(&a.compteurs[k], v) } } })
    }
}

/// Ce que la session montrera de ce minuteur : son nom court s'il en a un, et le temps au départ.
struct ApercuMinuteur: View {
    let minuteur: Minuteur
    var body: some View {
        let court = (minuteur.court ?? "").trimmingCharacters(in: .whitespaces)
        let nom = court.isEmpty ? Libelle.parties(minuteur.libelle).nom : court
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(duree(TimeInterval(minuteur.nature == .cycle ? minuteur.secondes : 0))).font(.ui(Mesure.tVal, .semibold)).monospacedDigit()
            Text(nom.isEmpty ? "Sans nom" : nom).foregroundStyle(Color.Contrat.ink2)
        }
        .foregroundStyle(Color.Contrat.ink)
        .accessibilityElement(children: .combine)
    }
}

struct FeuilleMinuteur: View {
    @Environment(\.dismiss) private var fermer
    let ed: EditeurAide
    let id: String

    var body: some View {
        let a = ed.brouillon
        NavigationStack {
            Form {
                Group {
                if let m = a.minuteurs.first(where: { $0.id == id }) {
                    Section("En session, la barre dira") { ApercuMinuteur(minuteur: m) }
                    Section {
                        TextField("Nom (« Cycle RCP »)", text: ed.minuteur(id, { $0.libelle }, defaut: "", { $0.libelle = String($1.prefix(80)) }, cle: "tl:" + id), prompt: Text("Nom (« Cycle RCP »)").foregroundStyle(Color.Contrat.ink2))
                            .font(.ui(Mesure.tItem, .semibold))
                        Picker("Sorte", selection: ed.minuteur(id, { $0.nature }, defaut: .cycle, { m, v in
                            m.nature = v
                            if v == .cycle, m.secondes <= 0 { m.secondes = 120 }
                            if v == .chronometre { m.secondes = 0; m.boucle = false }
                        })) {
                            Text("Compte à rebours").tag(Minuteur.Nature.cycle)
                            Text("Chronomètre").tag(Minuteur.Nature.chronometre)
                        }
                        .pickerStyle(.segmented)
                    }
                    if m.nature == .cycle {
                        Section {
                            Stepper("Durée : \(EditeurOutils.duree(m.secondes))", value: ed.minuteur(id, { $0.secondes }, defaut: 120, { $0.secondes = Swift.max(5, Swift.min(86400, $1)) }),
                                    in: 5...86400, step: m.secondes < 60 ? 5 : (m.secondes < 600 ? 30 : 60))
                            // U33 : des durées toutes faites, comme la PWA (le pas à pas reste pour le reste).
                            Menu {
                                ForEach([30, 60, 120, 180, 240, 300, 600, 900], id: \.self) { sec in
                                    Button(EditeurOutils.duree(sec)) { ed.minuteur(id, { $0.secondes }, defaut: 120, { $0.secondes = $1 }).wrappedValue = sec }
                                }
                            } label: {
                                // Un Menu en rangée de Form ne répond que sur son libellé : toute la largeur (essai iPhone).
                                Text("Durées courantes").frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                            }
                            Toggle("Se relance à l’échéance (cycle)", isOn: ed.minuteur(id, { $0.boucle }, defaut: false, { $0.boucle = $1 }))
                            TextField("À l’échéance, l’action annoncée (« Analyser le rythme »)", text: ed.minuteur(id, { $0.aEcheance }, defaut: "", { $0.aEcheance = String($1.prefix(80)) }, cle: "td:" + id), prompt: Text("À l’échéance, l’action annoncée (« Analyser le rythme »)").foregroundStyle(Color.Contrat.ink2))
                        } header: { Text("Durée") }
                        Section {
                            Picker("Signal avant la fin", selection: ed.minuteur(id, { $0.signalAvant ?? 0 }, defaut: 0, { $0.signalAvant = $1 == 0 ? nil : $1 })) {
                                Text("aucun").tag(0)
                                ForEach([5, 10, 15, 20, 30], id: \.self) { Text("\($0) s").tag($0) }
                            }
                            Picker("Métronome", selection: ed.minuteur(id, { $0.metronome ?? 0 }, defaut: 0, { $0.metronome = $1 == 0 ? nil : $1 })) {
                                Text("aucun").tag(0)
                                // U33 : une valeur venue d'ailleurs (105) reste choisie au lieu d'un choix vide.
                                ForEach(EditeurOutils.avec([60, 80, 100, 110, 120, 140, 160], m.metronome), id: \.self) { Text("\($0) / min").tag($0) }
                            }
                            // A2003 : l'auteur marque un minuteur « vital » ; il sonne alors même en silencieux, app pas au
                            // premier plan (alarme du système). Montré depuis que la PWA garde le champ (A1543).
                            if AlarmesVitales.marquageVisible {
                                Toggle(isOn: ed.minuteur(id, { $0.vital }, defaut: false, { m, v in
                                    m.vital = v
                                    if v { Task { await AlarmesVitales.demander() } }   // la demande, à l'édition plutôt qu'en soin
                                })) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Vital : sonne même en silencieux")
                                        // Le refus d'iOS prend la place de l'explication, sous les yeux de qui vient de toucher : écrit
                                        // dessous, il naissait hors de l'écran (iPhone, 30/12). Rien ne bouge, l'interrupteur non plus.
                                        if m.vital && EtatAlarmes.partage.vitalesRefusees {
                                            Text("△ Alarmes refusées par iOS : ce minuteur ne sonnera pas en silencieux si vous quittez l’app. Réglages › Aides cognitives › Alarmes.")
                                                .font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.warn)
                                        } else {
                                            Text("Écran verrouillé ou autre app : une alarme du système, à arrêter. App ouverte : le son habituel.")
                                                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                                        }
                                    }
                                }
                            }
                        } header: { Text("Sons") }
                        Section {
                            TextField("Bouton d’arrêt (« RACS »)", text: ed.minuteur(id, { $0.arret ?? "" }, defaut: "", { $0.arret = $1.isEmpty ? nil : String($1.prefix(24)) }, cle: "th:" + id), prompt: Text("Bouton d’arrêt (« RACS »)").foregroundStyle(Color.Contrat.ink2))
                            if m.arret != nil {
                                TextField("Reprise (« Nouvel arrêt »)", text: ed.minuteur(id, { $0.reprise ?? "" }, defaut: "", { $0.reprise = $1.isEmpty ? nil : String($1.prefix(24)) }, cle: "tr:" + id), prompt: Text("Reprise (« Nouvel arrêt »)").foregroundStyle(Color.Contrat.ink2))
                                Picker("L’arrêt mène à", selection: ed.minuteur(id, { $0.arretVers ?? "" }, defaut: "", { $0.arretVers = $1.isEmpty ? nil : $1 })) {
                                    Text("rester sur le bloc").tag("")
                                    ForEach(a.blocs.filter { $0.nature != .revue }) { b in Text(nomDeBloc(b)).tag(b.id) }
                                }
                                Picker("La reprise mène à", selection: ed.minuteur(id, { $0.repriseVers ?? "" }, defaut: "", { $0.repriseVers = $1.isEmpty ? nil : $1 })) {
                                    Text("le bloc d’où l’on venait").tag("")
                                    ForEach(a.blocs.filter { $0.nature != .revue }) { b in Text(nomDeBloc(b)).tag(b.id) }
                                }
                            }
                        } header: { Text("Arrêt du cycle") } footer: { Text("Réservé à l’urgence vitale : le bouton se maintient pour arrêter le cycle et note l’heure.") }
                    }
                    Section {
                        TextField("Nom court pour la capsule (facultatif)", text: ed.minuteur(id, { $0.court ?? "" }, defaut: "", { $0.court = $1.isEmpty ? nil : String($1.prefix(14)) }, cle: "ts:" + id), prompt: Text("Nom court pour la capsule (facultatif)").foregroundStyle(Color.Contrat.ink2))
                    } footer: { Text("Sans nom court, l’app abrège le nom quand la place manque.") }
                } else {
                    Text("Ce minuteur n’existe plus.")
                }
            }
                .rangeePWA()
            }
            .scrollContentBackground(.hidden)
            // Clavier ouvert (le nom), la feuille défile encore et un glisser le ferme : « Vital » est plus bas.
            .scrollDismissesKeyboard(.interactively)
            .background(Color.Contrat.amb)
            .font(.ui(Mesure.tItem, .medium))
            .navigationTitle(a.minuteurs.first { $0.id == id }?.nature == .chronometre ? "Chronomètre" : "Minuteur")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
        }
    }
}

struct FeuilleCompteur: View {
    @Environment(\.dismiss) private var fermer
    let ed: EditeurAide
    let id: String

    var body: some View {
        let a = ed.brouillon
        NavigationStack {
            Form {
                Group {
                if let c = a.compteurs.first(where: { $0.id == id }) {
                    Section {
                        TextField("Nom (« Adrénaline »)", text: ed.compteur(id, { $0.libelle }, defaut: "", { $0.libelle = String($1.prefix(80)) }, cle: "cl:" + id), prompt: Text("Nom (« Adrénaline »)").foregroundStyle(Color.Contrat.ink2))
                            .font(.ui(Mesure.tItem, .semibold))
                        Stepper("Chaque ＋ ajoute \(Swift.max(1, c.pas))", value: ed.compteur(id, { $0.pas }, defaut: 1, { $0.pas = Swift.max(1, Swift.min(99, $1)) }), in: 1...99)
                        Stepper("Départ à \(c.depart)", value: ed.compteur(id, { $0.depart }, defaut: 0, { $0.depart = Swift.max(0, Swift.min(999, $1)) }), in: 0...999)
                    }
                    if !a.minuteurs.isEmpty {
                        Section {
                            Picker("Chaque ＋ relance", selection: ed.compteur(id, { $0.relance }, defaut: "", { $0.relance = $1 })) {
                                Text("aucun minuteur").tag("")
                                ForEach(a.minuteurs) { m in Text(m.libelle.isEmpty ? "Sans nom" : m.libelle).tag(m.id) }
                            }
                        } footer: { Text("Le minuteur relancé donne le délai avant le geste suivant.") }
                    }
                    Section {
                        TextField("Nom court pour la capsule (facultatif)", text: ed.compteur(id, { $0.court ?? "" }, defaut: "", { $0.court = $1.isEmpty ? nil : String($1.prefix(14)) }, cle: "cs:" + id), prompt: Text("Nom court pour la capsule (facultatif)").foregroundStyle(Color.Contrat.ink2))
                    }
                } else {
                    Text("Ce compteur n’existe plus.")
                }
            }
                .rangeePWA()
            }
            .scrollContentBackground(.hidden)
            .background(Color.Contrat.amb)
            .font(.ui(Mesure.tItem, .medium))
            .navigationTitle("Compteur")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
        }
    }
}

// MARK: - Versions précédentes (A661, A1004)

struct VersionsAide: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let ed: EditeurAide
    @State private var aRestaurer: Bibliotheque.Version?
    @State private var comparee: String?

    var body: some View {
        let V = bibliotheque.versions(de: ed.brouillon.id)
        let partagee = ed.brouillon.commun.bibliotheque != nil
        NavigationStack {
            List {
                Group {
                if V.isEmpty {
                    Text("Aucune version précédente conservée.").foregroundStyle(Color.Contrat.ink2)
                }
                ForEach(V) { v in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Date(timeIntervalSince1970: v.date / 1000).formatted(date: .abbreviated, time: .shortened))
                                    .font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                                let o = v.origineTexte(partagee: partagee)
                                if !o.isEmpty { Text(o).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2) }
                            }
                            Spacer()
                            Button(comparee == v.id ? "Masquer" : "Comparer") { comparee = comparee == v.id ? nil : v.id }
                                .buttonStyle(.pwaContour).controlSize(.small)
                            Button("Restaurer") { aRestaurer = v }.buttonStyle(.pwaContour).controlSize(.small)
                        }
                        if comparee == v.id { ComparaisonVersion(actuelle: ed.brouillon, ancienne: v.lue) }
                    }
                }
                Section {} footer: {
                    Text("Une version est gardée avant chaque séance de modification. Elles restent sur cet appareil.")
                }
            }
                .rangeePWA()
            }
            .scrollContentBackground(.hidden)
            .background(Color.Contrat.amb)
            .navigationTitle("Versions précédentes")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .alert("Restaurer cette version ?", isPresented: Binding(get: { aRestaurer != nil }, set: { if !$0 { aRestaurer = nil } }), presenting: aRestaurer) { v in
                Button("Restaurer") {
                    ed.enregistrer()
                    if let a = bibliotheque.restaurer(version: v) { ed.remplacer(a) }
                    fermer()
                }
                Button("Annuler", role: .cancel) {}
            } message: { _ in Text("La version actuelle sera remplacée, et gardée à son tour.") }
        }
    }
}

/// A1005 : les versions précédentes d'un protocole, même fenêtre que celles d'une aide.
struct VersionsProtocole: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let ed: EditeurProtocole
    @State private var aRestaurer: Bibliotheque.Version?
    @State private var comparee: String?

    var body: some View {
        let V = bibliotheque.versions(de: ed.brouillon.id)
        let partagee = ed.brouillon.commun.bibliotheque != nil
        NavigationStack {
            List {
                Group {
                if V.isEmpty {
                    Text("Aucune version précédente conservée.").foregroundStyle(Color.Contrat.ink2)
                }
                ForEach(V) { v in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Date(timeIntervalSince1970: v.date / 1000).formatted(date: .abbreviated, time: .shortened))
                                    .font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
                                let o = v.origineTexte(partagee: partagee)
                                if !o.isEmpty { Text(o).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2) }
                            }
                            Spacer()
                            Button(comparee == v.id ? "Masquer" : "Comparer") { comparee = comparee == v.id ? nil : v.id }
                                .buttonStyle(.pwaContour).controlSize(.small)
                            Button("Restaurer") { aRestaurer = v }.buttonStyle(.pwaContour).controlSize(.small)
                        }
                        if comparee == v.id { ComparaisonVersion(actuelle: ed.brouillon, ancienne: v.lueProtocole) }
                    }
                }
                Section {} footer: {
                    Text("Une version est gardée avant chaque séance de modification. Elles restent sur cet appareil.")
                }
            }
                .rangeePWA()
            }
            .scrollContentBackground(.hidden)
            .background(Color.Contrat.amb)
            .navigationTitle("Versions précédentes")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .alert("Restaurer cette version ?", isPresented: Binding(get: { aRestaurer != nil }, set: { if !$0 { aRestaurer = nil } }), presenting: aRestaurer) { v in
                Button("Restaurer") {
                    ed.enregistrer()
                    if let p = bibliotheque.restaurerProtocole(version: v) { ed.remplacer(p) }
                    fermer()
                }
                Button("Annuler", role: .cancel) {}
            } message: { _ in Text("La version actuelle sera remplacée, et gardée à son tour.") }
        }
    }
}

/// `diffFiches` : ce que RESTAURER cette version changerait par rapport à l'aide actuelle, en lignes « + » et « − ».
struct ComparaisonVersion: View {
    let diff: (retablirait: [String], supprimerait: [String], reste: String?)?
    init(actuelle: Aide, ancienne: Aide?) { diff = ancienne.map { actuelle.comparer(avec: $0) } }
    /// A1005 : la même comparaison pour un protocole (`flattenProtocol`).
    init(actuelle: Protocole, ancienne: Protocole?) { diff = ancienne.map { actuelle.comparer(avec: $0) } }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let d = diff {
                if d.retablirait.isEmpty && d.supprimerait.isEmpty {
                    Text((d.reste ?? "Aucune différence de contenu.") + " Les images ne sont pas comparées.")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                } else {
                    if !d.retablirait.isEmpty {
                        Text("Restaurer rétablirait :").font(.ui(Mesure.tMeta, .bold)).foregroundStyle(Color.Contrat.ink)
                        ForEach(d.retablirait, id: \.self) { l in
                            Text(Markdown.attribue("+ " + l)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.act).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if !d.supprimerait.isEmpty {
                        Text("Restaurer supprimerait :").font(.ui(Mesure.tMeta, .bold)).foregroundStyle(Color.Contrat.ink)
                        ForEach(d.supprimerait, id: \.self) { l in
                            Text(Markdown.attribue("− " + l)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Text("Images non comparées. La version actuelle est sauvegardée avant toute restauration.")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        // C'est la phrase qui rassure : elle passe à la ligne, jamais coupée par « … » (essai iPhone).
                        .lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("△ Version illisible.").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.warn)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.r1))
    }
}

/// Les gestes d'une liste, bornés au contenu du moment : le geste et le contenu peuvent se croiser d'une image.
extension Array {
    mutating func retirerSur(_ idx: IndexSet) {
        let n = count
        remove(atOffsets: idx.filteredIndexSet { $0 < n })
    }
    mutating func deplacerSur(_ de: IndexSet, vers: Int) {
        let n = count
        guard vers >= 0, vers <= n, de.allSatisfy({ $0 < n }) else { return }
        move(fromOffsets: de, toOffset: vers)
    }
}

/// La position du curseur d'un champ, en caractères (`nil` : aucune sélection connue).
func positionCurseur(_ sel: TextSelection?, dans t: String) -> Int? {
    // Une sélection d'AVANT une coupe ou une fusion peut finir au-delà du texte : la lire dans `t` arrêterait l'app.
    guard case .selection(let r)? = sel?.indices, r.lowerBound <= t.endIndex else { return nil }
    let u = min(max(0, r.lowerBound.utf16Offset(in: t)), t.utf16.count)
    return t[..<String.Index(utf16Offset: u, in: t)].count
}

/// Le curseur posé à `position` caractères dans `t`.
func curseurA(_ position: Int, dans t: String) -> TextSelection {
    TextSelection(insertionPoint: t.index(t.startIndex, offsetBy: min(max(0, position), t.count)))
}
