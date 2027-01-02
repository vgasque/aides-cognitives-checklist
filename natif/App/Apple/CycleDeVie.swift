import SwiftUI
import AidesBibliotheque
import AidesCompte

/// `onDisappear` à la vraie fermeture seulement. Sur iOS, une vue recouverte par un `fullScreenCover` reçoit
/// `onDisappear` — ce qui coupait, en ouvrant la Conduite ou un document, ce qui devait vivre jusqu'à la fin (le
/// métronome, l'écran allumé, l'essai). Ici, une seule fois : quand la vue quitte l'arbre (`dismantleUIViewController`
/// — remplacée par le compte rendu, ou fermée ; jamais sous un plein écran), ou après la disparition d'un contrôleur
/// ancêtre réellement fermé ou retiré de sa pile (`viewDidDisappear` : une fermeture annulée ne compte pas). Mac :
/// `onDisappear`.
extension View {
    func aLaFermeture(_ action: @escaping () -> Void) -> some View {
        #if os(iOS)
        background { FinDeVie(action: action).frame(width: 0, height: 0) }
        #else
        onDisappear(perform: action)
        #endif
    }
}

/// Ce qui attend encore d'être écrit s'écrit dès que l'app n'est plus au premier plan, ou qu'on la quitte (A2084). Un
/// éditeur n'écrit qu'après une pause de frappe et `onDisappear` ne vient pas quand l'app se ferme : ⌘Q juste après un mot
/// le perdait, et la synchro du départ partait sans lui. (La PWA : `edCommit` sur `visibilitychange` et `pagehide`.)
private struct EnPartant: ViewModifier {
    @Environment(\.scenePhase) private var phase
    let action: () -> Void
    #if os(macOS)
    private static let fin = NSApplication.willTerminateNotification
    #else
    private static let fin = UIApplication.willTerminateNotification
    #endif
    func body(content: Content) -> some View {
        content
            .onChange(of: phase) { _, p in if p != .active { action() } }
            .onReceive(NotificationCenter.default.publisher(for: Self.fin)) { _ in action() }
    }
}

extension View {
    func enPartant(_ action: @escaping () -> Void) -> some View { modifier(EnPartant(action: action)) }
}

/// CE QUI EST OUVERT LE RESTE (A2142). En passant en fond, le système redimensionne l'app pour en prendre des images, dans
/// l'autre sens aussi ; un iPad qu'on tourne change de largeur pour de bon. Une page qui passe alors d'une colonne à deux est
/// refaite, et ce qu'elle présentait (un PDF, une session, un éditeur) se refermait. Une mesure dont dépend la STRUCTURE d'une
/// page attend donc que l'app soit de retour et, avec `sousCouvert`, que ce qui la couvre soit refermé ; la dernière est
/// alors prise. La toute première passe toujours.
private struct MesureTenue<T: Equatable & Sendable>: ViewModifier {
    let sousCouvert: Bool
    let mesure: @Sendable (GeometryProxy) -> T
    let action: (T) -> Void
    @Environment(\.scenePhase) private var phase
    /// Les feuilles ouvertes depuis les pages d'un éditeur, qui est lui-même ce qui couvre la fenêtre.
    let feuilles: FeuillesOuvertes?
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @State private var tenue = Retenue<T>()
    private var libre: Bool { phase != .background && !(sousCouvert && aig?.pris == true) && (feuilles?.n ?? 0) == 0 }
    func body(content: Content) -> some View {
        let libre = libre
        content
            .onGeometryChange(for: T.self, of: mesure) { n in
                if tenue.connue && (!libre || AppEnFond.oui) { tenue.attend = n }
                else { tenue.connue = true; tenue.attend = nil; action(n) }
            }
            .onChange(of: libre) { _, l in
                if l, let n = tenue.attend { tenue.attend = nil; action(n) }
            }
    }
}
@MainActor @Observable final class FeuillesOuvertes { var n = 0 }
private struct TientLaPage: ViewModifier {
    let feuilles: FeuillesOuvertes
    @State private var compte = false
    func body(content: Content) -> some View {
        content.onAppear { if !compte { compte = true; feuilles.n += 1 } }
            .aLaFermeture { if compte { compte = false; feuilles.n = max(0, feuilles.n - 1) } }
    }
}
@MainActor private final class Retenue<T> { var connue = false; var attend: T? }

/// Lu à l'instant même : la phase de la scène n'est pas encore passée à « fond » quand la première image se prend.
@MainActor enum AppEnFond {
    static var oui: Bool {
        #if os(iOS)
        UIApplication.shared.applicationState == .background
        #else
        false
        #endif
    }
}

extension View {
    func mesureTenue<T: Equatable & Sendable>(_ type: T.Type, sousCouvert: Bool = false, feuilles: FeuillesOuvertes? = nil,
                                              de mesure: @escaping @Sendable (GeometryProxy) -> T, action: @escaping (T) -> Void) -> some View {
        modifier(MesureTenue(sousCouvert: sousCouvert, mesure: mesure, action: action, feuilles: feuilles))
    }
    /// Une feuille ouverte depuis la page d'un éditeur : la page reste telle quelle tant qu'elle est là.
    @ViewBuilder func tientLaPage(_ f: FeuillesOuvertes?) -> some View {
        if let f { modifier(TientLaPage(feuilles: f)) } else { self }
    }
}

#if os(iOS)
/// La même retenue pour la classe de taille : posée par la racine, lue par les lieux (`\.etroitTenu`).
struct ClasseTenue: ViewModifier {
    @Binding var etroit: Bool?
    let aig: Aiguillage
    @Environment(\.horizontalSizeClass) private var classe
    @Environment(\.scenePhase) private var phase
    private struct Cle: Equatable { let etroit: Bool; let libre: Bool }
    func body(content: Content) -> some View {
        content.onChange(of: Cle(etroit: classe == .compact, libre: phase != .background && !aig.pris), initial: true) { _, c in
            if etroit == nil || (c.libre && !AppEnFond.oui && etroit != c.etroit) { etroit = c.etroit }
        }
    }
}
#endif

extension EnvironmentValues {
    /// La fenêtre est-elle étroite (une colonne) ? Ne change pas tant que l'app est en fond ou qu'un écran couvre la page.
    @Entry var etroitTenu = false
    @Entry var feuillesOuvertes: FeuillesOuvertes? = nil
}

/// L'ÉCRAN LAISSÉ (A2145, choix de l'auteur) : le système ferme une app restée en fond quand il manque de mémoire. Ce qui était à
/// l'écran est noté en partant, et rouvert au lancement suivant s'il a moins d'une heure : la session, l'aide ou le protocole, le
/// PDF à sa page. Des identifiants seulement, sur l'appareil.
@MainActor final class EcranLaisse {
    static let partage = EcranLaisse()
    static let cle = "ecranLaisse"
    static let duree: TimeInterval = 3600

    enum Quoi: Equatable { case element(String), pdf(id: String, element: String), session(String) }
    struct Note: Codable, Equatable {
        var espace: String
        var le: Date
        var element: String?
        var pdf: String?
        var page: Int?
        var session: String?
    }
    private struct Ouvert { let jeton: UUID; let quoi: Quoi; var visible: Bool; let page: () -> Int? }
    private var ouverts: [Ouvert] = []
    /// Un lien, Spotlight ou un raccourci a déjà dit où aller : il passe devant.
    var devance = false
    private var lu = false

    func montrer(_ jeton: UUID, _ quoi: Quoi, page: @escaping () -> Int?) {
        ouverts.removeAll { $0.jeton == jeton }
        ouverts.append(Ouvert(jeton: jeton, quoi: quoi, visible: true, page: page))
    }
    func cacher(_ jeton: UUID) { if let i = ouverts.firstIndex(where: { $0.jeton == jeton }) { ouverts[i].visible = false } }
    func fermer(_ jeton: UUID) { ouverts.removeAll { $0.jeton == jeton } }

    /// `couvert` : un éditeur ou une feuille cache la page ; elle reste celle où l'on était.
    func noter(espace: String, couvert: Bool) {
        var n = Note(espace: espace, le: .now)
        for o in ouverts {
            switch o.quoi {
            case .session(let a): n.session = a
            case .pdf(let d, let e): n.pdf = d; n.page = o.page(); n.element = e
            case .element: break
            }
        }
        let pages = ouverts.compactMap { o -> (id: String, visible: Bool)? in
            if case .element(let id) = o.quoi { (id, o.visible) } else { nil }
        }
        if n.session != nil { n.pdf = nil; n.page = nil; n.element = pages.last { $0.id == n.session }?.id }
        else if n.pdf == nil { n.element = pages.last { $0.visible || couvert }?.id }
        guard n.session != nil || n.element != nil, let d = try? JSONEncoder().encode(n) else { oublier(); return }
        UserDefaults.standard.set(d, forKey: Self.cle)
    }
    func oublier() { UserDefaults.standard.removeObject(forKey: Self.cle) }

    /// Une fois par lancement, et la note s'efface : un écran qui ferait tomber l'app ne se rouvre pas en boucle.
    func reprendre(espace: String) -> Note? {
        guard !lu else { return nil }
        lu = true
        defer { oublier() }
        #if targetEnvironment(simulator)
        // Les essais qui relancent l'app attendent l'accueil ; ceux de la réouverture le demandent.
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-essaiGarde") && !args.contains("-essaiRouvre") { return nil }
        #endif
        guard !devance, let d = UserDefaults.standard.data(forKey: Self.cle), let n = try? JSONDecoder().decode(Note.self, from: d),
              n.espace == espace, abs(n.le.timeIntervalSinceNow) < Self.duree else { return nil }
        return n
    }
}

private struct NoteLEcran: ViewModifier {
    let quoi: EcranLaisse.Quoi?
    let page: () -> Int?
    @State private var jeton = UUID()
    func body(content: Content) -> some View {
        content
            .onAppear { if let quoi { EcranLaisse.partage.montrer(jeton, quoi, page: page) } }
            .onDisappear { EcranLaisse.partage.cacher(jeton) }
            .aLaFermeture { EcranLaisse.partage.fermer(jeton) }
    }
}
extension View {
    /// Cet écran se rouvre si le système ferme l'app pendant qu'il est montré ; `nil` : il ne se rouvre pas (essai, invité, image).
    func seRouvre(_ quoi: EcranLaisse.Quoi?, page: @escaping () -> Int? = { nil }) -> some View { modifier(NoteLEcran(quoi: quoi, page: page)) }
}

#if os(iOS)
/// Posé à la racine : note l'écran en partant, le rouvre au premier affichage.
struct RouvreLEcran: ViewModifier {
    let aig: Aiguillage
    let accueil: () -> Void
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(PartageApp.self) private var partage
    @Environment(\.scenePhase) private var phase
    func body(content: Content) -> some View {
        content
            .onChange(of: phase) { _, p in
                guard p == .background else { return }
                // La session suivie chez un autre est relancée par le partage lui-même (A2105).
                if partage.invitee != nil { EcranLaisse.partage.oublier() }
                else { EcranLaisse.partage.noter(espace: bibliotheque.dossier.lastPathComponent, couvert: aig.couvert > 0) }
            }
            .task {
                // Un lien qui a lancé l'app arrive juste après le premier affichage.
                try? await Task.sleep(for: .milliseconds(250))
                // Lue d'abord, quoi qu'il arrive : jamais deux fois, jamais une note écrite par ce lancement-ci.
                guard let n = EcranLaisse.partage.reprendre(espace: bibliotheque.dossier.lastPathComponent),
                      aig.accueil.isEmpty, !aig.pris, aig.reprendreSession == nil, partage.invitee == nil else { return }
                rouvrir(n)
            }
    }

    private func rouvrir(_ n: EcranLaisse.Note) {
        let element = bibliotheque.element(n.element).flatMap { $0.commun.supprimeLe == nil ? $0 : nil }
        let session = n.session.flatMap { bibliotheque.sessions[$0] == nil ? nil : $0 }
        // Sans animation : on retrouve l'écran, on n'y va pas.
        var sans = Transaction(); sans.disablesAnimations = true
        withTransaction(sans) {
            if let element {
                accueil()
                var p = NavigationPath()
                if case .protocole(let x) = element { p.append(CibleReprise(id: x.id)) } else { p.append(element.id) }
                aig.accueil = p
                if session == nil, let d = element.commun.documents.first(where: { $0.id == n.pdf }) {
                    aig.pdfARouvrir = DocOuvert(id: d.id, nom: Bibliotheque.nomPDF(d.nom), page: n.page, element: element.id, reprise: true)
                }
            }
            if let session { aig.reprendreSession = session }
        }
    }
}
#endif

#if os(iOS)
struct FinDeVie: UIViewControllerRepresentable {
    let action: () -> Void
    func makeUIViewController(context: Context) -> Temoin { Temoin(action: action) }
    func updateUIViewController(_ vc: Temoin, context: Context) { vc.action = action }
    static func dismantleUIViewController(_ vc: Temoin, coordinator: ()) { vc.finir() }
    final class Temoin: UIViewController {
        var action: () -> Void
        private var fait = false
        init(action: @escaping () -> Void) { self.action = action; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { fatalError() }
        func finir() { guard !fait else { return }; fait = true; action() }
        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            var c: UIViewController? = self
            fermeture = false
            while let v = c { if v.isBeingDismissed || v.isMovingFromParent { fermeture = true; break }; c = v.parent }
        }
        private var fermeture = false
        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            if fermeture { finir() }
        }
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); fermeture = false }
    }
}
#endif

/// Le signal lumineux d'une échéance (`flashScreen` de la PWA) : l'écran entier passe à l'ambre et s'efface en 2 s, une seule
/// fois, sans rien couvrir ni prendre un toucher. Un fondu, pas un mouvement : « Réduire les animations » ne le coupe pas. Posé
/// sur chaque écran qui peut être devant pendant une session.
struct EclatAlarme: ViewModifier {
    @Environment(Horloge.self) private var horloge: Horloge?
    func body(content: Content) -> some View {
        content.overlay {
            Color.Contrat.warnRing
                .keyframeAnimator(initialValue: 0.0, trigger: horloge?.alarmes ?? 0) { v, o in v.opacity(o) } keyframes: { _ in
                    LinearKeyframe(0.55, duration: 0.08)
                    LinearKeyframe(0.30, duration: 1.12)
                    LinearKeyframe(0.0, duration: 0.8)
                }
                .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

/// Le témoin lu par l'essai (lancé avec `-temoins`) : le métronome bat-il, combien de sessions à l'écran.
struct TemoinsEssai: ViewModifier {
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    static let actif = ProcessInfo.processInfo.arguments.contains("-temoins")
    func body(content: Content) -> some View {
        if Self.actif {
            content.overlay(alignment: .topLeading) {
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    Text("témoin")
                        .accessibilityIdentifier("temoinSession")
                        .accessibilityValue("métronome \(Son.partage.bat ? "en marche" : "arrêté")\u{00A0}· sessions \(aig?.enSession ?? -1)")
                }
                .font(.system(size: 2)).opacity(0.02).frame(width: 2, height: 2).allowsHitTesting(false)
            }
        } else { content }
    }
}

#if targetEnvironment(simulator)
/// Un rond sous chaque doigt, pour les vidéos prises dans le simulateur (`-essaiFilm`) : sans lui, les écrans changent tout seuls.
@MainActor enum DoigtMontre {
    fileprivate static var ronds: [ObjectIdentifier: UIView] = [:]
    static func brancher() {
        guard let a = class_getInstanceMethod(UIWindow.self, #selector(UIWindow.sendEvent(_:))),
              let b = class_getInstanceMethod(UIWindow.self, #selector(UIWindow.envoyerEnMontrant(_:))) else { return }
        method_exchangeImplementations(a, b)
    }
    fileprivate static func suivre(_ t: UITouch, _ w: UIWindow) {
        let id = ObjectIdentifier(t), q = t.location(in: w)
        let v = ronds[id] ?? {
            let v = UIView(frame: CGRect(x: 0, y: 0, width: 46, height: 46))
            v.backgroundColor = UIColor(white: 0.25, alpha: 0.35)
            v.layer.cornerRadius = 23; v.layer.borderWidth = 2; v.layer.borderColor = UIColor(white: 1, alpha: 0.85).cgColor
            v.layer.zPosition = 10_000; v.isUserInteractionEnabled = false
            ronds[id] = v
            return v
        }()
        if v.superview !== w { w.addSubview(v) }
        v.center = q
        guard t.phase == .ended || t.phase == .cancelled else { return }
        ronds[id] = nil
        UIView.animate(withDuration: 0.35, delay: 0.25, options: []) { v.alpha = 0; v.transform = CGAffineTransform(scaleX: 1.3, y: 1.3) } completion: { _ in v.removeFromSuperview() }
    }
}
extension UIWindow {
    @objc fileprivate func envoyerEnMontrant(_ e: UIEvent) {
        for t in e.allTouches ?? [] where t.window === self { DoigtMontre.suivre(t, self) }
        envoyerEnMontrant(e)   // l'original : les deux sont échangés
    }
}
#endif

/// L'écran reste allumé pour deux raisons, tenues ensemble : une session, ou une grosse réception de la synchro (A764). iOS
/// endort l'app avec l'écran : la première réception d'un gros compte s'arrêtait dès que l'iPhone se verrouillait.
@MainActor final class EcranAllume {
    static let partage = EcranAllume()
    /// Trente minutes au plus par réception (`SYNC_WAKE_MAX`) : au-delà, la veille normale reprend.
    static let receptionMax: Duration = .seconds(30 * 60)
    var session = false { didSet { poser() } }
    private var reception = false { didSet { poser() } }
    /// L'IA écrit, et l'écran le montre (A2205) ; une feuille fermée rend la veille normale.
    var attente = false { didSet { poser() } }
    private var fin: Task<Void, Never>?
    func recevoir(_ oui: Bool) {
        fin?.cancel(); reception = oui
        guard oui else { return }
        fin = Task { try? await Task.sleep(for: Self.receptionMax); if !Task.isCancelled { self.reception = false } }
    }
    private func poser() {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = session || reception || attente
        #endif
    }
}

/// Lit la progression à part : elle change à chaque image, et ne doit redessiner qu'elle-même.
struct VeilleReception: View {
    @Environment(Synchronisation.self) private var synchro
    @AppStorage("ecranAllume") private var ecranAllume = true
    var body: some View {
        let gros = ecranAllume && synchro.progres?.gros == true
        Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
            .onChange(of: gros, initial: true) { _, g in EcranAllume.partage.recevoir(g) }
    }
}

/// L'arrivée d'un compte, dite à l'accueil (A653, A734, A761) : le premier chargement, une grosse réception, ou son
/// interruption. Rien quand la synchro n'a que peu à faire.
struct LigneReception: View {
    @Environment(Synchronisation.self) private var synchro
    let vide: Bool

    /// Le titre et la phrase d'une interruption : les lignes du compte, ou ses images et ses documents (A2111).
    private var coupe: (String, String)? {
        if synchro.premierChargement, case .erreur(let p) = synchro.etat {
            return ("Chargement de votre compte interrompu", p.titre + ". " + (vide ? "" : "La liste n’est pas encore complète. ") + "Nouvelle tentative automatique.")
        }
        if let c = synchro.coupee, synchro.progres == nil {
            return ("Réception des \(c.quoi) interrompue", "\(c.reste) à recevoir. Nouvelle tentative automatique.")
        }
        return nil
    }
    var body: some View {
        if let p = coupe {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.0).fontWeight(.semibold)
                    Text(p.1)
                }
            } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.warn)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Mesure.cardPad).background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.cardR))
                .accessibilityElement(children: .combine)
        } else if enChargement || synchro.progres?.gros == true {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small)
                    Text(enChargement ? "Chargement de votre compte…" : synchro.progres?.mot ?? "")
                        .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Spacer(minLength: 0)
                }
                if enChargement, !vide || synchro.progres != nil {
                    Text((vide ? "" : "La liste n’est pas encore complète. ") + (synchro.progres?.mot ?? ""))
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
                if let p = synchro.progres { ProgressView(value: p.part).tint(Color.Contrat.act).accessibilityHidden(true) }
            }
            .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
            .accessibilityElement(children: .combine).accessibilityIdentifier("receptionCompte")
        }
    }
    private var enChargement: Bool { synchro.premierChargement && { if case .enCours = synchro.etat { true } else { false } }() }
}

#if os(iOS)
/// Ce qui vient d'être écrit part même si l'on quitte l'app aussitôt : iOS lui laisse une trentaine de secondes pour finir.
@MainActor func finirEnFond(_ quoi: @escaping @MainActor () async -> Void) {
    var tache = UIBackgroundTaskIdentifier.invalid
    @MainActor func rendre() { if tache != .invalid { UIApplication.shared.endBackgroundTask(tache); tache = .invalid } }
    tache = UIApplication.shared.beginBackgroundTask(withName: "synchro") { MainActor.assumeIsolated { rendre() } }
    Task { @MainActor in await quoi(); rendre() }
}
#endif

enum TraceEssai {
    /// `-essaiTrace` (jamais hors des essais) : ce qui fait redessiner les grandes vues, écrit dans `/tmp/aides-trace.txt` du
    /// Mac du simulateur. Un écran figé ne se lit plus par l'essai ; ce journal, si (A2110).
    static let active: Bool = {
        guard ProcessInfo.processInfo.arguments.contains("-essaiTrace") else { return false }
        let f = open("/tmp/aides-trace.txt", O_WRONLY | O_CREAT | O_APPEND, 0o644)
        if f >= 0 { dup2(f, 1) }
        return true
    }()
}
