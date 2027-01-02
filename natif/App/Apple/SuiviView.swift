import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

/// « TRAVAIL » (A2204, ex-« Suivi » : A985, A986, A2047) — ce qui se fait au calme. En tête, ce qu'on a laissé en plan : la
/// révision interrompue, les brouillons, les tâches et les notes commencées, que l'accueil ne montre plus. Puis « À faire », rangé par urgence (A851) : ce qui a dépassé sa date en tête
/// (tâches en retard et éléments à revalider), puis D'abord, Ensuite, Plus tard replié, Fait replié. Le texte d'une rangée
/// ouvre son élément (c'est là qu'on fait le travail) ; le rond la coche ; le crayon la modifie ; glisser la supprime.
/// A2200 : Moi · Équipe · Tout, « Regrouper par élément », « Revalider » en large, les collections à convertir.
/// A2201, A2202 : « À faire · Veille · Apprendre », les onglets de la PWA (A986).
struct SuiviView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Compte.self) private var compte
    @Environment(ServiceIA.self) private var service
    enum Onglet: Hashable { case aFaire, veille, apprendre }
    /// Gardé le temps du lancement, comme la PWA (`state.suiviTab`).
    @State private var onglet = Onglet.aFaire
    @State private var chemin = NavigationPath()
    @State private var aModifier: ElementSuivi?
    @State private var nouvelle: ElementSuivi?
    @State private var surQuoi = false
    @State private var aSupprimer: ElementSuivi?
    /// L'élément choisi pour une tâche neuve : sa feuille s'ouvre quand celle du choix est partie.
    @State private var choisi: String?
    @State private var plusTard = false
    @State private var faites = false
    /// Le filtre Moi · Équipe · Tout, et « Regrouper par élément » (A2200) : le temps du lancement, comme la PWA (`_svv`).
    @State private var qui = Suivi.Qui.tout
    @State private var parElement = false
    @State private var aRevalider: Element?
    @State private var creation = EtatCreation()
    @State private var toutEnCours = false
    @Environment(\.dynamicTypeSize) private var corps
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    private var large: Bool { classe == .regular }
    #else
    private let large = true
    #endif

    var body: some View {
        NavigationStack(path: $chemin) {
            Group {
                switch onglet {
                case .aFaire: aFaire
                case .veille: PageVeilleView(large: large) { chemin.append($0) }
                case .apprendre: PageApprendre(large: large) { chemin.append($0) }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) { segments }
            .onChange(of: bibliotheque.ia.revision) { _, r in if !r && onglet == .apprendre { onglet = .aFaire } }
            .titreDeLieu("Travail")
            .toolbar {
                // Au téléphone ; en large, les portes sont en tête de la page.
                if onglet == .aFaire && !portesEnTete {
                    ToolbarItem(placement: .primaryAction) { Button("Commencer", systemImage: "plus") { creer() }.labelStyle(.titleAndIcon) }
                }
            }
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            .navigationDestination(for: CibleSeance.self) { SeanceView(cible: $0) }
            .navigationDestination(for: CibleSeances.self) { _ in ToutesSeances() }
            .destinationsVeille()
            .sheet(item: $aModifier) { t in FeuilleTache(tache: t, neuve: false).couvreLaFenetre() }
            .sheet(item: $nouvelle) { t in FeuilleTache(tache: t, neuve: true).couvreLaFenetre() }
        }
        .colonneDeLieu()
        .modifier(PresenterCreation(etat: $creation))
        .modifier(SuppressionTache(tache: $aSupprimer))
        .alert(aRevalider.map { "Revalider «\u{00A0}\($0.commun.titre.isEmpty ? "Sans titre" : $0.commun.titre)\u{00A0}»\u{00A0}?" } ?? "",
               isPresented: Binding(get: { aRevalider != nil }, set: { if !$0 { aRevalider = nil } }), presenting: aRevalider) { e in
            Button("Revalider") { withAnimation(Mouvement.moyen) { _ = bibliotheque.revalider(e.id) } }
            Button("Annuler", role: .cancel) {}
        } message: { e in
            let aide: Bool = { if case .aide = e { return true }; return false }()
            Text("Sa date de validation devient \(AideView.moisAnnee(String(Suivi.aujourdhui().prefix(7))))\(e.commun.bibliotheque == nil ? "" : ", pour toute la bibliothèque"). À faire seulement après l’avoir \(aide ? "relue" : "relu").")
        }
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

    /// « Rien à faire » propose une suite (A1580) : la révision de la semaine, et la veille quand elle a quelque chose à lire ou
    /// qu'elle est éteinte. Jamais un compte à rendre : sans l'une ni l'autre, rien ne s'ajoute.
    @ViewBuilder private func suites(seance: Bool) -> some View {
        let e = !seance && bibliotheque.ia.revision && !bibliotheque.apprendreAttend ? bibliotheque.sujetDeLaSemaine(parmi: bibliotheque.revisables) : nil
        let eteinte = !bibliotheque.veille.active, n = bibliotheque.calculVeille.aLire
        if e != nil || eteinte || n > 0 {
            Section {
                if let e {
                    let x = min(8, bibliotheque.exercices(de: e).count)
                    suite("porteApprendre", e.titre.isEmpty ? "Sans titre" : e.titre, "Révision\u{a0}· \(x) exercice\(x > 1 ? "s" : "")", .apprendre)
                }
                if eteinte { suite("porteVeille", "Suivre ce qui paraît", "La veille est éteinte", .veille) }
                else if n > 0 { suite("porteVeille", "Veille", "\(n) parution\(n > 1 ? "s" : "") à lire", .veille) }
            } header: { Intertitre("Apprendre et Veille").teteDeListe() }
        }
    }
    private func suite(_ id: String, _ titre: String, _ sous: String, _ vers: Onglet) -> some View {
        Button { withAnimation(Mouvement.moyen) { onglet = vers } } label: {
            RangeeLien {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain).listRowInsets(EdgeInsets()).rangeePWA()
        .accessibilityIdentifier(id)
    }

    private var segments: some View {
        let n = bibliotheque.aFaire(.tout), ouvertes = n.enRetard.count + n.parPrio.values.reduce(0) { $0 + $1.count }
        let lire = bibliotheque.calculVeille.aLire
        return Picker("Travail", selection: $onglet) {
            Text(ouvertes > 0 ? "À faire\u{a0}· \(ouvertes)" : "À faire").tag(Onglet.aFaire)
            Text(lire > 0 ? "Veille\u{a0}· \(lire)" : "Veille").tag(Onglet.veille)
            if bibliotheque.ia.revision { Text("Apprendre").tag(Onglet.apprendre) }   // l'interrupteur « Révision » (A859)
        }
        .pickerStyle(.segmented).labelsHidden().controlSize(.large)
        #if os(macOS)
        .fixedSize()
        #else
        .frame(maxWidth: 480)
        #endif
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 8)
        .background(Color.Contrat.amb)
    }

    // MARK: - Commencer (A2204)

    /// Les portes de « Commencer », dans l'ordre de la PWA. « Partir d'un PDF » et « Partir d'un tableau blanc » se placeront
    /// avant celle-ci quand l'atelier existera (et le bouton du téléphone ouvrira alors un menu) : une porte ne mène pas à rien.
    private var portes: [(titre: String, phrase: String, icone: String, action: () -> Void)] {
        var L: [(titre: String, phrase: String, icone: String, action: () -> Void)] = []
        if service.peutEcrire { L.append(("Avec votre IA", "Une aide ou un protocole, d’après vos sources", "sparkles", { creation.ecrire = CibleEcriture() })) }
        return L + [("Créer sans source", "Une aide, un protocole, un fichier", "square.and.pencil", creer)]
    }
    private func creer() { creation.demande = .init(categorie: nil, bibliotheque: nil) }
    private var portesEnTete: Bool { large && !corps.isAccessibilitySize }

    private var commencer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Intertitre("Commencer").accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: 12) {
                ForEach(portes, id: \.titre) { p in PorteAccueil(titre: p.titre, phrase: p.phrase, icone: p.icone, haute: false, action: p.action) }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20).padding(.vertical, 8)
    }

    // MARK: - En cours (A2204)

    /// Ce qu'on a laissé en plan, d'où que cela vienne : une seule liste, la plus récente d'abord.
    private enum EnPlan: Identifiable {
        case seance(SeanceRevision, Double, Element?)
        case brouillon(Brouillon)
        case tache(String, Bibliotheque.Ebauche)
        /// La mise à jour d'un protocole publié, gardée à part (A2210).
        case miseAJour(Protocole, Double)
        var id: String {
            switch self {
            case .seance: "seance"
            case .brouillon(let b): "b:" + b.id
            case .tache(let cle, _): cle
            case .miseAJour(let p, _): "m:" + p.id
            }
        }
        var at: Double {
            switch self {
            case .seance(_, let a, _): a
            case .brouillon(let b): b.at
            case .tache(_, let e): e.a
            case .miseAJour(_, let a): a
            }
        }
    }

    /// Se tait pendant une session, comme « Reprendre » (règle 11). Une tâche commencée dont l'élément n'est plus là se tait aussi.
    private var enPlan: [EnPlan] {
        if bibliotheque.reprendreTait { return [] }
        var L: [EnPlan] = bibliotheque.tousLesBrouillons.map { .brouillon($0) }
        let deja = Set(bibliotheque.tousLesBrouillons.map(\.elementId))
        L += bibliotheque.misesAJour.filter { !deja.contains($0.protocole.id) }.map { .miseAJour($0.protocole, $0.le) }
        if let v = bibliotheque.seanceInterrompue { L.append(.seance(v.seance, v.a, v.element)) }
        L += bibliotheque.ebauches.filter { cle, e in cle.hasPrefix("s:") && bibliotheque.element(e.tache.ent) != nil && (estNeuve(cle, e) || enregistree(cle) != nil) }
            .map { .tache($0.key, $0.value) }
        return L.sorted { $0.at == $1.at ? $0.id < $1.id : $0.at > $1.at }
    }
    /// La clé dit l'endroit : `s:<élément>.task` ou `.note` pour une neuve, `s:<id>` pour une tâche modifiée.
    private func estNeuve(_ cle: String, _ e: Bibliotheque.Ebauche) -> Bool { cle == "s:\(e.tache.ent).\(e.tache.k.rawValue)" }
    private func enregistree(_ cle: String) -> ElementSuivi? { bibliotheque.suivi.first { "s:" + $0.id == cle } }

    /// « À traiter » (A1283, A2205) : ce que l'IA a écrit ou demande, avant tout le reste. Se tait pendant une session.
    private var aTraiter: [EcritureIA] { bibliotheque.reprendreTait ? [] : bibliotheque.ecritures }
    private func traiter(_ E: [EcritureIA]) -> some View {
        Section {
            ForEach(E) { x in
                Button { creation.ecrire = CibleEcriture(ecriture: x.id) } label: { RangeeLien { LigneEcriture(x: x) } }
                    .buttonStyle(.plain).listRowInsets(EdgeInsets()).rangeePWA()
                    .accessibilityIdentifier("ecritureLigne")
            }
        } header: { tete("À traiter", E.count) }
    }

    /// Cinq lignes, puis « Tout afficher · n ».
    @ViewBuilder private func enCours(_ L: [EnPlan]) -> some View {
        let now = Date.now.timeIntervalSince1970 * 1000
        Section {
            ForEach(toutEnCours ? L : Array(L.prefix(5))) { x in
                switch x {
                case .seance(let s, let a, let e): ligneSeance(s, a, e, now)
                case .brouillon(let b):
                    ligne("brouillonLigne", b.k == .protocole ? "doc.text" : "list.bullet", b.neuf ? (b.extrait.isEmpty ? "Encore vide" : b.extrait) : b.titre,
                          b.neuf ? b.titre : (b.k == .protocole ? "Protocole" : "Aide") + "\u{00A0}· Brouillon", b.at, now) { ouvrirBrouillon(b) }
                case .miseAJour(let p, let a):
                    ligne("miseAJourLigne", "doc.text", p.titre.isEmpty ? "Sans titre" : p.titre, "Protocole\u{00A0}· Mise à jour en cours", a, now) {
                        creation.protocole = ProtocoleAEditer(protocole: p, neuf: false)
                    }
                case .tache(let cle, let e):
                    let t = e.tache.corps.trimmingCharacters(in: .whitespacesAndNewlines), nom = bibliotheque.element(e.tache.ent)?.commun.titre ?? ""
                    ligne("commenceeLigne", e.tache.k == .note ? "text.bubble" : "checklist", t.isEmpty ? "Encore vide" : t,
                          (e.tache.k == .note ? "Note" : "Tâche") + " commencée\u{00A0}· " + (nom.isEmpty ? "Sans titre" : nom), e.a, now) {
                        // La feuille part de ce qui est enregistré et reprend elle-même le texte commencé.
                        if estNeuve(cle, e) {
                            var vide = ElementSuivi(ent: e.tache.ent, corps: ""); vide.k = e.tache.k
                            nouvelle = vide
                        } else { aModifier = enregistree(cle) }
                    }
                }
            }
            if L.count > 5 {
                Button(toutEnCours ? "Replier" : "Tout afficher\u{00A0}· \(L.count)") { withAnimation(Mouvement.moyen) { toutEnCours.toggle() } }
                    .buttonStyle(.plain).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                    .rangeePWA()
            }
        } header: { tete("En cours", L.count) }
    }

    private func ligneSeance(_ s: SeanceRevision, _ a: Double, _ e: Element?, _ now: Double) -> some View {
        NavigationLink(value: CibleSeance.reprise) {
            LigneEnCours(icone: "graduationcap", titre: e.map { $0.titre.isEmpty ? "Sans titre" : $0.titre } ?? "Cas libre", ou: s.ouEnMots,
                         sous: s.nature + "\u{00A0}· " + EtatReprendre.quand(a, maintenant: now))
        }
        .accessibilityIdentifier("repriseLigne")
        .rangeePWA()
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Abandonner la séance", systemImage: "xmark") { withAnimation { bibliotheque.oublierSeance() } }.tint(Color.Contrat.crit)
        }
        .contextMenu { Button("Abandonner la séance", systemImage: "xmark", role: .destructive) { withAnimation { bibliotheque.oublierSeance() } }.tint(Color.Contrat.crit) }
    }

    private func ligne(_ id: String, _ icone: String, _ titre: String, _ sous: String, _ at: Double, _ now: Double, _ ouvrir: @escaping () -> Void) -> some View {
        Button(action: ouvrir) {
            RangeeLien { LigneEnCours(icone: icone, titre: titre, ou: nil, sous: at > 0 ? sous + "\u{00A0}· " + EtatReprendre.quand(at, maintenant: now) : sous) }
        }
        .buttonStyle(.plain).listRowInsets(EdgeInsets()).rangeePWA()
        .accessibilityIdentifier(id)
    }

    /// Un brouillon rouvre son éditeur : le sans titre tel qu'on l'avait laissé, l'autre comme « Modifier ».
    private func ouvrirBrouillon(_ b: Brouillon) {
        switch b.k {
        case .aide:
            creation.aide = b.neuf ? bibliotheque.aideGardee(b.elementId) : bibliotheque.aide(b.elementId)
        case .protocole:
            if let p = b.neuf ? bibliotheque.protocoleGarde(b.elementId) : bibliotheque.protocole(b.elementId) {
                creation.protocole = ProtocoleAEditer(protocole: p, neuf: b.neuf)
            }
        }
    }

    /// En large, les portes en tête, puis deux colonnes dès qu'il y a quelque chose en plan : ce qu'on écrit à gauche, les tâches à droite.
    @ViewBuilder private var aFaire: some View {
        let L = enPlan, E = aTraiter, seule = L.isEmpty && E.isEmpty
        if portesEnTete {
            VStack(spacing: 0) {
                commencer.frame(maxWidth: bord(seule))
                HStack(spacing: 0) {
                    if !seule { List { if !E.isEmpty { traiter(E) }; if !L.isEmpty { enCours(L) } }.listeDeLieu().hautDeLieu() }
                    taches([], [], seance: bibliotheque.seanceInterrompue != nil)
                }
            }
            .background(Color.Contrat.amb)
        } else {
            taches(L, E, seance: bibliotheque.seanceInterrompue != nil)
        }
    }

    /// Sur le Mac, une liste seule est bornée et centrée (`listeDeLieu`) : les portes suivent son bord.
    private func bord(_ seule: Bool) -> CGFloat {
        #if os(macOS)
        seule ? 820 : .infinity
        #else
        .infinity
        #endif
    }

    /// « À faire », et « ＋ Tâche » au bout du titre, comme la PWA.
    private var teteTaches: some View {
        HStack {
            Intertitre("À faire").accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Button { surQuoi = true } label: { Label("Tâche", systemImage: "plus").labelStyle(.serree) }
                .buttonStyle(.pwaContour).controlSize(.small)
                .disabled(bibliotheque.catalogue.elements.isEmpty)
                .accessibilityLabel("Ajouter une tâche")
        }
        .padding(.trailing, 4).padding(.top, 8).padding(.bottom, 10)
    }

    @ViewBuilder private func taches(_ L: [EnPlan], _ E: [EcritureIA], seance: Bool) -> some View {
        let enEquipe = bibliotheque.suiviEnEquipe
        let filtre = enEquipe ? qui : .tout
        let r = bibliotheque.aFaire(filtre)
        let rev = bibliotheque.aRevalider(filtre)
        let ouvertes = r.enRetard.count + r.parPrio.values.reduce(0) { $0 + $1.count }
        List {
            if !E.isEmpty { traiter(E) }
            if !L.isEmpty { enCours(L) }
            teteTaches.rangeeNue()
            if enEquipe { filtres.rangeeNue() }
            if ouvertes == 0 && rev.isEmpty {
                CarteVide(titre: "Rien à faire", phrase: "Une tâche s’ajoute ici, ou depuis une aide ou un protocole.") { EmptyView() }
                .rangeeNue()
                suites(seance: seance)
            }
            if parElement { groupesParElement(r, rev) } else { groupesParUrgence(r, rev) }
            if !r.faites.isEmpty {
                Section { if faites { ForEach(r.faites.prefix(200)) { rangee($0) } } } header: { repli("Fait", r.faites.count, $faites) }
            }
            if ouvertes > 0 {
                Button(parElement ? "Ranger par urgence" : "Regrouper par élément") { withAnimation(Mouvement.moyen) { parElement.toggle() } }
                    .buttonStyle(.plain).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                    .padding(.horizontal, 4).frame(minHeight: 44).contentShape(.rect)
                    .rangeeNue()
            }
            conversions
        }
        .listeDeLieu()
        .hautDeLieu()
    }

    private var filtres: some View {
        let n = { (q: Suivi.Qui) in let r = bibliotheque.aFaire(q); return r.enRetard.count + r.parPrio.values.reduce(0) { $0 + $1.count } }
        return HStack(spacing: 8) {
            ForEach(Suivi.Qui.allCases, id: \.self) { q in
                Button { withAnimation(Mouvement.court) { qui = q } } label: {
                    Text(q == .moi ? "Moi · \(n(.moi))" : q == .equipe ? "Équipe · \(n(.equipe))" : "Tout").modifier(Puce(on: qui == q))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(qui == q ? .isSelected : [])
            }
        }
        .padding(.horizontal, 4).padding(.vertical, 4)
    }

    /// Rangé par urgence (A851) : ce qui a dépassé sa date, puis D'abord, Ensuite, Plus tard replié.
    @ViewBuilder private func groupesParUrgence(_ r: Suivi.AFaire, _ rev: [Element]) -> some View {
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
    }

    /// « Regrouper par élément » : où en est chaque aide. Les échéances de revérification restent en tête.
    @ViewBuilder private func groupesParElement(_ r: Suivi.AFaire, _ rev: [Element]) -> some View {
        if !rev.isEmpty {
            Section { ForEach(rev) { rangeeRevalider($0) } } header: { tete("△ À revalider", rev.count) }
        }
        ForEach(Suivi.parElement(r.enRetard + [1, 2, 3].flatMap { r.parPrio[$0] ?? [] }), id: \.ent) { g in
            Section {
                ForEach(g.taches) { rangee($0, nommer: false) }
            } header: {
                tete(bibliotheque.element(g.ent).map { $0.commun.titre.isEmpty ? "Sans titre" : $0.commun.titre } ?? "", g.taches.count)
            }
        }
    }

    /// Des collections qui ressemblent à une liste de travail (A613 § 4) : la collection reste.
    @ViewBuilder private var conversions: some View {
        let L = bibliotheque.collectionsAConvertir
        if !L.isEmpty {
            Section {
                ForEach(L) { c in
                    HStack(spacing: 12) {
                        Text("«\u{00A0}\(c.nom)\u{00A0}» · \(bibliotheque.catalogue.elements(de: c).count)")
                            .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Convertir en tâches") { withAnimation(Mouvement.moyen) { _ = bibliotheque.convertir(c, par: compte.session?.email ?? "") } }
                            .buttonStyle(.pwaContour).controlSize(.small)
                    }
                    .frame(minHeight: 44)
                    .rangeePWA()
                }
            } header: {
                Text("Des collections qui ressemblent à une liste de travail").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2).teteDeListe()
            } footer: {
                Text("Chaque élément reçoit une tâche, d’après le nom de la collection. La collection reste.")
            }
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

    private func rangee(_ t: ElementSuivi, nommer: Bool = true) -> some View {
        let peut = bibliotheque.peutModifier(t.lib)
        return RangeeTache(tache: t, nommer: nommer, ouvrir: { chemin.append(t.ent) }, modifier: { aModifier = t })
        .listRowInsets(EdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6))
        .rangeePWA()
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if peut { Button("Supprimer la tâche", systemImage: "trash") { aSupprimer = t }.tint(Color.Contrat.crit) }   // sans rôle : la rangée reste jusqu’à la réponse
        }
        .contextMenu {
            if peut { Button("Supprimer la tâche", systemImage: "trash", role: .destructive) { aSupprimer = t }.tint(Color.Contrat.crit) }
        }
    }

    /// `suiviDueRowHtml` : un élément dont la revérification est échue.
    private func rangeeRevalider(_ e: Element) -> some View {
        let c = e.commun
        let aide: Bool = { if case .aide = e { return true }; return false }()
        return HStack(spacing: 12) {
            NavigationLink(value: e.id) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.titre.isEmpty ? "Sans titre" : c.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text("△ À revalider, \(aide ? "validée" : "validé") \(c.valideLe.count >= 10 ? "le " + Self.date(c.valideLe) : "en " + AideView.moisAnnee(c.valideLe))")
                        .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.warn)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44, alignment: .leading)
            }
            // En large seulement (A1579) : au téléphone, on ouvre l'élément, on le relit, puis on le revalide.
            if large {
                Button("Revalider") { aRevalider = e }.buttonStyle(.pwaContour).controlSize(.small)
                    .accessibilityLabel("Revalider «\u{00A0}\(c.titre)\u{00A0}»")
            }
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

/// Une rangée d'« En cours » : le signe de sa nature, son nom, où l'on en était, quand.
private struct LigneEnCours: View {
    let icone: String, titre: String, ou: String?, sous: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icone).font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.act).frame(width: 22).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2).multilineTextAlignment(.leading)
                if let ou { Text(ou).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink) }
                Text(sous).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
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
            RangeeElement(element: e, montrerBibliotheque: !bibliotheque.partagees.isEmpty).contentShape(.rect)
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
            Text((t.k == .note ? "La note" : "La tâche") + " disparaît" + (t.lib == nil ? "." : " pour toute l’équipe."))
        }
    }
    private var titre: String {
        let l = (tache?.corps.split(separator: "\n").first.map(String.init) ?? "").prefix(60).trimmingCharacters(in: .whitespaces)
        return (tache?.k == .note ? "Supprimer la note" : "Supprimer la tâche") + (l.isEmpty ? "" : " «\u{00A0}\(l)\u{00A0}»") + "\u{00A0}?"
    }
}

/// La feuille d'une tâche ou d'une note (`#suiviEdModal`), neuve ou modifiée : une note n'a que son texte et qui la lit.
struct FeuilleTache: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Compte.self) private var compte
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
    private var cle: String { neuve ? "s:\(tache.ent).\(tache.k.rawValue)" : "s:" + tache.id }

    private var note: Bool { tache.k == .note }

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
                            Text((note ? "Note" : "Tâche") + " commencée à " + Date(timeIntervalSince1970: reprise / 1000).formatted(date: .omitted, time: .shortened))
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
                    if !note {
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
                    }
                    TextField(note ? "Votre note" : "Ce qu’il faut faire", text: $tache.corps, axis: .vertical).lineLimit(note ? 5...12 : 2...6)
                    LongueurMax(texte: tache.corps, max: 2000)
                } header: {
                    Text("Sur « \(bibliotheque.element(tache.ent)?.commun.titre ?? "Sans titre") »").textCase(nil)
                }
                if !note {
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
                }
                // Pour qui (A613) : l'équipe seulement si l'élément est dans une bibliothèque partagée où l'on écrit.
                if let equipe = tache.lib ?? bibliotheque.equipe(de: tache.ent) {
                    Section {
                        Picker("Pour", selection: $tache.lib) {
                            Text(note ? "Moi seulement" : "Moi").tag(String?.none)
                            Text("L’équipe").tag(String?.some(equipe))
                        }
                        .pickerStyle(.segmented)
                    } header: { Text(note ? "Qui la lit\u{00A0}?" : "Pour") } footer: {
                        Text(tache.lib == nil ? "Privée : visible par vous seulement. N’inscrivez aucune information sur un patient."
                             : "Visible des membres de « \(bibliotheque.nomBibliotheque(equipe)) », modifiable par ses éditeurs. N’inscrivez aucune information sur un patient.")
                    }
                } else {
                    Section { EmptyView() } footer: { Text("Privée : visible par vous seulement. N’inscrivez aucune information sur un patient.") }
                }
                if !neuve {
                    Section {
                        Button(note ? "Supprimer la note" : "Supprimer la tâche", role: .destructive) { aSupprimer = base ?? tache }
                    }
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .font(.ui(Mesure.tItem, .regular))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(note ? (neuve ? "Nouvelle note" : "La note") : neuve ? "Nouvelle tâche" : "La tâche")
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
                        if neuve { t.auteur = compte.session?.email ?? ""; bibliotheque.ajouterTache(t) } else { bibliotheque.modifierTache(t) }
                        bibliotheque.oterEbauche(cle)
                        fermer()
                    }
                    .disabled(!note && tache.type == .fusion && tache.ref.isEmpty && tache.refTexte.isEmpty || (note || tache.type == .autre) && tache.corps.trimmingCharacters(in: .whitespaces).isEmpty)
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
