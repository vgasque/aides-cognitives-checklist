import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesMoteur
#if os(macOS)
import AppKit
#endif

/// Les lieux de l'app (A985) : Accueil, Bibliothèques, Suivi, Moi, et la recherche du système (A2040). Une barre d'onglets
/// sur iPhone, avec son bouton rond de recherche ; une barre latérale sur iPad et Mac, où les COLLECTIONS suivent les lieux
/// (pas les bibliothèques, choix de l'auteur).
struct RacineView: View {
    @Environment(Bibliotheque.self) fileprivate var bibliotheque
    @State private var onglet: Onglet = .accueil
    @State private var reprendre: String?
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @Environment(PartageApp.self) private var partage
    @State private var aig = Aiguillage()
    @State private var derniere = DernierResume()
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var largeur
    /// Tenue (A2142) : suivie aussitôt, la classe de taille refaisait les onglets, et fermait ce qu'ils présentaient.
    @State private var etroitTenu: Bool?
    fileprivate var etroit: Bool { etroitTenu ?? (largeur == .compact) }
    #else
    fileprivate let etroit = false
    #endif

    enum Onglet: Hashable { case accueil, bibliotheque, suivi, moi, recherche, collection(String) }

    var body: some View {
        let _ = TraceEssai.active ? Self._printChanges() : ()
        VStack(spacing: 0) {
            // Tant qu'une session a un minuteur en marche dont l'alarme app fermée n'est pas assurée (règle 11 : ceci n'est
            // jamais l'écran de crise). Elle POUSSE la page, elle ne la recouvre pas.
            NoticeAlarmesHorsSession()
            OngletsRacine(r: resume, etroit: etroit, aig: aig, onglet: $onglet, nouvelleCollection: $nouvelleCollection)
        }
        .background(Color.Contrat.amb)
        .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
            TextField("Nom", text: $nomCollection)
            Button("Annuler", role: .cancel) { nomCollection = "" }
            Button("Créer") {
                if let c = bibliotheque.creerCollection(nomCollection) { onglet = .collection(c.id) }
                nomCollection = ""
            }
        }
        // La fenêtre se resserre pendant qu'une collection de la barre latérale est ouverte : elle suit dans la bibliothèque.
        .onChange(of: etroit) { _, e in
            if e, case .collection(let id) = onglet { onglet = .bibliotheque; aig.collection = id }
        }
        // Une collection supprimée ne laisse pas un lieu vide.
        .onChange(of: bibliotheque.collections.map(\.id)) { _, ids in
            if case .collection(let id) = onglet, !ids.contains(id) { onglet = .bibliotheque }
        }
        .onChange(of: aig.lieu) { _, l in if let l { aig.lieu = nil; onglet = l } }
        // La recherche ouverte depuis une bibliothèque la montre d'abord (A934).
        .onChange(of: onglet) { avant, o in
            if o == .recherche { aig.contexteRecherche = avant == .bibliotheque ? aig.bibliothequeVue : nil }
        }
        // Lue par les écrans plein écran à leur ouverture ; non observée, elle ne redessine rien.
        .mesureTenue(CGSize.self) { $0.size } action: { FenetreConnue.taille = $0 }
        #if os(iOS)
        .modifier(ClasseTenue(etroit: $etroitTenu, aig: aig))
        .modifier(RouvreLEcran(aig: aig) { onglet = .accueil })
        #endif
        .onOpenURL { suivre($0) }
        // Le Mac peut remettre un lien https par cette voie-ci ; suivi deux fois, il ne change rien (A2122).
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { if let u = $0.webpageURL { suivre(u) } }
        // Spotlight, Siri, un raccourci (A2024) : le même chemin qu'un lien.
        .onChange(of: Raccourcis.partage.lien, initial: true) { _, u in
            guard let u else { return }
            Raccourcis.partage.lien = nil
            suivre(u)
        }
        .indexSpotlight()
        // L'import glissé sur la fenêtre et les menus (`CommandesApp`) : dans leur modificateur, pour que « un éditeur couvre la
        // fenêtre » ne redessine pas les onglets. Lu ici, il refaisait ceux des collections (`ForEach`), donc l'éditeur qu'ils
        // présentaient, qui recomptait : l'iPad se figeait (A2110).
        .modifier(PorteOrdres(aig: aig, ordres: ordres))
        .alert("Lien", isPresented: Binding(get: { aig.refus != nil }, set: { if !$0 { aig.refus = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(aig.refus ?? "") }
        .sheet(isPresented: Binding(get: { aig.rejoindre != nil }, set: { if !$0 { aig.rejoindre = nil } })) {
            RejoindreFeuille(codeInitial: aig.rejoindre ?? "").id(aig.rejoindreTour).couvreLaFenetre().environment(aig)
        }
        .modifier(SuiteDeLaPremiereOuverture(aig: aig))
        .modifier(EclatAlarme())
        .modifier(TemoinsEssai())
        // L'invité d'un partage (A2015) : la session suivie prend l'écran, dans sa bibliothèque jetable. Rangée, elle reste
        // suivie (A2240) : le bandeau y ramène.
        #if os(iOS)
        .fullScreenCover(isPresented: Binding(get: { partage.montree }, set: { if !$0 { Task { await partage.ranger() } } })) {
            if let b = partage.invitee { SessionInviteeView(bibliotheque: b) }
        }
        #else
        .sheet(isPresented: Binding(get: { partage.montree }, set: { if !$0 { Task { await partage.ranger() } } })) {
            if let b = partage.invitee { SessionInviteeView(bibliotheque: b).fenetreEntiere() }
        }
        #endif
        // Plus de réduction commune à 0,6 posée ici (essai iPhone) : descendue par l'environnement, elle faisait tomber
        // tout texte à l'étroit sous le plancher de 11 pt (15 → 9, 12 → 7) sans que rien ne le dise. Seules les lignes
        // uniques voulues (quai, capsule, en-têtes, temps) posent leur propre facteur, à leur place.
        .onChange(of: aig.reprendreSession) { _, id in
            guard let id else { return }
            aig.reprendreSession = nil
            reprendre = id
        }
        #if os(iOS)
        .fullScreenCover(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id) }
        #else
        .sheet(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id).fenetreEntiere() }
        #endif
        // Le thème et la taille du texte du compte (Moi › Affichage, `data.prefs`) : la taille du système reste la plus
        // petite (L et XL ne font que relever le plancher, comme le zoom de la PWA s'ajoute à celle du navigateur).
        .preferredColorScheme(bibliotheque.theme == "dark" ? .dark : bibliotheque.theme == "light" ? .light : nil)
        .modifier(PlancherTexte(zoom: bibliotheque.zoom))
        .environment(\.etroitTenu, etroit)
        // En dernier : les feuilles et les écrans plein écran posés au-dessus en héritent aussi.
        .environment(aig)
    }
}

/// Ce que les onglets montrent, et rien d'autre : comparé, il évite de les refaire pour ce qui ne s'y voit pas.
struct ResumeRacine: Equatable {
    struct Collection: Identifiable, Equatable { let id: String; let nom: String; let n: Int }
    var une = true
    var enRetard = 0
    var collections: [Collection] = []
}

private final class DernierResume { var r: ResumeRacine? }

private extension RacineView {
    /// Sous un éditeur, une session ou un PDF, les onglets gardent ce qu'ils montraient : refaits, ceux des collections
    /// (`ForEach`) recréent l'écran qu'ils présentent, et la frappe de l'éditeur s'y perd (A2110, mesuré sur iPad).
    var resume: ResumeRacine {
        if aig.couvert > 0 || aig.enSession > 0, let r = derniere.r { return r }
        let r = ResumeRacine(une: bibliotheque.partagees.isEmpty,
                             enRetard: bibliotheque.aFaire.enRetard.count + bibliotheque.aRevalider.count,
                             collections: bibliotheque.collections.map { .init(id: $0.id, nom: $0.nom, n: bibliotheque.catalogue.elements(de: $0).count) })
        derniere.r = r
        return r
    }
}

/// Les onglets, et la barre latérale en large. RIEN ici ne lit la bibliothèque ni ce qu'un écran présenté modifie : ce corps ne
/// se refait que si `r` change.
private struct OngletsRacine: View {
    let r: ResumeRacine
    let etroit: Bool
    let aig: Aiguillage
    @Binding var onglet: RacineView.Onglet
    @Binding var nouvelleCollection: Bool
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dynamicTypeSize) private var tailleTexte

    #if os(iOS)
    /// Couché ou sur un Mac, la barre latérale est ouverte au lancement, avec les collections. Debout (1 032 pt au plus), elle
    /// recouvrait la page : les onglets d'abord, la barre à un toucher (A2056).
    @State private var colonneAuDepart = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.coordinateSpace.bounds.width }
        .max().map { $0 >= 1050 } ?? true
    #endif

    var body: some View {
        let _ = TraceEssai.active ? Self._printChanges() : ()
        TabView(selection: $onglet) {
            Tab("Accueil", systemImage: "house", value: RacineView.Onglet.accueil) { lieu(AccueilView()) }
            Tab(r.une ? "Bibliothèque" : "Bibliothèques", systemImage: "books.vertical", value: RacineView.Onglet.bibliotheque) { lieu(BibliothequeView()) }
            Tab("Travail", systemImage: "pencil", value: RacineView.Onglet.suivi) { lieu(SuiviView()) }
                .badge(r.enRetard)
            Tab("Moi", systemImage: "person.crop.circle", value: RacineView.Onglet.moi) { lieu(MoiView()) }
            Tab(value: RacineView.Onglet.recherche, role: .search) { lieu(RechercheView()) }
            if !etroit {
                TabSection("Collections") {
                    ForEach(r.collections) { c in
                        Tab(c.nom, systemImage: "folder", value: RacineView.Onglet.collection(c.id)) { lieu(BibliothequeView(collection: c.id)) }
                            .badge(c.n)
                    }
                }
                .sectionActions {
                    Button("Nouvelle collection", systemImage: "plus") { nouvelleCollection = true }
                        .disabled(r.collections.count >= Rangement.collectionsMax)
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        // La barre latérale a une largeur fixe : au-delà, « Biblio-thèque » et « Recher-che » s'y coupaient (A2158). Les pages
        // gardent la taille choisie : `lieu` la leur rend.
        .dynamicTypeSize(...(etroit ? DynamicTypeSize.accessibility5 : .accessibility1))
        #if os(iOS)
        .defaultAdaptableTabBarPlacement(colonneAuDepart ? .sidebar : .tabBar)
        #endif
        .tint(etroit ? Color.Contrat.act : Color.Contrat.actColonne)   // la sélection de la barre ; `lieu` rend `act` aux pages
        .tabViewSidebarHeader { enTeteColonne }
        // Sans aucune collection, la section et son bouton ne se montrent pas : la porte reste au pied.
        .tabViewSidebarFooter {
            if r.collections.isEmpty {
                Button("Nouvelle collection", systemImage: "plus") { nouvelleCollection = true }
                    .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.act)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
        }
        #if os(iOS)
        // iOS 27 range l'onglet de recherche parmi les autres ; ceci lui rend son bouton rond à part (maquette 01), et le
        // toucher met aussitôt le curseur dans le champ.
        .tabViewSearchActivation(.searchTabSelection)
        .modifier(AccessoireDuTelephone(possible: etroit && aig.sansOnglets == 0))
        #endif
    }

    #if os(iOS)
    private static let ipad = !AccessoireDuTelephone.ici
    #else
    private static let ipad = false
    #endif

    /// En large, le bandeau de session est au pied de la PAGE : sous toute la fenêtre, il coupait la barre latérale.
    /// À sa place SOUS la page, pas en `safeAreaInset` : les barres du bas d'une page poussée (« Démarrer », la sélection)
    /// n'en tenaient pas compte, et le bandeau les couvrait (iPad debout, A2056).
    private func lieu<V: View>(_ v: V) -> some View {
        VStack(spacing: 0) {
            v
            if !etroit || Self.ipad { PiedDeSession(etroit: etroit, aig: aig) }
        }
        .tint(Color.Contrat.act)
        .dynamicTypeSize(tailleTexte)
        .background(Color.Contrat.amb.ignoresSafeArea())
    }

    /// La marque en tête de la barre latérale.
    private var enTeteColonne: some View {
        HStack(spacing: 10) {
            LogoMarque(taille: 24)
            Text("Aides cognitives").font(.ui(Mesure.tItem, .semibold))
        }
        .foregroundStyle(Color.Contrat.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, SurMac.oui ? 16 : 4).padding(.bottom, 14)   // sur un Mac, le bord de la barre en rognait le haut
        #if os(macOS)
        // 144 pt par défaut : « Bibliothèques » et la marque y étaient coupées (A2056).
        .background { LargeurColonneMac() }
        #else
        .background { if SurMac.oui { TeteColonneSansBord() } }
        #endif
        .accessibilityElement(children: .combine)
    }
}

#if os(iOS)
/// L'app iPad sur un Mac : pas de bord de défilement en tête de la barre latérale. `scrollEdgeEffectHidden` posé sur le `TabView`
/// n'atteint pas sa liste : une bande plus claire et un filet y restaient, et la barre avait deux teintes (A2230).
private struct TeteColonneSansBord: UIViewRepresentable {
    final class Sonde: UIView {
        override func didMoveToWindow() { super.didMoveToWindow(); poser() }
        override func layoutSubviews() { super.layoutSubviews(); poser() }
        func poser() {
            var v = superview
            while let w = v {
                if let l = w as? UIScrollView {
                    if !l.topEdgeEffect.isHidden { l.topEdgeEffect.isHidden = true }
                    return
                }
                v = w.superview
            }
        }
    }
    func makeUIView(context: Context) -> Sonde { let s = Sonde(); s.isUserInteractionEnabled = false; return s }
    func updateUIView(_ v: Sonde, context: Context) { v.poser() }
}
#endif

private struct PiedDeSession: View {
    let etroit: Bool
    let aig: Aiguillage
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(PartageApp.self) private var partage
    /// Étroit, une page sans onglets pose son propre bandeau (`PageSansOnglets`).
    var body: some View { if BandeauSession.utile(bibliotheque, partage) && (!etroit || aig.sansOnglets == 0) { BandeauFlottant() } }
}

#if os(iOS)
/// Le bandeau de session dans la barre d'onglets : sur iPhone seulement. Sur iPad, même éteint, le système gardait sa capsule de
/// verre, écrasée au-dessus des onglets : un trait gris en haut de l'écran (A2136).
private struct AccessoireDuTelephone: ViewModifier {
    static let ici = UIDevice.current.userInterfaceIdiom == .phone
    let possible: Bool
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(PartageApp.self) private var partage
    func body(content: Content) -> some View {
        if Self.ici { content.tabViewBottomAccessory(isEnabled: possible && BandeauSession.utile(bibliotheque, partage)) { BandeauSession() } } else { content }
    }
}
#endif

/// La fenêtre publie ses ordres, grisés pendant une session et sous ce qui la couvre ; un fichier de l'app glissé dessus
/// ouvre l'atelier d'import (A2024), jamais en session ni sous une feuille.
private struct PorteOrdres: ViewModifier {
    let aig: Aiguillage
    let ordres: OrdresFenetre
    func body(content: Content) -> some View {
        var o = ordres
        if aig.enSession > 0 || aig.couvert > 0 { o.enSession = true }
        return content.depotImport(libre: !o.enSession).focusedSceneValue(\.ordresFenetre, o)
            .onChange(of: o.enSession) { _, prise in if !prise { aig.ouvrirLienGarde() } }
    }
}

private struct IdAide: Identifiable { let id: String }

/// `zoom` 115 et 130 : la taille du texte ne descend pas sous L ou XL.
private struct PlancherTexte: ViewModifier {
    let zoom: Int
    func body(content: Content) -> some View {
        // Sans branche : trois vues différentes refaisaient toute l'app au changement, et la page Affichage se refermait.
        content.dynamicTypeSize((zoom == 130 ? DynamicTypeSize.xxxLarge : zoom == 115 ? .xLarge : .xSmall)...)
            .onChange(of: zoom, initial: true) { EchelleTexte.partage.facteur = CGFloat(zoom) / 100 }
    }
}

extension RacineView {
    /// Les ordres des menus : les mêmes chemins que les liens d'application, jamais par-dessus une session (règle 11).
    var ordres: OrdresFenetre {
        OrdresFenetre(
            enSession: reprendre != nil || partage.montree,
            aller: { l in
                switch l {
                case .accueil: onglet = .accueil
                case .bibliotheque: onglet = .bibliotheque
                case .suivi: onglet = .suivi
                case .moi: onglet = .moi
                }
            },
            chercher: { onglet = .recherche; aig.chercher += 1 },
            creer: { onglet = .accueil; aig.accueil = NavigationPath(); aig.creer = true },
            sessions: { onglet = .accueil; var p = NavigationPath(); p.append(CibleSessions()); aig.accueil = p },
            rejoindre: { aig.rejoindre = "" }
        )
    }

    /// `applyDeepLink` : un lien ouvre, il n'écrit rien ; ce qu'il vise et qui manque ici se dit en une phrase.
    func suivre(_ url: URL) {
        guard let l = LienApp.lire(url.absoluteString) else { return }
        EcranLaisse.partage.devance = true
        if case .rejoindre(let c) = l {
            if aig.rejoindre != nil { aig.rejoindre = c; aig.rejoindreTour += 1 }
            else if ordres.enSession || aig.enSession > 0 || aig.couvert > 0 { aig.garderLien(c) }
            else { aig.rejoindre = c }
            return
        }
        // Jamais par-dessus une session réelle à l'écran (règle 11) : le lien n'est pas suivi.
        guard reprendre == nil, !partage.montree, aig.enSession == 0 else { return }
        // Ni par-dessus un éditeur, une feuille ou un PDF ouverts : vider la pile de l'accueil les fermerait (A2023).
        guard aig.couvert == 0 else { return }
        switch l {
        case .ouvrir(let id):
            guard bibliotheque.element(id) != nil else {
                aig.refus = "Ce lien vise une aide absente de cet appareil (autre bibliothèque, ou pas encore synchronisée)."; return
            }
            onglet = .accueil
            var p = NavigationPath(); p.append(id); aig.accueil = p
        case .aller(let d):
            switch d {
            // U19 : « Rechercher » met le curseur dans le champ, comme `applyDeepLink`.
            case .chercher: onglet = .recherche; aig.chercher += 1
            case .accesDirect: onglet = .accueil; aig.accueil = NavigationPath()
            case .sessions: onglet = .accueil; var p = NavigationPath(); p.append(CibleSessions()); aig.accueil = p
            case .creer: onglet = .accueil; aig.accueil = NavigationPath(); aig.creer = true
            case .bibliotheques: onglet = .bibliotheque
            }
        case .bibliotheque(let id):
            if let id, !bibliotheque.partagees.contains(where: { $0.id == id }) {
                aig.refus = "Ce lien vise une bibliothèque dont vous n’êtes pas membre sur cet appareil (connectez-vous, ou demandez l’accès)."; return
            }
            onglet = .bibliotheque
            if let id { aig.bibliothequeOuverte = id }
        case .collection(let id):
            guard bibliotheque.collections.contains(where: { $0.id == id }) else {
                aig.refus = "Ce lien vise une collection absente de cet appareil (créée ailleurs, ou supprimée)."; return
            }
            if etroit { onglet = .bibliotheque; aig.collection = id } else { onglet = .collection(id) }
        case .rejoindre: break   // suivi plus haut
        }
    }
}

/// Le détail d'un élément, à droite (iPad, Mac) ou poussé (iPhone).
struct DetailElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let id: String?

    var body: some View {
        switch bibliotheque.element(id) {
        case .aide(let a)?:
            AideView(aide: a).id(a.id).seRouvre(.element(a.id)).onAppear { bibliotheque.ouvert(a.id); bibliotheque.aLEcran.insert(a.id) }.onDisappear { bibliotheque.aLEcran.remove(a.id) }
        case .protocole(let p)?:
            ProtocoleView(protocole: p).id(p.id).seRouvre(.element(p.id)).onAppear { bibliotheque.ouvert(p.id); bibliotheque.aLEcran.insert(p.id) }.onDisappear { bibliotheque.aLEcran.remove(p.id) }
        case nil:
            ContentUnavailableView("Choisissez une aide ou un protocole", systemImage: "cross.case",
                                   description: Text("Il s’ouvre ici."))
        }
    }
}

#if os(macOS)
/// `TabView` ne laisse pas régler la largeur de sa colonne : elle se règle sur la vue AppKit qui la porte.
private struct LargeurColonneMac: NSViewRepresentable {
    /// SwiftUI rend sa largeur à la colonne quand on change d'onglet : la sonde la repose, un nombre borné de fois.
    final class Sonde: NSView {
        private var reposes = 0
        override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); reposes = 0; poser() }
        override func setFrameSize(_ t: NSSize) { super.setFrameSize(t); poser() }
        func poser() {
            DispatchQueue.main.async { [weak self] in
                var v = self?.superview
                while let w = v {
                    if let s = w as? NSSplitView, let c = s.delegate as? NSSplitViewController {
                        guard let self, let colonne = c.splitViewItems.first, colonne.minimumThickness != 220 else { return }
                        guard self.reposes < 40 else { return }
                        self.reposes += 1
                        colonne.minimumThickness = 220
                        return
                    }
                    v = w.superview
                }
            }
        }
    }
    func makeNSView(context: Context) -> Sonde { Sonde() }
    func updateNSView(_ v: Sonde, context: Context) { v.poser() }
}
#endif
