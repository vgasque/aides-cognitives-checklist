import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins
import AidesModele
import AidesBibliotheque
import AidesMoteur
import AidesCompte
#if os(iOS)
import VisionKit
#endif

/// LE PARTAGE DE SESSION, côté écran (lot natif 9, A2015). Le relais tourne à part, au rythme de la PWA (2 s quand on
/// agit, 5 s au calme pendant une crise, 15 s en arrière-plan) ; rien ici n'attend le réseau (règle 15) : un geste se
/// pose dans la session, et la boucle l'emporte au tour suivant.
@MainActor
@Observable
final class PartageApp {
    let relais: Relais
    /// L'invité suit la session dans une bibliothèque À PART, jetable : rien de la session d'un autre n'entre dans la
    /// sienne (« rien n'est installé sur cet appareil »).
    var invitee: Bibliotheque?
    var erreur: String?
    /// Posé à chaque changement de phase : lue dans la boucle, la phase de l'app restait celle du départ du partage.
    @ObservationIgnored var arrierePlan = false

    init(compte: Compte) { relais = Relais(compte: compte) }

    /// La bibliothèque où vit la session partagée.
    func lieu(_ principale: Bibliotheque) -> Bibliotheque? {
        switch relais.mode {
        case .hote: return principale
        case .invite: return invitee
        case .off: return nil
        }
    }

    /// La boucle : un tour, puis l'attente que dit le relais ; elle s'arrête d'elle-même quand le partage meurt.
    func boucle(_ principale: Bibliotheque) async {
        while relais.mode != .off && !Task.isCancelled {
            guard let b = lieu(principale) else { return }
            await relais.tour(b)
            guard relais.vivant else { return }
            try? await Task.sleep(for: .milliseconds(Int(relais.delai(crise: true, arrierePlan: arrierePlan))))
        }
    }

    /// Rejoindre : le code, le rôle choisi dans la liste fermée ; la fiche reçue passe par la migration (règle 5).
    func rejoindre(code: String, role: String) async -> Bool {
        do {
            try await relais.rejoindre(code: code, role: role)
            guard let f = relais.fiche, f["id"].chaine != nil else { relais.arreter(); throw Relais.Refus.raison("refused") }
            let aide = Migration.aide(f)
            let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("invite-" + UUID().uuidString))
            b.enregistrer(aide)
            _ = b.demarrer(aide)
            invitee = b
            erreur = nil
            return true
        } catch Relais.Refus.raison(let r) {
            erreur = Relais.message(r)
        } catch {
            erreur = Relais.message("reseau")
        }
        return false
    }

    /// Partir : les gestes en attente partent avec le départ, puis la session jetable est effacée.
    func quitter() async {
        await relais.quitter()
        if let d = invitee?.dossier { try? FileManager.default.removeItem(at: d) }
        invitee = nil
    }
}

extension EnvironmentValues {
    /// L'écran de session d'un invité : « Quitter le partage » remplace « Terminer la session ».
    @Entry var partageInvite: Bool = false
}

/// Le mot du quai d'état : le seul changement que le réseau puisse faire chez l'hôte (règle 15).
struct EtatPartage: View {
    @Environment(PartageApp.self) private var partage
    let aideId: String

    var body: some View {
        let r = partage.relais
        if r.mode != .off, r.aideId == aideId {
            // « Connexion perdue » vient du temps qui passe sans réponse : relu toutes les deux secondes.
            TimelineView(.periodic(from: .now, by: 2)) { _ in
                let e = etat(r)
                Label(e.0, systemImage: r.perime ? "wifi.exclamationmark" : "dot.radiowaves.left.and.right")
                    .font(.ui(Mesure.tMeta, .bold)).foregroundStyle(e.1)
                    .lineLimit(1)
                    .accessibilityLabel("Partage : " + e.0)
            }
        }
    }

    private func etat(_ r: Relais) -> (String, Color) {
        if r.statut != "active" { return (r.statut == "revoked" ? "Accès retiré" : "Partage terminé", Color.Contrat.ink2) }
        if r.perime { return ("Connexion perdue", Color.Contrat.warn) }
        if r.mode == .invite {
            if r.mainOfferte { return ("Main offerte", Color.Contrat.act) }
            return (r.role == "lead" ? "En direct\u{00A0}· vous conduisez" : "En direct", Color.Contrat.ok)
        }
        let n = r.participants.filter { !$0.hote && !$0.retire && !$0.detache }.count
        return (n > 0 ? "Partagé\u{00A0}· \(n)" : "Partagé", Color.Contrat.ok)
    }
}

/// « Partager la session » (A2050) : ce que voit l'autre, « Partager » ; une fois ouvert, l'état du lien, le code à viser
/// ou à dicter, qui est avec vous, puis « Arrêter ». La bande des temps reste au pied (A2038).
struct PartageFeuille: View {
    @Environment(PartageApp.self) private var partage
    @Environment(Compte.self) private var compte
    @Environment(\.dismiss) private var fermer
    let aide: Aide
    let session: Session
    @State private var enCours = false
    @State private var erreur: String?
    @State private var conduisent = false
    @State private var confirmerFin = false
    @State private var aCouper: Relais.Participant?

    private var ici: Bool { partage.relais.mode == .hote && partage.relais.aideId == aide.id }

    var body: some View {
        NavigationStack {
            List {
                if !compte.connecte {
                    Section {
                        Text("Le partage passe par le serveur de votre compte. Connectez-vous dans Moi, puis revenez ici : votre session continue pendant ce temps.")
                            .foregroundStyle(Color.Contrat.ink)
                    }
                    .rangeePWA()
                } else if partage.relais.mode != .off && !ici {
                    Section { Text("Un autre partage est déjà ouvert sur cet appareil. Arrêtez-le d’abord.").foregroundStyle(Color.Contrat.ink) }.rangeePWA()
                } else if ici { ouvert } else { ferme }
                if let erreur { Section { Text("△ \(erreur)").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.warn) }.rangeePWA() }
            }
            .pageDeReglages("Partager la session")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .alert("Arrêter le partage pour tous ?", isPresented: $confirmerFin) {
                Button("Arrêter le partage", role: .destructive) { Task { await partage.relais.terminer(); fermer() } }
                Button("Annuler", role: .cancel) {}
            } message: { Text("Votre session continue sur cet appareil ; ceux qui la suivaient ne la voient plus.") }
            .alert("Couper l’accès de « \(aCouper?.libelle ?? "") » ?", isPresented: Binding(get: { aCouper != nil }, set: { if !$0 { aCouper = nil } }), presenting: aCouper) { p in
                Button("Couper", role: .destructive) { Task { await partage.relais.retirer(p.id) } }
                Button("Annuler", role: .cancel) {}
            } message: { _ in Text("Cette personne ne suit plus la session. Ce qu’elle a déjà relevé reste dans votre journal.") }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { BandeTemps(aide: aide, session: session) }
    }

    @ViewBuilder private var ferme: some View {
        Section {
            Button { Task { await ouvrir() } } label: {
                Label(enCours ? "Préparation…" : "Partager", systemImage: "person.2.wave.2").frame(maxWidth: .infinity)
            }
            .buttonStyle(.pwaPlein).disabled(enCours)
        } header: {
            Text("Un autre appareil suit la session et peut cocher avec vous. Seules les étapes et les heures passent, jamais un texte libre.")
                .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2).textCase(nil)
                .fixedSize(horizontal: false, vertical: true).padding(.bottom, 10)
        }
        .rangeeNue()
        Section {
            Toggle("Les invités peuvent tout faire", isOn: $conduisent)
        } footer: {
            NoteReglages(conduisent ? "Ils pourront aussi décocher, remettre un minuteur à zéro et terminer."
                         : "Ils cochent, constatent, notent l’heure et comptent ; défaire et terminer restent à vous.")
        }
        .rangeePWA()
    }

    @ViewBuilder private var ouvert: some View {
        let r = partage.relais, ps = r.participants.filter { !$0.hote }, la = ps.filter { !$0.retire && !$0.detache }
        Section {
            TimelineView(.periodic(from: .now, by: 2)) { _ in
                let ko = r.perime || r.statut != "active"
                HStack(spacing: 14) {
                    Image(systemName: ko ? "wifi.exclamationmark" : "dot.radiowaves.left.and.right")
                        .font(.system(size: 20, weight: .semibold)).foregroundStyle(ko ? Color.Contrat.warn : Color.Contrat.ok).frame(width: 28).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.statut != "active" ? "Partage terminé" : r.perime ? "Connexion perdue" : "Partagée, en ligne").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        Text(ko ? "Votre session continue seule. Rien n’est perdu ici." : "Si le réseau coupe, votre session continue seule.")
                            .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 4).accessibilityElement(children: .combine)
            }
        }
        .rangeePWA()
        if let code = r.code { Section { porte(code, r) }.rangeePWA() }
        Section {
            if la.isEmpty && r.codePrisPar == nil { RangeeReglage(titre: "Personne pour l’instant") }
            ForEach(ps) { participant($0) }
        } header: { TeteReglages("Avec vous", la.isEmpty ? nil : la.count) } footer: {
            if la.contains(where: { $0.role != "lead" }) { NoteReglages("Toucher une personne pour lui donner la main ou couper son accès. La main change quand elle accepte.") }
        }
        .rangeePWA()
        Section {
            if r.code == nil { GesteReglage(titre: "Inviter quelqu’un d’autre", icone: "person.badge.plus") { Task { await admettre() } } }
            GesteReglage(titre: "Arrêter le partage…", icone: "stop.circle", retire: true) { confirmerFin = true }
        }
        .rangeePWA()
    }

    /// Le code : à viser d'abord, à dicter sinon. Il se périme et ne sert qu'à une personne ; périmé, il s'efface devant
    /// le geste qui en donne un autre.
    private func porte(_ code: String, _ r: Relais) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { t in
            let reste = Int(ceil((r.codeJusqua - t.date.timeIntervalSince1970 * 1000) / 1000))
            VStack(spacing: 12) {
                if reste > 0 {
                    QRPartage(code: code)
                    Text(Partage.codeAffiche(code))
                        .font(.mono(34, .semibold, relativeTo: .largeTitle)).tracking(2).foregroundStyle(Color.Contrat.ink)
                        .lineLimit(1).minimumScaleFactor(0.6).textSelection(.enabled)
                        .accessibilityLabel("Code : " + code.map(String.init).joined(separator: " "))
                    Text("À viser avec l’autre appareil, ou à saisir dans Moi, « Rejoindre une session ». Il ne sert qu’à une personne, encore \(reste)\u{00A0}s.")
                        .font(.ui(Mesure.tBody, reste <= 30 ? .semibold : .regular))
                        .foregroundStyle(reste <= 30 ? Color.Contrat.warn : Color.Contrat.ink2).multilineTextAlignment(.center).monospacedDigit()
                    ShareLink(item: Partage.codeAffiche(code)) { Label("Envoyer le code…", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaContour).controlSize(.small)
                } else {
                    Text("Ce code a expiré.").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Button("Donner un nouveau code") { Task { await admettre() } }.buttonStyle(.pwaTrait).controlSize(.small)
                }
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10)
        }
    }

    /// Toute la rangée ouvre ses gestes, écrits en mots ; « Couper » demande avant (U22 : jamais par un balayage).
    @ViewBuilder private func participant(_ p: Relais.Participant) -> some View {
        let parti = p.retire || p.detache
        let etat = p.retire ? "Accès retiré" : p.detache ? "Parti" : p.role == "lead" ? "Conduit la session"
            : partage.relais.mainProposeeA == p.id ? "La main lui est proposée" : "Suit la session, peut cocher"
        let corps = RangeeReglage(titre: p.libelle, icone: parti ? "person.slash" : "person", sous: etat)
        if parti { corps.opacity(0.6) } else {
            Menu {
                // Proposer, jamais décider : le rôle change quand l'autre a pris la main (trois temps).
                if p.role != "lead" && partage.relais.mainProposeeA != p.id {
                    Button("Donner la main", systemImage: "hand.raised") { partage.relais.proposerMain(p.id) }
                }
                Button("Couper", systemImage: "xmark", role: .destructive) { aCouper = p }.tint(Color.Contrat.crit)
            } label: {
                HStack(spacing: 8) {
                    corps
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func ouvrir() async {
        enCours = true; erreur = nil
        defer { enCours = false }
        do { try await partage.relais.heberger(session: session, aide: aide.json, invitesConduisent: conduisent) }
        catch Relais.Refus.raison(let r) { erreur = Relais.message(r) }
        catch { erreur = Relais.message("reseau") }
    }

    private func admettre() async {
        do { try await partage.relais.admettre() }
        catch Relais.Refus.raison(let r) { erreur = Relais.message(r) }
        catch { erreur = Relais.message("reseau") }
    }
}

/// Le QR du code seul (comme la PWA quand elle n'a pas d'adresse partageable) : l'app ne connaît pas l'adresse de la PWA
/// de l'installation, elle n'en invente pas une. Fait une fois par code, toujours noir sur blanc : un viseur le lit de nuit.
private struct QRPartage: View {
    let code: String
    @State private var image: CGImage?

    var body: some View {
        Group {
            if let image { Image(decorative: image, scale: 1).interpolation(.none).resizable().scaledToFit() } else { Color.white }
        }
        .frame(width: 200, height: 200).padding(12)
        .background(.white, in: .rect(cornerRadius: 18))
        .accessibilityElement().accessibilityAddTraits(.isImage).accessibilityLabel("Code de session à scanner")
        .task(id: code) { image = Self.qr(code) }
    }

    private static func qr(_ code: String) -> CGImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(Partage.codeNorme(code).utf8)
        f.correctionLevel = "M"
        guard let img = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)) else { return nil }
        return CIContext().createCGImage(img, from: img.extent)
    }
}

/// « Rejoindre une session » : le code dicté, le rôle (neuf intitulés, jamais un champ : règle 15), ce qui est
/// enregistré et par qui — dit AVANT de rejoindre, comme l'écran d'entrée de la PWA.
struct RejoindreFeuille: View {
    @Environment(PartageApp.self) private var partage
    @Environment(\.dismiss) private var fermer
    @AppStorage("partageRole") private var role = "Renfort"
    @State private var code: String
    @State private var enCours = false
    @State private var lireQR = false
    /// La hauteur du contenu : sur iPad, la feuille s'y arrête au lieu de laisser sa moitié vide.
    @State private var haut: CGFloat = 0
    /// `#j=<code>` : le code d'un lien d'invitation, déjà dans le champ — rejoindre reste un geste (rôle, notice).
    init(codeInitial: String = "") { _code = State(initialValue: codeInitial.isEmpty ? "" : Partage.codeAffiche(codeInitial)) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                        TextField("Code affiché sur son écran", text: $code, prompt: Text("XXXX-XXXX")).accessibilityLabel("Code affiché sur son écran")
                            .font(.mono(24, .semibold, relativeTo: .title2))
                            .autocorrectionDisabled().submitLabel(.join)
                            #if os(iOS)
                            .textInputAutocapitalization(.characters)
                            #endif
                            .onSubmit { Task { await go() } }
                            // Un lien d'invitation collé (`…#j=XXXX-XXXX`) : son code seul (`shareCodeFromHash`).
                            .onChange(of: code) { _, v in if let c = Partage.codeDuLien(v), c != v { code = c } }
                            .frame(minHeight: 44)
                    #if os(iOS)
                    if LecteurQR.disponible {
                        GesteReglage(titre: "Lire le QR de son écran", icone: "qrcode.viewfinder") { lireQR = true }
                    }
                    #endif
                } header: { TeteReglages("Code affiché sur son écran") }
                .rangeePWA()
                Section {
                    Picker("Votre rôle", selection: $role) { ForEach(Relais.roles, id: \.self) { Text($0) } }
                } footer: { NoteReglages("C’est ainsi que l’équipe vous verra.") }
                .rangeePWA()
                if let e = partage.erreur { Section { Text("△ \(e)").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.warn) }.rangeePWA() }
                Section {
                    Button { Task { await go() } } label: {
                        Label(enCours ? "Connexion…" : "Rejoindre la session", systemImage: "person.2").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.pwaPlein).disabled(enCours || !Partage.codeValide(code))
                } footer: {
                    NoteReglages(Text("Vous suivrez **en direct** la session de la personne qui vous a montré ce code. **Rien n’est gardé sur cet appareil**, et l’accès s’arrête avec la session."))
                        .padding(.top, 6)
                }
                .rangeeNue()
                Section {
                    DisclosureGroup("Ce qui est enregistré, et par qui") {
                        Text("**Qui est responsable.** La session appartient au soignant qui vous a montré le code — lui, ou son établissement. C’est à lui que s’adressent vos questions et vos droits.")
                        Text("**Ce qui est enregistré.** Le rôle choisi ci-dessus, l’heure de vos actions et les étapes que vous cochez ou constatez. **Aucun texte libre n’est transmis** : les repères voyagent comme des références, jamais comme des mots. N’inscrivez aucune information permettant d’identifier le patient.")
                        Text("**Où et combien de temps.** Les évènements transitent par le serveur de synchronisation de cette installation, qui n’est qu’un relais : il est purgé automatiquement peu après la fin de la session. Le compte rendu reste sur l’appareil de l’hôte.")
                        Text("**Qui d’autre le voit.** Les autres participants voient votre rôle et vos actions — c’est le but : savoir qui a fait quoi.")
                        Text("**Vous pouvez partir à tout moment** (et l’hôte peut vous retirer l’accès). Ce que vous avez déjà relevé reste dans son compte rendu.")
                    }
                }
                .rangeePWA()
            }
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentSize.height + $0.contentInsets.top + 20 } action: { _, h in
                if abs(haut - h) > 1 { haut = h }
            }
            .pageDeReglages("Rejoindre une session")
            .scrollDismissesKeyboard(.interactively)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
            .onAppear { partage.erreur = nil; if !Relais.roles.contains(role) { role = "Renfort" } }
            #if os(iOS)
            .fullScreenCover(isPresented: $lireQR) {
                LecteurQR { lu in
                    // Le QR de la PWA porte l'adresse et le code (`shareJoinUrl`), le nôtre le code seul.
                    guard let c = Partage.codeDuLien(lu) ?? (Partage.codeValide(lu) ? Partage.codeNorme(lu) : nil) else { return false }
                    code = c; lireQR = false
                    Task { await go() }
                    return true
                }
            }
            #endif
        }
        #if os(iOS)
        .frame(idealHeight: haut > 0 ? haut : nil)
        .presentationSizing(.form.fitted(horizontal: false, vertical: true))
        #endif
    }

    private func go() async {
        guard Partage.codeValide(code), !enCours else { return }
        enCours = true
        defer { enCours = false }
        if await partage.rejoindre(code: code, role: role) { fermer() }
    }
}

/// L'écran de l'invité : la session suivie, dans sa bibliothèque jetable. Partir, c'est la quitter.
struct SessionInviteeView: View {
    @Environment(PartageApp.self) private var partage
    let bibliotheque: Bibliotheque

    var body: some View {
        if let id = partage.relais.aideId {
            SessionView(aideId: id)
                .environment(bibliotheque)
                .environment(\.partageInvite, true)
                .overlay(alignment: .top) {
                    if partage.relais.statut != "active" {
                        VStack(spacing: 10) {
                            Text(partage.relais.statut == "revoked" ? "L’hôte vous a retiré l’accès." : "Le partage est terminé.")
                                .font(.ui(Mesure.tItem, .bold))
                            Button("Fermer", systemImage: "xmark") { Task { await partage.quitter() } }
                                .buttonStyle(.pwaPlein)
                        }
                        .padding(16)
                        .carte()
                        .padding(.top, 80)
                    }
                }
        }
    }
}

#if os(iOS)
/// Le viseur (VisionKit) : le premier QR qui porte un code de session ferme la vue ; un autre QR est ignoré, dit en une
/// ligne. Rien n'est enregistré, l'image ne quitte pas l'appareil.
struct LecteurQR: View {
    static var disponible: Bool { DataScannerViewController.isSupported && DataScannerViewController.isAvailable }
    let lu: (String) -> Bool
    @Environment(\.dismiss) private var fermer
    @State private var autre = false
    var body: some View {
        NavigationStack {
            Viseur(lu: { s in if !lu(s) { autre = true } })
                .ignoresSafeArea()
                .overlay(alignment: .bottom) {
                    Text(autre ? "Ce QR ne porte pas de code de session." : "Visez le QR affiché sur l’écran du soignant.")
                        .font(.ui(Mesure.tBody, .semibold))
                        .padding(12).background(.regularMaterial, in: .rect(cornerRadius: 12)).padding(24)
                }
                .navigationTitle("Lire le QR")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
        }
    }

    private struct Viseur: UIViewControllerRepresentable {
        let lu: (String) -> Void
        func makeUIViewController(context: Context) -> DataScannerViewController {
            let v = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])], qualityLevel: .balanced,
                                              recognizesMultipleItems: false, isHighFrameRateTrackingEnabled: false,
                                              isHighlightingEnabled: true)
            v.delegate = context.coordinator
            try? v.startScanning()
            return v
        }
        func updateUIViewController(_ v: DataScannerViewController, context: Context) {}
        static func dismantleUIViewController(_ v: DataScannerViewController, coordinator: Coordinator) { v.stopScanning() }
        func makeCoordinator() -> Coordinator { Coordinator(lu: lu) }
        @MainActor final class Coordinator: NSObject, DataScannerViewControllerDelegate {
            let lu: (String) -> Void
            init(lu: @escaping (String) -> Void) { self.lu = lu }
            func dataScanner(_ s: DataScannerViewController, didAdd items: [RecognizedItem], allItems: [RecognizedItem]) {
                for case let .barcode(b) in items { if let t = b.payloadStringValue { lu(t); return } }
            }
        }
    }
}
#endif
