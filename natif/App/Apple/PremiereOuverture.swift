import SwiftUI
import AidesBibliotheque
import AidesCompte
#if os(iOS)
import UIKit
#endif

/// LA PREMIÈRE OUVERTURE (A2120) : ce que fait l'app et pour qui, puis pourquoi elle demande deux autorisations. Deux écrans,
/// une seule fois, sur un appareil neuf seulement. Ce qui reste à montrer survit à l'app fermée.
@MainActor @Observable
final class PremiereOuverture {
    static let partage = PremiereOuverture()
    private static let cle = "premiereOuverture"

    enum Etape: String { case bienvenue, autorisations }
    /// nil : plus rien à montrer.
    private(set) var etape: Etape? = UserDefaults.standard.string(forKey: PremiereOuverture.cle).flatMap(Etape.init(rawValue:)) {
        didSet { UserDefaults.standard.set(etape?.rawValue, forKey: Self.cle) }
    }
    /// « Rejoindre une session » : l'app s'ouvre sur la saisie du code, et ce qui reste à montrer attend la fin de la session.
    private(set) var rejoint = false
    /// Le code à mettre dans le champ, "" sans code ; pris par la racine.
    var code: String?
    /// « Me connecter » : l'écran de connexion s'ouvre sur l'accueil, après les autorisations.
    var versCompte = false

    /// Au lancement. `connecte` : app supprimée puis réinstallée, la session du compte est restée au trousseau — la bienvenue
    /// a été lue, mais les autorisations sont parties avec l'app.
    func auLancement(neuf: Bool, connecte: Bool) {
        #if targetEnvironment(simulator)
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-essaiBienvenue") { etape = .bienvenue; return }
        if args.contains("-essaiNeuf") || args.contains("-sansBienvenue") { etape = nil; return }
        if args.contains("-essaiGarde") { return }
        #endif
        if neuf { etape = connecte ? .autorisations : .bienvenue }
    }

    func choisi(compte: Bool = false) { versCompte = compte; etape = .autorisations }
    func finie() { etape = nil }

    func rejoindre(_ c: String) { code = c; rejoint = true }
    /// La session suivie prend l'écran : la bienvenue est derrière, les autorisations viendront après elle.
    func sessionSuivie() { if etape != nil { rejoint = true; etape = .autorisations } }
    func sessionQuittee() { rejoint = false }
}

/// Ce que montre la fenêtre : la première ouverture, ou l'app.
struct PorteDEntree: View {
    @Environment(PartageApp.self) private var partage
    private var premiere: PremiereOuverture { .partage }

    var body: some View {
        ZStack {
            if let e = premiere.etape, !premiere.rejoint, partage.invitee == nil {
                PremiereOuvertureView(etape: e).id(e).transition(.opacity)
            } else {
                RacineView().transition(.opacity)
            }
        }
        .animation(Mouvement.court, value: premiere.etape)
        .onChange(of: partage.invitee != nil, initial: true) { _, suivie in if suivie { premiere.sessionSuivie() } else { rendre() } }
        #if targetEnvironment(simulator)
        // `-essaiSombre` : sur les simulateurs de GitHub, `XCUIDevice.appearance` ne change rien à l'écran.
        .onAppear {
            guard ProcessInfo.processInfo.arguments.contains("-essaiSombre") else { return }
            for s in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
                for f in s.windows { f.overrideUserInterfaceStyle = .dark }
            }
        }
        #endif
    }

    /// Le temps que l'écran de la session se referme.
    private func rendre() {
        guard premiere.rejoint, premiere.code == nil else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            if partage.invitee == nil { premiere.sessionQuittee() }
        }
    }
}

/// Posé à la racine : la saisie du code et l'écran de connexion demandés par la première ouverture.
struct SuiteDeLaPremiereOuverture: ViewModifier {
    @Bindable var aig: Aiguillage
    @Environment(PartageApp.self) private var partage
    @Environment(Compte.self) private var compte
    @Bindable private var premiere = PremiereOuverture.partage

    init(aig: Aiguillage) { self.aig = aig }

    func body(content: Content) -> some View {
        content
            .onChange(of: premiere.code, initial: true) { _, c in
                if let c { premiere.code = nil; aig.rejoindre = c }
            }
            // Le code refermé sans avoir rejoint : on retrouve la page d'où l'on venait.
            .onChange(of: aig.rejoindre == nil) { _, ferme in
                guard ferme, premiere.rejoint else { return }
                Task {
                    try? await Task.sleep(for: .milliseconds(700))
                    if partage.invitee == nil, aig.rejoindre == nil { premiere.sessionQuittee() }
                }
            }
            .sheet(isPresented: $premiere.versCompte) {
                NavigationStack {
                    CompteView()
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Plus tard") { premiere.versCompte = false } } }
                }
                #if os(macOS)
                .frame(minWidth: 480, minHeight: 520)
                #endif
                .couvreLaFenetre()
                .environment(aig)
                // Connecté : l'accueil dit lui-même ce qui arrive du compte.
                .onChange(of: compte.connecte) { _, c in if c { premiere.versCompte = false } }
            }
    }
}

/// Un fait : son signe, son titre, ce qu'il veut dire.
struct Fait: View {
    let icone: String
    let titre: String
    let texte: String
    @ScaledMetric(relativeTo: .body) private var colonne: CGFloat = 28

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Image(systemName: icone).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.act)
                .frame(width: colonne).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(texte).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Le rôle de l'app et ses limites : dits à la première ouverture, relus dans Moi. Un seul texte pour les deux.
enum RoleApp {
    static let titre = "Les bons gestes, cochés au bon moment."
    static let phrase = "Votre aide-mémoire clinique\u{00A0}: en urgence, vos aides se déroulent étape par étape, chrono et minuteurs sous les yeux, à côté de vos protocoles."

    @ViewBuilder static func faits(complet: Bool) -> some View {
        Fait(icone: "shield", titre: "Un outil professionnel",
             texte: "Réservé aux professionnels de santé. " + (complet ? "Ni diagnostic, ni calcul de dose. " : "")
                + "Il ne remplace ni votre jugement, ni les recommandations, ni l’avis d’un confrère.")
        Fait(icone: "pencil", titre: "Vous restez maître du contenu",
             texte: "Vous le validez et en êtes responsable. Exemples à relire avant tout usage.")
        Fait(icone: "person.slash", titre: "Jamais de données patient", texte: "N’écrivez rien qui identifie un patient.")
        Fait(icone: appareil, titre: "Hors ligne d’abord", texte: "Vos aides restent sur cet appareil, sauf si vous vous connectez.")
    }

    static var appareil: String {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
        #else
        "laptopcomputer"
        #endif
    }
}

struct PremiereOuvertureView: View {
    let etape: PremiereOuverture.Etape
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var demande = false
    private var premiere: PremiereOuverture { .partage }

    var body: some View {
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    LogoMarque(taille: 44).foregroundStyle(Color.Contrat.ink).padding(.bottom, 14)
                    switch etape {
                    case .bienvenue: bienvenue
                    case .autorisations: autorisations
                    }
                }
                .padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 8)
                .frame(maxWidth: 540)
                // Les boutons au pied de l'écran ; sur un grand écran, la page garde la hauteur d'une page. En grand texte tout
                // défile d'un tenant : on passe devant les rappels avant d'atteindre les choix.
                .frame(minHeight: min(g.size.height, 800))
                .frame(maxWidth: .infinity, minHeight: g.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.Contrat.amb.ignoresSafeArea())
        .onOpenURL { lien($0) }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { if let u = $0.webpageURL { lien(u) } }   // le Mac (A2122)
        .modifier(TemoinsEssai())
    }

    /// Une invitation touchée sur un appareil neuf mène au code, tout de suite ; un autre lien attend l'accueil.
    private func lien(_ u: URL) {
        if case .rejoindre(let c)? = LienApp.lire(u.absoluteString) { premiere.rejoindre(c) } else { Raccourcis.partage.lien = u }
    }

    private func titre(_ t: String) -> some View {
        Text(t).font(.titre(Mesure.tVal)).foregroundStyle(Color.Contrat.ink)
            .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
    }

    // MARK: Ce que fait l'app, et pour qui

    @ViewBuilder private var bienvenue: some View {
        titre(RoleApp.titre)
        Text(RoleApp.phrase).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
            .fixedSize(horizontal: false, vertical: true).padding(.top, 12)
        VStack(alignment: .leading, spacing: 14) { RoleApp.faits(complet: false) }.padding(.top, 20)
        Spacer(minLength: 20)
        VStack(spacing: 10) {
            Button { premiere.choisi() } label: { Text("Découvrir avec 2 exemples").frame(maxWidth: .infinity) }
                .buttonStyle(.pwaPlein)
            Button { premiere.choisi(compte: true) } label: {
                VStack(spacing: 2) {
                    Text("Me connecter").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.act)
                    Text("facultatif\u{00A0}· mes aides et mon équipe").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: Mesure.btnH)
                .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.btnR))
                .contentShape(.rect(cornerRadius: Mesure.btnR))
            }
            .buttonStyle(.appui())
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 24) { liens }
                VStack(spacing: 0) { liens }
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder private var liens: some View {
        Button("Partir de zéro") { bibliotheque.retirerExemples(); premiere.choisi() }.modifier(LienDeChoix())
        Button("Rejoindre une session") { premiere.rejoindre("") }.modifier(LienDeChoix())
    }

    private struct LienDeChoix: ViewModifier {
        func body(content: Content) -> some View {
            content.buttonStyle(.plain).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.act)
                .frame(minHeight: 44).contentShape(.rect)
        }
    }

    // MARK: Les autorisations

    /// UN SEUL bouton, qui mène à la demande du système : ni « Plus tard », ni image de l'alerte, ni « Autoriser » (règles d'Apple
    /// pour une page posée avant une demande). Un refus laisse tout le reste marcher.
    @ViewBuilder private var autorisations: some View {
        titre("Un minuteur doit sonner, même si vous quittez l’app.")
        Text(Self.annonce).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
            .fixedSize(horizontal: false, vertical: true).padding(.top, 12)
        VStack(alignment: .leading, spacing: 14) {
            Fait(icone: "bell", titre: "Les notifications",
                 texte: "Elles vous préviennent quand un minuteur se termine. Elles ne servent à rien d’autre.")
            #if os(iOS)
            Fait(icone: "alarm", titre: "Les alarmes",
                 texte: "Un minuteur que vous avez marqué «\u{00A0}vital\u{00A0}» sonne même en mode silencieux.")
            #endif
        }
        .padding(.top, 20)
        apercu.padding(.top, 34)
        Spacer(minLength: 20)
        Button { continuer() } label: { Text("Continuer").frame(maxWidth: .infinity) }
            .buttonStyle(.pwaPlein).disabled(demande)
    }

    private static var annonce: String {
        #if os(iOS)
        (UIDevice.current.userInterfaceIdiom == .pad ? "L’iPad" : "L’iPhone") + " va vous poser deux questions."
        #else
        "Le Mac va vous poser une question."   // pas d'alarmes du système sur Mac
        #endif
    }

    private var apercu: some View {
        HStack(alignment: .top, spacing: 12) {
            LogoMarque(taille: 26).foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Color(red: 0x17 / 255, green: 0x47 / 255, blue: 0x7F / 255), in: .rect(cornerRadius: 10))   // l'icône de l'app, jour et nuit
            VStack(alignment: .leading, spacing: 2) {
                Text("Cycle RCP terminé").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text("Arrêt cardiaque").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("maint.").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .carte()
        .shadow(color: Color.Contrat.ombre, radius: 15, y: 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Exemple de notification\u{00A0}: Cycle RCP terminé, Arrêt cardiaque")
    }

    private func continuer() {
        demande = true
        #if os(macOS)
        // La question du Mac est une bannière, qu'on peut laisser sans réponse : l'app ne l'attend pas.
        Task { await Alarmes.demander() }
        premiere.finie()
        #else
        Task {
            await Alarmes.demander()
            await AlarmesVitales.demander()
            premiere.finie()
        }
        #endif
    }
}

/// Moi › « Rôle et limites » : ce qui a été dit à la première ouverture, en entier, à relire quand on veut.
struct RoleView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    Text(RoleApp.phrase).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    RoleApp.faits(complet: true)
                }
                .padding(.vertical, 8)
            }
            .rangeePWA()
        }
        .pageDeReglages("Rôle et limites")
    }
}
