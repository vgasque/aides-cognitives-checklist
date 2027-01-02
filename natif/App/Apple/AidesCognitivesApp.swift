import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte
#if os(iOS)
import UIKit
#endif

@main
struct AidesCognitivesApp: App {
    @State private var bibliotheque: Bibliotheque
    @State private var horloge = Horloge()
    @State private var compte: Compte
    @State private var synchro: Synchronisation
    @State private var partage: PartageApp
    @State private var temporaires: ConnexionsTemporaires
    @State private var veille: RechercheVeille
    @State private var ia: ServiceIA
    @State private var ecrivain: EcrivainIA
    @Environment(\.scenePhase) private var phase

    /// Le compte de l'espace ouvert en dernier sur cet appareil ("" : sans compte).
    private static let cleEspace = "espaceOuvert"

    init() {
        // Les essais de l'interface partent d'un appareil neuf (`-essaiNeuf`) : sans les sessions, l'historique et les
        // brouillons des essais d'avant, qui faisaient mentir l'accueil (série iPhone du 29/12/2026). Dans le simulateur
        // seulement (l'app d'un appareil ou du Mac n'a pas ce chemin), et dans une racine à part du dossier temporaire :
        // le dossier réel des aides n'est jamais touché. `-essaiGarde` reprend cette racine sans la vider (relance).
        #if targetEnvironment(simulator)
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-essaiNeuf") || args.contains("-essaiGarde") {
            let r = FileManager.default.temporaryDirectory.appendingPathComponent("essais-interface", isDirectory: true)
            if args.contains("-essaiNeuf") {
                try? FileManager.default.removeItem(at: r)
                for c in [CompteView.cleAdresse, CompteView.cleCode, EcranLaisse.cle, "listeMasquee"] { UserDefaults.standard.removeObject(forKey: c) }
            }
            Espaces.racineEssai = r
        }
        #endif
        let restes = Temporaires.restes()
        Task.detached(priority: .background) { Temporaires.effacer(restes) }
        #if targetEnvironment(simulator)
        // `-essaiServeur` : un compte sur le serveur d'essai de cette machine, avec une racine d'essai seulement (A2085).
        let c = if let s = ServeurEssai.adresse, let r = Espaces.racineEssai {
            Compte(serveur: s, transport: TransportEssai(), coffre: CoffreEssai(r))
        } else if let c = EssaiIA.compte { c } else { Compte(coffre: Trousseau()) }
        #else
        let c = Compte(coffre: Trousseau())
        #endif
        // Un espace par compte (A2013) : celui du compte connecté, ce qui était sans compte adopté à la 1ʳᵉ connexion.
        // Une session vive restée dans l'espace d'avant le rouvre ; `basculer` suit dès qu'elle est finie.
        let u = c.session?.utilisateur
        let ou = Espaces.aOuvrir(u, dernier: UserDefaults.standard.string(forKey: Self.cleEspace))
        if ou == Espaces.dossier(u) {
            Espaces.preparer(u)
            if !c.coffreVerrouille { UserDefaults.standard.set(u ?? "", forKey: Self.cleEspace) }
        }
        let b = Bibliotheque(dossier: ou)
        _bibliotheque = State(initialValue: b)
        PremiereOuverture.partage.auLancement(neuf: b.premierLancement, connecte: c.connecte)
        #if targetEnvironment(simulator)
        // `-essaiPartagee` (essais d'interface, simulateur seulement) : une bibliothèque partagée posée sans serveur, pour
        // voir l'onglet par bibliothèque (A2027) ; rien n'est envoyé (aucun compte).
        if ProcessInfo.processInfo.arguments.contains("-essaiPartagee"), b.partagees.isEmpty {
            b.poserBibliotheques([BibliothequePartagee(id: "essai-smur", nom: "SMUR", role: .editeur)])
            if let c = b.creerCategorie("Voies aériennes", bibliotheque: "essai-smur") {
                var x = Aide.neuve(categorie: c.id, bibliotheque: "essai-smur"); x.commun.titre = "Intubation difficile"
                b.enregistrer(x)
            }
        }
        // `-essaiProtocole` (captures, simulateur seulement) : un protocole qui porte chaque nature de bloc. Son texte ne dit
        // rien de clinique, pour qu'une image ne passe jamais pour un protocole.
        if ProcessInfo.processInfo.arguments.contains("-essaiProtocole"), !b.protocoles.contains(where: { $0.titre == "Ranger le chariot" }) {
            var p = Protocole.vierge()
            p.commun.titre = "Ranger le chariot"
            p.commun.statut = .aRelire
            p.texte = "# Avant de commencer\n\nUn paragraphe d’exemple, avec un mot en **gras**, un autre ==surligné== et un lien vers [une adresse](https://example.org).\n\n- Première ligne d’une liste\n- Deuxième ligne, plus longue, qui passe à la ligne pour montrer comment la puce tient sa place\n    - Une sous-ligne\n    - Une autre\n\n> [!attention] Vérifier deux fois\n> Ce qui se vérifie à deux se dit à voix haute.\n\n## Le contenu\n\n| Tiroir | Contenu | Date |\n| --- | --- | --- |\n| Un | Compresses | Janvier |\n| Deux | Tubulures | Mars |\n\n1. Ouvrir\n2. Compter\n3. Refermer\n\n### À deux\n\n- [ ] Plombs posés\n- [x] Liste signée\n\n> [!alerte] Ne pas oublier\n> Le plomb se note au cahier.\n\n## Ensuite\n\n" + String(repeating: "Un dernier paragraphe, pour que la page défile et que la barre dise la section lue. ", count: 12)
            // Son PDF, quand l'essai en demande un (`AIDES_ESSAI_PDF`) : il s'affiche avant le texte (A2138).
            if let d = DocumentEssai.pdf, case .success(let doc) = b.joindreDocument(d, nom: "Inventaire du chariot.pdf", deja: 0) {
                p.commun.documents = [doc]
            }
            // « 2 » : un second document, et une aide qui en porte deux (le trombone et le menu de session, A2141).
            if ProcessInfo.processInfo.environment["AIDES_ESSAI_PDF"] == "2", let d = DocumentEssai.pdf {
                if case .success(let doc) = b.joindreDocument(d, nom: "Plan du service.pdf", deja: 1) { p.commun.documents.append(doc) }
                if let acr = b.aides.first(where: { $0.commun.titre.contains("Arrêt cardiaque") }), var a = b.dupliquer(acr.id),
                   case .success(let un) = b.joindreDocument(d, nom: "Fiche du service.pdf", deja: 0),
                   case .success(let deux) = b.joindreDocument(d, nom: "Numéros utiles.pdf", deja: 1) {
                    a.commun.titre = "Aide à deux documents"; a.commun.documents = [un, deux]
                    b.enregistrer(a)
                }
            }
            b.enregistrer(p)
        }
        // `-essaiFilm` (`testFilm`) : le protocole et le PDF que l'essai envoie, et le doigt montré à l'écran.
        if ProcessInfo.processInfo.arguments.contains("-essaiFilm") {
            let e = ProcessInfo.processInfo.environment
            if let titre = e["AIDES_FILM_TITRE"], !b.protocoles.contains(where: { $0.titre == titre }) {
                var p = Protocole.vierge()
                p.commun.titre = titre; p.texte = e["AIDES_FILM_TEXTE"] ?? ""
                if let d = e["AIDES_FILM_PDF"].flatMap({ Data(base64Encoded: $0) }),
                   case .success(let doc) = b.joindreDocument(d, nom: (e["AIDES_FILM_NOM"] ?? "Document") + ".pdf", deja: 0) { p.commun.documents = [doc] }
                b.enregistrer(p)
            }
            DoigtMontre.brancher()
        }
        // `-essaiMinuteursCourts` (essais d'alarme, simulateur seulement) : les minuteurs de l'arrêt cardiaque d'exemple
        // durent 20 s au plus (signal d'avant à 5 s) — trois essais attendaient 2 à 4 min une échéance. L'alarme, la
        // notification et leur chemin restent les vrais ; seule la durée écrite dans l'aide change, sur l'appareil d'essai.
        if ProcessInfo.processInfo.arguments.contains("-essaiMinuteursCourts") {
            for var a in b.aides where a.commun.titre.contains("Arrêt cardiaque") && !a.commun.titre.contains("(copie)") {
                guard a.minuteurs.contains(where: { $0.secondes > 20 }) else { continue }
                for i in a.minuteurs.indices {
                    a.minuteurs[i].secondes = min(a.minuteurs[i].secondes, 20)
                    if let p = a.minuteurs[i].signalAvant { a.minuteurs[i].signalAvant = min(p, 5) }
                }
                b.enregistrer(a)
            }
        }
        #endif
        #if os(iOS)
        ActiviteEnDirect.brancherGestes()   // le « ＋ » de l'écran verrouillé (A2060), même app relancée en arrière-plan
        #endif
        #if os(iOS)
        // iOS peut relancer l'app en fond pour l'activité affichée : aucun écran ne s'ouvre, donc aucun `.task`. Une activité
        // sans session se ferme d'ici (sinon elle restait jusqu'au retour au premier plan).
        Task { @MainActor in
            ActiviteEnDirect.reprendre(b); ActiviteEnDirect.suivre(b)
            // Même raison pour la montre (A2066) : sa demande réveille l'app en fond, et n'y trouvait personne pour répondre.
            PontMontre.partage.brancher(b); PontMontre.partage.activer()
        }
        #endif
        Raccourcis.partage.bibliotheque = b   // Spotlight et Raccourcis (A2024) : lisible dès un lancement à froid
        _compte = State(initialValue: c)
        let r = Self.recherche(b), s = Synchronisation(compte: c, bibliotheque: b)
        s.surTermesVeille = { [weak r] in Task { await r?.termesRecus() } }
        _veille = State(initialValue: r)
        let x = Self.service(c, b, r)
        Self.relier(x, s)
        _ia = State(initialValue: x)
        _ecrivain = State(initialValue: EcrivainIA(b, x))
        _synchro = State(initialValue: s)
        _partage = State(initialValue: PartageApp(compte: c))
        _temporaires = State(initialValue: ConnexionsTemporaires(compte: c))
    }

    /// La recherche de la veille (A2202) ; `-essaiVeille`, simulateur seulement : aucune requête ne sort.
    private static func recherche(_ b: Bibliotheque) -> RechercheVeille {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-essaiVeille") { return EssaiVeille.poser(b) }
        #endif
        return RechercheVeille(b)
    }

    /// L'IA branchée (A2203), et les termes de veille qu'elle écrit (A1045, A1090).
    private static func service(_ c: Compte, _ b: Bibliotheque, _ r: RechercheVeille) -> ServiceIA {
        let s = ServiceIA(c, b)
        r.ia = (peut: { [weak s] e in s?.peutTermes(e) ?? false }, termes: { [weak s] e, t in await s?.termes(e, t) })
        #if targetEnvironment(simulator)
        EssaiIA.poser(b)
        #endif
        return s
    }
    /// L'IA relit le compte avant de payer, et lui donne aussitôt ce qu'elle a rendu (A2206, A2207).
    private static func relier(_ ia: ServiceIA, _ s: Synchronisation) {
        ia.relever = { [weak s] in await s?.releverEtat() ?? false }
        ia.partagerTextes = { [weak s] in await s?.releverTextes() }
    }
    /// La veille, puis ce que l'IA lit d'office (A893) : rien pendant une session, rien sans l'avoir choisi.
    private func veiller() async { await veille.chercher(); await ia.lireDOffice() }

    /// La synchro passe au lancement, au retour au premier plan, puis toutes les minutes — jamais pendant une session
    /// (règle 11 : rien ne redessine le mode crise) ; elle reprend dès la session terminée (A2013).
    private func synchroniser() async {
        // Jamais l'espace d'un autre (la bascule n'a pas encore eu lieu) : rien de sans-compte ne part par mégarde.
        guard compte.connecte, bibliotheque.sessions.isEmpty,
              bibliotheque.dossier == Espaces.dossier(compte.session?.utilisateur) else { return }
        await synchro.passer()
    }

    /// Le compte a changé (connexion, déconnexion, session refusée par le serveur) : son espace s'ouvre — jamais pendant
    /// une session vive, qui finit dans l'espace où elle a commencé ; la bascule attend sa fin.
    /// L'espace ouvert, sa synchro part d'ici (A2091) : la boucle, partie au même instant que la connexion, trouvait encore
    /// l'espace d'avant et se rendormait soixante secondes. Rend vrai si un espace s'est ouvert.
    @discardableResult private func basculer() -> Bool {
        let u = compte.session?.utilisateur
        guard bibliotheque.dossier != Espaces.dossier(u), bibliotheque.sessions.isEmpty else { return false }
        Espaces.preparer(u)
        let b = Bibliotheque(dossier: Espaces.dossier(u))
        UserDefaults.standard.set(u ?? "", forKey: Self.cleEspace)
        bibliotheque = b
        Raccourcis.partage.bibliotheque = b
        synchro = Synchronisation(compte: compte, bibliotheque: b)
        let r = Self.recherche(b)
        synchro.surTermesVeille = { [weak r] in Task { await r?.termesRecus() } }
        veille = r
        ia = Self.service(compte, b, r)
        Self.relier(ia, synchro)
        ecrivain = EcrivainIA(b, ia)
        horloge.changer(b)
        Task { await synchroniser() }
        return true
    }

    /// A2052 : au déverrouillage et au retour au premier plan, ce qui n'a pas pu être lu (appareil pas encore
    /// déverrouillé depuis son démarrage) est relu. Si le trousseau rend enfin la session, l'espace du compte s'ouvre
    /// (`basculer`, par le changement de `compte.session`) et celui où l'app attendait n'écrit rien de ce qu'il retenait.
    private func relireApresVerrou() {
        if !compte.relireCoffre() {
            bibliotheque.relire()
            ActiviteEnDirect.reprendre(bibliotheque); ActiviteEnDirect.suivre(bibliotheque)
        }
    }

    var body: some Scene {
        WindowGroup {
            PorteDEntree()
                #if os(macOS)
                .frame(minWidth: 900, minHeight: 640)
                #endif
                // Avant les `.environment` : posée après, cette vue ne les reçoit pas et l'app se ferme au lancement (A2100).
                .background { VeilleReception() }
                .environment(bibliotheque)
                .environment(horloge)
                .environment(compte)
                .environment(synchro)
                .environment(partage)
                .environment(temporaires)
                .environment(veille)
                .environment(ia)
                .environment(ecrivain)
                // Ce qui est branché sur le compte se lit une fois par espace ouvert (A903), jamais pendant une session.
                .task(id: ObjectIdentifier(ia)) { if compte.connecte && bibliotheque.sessions.isEmpty { await ia.relire() } }
                .tint(Color.Contrat.act)
                // Tout texte sans police dite : le corps du système.
                .font(.ui(Mesure.tItem, .regular))
                // Une seule horloge pour toutes les sessions vives : elle sonne où que l'on soit dans l'app.
                .task { horloge.lancer(bibliotheque) }
                // Ce que la recherche lira se prépare en fond, une fois l'accueil posé — jamais pendant une session (règle 11).
                .task(id: ObjectIdentifier(bibliotheque)) {
                    try? await Task.sleep(for: .seconds(2))
                    guard !Task.isCancelled, bibliotheque.sessions.isEmpty else { return }
                    await bibliotheque.catalogue.preparer()
                }
                // La veille (A852, A2202) : huit secondes après l'ouverture, puis deux fois par heure ce qui est dû — jamais
                // éteinte, en pause ni pendant une session (`chercher` le vérifie lui-même).
                .task(id: ObjectIdentifier(veille)) {
                    try? await Task.sleep(for: .seconds(8))
                    while !Task.isCancelled {
                        await veiller()
                        try? await Task.sleep(for: .seconds(1800))
                    }
                }
                .task(id: compte.connecte) {
                    while compte.connecte && !Task.isCancelled {
                        await synchroniser()
                        try? await Task.sleep(for: .seconds(60))
                    }
                }
                // Le partage de session (A2015) : sa boucle vit tant que le partage vit, hors de tout écran.
                .task(id: partage.relais.partage) { await partage.boucle(bibliotheque) }
                .task { await partage.reprendre({ bibliotheque }, connecte: { compte.connecte }) }   // l'app tuée en plein partage (A2105)
                .onChange(of: compte.session?.utilisateur) { _, _ in basculer() }
                #if os(iOS)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in
                    relireApresVerrou()
                }
                #endif
                #if os(iOS)
                // L'Apple Watch en miroir (A2021) : chaque changement des sessions vives part au poignet.
                .task(id: ObjectIdentifier(bibliotheque)) {
                    PontMontre.partage.activer(); PontMontre.partage.brancher(bibliotheque)
                    // App relancée pendant une session : son activité est reprise, une activité sans session se ferme.
                    ActiviteEnDirect.reprendre(bibliotheque); ActiviteEnDirect.suivre(bibliotheque)
                }
                .onChange(of: bibliotheque.sessions) { _, _ in PontMontre.partage.publier(); ActiviteEnDirect.suivre(bibliotheque) }
                #endif
                .onChange(of: bibliotheque.sessions.isEmpty) { _, vide in
                    guard vide else { return }
                    if !basculer() { Task { await synchroniser(); await veiller() } }
                }
                // L'autorisation des notifications se demande au lancement, hors de toute session : demandée au
                // démarrage d'une aide, sa feuille système tombait par-dessus le mode crise ou le compte rendu (essai
                // iPad) — règle 11, rien n'interrompt une session. Le système ne la repose plus une fois répondue.
                // Une fois la réponse connue, les notifications d'une session reprise sont posées.
                // Sur un appareil neuf, c'est la page des autorisations qui la pose, après en avoir dit la raison (A2120).
                .task(id: PremiereOuverture.partage.etape) {
                    Alarmes.brancher()
                    guard PremiereOuverture.partage.etape == nil else { return }
                    await Alarmes.demander(); Alarmes.reconcilier(bibliotheque)
                }
                // A2003 : l'autorisation des alarmes du système, au lancement aussi (jamais au démarrage d'une session),
                // dès qu'une aide porte un minuteur vital.
                .task(id: PremiereOuverture.partage.etape) {
                    if PremiereOuverture.partage.etape == nil, bibliotheque.aides.contains(where: { $0.minuteurs.contains(where: \.vital) }) { await AlarmesVitales.demander() }
                }
        }
        .onChange(of: phase, initial: true) { _, p in partage.arrierePlan = p == .background }
        .onChange(of: phase) { _, p in
            if p == .active { relireApresVerrou(); Son.partage.auPremierPlan(); Task { await veiller() } }
            horloge.phase(p, bibliotheque)
            // Au retour, et en partant : ce qui vient d'être écrit. En partant, l'app reste éveillée le temps de le finir.
            #if os(iOS)
            if p == .background {
                ImagesDecodees.vider()   // une app légère en fond est gardée par le système, session comprise (A2113)
                finirEnFond {
                    await synchroniser()
                    while synchro.enRoute { try? await Task.sleep(for: .milliseconds(200)) }   // un passage déjà en route
                }
                return
            }
            #endif
            if p != .inactive { Task { await synchroniser() } }
        }
        // Les menus (barre des menus du Mac, ⌘ maintenu sur un clavier d'iPad) : `CommandesApp`.
        .commands { CommandesApp() }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        .windowResizability(.contentMinSize)
        #endif
    }
}
