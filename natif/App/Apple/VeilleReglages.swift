import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

private func nb(_ n: Int, _ mot: String) -> String { "\(n)\u{a0}\(mot)\(n > 1 ? "s" : "")" }

/// « VEILLE ET IA » (A865, A945, A1033) : la veille et sa seule pause, la révision, et votre IA (A2203).
struct VeilleEtIAView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(RechercheVeille.self) private var recherche
    @Environment(ServiceIA.self) private var service

    var body: some View {
        let v = bibliotheque.veille, tourne = v.active && !v.enPause(Suivi.aujourdhui())
        List {
            Section {
                if v.active {
                    VStack(alignment: .leading, spacing: 10) {
                        RangeeReglage(titre: "Veille des parutions", sous: etat(v))
                        Picker("Veille des parutions", selection: pause) {
                            Text("Active").tag(0); Text("Pause 7 jours").tag(1); Text("En pause").tag(2)
                        }
                        .pickerStyle(.segmented).labelsHidden()
                    }
                    .padding(.vertical, 4)
                    NavigationLink(value: PageVeille.reglages) {
                        let C = bibliotheque.calculVeille
                        RangeeReglage(titre: "Réglages de veille", sous: "\(nb(v.suivies.count, "société"))\u{a0}· \(nb(C.regles.count, "élément")) suivi\(C.regles.count > 1 ? "s" : "")")
                    }
                } else {
                    RangeeReglage(titre: "Veille des parutions", sous: "Éteinte, rien n’est envoyé")
                    GesteReglage(titre: "Activer la veille") {
                        withAnimation(Mouvement.moyen) { bibliotheque.reglerVeille { $0.active = true } }
                        Task { await recherche.chercher() }
                    }
                }
            } header: { TeteReglages("Veille") } footer: {
                NoteReglages(v.active ? "Ce qui paraît sur vos aides se lit dans Travail, onglet Veille."
                             : "La recherche envoie à PubMed les mots du titre de chaque aide et, pour un protocole à plusieurs sujets, ses titres de sections. La HAS et la revue de la SFMU ne reçoivent que l’adresse IP de cet appareil. Le texte de vos aides ne part pas.")
            }
            .rangeePWA()
            Section {
                Toggle(isOn: Binding(get: { bibliotheque.ia.revision }, set: { o in bibliotheque.reglerIA { $0.revision = o } })) {
                    RangeeReglage(titre: "Révision", sous: "La page «\u{a0}Apprendre\u{a0}»")
                }
            } header: { TeteReglages("Apprendre") }
            .rangeePWA()
            SectionsIA()
            if tourne || bibliotheque.ia.active {
                Section {
                    GesteReglage(titre: "Tout mettre en pause") {
                        withAnimation(Mouvement.moyen) {
                            if tourne { bibliotheque.reglerVeille { $0.pause = "inf" } }
                            bibliotheque.reglerIA { $0.active = false }
                        }
                    }
                }
                .rangeePWA()
            }
        }
        .pageDeReglages("Veille et IA")
        .task { await service.relire() }   // un autre appareil a pu changer ce qui est branché
    }

    private func etat(_ v: EtatVeille) -> String {
        if v.enPause(Suivi.aujourdhui()) { return v.pause == "inf" ? "En pause" : "En pause jusqu’au " + SuiviView.date(v.pause) }
        return recherche.occupee ? "Recherche en cours…" : v.at > 0 ? "Vérifiée le " + SuiviView.jour(v.at) : "Pas encore vérifiée"
    }
    private var pause: Binding<Int> {
        Binding(get: {
            let v = bibliotheque.veille
            return !v.enPause(Suivi.aujourdhui()) ? 0 : v.pause == "inf" ? 2 : 1
        }, set: { n in
            bibliotheque.reglerVeille { $0.pause = n == 0 ? "" : n == 2 ? "inf" : Suivi.aujourdhui(Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now) }
            if n == 0 { Task { await recherche.chercher() } }
        })
    }
}

/// « RÉGLAGES DE VEILLE » (A945) : où chercher, les sociétés, et la porte des éléments.
struct ReglagesVeilleView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(RechercheVeille.self) private var recherche
    @State private var ajouter = false

    var body: some View {
        let v = bibliotheque.veille, C = bibliotheque.calculVeille, pause = v.enPause(Suivi.aujourdhui())
        let n = C.els.filter { C.section($0) == .aRegler }.count, suivis = C.els.filter { [.auto, .main].contains(C.section($0)) }.count
        List {
            Section {
                GesteReglage(titre: "Vérifier maintenant") { Task { await recherche.chercher(force: true) } }.disabled(pause || recherche.occupee)
            } footer: {
                NoteReglages(recherche.occupee ? "Recherche en cours…" + (recherche.pas.map { " \($0.fait) sur \($0.sur)" } ?? "")
                             : pause ? "La veille est en pause."
                             : recherche.panne ? "PubMed n’a pas répondu." : v.at > 0 ? "Dernière recherche le " + SuiviView.jour(v.at) : "Pas encore de recherche")
            }
            .rangeePWA()
            Section {
                NavigationLink(value: PageVeille.elements) {
                    RangeeReglage(titre: "Éléments suivis",
                                  sous: C.els.isEmpty ? "Aucune aide ni aucun protocole validé à suivre" : "\(suivis) suivi\(suivis > 1 ? "s" : "") sur \(C.els.count)" + (n > 0 ? "\u{a0}· △ \(n) à régler" : ""))
                }
            }
            .rangeePWA()
            Section {
                Picker("Où chercher", selection: Binding(get: { v.toutes }, set: { t in
                    bibliotheque.reglerVeille { $0.toutes = t }; Task { await recherche.chercher() }
                })) {
                    Text("Revues suivies").tag(false); Text("Toutes les revues").tag(true)
                }
                .pickerStyle(.segmented).labelsHidden()
            } header: { TeteReglages("Où chercher") } footer: {
                NoteReglages("Les recommandations sont cherchées dans tout PubMed, quel que soit ce choix. «\u{a0}Toutes les revues\u{a0}» y ajoute les méta-analyses et les essais de toutes les revues.")
            }
            .rangeePWA()
            Section {
                ForEach(v.societes, id: \.id) { s in societe(s, v.suivies.contains(s.id)) }
                GesteReglage(titre: "Ajouter une revue ou une société", icone: "plus") { ajouter = true }.disabled(v.ajoutees.count >= 20)
            } header: { TeteReglages("Sociétés suivies") }
            .rangeePWA()
        }
        .pageDeReglages("Réglages de veille")
        .sheet(isPresented: $ajouter) { AjouterSourceFeuille().couvreLaFenetre() }
    }

    private func societe(_ s: SocieteVeille, _ on: Bool) -> some View {
        let sous = !s.ta.isEmpty ? "Revue\u{a0}: \(s.ta), par PubMed" : s.id == "has" ? "Recommandations et guides, par son flux"
            : s.id == "sfmu" ? "Annales françaises de médecine d’urgence, par Crossref" : "Pas de revue dans PubMed\u{a0}: par lien"
        let ajoutee = v(s.id)
        return Toggle(isOn: Binding(get: { on }, set: { o in
            withAnimation(Mouvement.court) { bibliotheque.reglerVeille { if o { if !$0.suivies.contains(s.id) { $0.suivies.append(s.id) } } else { $0.suivies.removeAll { $0 == s.id } } } }
        })) { RangeeReglage(titre: s.nom, sous: sous) }
        .contextMenu {
            if let u = URL(string: s.url), !s.url.isEmpty { Link(destination: u) { Label("Ouvrir le site", systemImage: "safari") } }
            if ajoutee { Button("Retirer", systemImage: "trash", role: .destructive) { retirer(s) }.tint(Color.Contrat.crit) }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if ajoutee { Button("Retirer", systemImage: "trash") { retirer(s) }.tint(Color.Contrat.crit) }
        }
    }
    private func v(_ id: String) -> Bool { bibliotheque.veille.ajoutees.contains { $0.id == id } }
    private func retirer(_ s: SocieteVeille) {
        withAnimation(Mouvement.moyen) { bibliotheque.reglerVeille { $0.ajoutees.removeAll { $0.id == s.id }; $0.suivies.removeAll { $0 == s.id } } }
    }
}

/// « Ajouter une source » (A863) : un nom, et sa revue, que PubMed reconnaît ; sans revue, un lien vers son site.
struct AjouterSourceFeuille: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(RechercheVeille.self) private var recherche
    @Environment(\.dismiss) private var fermer
    @State private var nom = ""
    @State private var revue = ""
    @State private var site = ""
    @State private var trouvee: RechercheVeille.Revue?
    @State private var dit = ""
    @State private var alerte = false
    @State private var cherche = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ChampUneLigne(invite: "EUSEM", texte: $nom).accessibilityLabel("Son nom")
                } header: { TeteReglages("Son nom") }
                .rangeePWA()
                Section {
                    ChampUneLigne(invite: "European Journal of Emergency Medicine", texte: $revue).accessibilityLabel("Sa revue")
                        .autocorrectionDisabled()
                    Button(cherche ? "Recherche dans PubMed…" : "Chercher dans PubMed") { chercher() }
                        .foregroundStyle(Color.Contrat.act).disabled(cherche || Veille.terme(revue).count < 3)
                } header: { TeteReglages("Sa revue, par son nom ou son abréviation") } footer: {
                    if !dit.isEmpty { NoteReglages(Text((alerte ? "△ " : "✓ ") + dit).foregroundStyle(alerte ? Color.Contrat.warn : Color.Contrat.ink2)) }
                }
                .rangeePWA()
                Section {
                    ChampUneLigne(invite: "https://", texte: $site).accessibilityLabel("Son site").autocorrectionDisabled()
                        #if os(iOS)
                        .keyboardType(.URL).textInputAutocapitalization(.never)
                        #endif
                } header: { TeteReglages("Son site, si vous voulez le lien") } footer: {
                    NoteReglages("Sans revue dans PubMed, la société est suivie par un lien vers son site.")
                }
                .rangeePWA()
            }
            .formStyle(.grouped).listePWA().font(.ui(Mesure.tItem, .regular))
            .navigationTitle("Ajouter une source")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) { Button("Ajouter") { ajouter() } }
            }
            .onChange(of: revue) { _, _ in trouvee = nil; dit = ""; alerte = false }
        }
    }

    private func chercher() {
        let q = revue
        cherche = true
        Task {
            let r = await recherche.revue(q)
            cherche = false
            guard q == revue else { return }
            switch r {
            case .trouve(let t):
                trouvee = t; alerte = false
                dit = "Trouvée\u{a0}: \(t.nom.isEmpty ? t.ta : t.nom)" + (t.nom.isEmpty || t.nom == t.ta ? "" : " (\(t.ta))") + (t.articles > 0 ? "\u{a0}· \(t.articles) article\(t.articles > 1 ? "s" : "")" : "")
            case .rien: alerte = true; dit = "PubMed ne connaît pas de revue sous ce nom. Essayez son abréviation."
            case .muet: alerte = true; dit = "PubMed n’a pas répondu. La revue sera ajoutée telle que vous l’avez écrite."
            }
        }
    }
    private func ajouter() {
        guard bibliotheque.suivreSociete(nom: nom, revue: trouvee?.ta ?? revue, site: site) else {
            alerte = true; dit = "Il faut un nom, et une revue ou une adresse en https."; return
        }
        if !(trouvee?.ta ?? revue).isEmpty { Task { await recherche.chercher(force: true) } }
        fermer()
    }
}

// MARK: - Éléments suivis (A1229)

/// Les éléments rangés par état, △ À régler en tête ; une recherche ; « Sélectionner » en passe plusieurs à la fois.
struct ElementsSuivisView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(RechercheVeille.self) private var recherche
    @State private var requete = ""
    @State private var selection: Set<String>?
    @State private var sansVeille = false
    @State private var aRegler: CibleVeille?
    @State private var mot: String?

    var body: some View {
        let C = bibliotheque.calculVeille
        let q = Texte.replie(requete.trimmingCharacters(in: .whitespaces))
        let vus = Texte.trier(C.els.filter { q.isEmpty || Texte.replie(($0.titre + " " + C.termes($0).joined(separator: " "))).contains(q) }) { $0.titre }
        let suivis = C.els.filter { [.auto, .main].contains(C.section($0)) }.count
        let lire = Dictionary(C.v.enPause(Suivi.aujourdhui()) ? [] : C.liste(.lire).flatMap { l in l.els.map { ($0.id, 1) } }, uniquingKeysWith: +)
        List {
            if C.els.isEmpty {
                CarteVide(titre: "Aucun élément", phrase: "La veille suit les aides et les protocoles validés que vous pouvez modifier. Il n’y en a pas encore.") { EmptyView() }.rangeeNue()
            } else {
                TextField("Rechercher un élément", text: $requete).champPWA().autocorrectionDisabled().rangeeNue()
                Text(selection.map { "\(nb($0.count, "coché")) sur \(C.els.count)" } ?? "\(suivis) suivi\(suivis > 1 ? "s" : "") sur \(C.els.count)")
                    .font(.ui(Mesure.tBody, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4).rangeeNue()
                if vus.isEmpty { CarteVide(titre: "Rien ne correspond", phrase: "Aucun élément ne contient «\u{a0}\(requete)\u{a0}».") { EmptyView() }.rangeeNue() }
                ForEach(CalculVeille.Section.allCases, id: \.self) { s in
                    let L = vus.filter { C.section($0) == s }
                    if !L.isEmpty { groupe(s, L, C, lire, replie: s == .non && selection == nil && q.isEmpty) }
                }
            }
        }
        .pageDeReglages("Éléments suivis")
        .motBref($mot)
        .safeAreaInset(edge: .bottom) { if let s = selection { barre(s, C) } }
        .toolbar {
            if !C.els.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button(selection == nil ? "Sélectionner" : "Annuler") { withAnimation(Mouvement.court) { selection = selection == nil ? [] : nil } }
                }
            }
        }
        .sheet(item: $aRegler) { FeuilleVeilleElement(id: $0.id).couvreLaFenetre() }
    }

    private func groupe(_ s: CalculVeille.Section, _ L: [ElementVeille], _ C: CalculVeille, _ lire: [String: Int], replie: Bool) -> some View {
        let ids = Set(L.map(\.id)), tout = selection.map { ids.isSubset(of: $0) } ?? false
        return Section {
            if !replie || sansVeille { ForEach(L) { rangee($0, C, lire[$0.id] ?? 0) } }
        } header: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                TeteReglages((s == .aRegler ? "△ " : "") + s.mot, L.count)
                if selection != nil {
                    Button(tout ? "Tout décocher" : "Tout cocher") { withAnimation(Mouvement.court) { if tout { selection?.subtract(ids) } else { selection?.formUnion(ids) } } }
                        .modifier(LienVeille())
                } else if replie {
                    Button(sansVeille ? "Masquer" : "Afficher") { withAnimation(Mouvement.moyen) { sansVeille.toggle() } }.modifier(LienVeille())
                }
            }
            .textCase(nil)
        }
        .rangeePWA()
    }
    private func rangee(_ e: ElementVeille, _ C: CalculVeille, _ n: Int) -> some View {
        let on = selection?.contains(e.id) ?? false
        let sous = C.detail(e) + (e.bibliotheque.map { "\u{a0}· " + bibliotheque.nomBibliotheque($0) } ?? "")
        return Button {
            if selection != nil { withAnimation(Mouvement.court) { if on { selection?.remove(e.id) } else { selection?.insert(e.id) } } }
            else { aRegler = CibleVeille(id: e.id) }
        } label: {
            HStack(spacing: 12) {
                if selection != nil {
                    Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 22)).foregroundStyle(on ? Color.Contrat.act : Color.Contrat.ctlLine).accessibilityHidden(true)
                }
                RangeeReglage(titre: titreVeille(e), sous: sous, valeur: selection == nil && n > 0 ? "\(n) à lire" : "")
                if selection == nil {
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func barre(_ S: Set<String>, _ C: CalculVeille) -> some View {
        let perd = C.els.filter { e in
            guard S.contains(e.id) else { return false }
            switch C.v.reglages[e.id] { case .aLaMain, .sujets: return true; default: return false }
        }
        return VStack(spacing: 8) {
            Text(S.isEmpty ? "Touchez les éléments à régler" : "\(nb(S.count, "coché"))\u{a0}· passer en").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
            ALaLigne(ecart: 8) {
                Button("Automatique") { lot(suivre: true) }.accessibilityLabel("Passer en automatique")
                Button("Pas de veille") { lot(suivre: false) }
            }
            .buttonStyle(.pwaContour).controlSize(.small).disabled(S.isEmpty)
            if let p = perd.first {
                Text(perd.count > 1 ? "\(perd.count) éléments perdront leurs termes réglés s’ils changent de réglage." : "«\u{a0}\(titreVeille(p))\u{a0}» perdra ses termes réglés s’il change de réglage.")
                    .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .flottantPWA(.rect(cornerRadius: 24))
        .padding(.horizontal, 16).padding(.bottom, 8)
    }
    private func lot(suivre: Bool) {
        guard let s = selection, !s.isEmpty else { return }
        let n = bibliotheque.reglerElements(s, suivre: suivre)
        withAnimation(Mouvement.moyen) {
            selection = nil
            mot = n == 0 ? "Rien à changer\u{a0}: \(suivre ? "ces éléments sont déjà automatiques" : "ces éléments sont déjà sans veille")."
                : "\(nb(n, "élément")) passé\(n > 1 ? "s" : "") en \(suivre ? "Automatique" : "Pas de veille")."
        }
        if suivre && n > 0 { Task { await recherche.chercher() } }
    }
}

struct CibleVeille: Identifiable { let id: String }

// MARK: - Le réglage d'un élément (A881, A1041, A1042, A1044, A1047)

/// Automatique, À la main, Pas de veille ; les termes proposés, la recherche d'un terme MeSH, le périmètre d'un protocole
/// sujet par sujet. Rien n'est gardé avant « Enregistrer ».
struct FeuilleVeilleElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(RechercheVeille.self) private var recherche
    @Environment(\.dismiss) private var fermer
    let id: String
    @State private var mode = CalculVeille.Mode.auto
    @State private var termes = ""
    @State private var d: [String: String] = [:]
    @State private var noms: [String: String] = [:]
    @State private var reports: [String: String] = [:]
    /// Le sujet dont on change le terme.
    @State private var sujet: String?
    @State private var mesh = ""
    @State private var trouves: [String] = []
    @State private var dit = ""
    @State private var cherche = false
    @State private var lu = false
    @State private var refus: String?

    private var liste: [String] { termes.split(separator: ",").map { Veille.terme(String($0)) }.filter { $0.count >= 2 } }

    var body: some View {
        let C = bibliotheque.calculVeille
        NavigationStack {
            Form {
                if let e = bibliotheque.elementDeVeille(id) { contenu(e, C) }
            }
            .formStyle(.grouped).listePWA().font(.ui(Mesure.tItem, .regular))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(bibliotheque.elementDeVeille(id).map(titreVeille) ?? "Veille")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) { Button("Enregistrer") { enregistrer() } }
            }
            .onAppear { if !lu { lu = true; lire() } }
            .alert(refus ?? "", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) { Button("OK", role: .cancel) {} }
        }
    }

    private func lire() {
        switch bibliotheque.veille.reglages[id] {
        case .pasDeVeille: mode = .non
        case .aLaMain(let t): mode = .main; termes = t.joined(separator: ", ")
        case .sujets(let a, let b, let c): d = a; noms = b; reports = c
        case nil: break
        }
    }

    @ViewBuilder private func contenu(_ e: ElementVeille, _ C: CalculVeille) -> some View {
        let t = C.v.trouves[id], pm = !Veille.pmids(e.sources).isEmpty
        let p = mode == .auto ? C.perimetre(e, d) : nil, parSujets = !(p?.termes ?? []).isEmpty
        let auto = t?.a ?? []
        Section {
            Picker("Réglage", selection: $mode) {
                Text("Automatique").tag(CalculVeille.Mode.auto); Text("À la main").tag(CalculVeille.Mode.main); Text("Pas de veille").tag(CalculVeille.Mode.non)
            }
            .pickerStyle(.segmented).labelsHidden()
            .onChange(of: mode) { _, _ in sujet = nil; vider() }
        } footer: {
            switch mode {
            case .non: NoteReglages("Cet élément ne reçoit aucune parution. Son échéance de revérification reste.")
            case .main: EmptyView()
            case .auto: if !parSujets { NoteReglages(phrase(e, C, auto, pm)) }
            }
        }
        .rangeePWA()
        if mode == .main {
            Section {
                TextField("heart arrest, resuscitation", text: $termes, axis: .vertical).lineLimit(1...4).autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .accessibilityLabel("Termes de recherche")
            } header: { TeteReglages("Termes de recherche") } footer: { NoteReglages("En anglais, séparés par une virgule. Six au plus.") }
            .rangeePWA()
        }
        if mode == .auto && !e.sujets.isEmpty { perimetre(e, p, t) }
        if mode != .non && !parSujets { proposes(e, C, t) }
        if mode == .main { Section { chercheMeSH { ajouter($0) } } header: { TeteReglages("Chercher un terme MeSH") } footer: { piedMeSH }.rangeePWA() }
        if e.brouillon && mode != .non {
            Section { EmptyView() } footer: { NoteReglages("Cet élément est un brouillon\u{a0}: le réglage est gardé, la recherche commencera quand il sera validé.") }
        }
        let vus = mode == .main ? Array(liste.prefix(6)) : mode == .auto ? (parSujets ? p?.termes ?? [] : auto) : []
        if !vus.isEmpty, let u = URL(string: Veille.lienDeRecherche(Veille.requete(vus, toutes: C.v.toutes, suivies: C.v.suivies, parmi: C.v.societes, ou: parSujets), Veille.depuis(e.valideLe))) {
            Section {
                Link(destination: u) { Label("Voir cette recherche sur PubMed", systemImage: "safari") }.foregroundStyle(Color.Contrat.act)
            } footer: { NoteReglages("Depuis " + (e.valideLe.isEmpty ? "douze mois" : Veille.moisAnnee(e.valideLe)) + ".") }
            .rangeePWA()
        }
    }

    private func phrase(_ e: ElementVeille, _ C: CalculVeille, _ a: [String], _ pm: Bool) -> String {
        if !a.isEmpty {
            return (pm ? "Termes tirés des articles cités dans vos sources\u{a0}: " : C.v.trouves[e.id]?.parIA == true ? "Terme écrit par l’IA d’après le titre, vérifié dans MeSH\u{a0}: " : "Termes trouvés d’après le titre\u{a0}: ")
                + a.joined(separator: ", ") + ". S’ils ne conviennent pas, passez «\u{a0}À la main\u{a0}»."
        }
        if pm { return "Les termes seront tirés des articles cités dans vos sources, à la prochaine recherche." }
        if let c = C.cause(e) { return "△ À régler\u{a0}: \(c). Passez «\u{a0}À la main\u{a0}», ou ajoutez un numéro d’article (PMID) à une source." }
        return "Les termes seront cherchés d’après le titre de cet élément, à la prochaine recherche."
    }

    // MARK: Les termes proposés (A1041)

    @ViewBuilder private func proposes(_ e: ElementVeille, _ C: CalculVeille, _ t: EtatVeille.Trouve?) -> some View {
        let deja = mode == .main ? Set(liste) : []
        let s = t.map { $0.r == "flou" && $0.ak == C.cleAuto(e) ? $0.s.filter { !deja.contains($0.terme) } : [] } ?? []
        if !s.isEmpty, let t {
            Section {
                ForEach(s, id: \.self) { x in
                    Button { ajouter(x.terme) } label: {
                        HStack { Label(x.terme, systemImage: "plus"); Spacer(minLength: 8); Text("\(x.n) sur \(t.sn)").monospacedDigit().foregroundStyle(Color.Contrat.ink2) }
                            .contentShape(.rect)
                    }
                    .foregroundStyle(Color.Contrat.act)
                }
            } header: { TeteReglages("Termes proposés") } footer: {
                NoteReglages("Les plus fréquents parmi \(t.sn) articles trouvés d’après le titre." + (mode == .auto ? " Aucun n’est assez fréquent pour être pris d’office. Toucher un terme le choisit\u{a0}: l’élément passe «\u{a0}À la main\u{a0}»." : ""))
            }
            .rangeePWA()
        }
    }
    private func ajouter(_ x: String) {
        let t = Veille.terme(x)
        var L = mode == .main ? liste : []
        guard !t.isEmpty, !L.contains(t) else { return }
        guard L.count < 6 else { refus = "Six termes au plus\u{a0}: retirez-en un d’abord."; return }
        L.append(t)
        withAnimation(Mouvement.moyen) { termes = L.joined(separator: ", "); mode = .main; trouves.removeAll { $0 == x } }
    }

    // MARK: MeSH (A1042)

    @ViewBuilder private func chercheMeSH(_ choisir: @escaping (String) -> Void) -> some View {
        ChampUneLigne(invite: "leg injury", texte: $mesh).autocorrectionDisabled()
            #if os(iOS)
            .textInputAutocapitalization(.never)
            #endif
            .accessibilityLabel("Chercher un terme MeSH, en anglais")
            .onSubmit { chercher() }
        Button(cherche ? "Recherche dans PubMed…" : "Chercher dans MeSH") { chercher() }.foregroundStyle(Color.Contrat.act).disabled(cherche)
        ForEach(trouves, id: \.self) { x in
            Button { choisir(x) } label: { Label(x, systemImage: "plus").frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect) }.foregroundStyle(Color.Contrat.act)
        }
        if !dit.isEmpty { Text(dit).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.warn) }
    }
    private var piedMeSH: some View { NoteReglages("Un mot anglais. Le mot cherché part chez PubMed (NIH, États-Unis), rien d’autre.") }
    private func vider() { mesh = ""; trouves = []; dit = "" }
    private func chercher() {
        let q = Veille.terme(String(mesh.prefix(60))), pour = sujet
        trouves = []; dit = ""
        guard q.count >= 3 else { dit = "Trois lettres au moins."; return }
        cherche = true
        Task {
            let r = await recherche.descripteurs(q)
            cherche = false
            guard pour == sujet else { return }
            switch r {
            case .trouve(let n): trouves = n
            case .rien: dit = "△ Aucun descripteur MeSH pour ce mot. Essayez un autre mot anglais."
            case .muet: dit = "△ PubMed n’a pas répondu."
            }
        }
    }

    // MARK: Le périmètre d'un protocole (A1044, A1047)

    @ViewBuilder private func perimetre(_ e: ElementVeille, _ p: CalculVeille.Perimetre?, _ t: EtatVeille.Trouve?) -> some View {
        if let p {
            Section {
                ForEach(p.rangees, id: \.k) { x in
                    sujetRangee(x)
                    if sujet == x.k { chercheMeSH { m in d[x.k] = "T:" + Veille.terme(m); noms[x.k] = x.s; withAnimation(Mouvement.moyen) { sujet = nil }; vider() } }
                }
                if !d.isEmpty {
                    Button("Revenir aux termes trouvés") { withAnimation(Mouvement.moyen) { d = [:]; noms = [:]; reports = [:]; sujet = nil } }.foregroundStyle(Color.Contrat.act)
                }
            } header: { TeteReglages("Périmètre") } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    NoteReglages((t?.so == "ia" ? "Termes écrits par votre IA, chacun vérifié dans MeSH." : "Termes trouvés d’après PubMed, chacun vérifié dans MeSH.")
                        + " La veille suit leur réunion. Un terme déjà suivi par un protocole voisin, ou plus large qu’un autre sujet, est retiré.")
                    if p.termes.isEmpty { NoteReglages("△ Aucun sujet n’a de terme\u{a0}: la veille suit le titre.") }
                }
            }
            .rangeePWA()
            let vus = Set(p.rangees.map(\.k)), seules = d.keys.filter { !vus.contains($0) }.sorted()
            if !seules.isEmpty {
                Section {
                    ForEach(seules, id: \.self) { k in
                        HStack(spacing: 12) {
                            RangeeReglage(titre: noms[k] ?? k, sous: correction(d[k] ?? "") + "\u{a0}· plus appliquée")
                            Button("Oublier") { withAnimation(Mouvement.moyen) { oublier(k) } }.modifier(LienVeille())
                        }
                    }
                } header: { TeteReglages("Corrections sans section") } footer: { NoteReglages("Leur section a été renommée ou retirée.") }
                .rangeePWA()
            }
        } else {
            Section { Text(e.sujets.joined(separator: " · ")).foregroundStyle(Color.Contrat.ink2) } header: { TeteReglages("Périmètre") } footer: {
                NoteReglages("Ces \(e.sujets.count) sujets, les titres de vos sections, seront cherchés un par un, à la prochaine recherche.")
            }
            .rangeePWA()
        }
    }
    private func correction(_ v: String) -> String { v == "-" ? "pas suivi" : v == "+" ? "gardé malgré la borne" : v.hasPrefix("T:") ? "→ " + v.dropFirst(2) : "" }
    private func oublier(_ k: String) { d[k] = nil; noms[k] = nil; reports[k] = nil; if sujet == k { sujet = nil } }

    private func sujetRangee(_ x: CalculVeille.Rangee) -> some View {
        let suivi = x.etat == .ok, borne = x.etat == .voisin || x.etat == .large
        var sous: String
        switch x.etat {
        case .ok: sous = "→ \(x.t)" + (x.choisi ? "\u{a0}· choisi par vous" : "")
        case .exclu: sous = "pas suivi"
        case .aucun: sous = x.inconnu ? "△ le terme trouvé n’existe pas dans MeSH" : "aucun terme trouvé"
        case .voisin: sous = x.par.lowercased() == x.t.lowercased() ? "△ \(x.t) est déjà suivi dans «\u{a0}\(x.voisin)\u{a0}»\u{a0}: retiré ici"
            : "△ \(x.t) englobe \(x.par), suivi dans «\u{a0}\(x.voisin)\u{a0}»\u{a0}: retiré ici"
        case .large: sous = "△ \(x.t) englobe \(x.par), plus précis\u{a0}: retiré"
        }
        if d[x.k] != nil, let r = reports[x.k] { sous += "\u{a0}· reportée de «\u{a0}\(r)\u{a0}»" }
        return VStack(alignment: .leading, spacing: 0) {
            Toggle(isOn: Binding(get: { suivi }, set: { _ in withAnimation(Mouvement.moyen) { basculer(x) } })) { RangeeReglage(titre: x.s, sous: sous) }
            ALaLigne(ecart: 16) {
                if borne { Button("Garder ici") { withAnimation(Mouvement.moyen) { corriger(x, "+") } } }
                else if x.etat != .exclu { Button(x.t.isEmpty ? "Choisir un terme" : "Changer le terme") { withAnimation(Mouvement.moyen) { sujet = sujet == x.k ? nil : x.k }; vider() } }
                if x.choisi { Button("Revenir") { withAnimation(Mouvement.moyen) { oublier(x.k) } } }
            }
            .modifier(LienVeille())
        }
        .accessibilityElement(children: .contain)
    }
    private func corriger(_ x: CalculVeille.Rangee, _ v: String) { d[x.k] = v; noms[x.k] = String(x.s.prefix(80)) }
    /// La case dit ce qui est SUIVI ; la toucher fait le geste qui va avec (`data-vlsja`).
    private func basculer(_ x: CalculVeille.Rangee) {
        switch x.etat {
        case .ok: if d[x.k] == "+" { oublier(x.k) } else { corriger(x, "-"); if sujet == x.k { sujet = nil } }
        case .exclu: oublier(x.k)
        case .aucun: sujet = x.k; vider()
        case .voisin, .large: corriger(x, "+")
        }
    }

    private func enregistrer() {
        switch mode {
        case .non: bibliotheque.reglerElement(id, .pasDeVeille)
        case .main:
            var vu = Set<String>(); let t = Array(liste.filter { vu.insert($0).inserted }.prefix(6))
            guard !t.isEmpty else { refus = "Écrivez au moins un terme, ou choisissez «\u{a0}Automatique\u{a0}»."; return }
            bibliotheque.reglerElement(id, .aLaMain(t))
        case .auto:
            bibliotheque.reglerElement(id, d.isEmpty ? nil : .sujets(d: d, n: noms.filter { d[$0.key] != nil }, r: reports.filter { d[$0.key] != nil }))
        }
        Task { await recherche.chercher() }
        fermer()
    }
}

/// LA RANGÉE « VEILLE » D'UN ÉDITEUR (A881, A943) : l'état en une ligne, et sa feuille. Elle vaut pour un brouillon.
struct RangeeVeilleEditeur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let id: String
    @State private var regler: CibleVeille?

    var body: some View {
        let v = bibliotheque.veille
        if v.active, let e = bibliotheque.elementDeVeille(id) {
            let C = bibliotheque.calculVeille
            let n = e.brouillon || v.enPause(Suivi.aujourdhui()) ? 0 : C.liste(.lire, de: id).count
            Button { regler = CibleVeille(id: id) } label: {
                HStack(spacing: 8) {
                    RangeeReglage(titre: "Veille", sous: mot(e, C) + (e.brouillon && C.mode(id) != .non ? "\u{a0}· commencera à la validation" : ""), valeur: n > 0 ? "\(n) à lire" : "")
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .sheet(item: $regler) { FeuilleVeilleElement(id: $0.id).couvreLaFenetre() }
        } else if !v.active {
            RangeeReglage(titre: "Veille", sous: "Éteinte. Elle s’active dans Travail, onglet Veille.")
        }
    }
    private func mot(_ e: ElementVeille, _ C: CalculVeille) -> String {
        let t = C.termes(e), l = t.joined(separator: ", ")
        switch C.mode(id) {
        case .non: return "Pas de veille"
        case .main: return t.isEmpty ? "À régler" : "À la main\u{a0}: " + l
        case .auto:
            if !t.isEmpty { return (C.parSujets(e) ? "Par sujets\u{a0}: " : C.ecritParIA(e) ? "Automatique, terme écrit par l’IA\u{a0}: " : "Automatique\u{a0}: ") + l }
            return C.cause(e).map { "À régler\u{a0}: " + $0 } ?? "Automatique\u{a0}: d’après les sources, sinon le titre"
        }
    }
}
