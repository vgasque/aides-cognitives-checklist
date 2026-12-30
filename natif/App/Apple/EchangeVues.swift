import SwiftUI
import UniformTypeIdentifiers
import AidesModele
import AidesBibliotheque

// L'EXPORT ET L'IMPORT (lot natif 7, A2007) : les règles sont dans le noyau (`Echange`, `Bibliotheque.importer`),
// comparées à la PWA ; ici, les questions et l'atelier.

/// « Exporter… » (A964, A751) : une aide, une sélection, ou tout (Moi › Données). Dès qu'il y a une image ou un
/// document, la question « avec ou sans les fichiers joints » est posée, en comptant ce qu'il y a ; puis le fichier part
/// par le panneau d'enregistrement du système (Fichiers, AirDrop…).
struct ExportAides: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    /// `nil` : tout ce qui n'est pas à la corbeille.
    let ids: [String]?
    let base: String
    @Binding var presente: Bool
    @State private var question = false
    @State private var fichier: FichierExport?
    @State private var manquants = 0

    func body(content: Content) -> some View {
        content
            .onChange(of: presente) { _, oui in
                guard oui else { return }
                presente = false
                if joints.total > 0 { question = true } else { preparer(avec: true) }
            }
            .alert("Exporter", isPresented: $question) {
                Button(avecMots) { preparer(avec: true) }
                Button("Sans les fichiers joints") { preparer(avec: false) }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text(questionMots)
            }
            .fileExporter(isPresented: Binding(get: { fichier != nil }, set: { if !$0 { fichier = nil } }),
                          document: fichier, contentType: fichier?.zip == true ? .zip : .json,
                          defaultFilename: fichier?.nom) { r in
                // U40 : un export qui échoue le dit (il était ignoré).
                if case .failure(let e) = r, (e as NSError).code != NSUserCancelledError {
                    DispatchQueue.main.async { echecExport = e.localizedDescription }
                } else if manquants > 0 { DispatchQueue.main.async { alerteManquants = true } }
            }
            .alert("L’export n’a pas pu être écrit", isPresented: Binding(get: { echecExport != nil }, set: { if !$0 { echecExport = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(echecExport ?? "") }
            .alert("Documents absents de l’appareil", isPresented: $alerteManquants) {
                Button("OK", role: .cancel) { manquants = 0 }
            } message: {
                Text("\(manquants) document\(manquants > 1 ? "s" : "") PDF pas encore sur cet appareil : référence\(manquants > 1 ? "s" : "") exportée\(manquants > 1 ? "s" : "") sans le fichier.")
            }
    }
    @State private var alerteManquants = false
    @State private var echecExport: String?

    private var joints: Echange.Joints {
        let (a, p) = bibliotheque.elementsAExporter(ids)
        return Echange.joints(a, p)
    }
    private var avecMots: String { joints.documents + joints.videos > 0 ? "Avec les fichiers joints (.zip)" : "Avec les fichiers joints" }
    private var questionMots: String {
        let j = joints
        return "Ce contenu a " + Echange.jointsEnMots(j) + ". Les inclure dans le fichier exporté ?"
            + (j.documents + j.videos > 0 ? " Avec les documents et les vidéos, le fichier est une archive .zip, à réimporter telle quelle." : "")
            + " Sans, le fichier ne garde que le texte."
    }

    private func preparer(avec: Bool) {
        let f = bibliotheque.exporter(ids, base: base, avecJoints: avec)
        manquants = f.manquants
        fichier = FichierExport(donnees: f.donnees, nom: f.nom, zip: f.nom.hasSuffix(".zip"))
    }
}

struct FichierExport: FileDocument {
    static let readableContentTypes: [UTType] = [.json, .zip]
    var donnees: Data
    var nom: String
    var zip: Bool
    init(donnees: Data, nom: String, zip: Bool) { self.donnees = donnees; self.nom = nom; self.zip = zip }
    init(configuration: ReadConfiguration) throws {
        donnees = configuration.file.regularFileContents ?? Data(); nom = "import"; zip = false
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: donnees) }
}

/// « Importer un fichier… » (A1012) : un .json ou un .zip de l'app (PWA comprise), lu SANS rien écrire, puis l'atelier.
struct PorteImport: ViewModifier {
    @Binding var presente: Bool
    @State private var lot: LotImport?
    @State private var refus: String?

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: Self.fichierEssai == nil ? $presente : .constant(false),
                          allowedContentTypes: [.json, .zip, .data]) { r in
                guard case .success(let url) = r else { return }
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                guard let d = try? Data(contentsOf: url) else { refus = Echange.Refus.illisible.phrase; return }
                lire(d, nom: url.lastPathComponent)
            }
            // L'essai des commandes (`natif/Essais`) donne son fichier : le panneau du système, hors de l'app, est sauté.
            .onChange(of: presente) { _, v in
                guard v, let d = Self.fichierEssai else { return }
                presente = false
                lire(d, nom: "essai.json")
            }
            .sheet(item: $lot) { l in AtelierImport(lot: l).couvreLaFenetre() }
            .alert("Importer", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(refus ?? "") }
    }
}

extension PorteImport {
    /// Le fichier que l'essai fait importer (`AIDES_ESSAI_IMPORT`, en base 64) ; jamais posé hors de l'essai.
    static let fichierEssai: Data? = ProcessInfo.processInfo.environment["AIDES_ESSAI_IMPORT"].flatMap { Data(base64Encoded: $0) }

    private func lire(_ d: Data, nom: String) {
        switch Echange.lire(d) {
        case .success(let l): lot = LotImport(lot: l, nom: nom)
        case .failure(let e): refus = e.phrase
        }
    }
}

struct LotImport: Identifiable {
    let id = UUID()
    let lot: Echange.Lot
    let nom: String
}

/// L'ATELIER D'IMPORT (A129, A159, A753) : on voit ce qu'on écrit avant de l'écrire. Une rangée par élément du fichier,
/// cochée d'office, son état et sa catégorie ; une aide déjà sur l'appareil le dit ; la catégorie se change par
/// rangée. « Importer » écrit en une fois et dit ce qui n'est pas entré.
struct AtelierImport: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let lot: LotImport
    @State private var rangees: [RangeeImport] = []
    @State private var coches: Set<String> = []
    @State private var destinations: [String: DestinationImport] = [:]
    @State private var remplacerDoublons = false
    @State private var fusionOuRemplacer = false
    @State private var confirmerRemplacer = false
    @State private var rapport: String?

    var body: some View {
        NavigationStack {
            List {
                Group {
                Section {
                    ForEach(rangees) { r in ligne(r) }
                } header: {
                    HStack {
                        Text(enTete)
                        Spacer()
                        if rangees.count > 1 {
                            Button(coches.count == rangees.count ? "Tout décocher" : "Tout cocher") {
                                coches = coches.count == rangees.count ? [] : Set(rangees.map(\.cle))
                            }
                            .font(.ui(Mesure.tMeta, .semibold))
                        }
                    }
                }
                if nDoublons > 0 {
                    Section {
                        Picker("Déjà sur l’appareil", selection: $remplacerDoublons) {
                            Text("Garder les deux").tag(false)
                            Text("Remplacer les existants").tag(true)
                        }
                    } footer: {
                        Text(nDoublons > 1 ? "\(nDoublons) éléments cochés sont déjà sur l’appareil (même identifiant)."
                                           : "1 élément coché est déjà sur l’appareil (même identifiant).")
                    }
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle("Importer")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(coches.count > 1 ? "Importer \(coches.count)" : "Importer") { importer() }
                        .disabled(coches.isEmpty)
                        .font(.ui(Mesure.tBody, .bold))
                }
            }
            // A1106 : « Fusionner · Remplacer » seulement pour plusieurs éléments, vers une bibliothèque qui n'est pas vide.
            .alert("Import de \(coches.count) éléments.", isPresented: $fusionOuRemplacer) {
                Button("Fusionner avec votre bibliothèque") { ecrire(toutRemplacer: false) }
                Button("Remplacer votre bibliothèque", role: .destructive) { confirmerRemplacer = true }
                Button("Annuler", role: .cancel) {}
            }
            // Une alerte, pas une feuille d'actions : sur iPhone, iOS 26+ ancre la feuille en bulle et n'y dessine plus le
            // bouton d'annulation (essai iPhone : « Remplacer la bibliothèque » sans « Annuler »). Une question qui envoie
            // tout à la corbeille garde son « Annuler » visible.
            .alert("Remplacer la bibliothèque ?", isPresented: $confirmerRemplacer) {
                Button("Tout remplacer", role: .destructive) { ecrire(toutRemplacer: true) }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Toutes les aides" + (coches.contains { $0.hasPrefix("p:") } ? " et tous les protocoles" : "") + " de l’appareil iront à la corbeille, puis seront remplacés par les \(coches.count) éléments cochés. Ils s’y reprennent pendant \(bibliotheque.joursCorbeille) jours.")
            }
            .alert("Import terminé", isPresented: Binding(get: { rapport != nil }, set: { if !$0 { rapport = nil; fermer() } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(rapport ?? "") }
        }
        .tint(Color.Contrat.act)
        .onAppear {
            rangees = bibliotheque.rangeesImport(lot.lot)
            coches = Set(rangees.map(\.cle))
        }
    }

    private var enTete: String {
        let na = lot.lot.fiches.count, np = lot.lot.protocoles.count
        let quoi = [na > 0 ? "\(na) aide\(na > 1 ? "s" : "")" : nil, np > 0 ? "\(np) protocole\(np > 1 ? "s" : "")" : nil].compactMap { $0 }
        return quoi.joined(separator: " et ") + " dans « \(lot.nom) »"
    }

    private var nDoublons: Int { rangees.filter { $0.doublon && coches.contains($0.cle) }.count }

    private func ligne(_ r: RangeeImport) -> some View {
        let coche = coches.contains(r.cle)
        return HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button {
                if coche { coches.remove(r.cle) } else { coches.insert(r.cle) }
            } label: {
                Image(systemName: coche ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20)).foregroundStyle(coche ? Color.Contrat.act : Color.Contrat.ink3)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(coche ? "Décocher" : "Cocher")
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    if case .protocole = r.element {
                        Image(systemName: "doc.text").font(.system(size: 13)).foregroundStyle(Color.Contrat.ink2).accessibilityLabel("Protocole")
                    }
                    Text(r.element.commun.titre.isEmpty ? "Sans titre" : r.element.commun.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                }
                Text(etat(r)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                if r.doublon {
                    Text("△ Déjà sur l’appareil").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.warn)
                }
                Menu {
                    if let c = r.categorieFichier { Button("Celle du fichier : \(c)") { destinations[r.cle] = .garder } }
                    ForEach(bibliotheque.categories) { c in Button(c.nom) { destinations[r.cle] = .categorie(c.id) } }
                    Button("Sans catégorie") { destinations[r.cle] = .aucune }
                } label: {
                    Text("Catégorie : " + categorieMots(r) + " ▾").font(.ui(Mesure.tMeta, .semibold))
                }
                .disabled(!coche)
            }
        }
        .opacity(coche ? 1 : 0.55)
        .padding(.vertical, 2)
    }

    private func etat(_ r: RangeeImport) -> String {
        let c = r.element.commun
        return [c.statut == .aRelire ? "À relire" : c.statut.mot, c.code].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
    }

    private func categorieMots(_ r: RangeeImport) -> String {
        switch destinations[r.cle] ?? .garder {
        case .garder: return r.categorieFichier ?? "aucune"
        case .categorie(let id): return bibliotheque.categorie(id)?.nom ?? "aucune"
        case .aucune: return "aucune"
        }
    }

    private func importer() {
        let pleine = bibliotheque.aides.contains { $0.commun.supprimeLe == nil } || bibliotheque.protocoles.contains { $0.commun.supprimeLe == nil }
        if coches.count > 1 && pleine { fusionOuRemplacer = true } else { ecrire(toutRemplacer: false) }
    }

    private func ecrire(toutRemplacer: Bool) {
        let r = bibliotheque.importer(lot.lot, garder: coches, destinations: destinations,
                                      remplacerDoublons: remplacerDoublons, remplacerTout: toutRemplacer)
        rapport = r.phrase
    }
}

/// Glisser un fichier de l'app (.json, .zip, PWA comprise) sur la fenêtre, depuis Fichiers ou le Finder (iPad, Mac ;
/// A2024) : la même lecture que « Importer un fichier… », puis l'atelier — rien n'est écrit avant. Jamais pendant une
/// session ni par-dessus une feuille (`libre`). Seul un FICHIER est reçu : une tuile de l'app reposée sur sa propre
/// fenêtre (son lien) n'est pas un fichier et n'est pas acceptée — jamais lue comme un export « illisible ».
struct DepotImport: ViewModifier {
    var libre: Bool
    @State private var lot: LotImport?
    @State private var refus: String?

    func body(content: Content) -> some View {
        content
            .dropDestination(for: FichierDepose.self) { items, _ in
                guard libre, let f = items.first else { return false }
                switch Echange.lire(f.donnees) {
                case .success(let l): lot = LotImport(lot: l, nom: f.nom)
                case .failure(let e): refus = e.phrase
                }
                return true
            }
            .sheet(item: $lot) { l in AtelierImport(lot: l).couvreLaFenetre() }
            .alert("Importer", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(refus ?? "") }
    }
}

/// Ce que reçoit le dépôt : un FICHIER .json ou .zip, lu par sa représentation de fichier — le Finder comme l'app
/// Fichiers d'iPad (qui livre le contenu typé, pas forcément une URL de fichier). Le lien d'une tuile n'y correspond pas.
struct FichierDepose: Transferable {
    let donnees: Data
    let nom: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .json) { r in try lire(r) }
        FileRepresentation(importedContentType: .zip) { r in try lire(r) }
    }

    private static func lire(_ r: ReceivedTransferredFile) throws -> FichierDepose {
        FichierDepose(donnees: try Data(contentsOf: r.file), nom: r.file.lastPathComponent)
    }
}

extension View {
    func depotImport(libre: Bool) -> some View { modifier(DepotImport(libre: libre)) }
}
