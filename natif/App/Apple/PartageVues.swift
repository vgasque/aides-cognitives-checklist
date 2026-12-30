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
    func boucle(_ principale: Bibliotheque, arrierePlan: @escaping () -> Bool) async {
        while relais.mode != .off && !Task.isCancelled {
            guard let b = lieu(principale) else { return }
            await relais.tour(b)
            guard relais.vivant else { return }
            try? await Task.sleep(for: .milliseconds(Int(relais.delai(crise: true, arrierePlan: arrierePlan()))))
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
        relais.detacher()
        await relais.cycle()
        relais.arreter()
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

/// « Partager cette session » : le code à dicter, ceux qui suivent, « Inviter quelqu'un d'autre », « Arrêter le partage ».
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

    private var ici: Bool { partage.relais.mode == .hote && partage.relais.aideId == aide.id }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section { Text(aide.titre).font(.ui(Mesure.tItem, .bold)) }
                if !compte.connecte {
                    Section {
                        Text("Le partage passe par le serveur de votre compte. Connectez-vous dans Moi › Compte, puis revenez ici.")
                    }
                } else if partage.relais.mode != .off && !ici {
                    Section { Text("Un autre partage est déjà ouvert sur cet appareil. Arrêtez-le d’abord.") }
                } else if !ici {
                    Section {
                        Toggle("Les invités peuvent tout faire", isOn: $conduisent)
                    } footer: {
                        Text(conduisent ? "Ils pourront aussi décocher, remettre un minuteur à zéro et terminer."
                             : "Ils cochent, constatent, notent l’heure et comptent ; défaire et terminer restent à vous.")
                    }
                    Section {
                        Button(enCours ? "Préparation…" : "Partager", systemImage: "person.2.wave.2") { Task { await ouvrir() } }
                            .disabled(enCours)
                    } footer: {
                        Text("Aucun texte libre n’est transmis : les repères voyagent comme des références, jamais comme des mots.")
                    }
                } else {
                    sectionCode
                    sectionParticipants
                    Section {
                        Button("Arrêter le partage…", systemImage: "stop.circle", role: .destructive) { confirmerFin = true }
                    }
                }
                if let erreur { Section { Text("△ \(erreur)").foregroundStyle(Color.Contrat.warn) } }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle("Partager cette session")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .alert("Arrêter le partage pour tous ?", isPresented: $confirmerFin) {
                Button("Arrêter le partage", role: .destructive) { Task { await partage.relais.terminer(); fermer() } }
                Button("Annuler", role: .cancel) {}
            } message: { Text("Votre session continue sur cet appareil ; ceux qui la suivaient ne la voient plus.") }
        }
    }

    @ViewBuilder private var sectionCode: some View {
        let r = partage.relais
        Section {
            if let code = r.code {
                VStack(spacing: 6) {
                    Text(Partage.codeAffiche(code))
                        .font(.mono(40, .semibold, relativeTo: .largeTitle))
                        .tracking(2).foregroundStyle(Color.Contrat.ink)
                        .textSelection(.enabled)
                        .accessibilityLabel("Code : " + code.map(String.init).joined(separator: " "))
                    TimelineView(.periodic(from: .now, by: 1)) { t in
                        let reste = Int(ceil((r.codeJusqua - t.date.timeIntervalSince1970 * 1000) / 1000))
                        Text(reste > 0 ? "encore \(reste) s\u{00A0}· un code ne sert qu’à une personne"
                             : "code expiré — « Inviter quelqu’un d’autre » en donne un nouveau")
                            .font(.ui(Mesure.tMeta, .semibold))
                            .foregroundStyle(reste > 0 && reste <= 30 ? Color.Contrat.warn : Color.Contrat.ink2)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                if let qr = Self.qr(code) {
                    Image(decorative: qr, scale: 1).interpolation(.none).resizable().scaledToFit()
                        .frame(maxWidth: 220).frame(maxWidth: .infinity)
                        .accessibilityLabel("Code de session à scanner")
                }
                ShareLink(item: Partage.codeAffiche(code)) { Label("Envoyer le code…", systemImage: "square.and.arrow.up") }
            } else {
                Text(r.codePrisPar.map { "\($0) a rejoint — un code ne sert qu’une fois." } ?? "La porte est fermée.")
                Button("Inviter quelqu’un d’autre", systemImage: "person.badge.plus") { Task { await admettre() } }
            }
        } header: { Text("Faites saisir ce code") } footer: {
            Text("Sur l’autre appareil : Moi › Rejoindre une session. Ce qu’il coche et note entre dans votre journal.")
        }
    }

    @ViewBuilder private var sectionParticipants: some View {
        let ps = partage.relais.participants.filter { !$0.hote }
        Section("Participants\u{00A0}· \(ps.filter { !$0.retire && !$0.detache }.count)") {
            if ps.isEmpty { Text("Personne pour l’instant.").foregroundStyle(Color.Contrat.ink2) }
            ForEach(ps) { p in
                // U22 : « Donner la main » et « Couper » visibles sous le nom, comme la PWA — un balayage complet
                // coupait l'accès sans qu'on le sache possible, ni qu'on le veuille, en soin.
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(p.libelle)
                        Spacer()
                        Text(p.retire ? "retiré" : p.detache ? "parti" : p.role == "lead" ? "conduit"
                             : partage.relais.mainProposeeA == p.id ? "main proposée" : "suit la session")
                            .foregroundStyle(Color.Contrat.ink2)
                    }
                    if !p.retire && !p.detache {
                        HStack(spacing: 8) {
                            // Proposer, jamais décider : le rôle change quand l'autre a pris la main (trois temps).
                            if p.role != "lead" && partage.relais.mainProposeeA != p.id {
                                Button("Donner la main") { partage.relais.proposerMain(p.id) }
                                    .buttonStyle(.pwaContour).controlSize(.small)
                            }
                            Button("Couper") { Task { await partage.relais.retirer(p.id) } }
                                .buttonStyle(.pwaContour).controlSize(.small).tint(Color.Contrat.crit)
                        }
                    }
                }
            }
            if ps.contains(where: { !$0.retire && !$0.detache }) {
                Text("« Donner la main » propose de conduire la session ; elle change de main quand la personne accepte. « Couper » retire son accès.")
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
        }
    }

    /// Le QR du code seul (comme la PWA quand elle n'a pas d'adresse partageable) : l'app ne connaît pas l'adresse de
    /// la PWA de l'installation, elle n'en invente pas une.
    static func qr(_ code: String) -> CGImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(Partage.codeNorme(code).utf8)
        f.correctionLevel = "M"
        guard let img = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)) else { return nil }
        return CIContext().createCGImage(img, from: img.extent)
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

/// « Rejoindre une session » : le code dicté, le rôle (neuf intitulés, jamais un champ : règle 15), ce qui est
/// enregistré et par qui — dit AVANT de rejoindre, comme l'écran d'entrée de la PWA.
struct RejoindreFeuille: View {
    @Environment(PartageApp.self) private var partage
    @Environment(\.dismiss) private var fermer
    @AppStorage("partageRole") private var role = "Renfort"
    @State private var code: String
    @State private var enCours = false
    @State private var lireQR = false
    /// `#j=<code>` : le code d'un lien d'invitation, déjà dans le champ — rejoindre reste un geste (rôle, notice).
    init(codeInitial: String = "") { _code = State(initialValue: codeInitial.isEmpty ? "" : Partage.codeAffiche(codeInitial)) }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section {
                    Text("Vous allez suivre **en direct** la session ouverte par le soignant qui vous a montré ce code. **Rien n’est gardé sur cet appareil**, et l’accès s’arrête avec la session.")
                }
                Section("Code affiché sur son écran") {
                    TextField("XXXX-XXXX", text: $code)
                        .font(.mono(22, .semibold, relativeTo: .title2))
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.characters)
                        #endif
                        .onSubmit { Task { await go() } }
                        // Un lien d'invitation collé (`…#j=XXXX-XXXX`) : son code seul (`shareCodeFromHash`).
                        .onChange(of: code) { _, v in if let c = Partage.codeDuLien(v), c != v { code = c } }
                    #if os(iOS)
                    if LecteurQR.disponible {
                        Button("Lire le QR de son écran", systemImage: "qrcode.viewfinder") { lireQR = true }
                    }
                    #endif
                }
                Section("Votre rôle, tel qu’il apparaîtra à l’équipe") {
                    Picker("Rôle", selection: $role) { ForEach(Relais.roles, id: \.self) { Text($0) } }
                }
                if let e = partage.erreur { Section { Text("△ \(e)").foregroundStyle(Color.Contrat.warn) } }
                Section {
                    Button(enCours ? "Connexion…" : "Rejoindre la session", systemImage: "person.2") { Task { await go() } }
                        .disabled(enCours || !Partage.codeValide(code))
                }
                Section {
                    DisclosureGroup("Ce qui est enregistré, et par qui") {
                        Text("**Qui est responsable.** La session appartient au soignant qui vous a montré le code — lui, ou son établissement. C’est à lui que s’adressent vos questions et vos droits.")
                        Text("**Ce qui est enregistré.** Le rôle choisi ci-dessus, l’heure de vos actions et les étapes que vous cochez ou constatez. **Aucun texte libre n’est transmis** : les repères voyagent comme des références, jamais comme des mots. N’inscrivez aucune information permettant d’identifier le patient.")
                        Text("**Où et combien de temps.** Les évènements transitent par le serveur de synchronisation de cette installation, qui n’est qu’un relais : il est purgé automatiquement peu après la fin de la session. Le compte rendu reste sur l’appareil de l’hôte.")
                        Text("**Qui d’autre le voit.** Les autres participants voient votre rôle et vos actions — c’est le but : savoir qui a fait quoi.")
                        Text("**Vous pouvez partir à tout moment** (et l’hôte peut vous retirer l’accès). Ce que vous avez déjà relevé reste dans son compte rendu.")
                    }
                    .font(.ui(Mesure.tBody, .medium))
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle("Rejoindre une session")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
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
