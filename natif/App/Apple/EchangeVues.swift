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
    /// `nil` : le titre du premier élément, lu au moment d'exporter.
    var base: String?
    @Binding var presente: Bool
    @State private var question = false
    /// Compté quand on exporte, jamais au dessin : chaque rangée d'une recherche porte ce modificateur, et compter les images
    /// relit leurs octets (0,47 s pendant une recherche, A2119).
    @State private var joints = Echange.Joints()
    @State private var fichier: FichierExport?
    @State private var manquants = 0

    func body(content: Content) -> some View {
        content
            .onChange(of: presente) { _, oui in
                guard oui else { return }
                presente = false
                let (a, p) = bibliotheque.elementsAExporter(ids)
                joints = Echange.joints(a, p)
                if joints.total > 0 { question = true } else { preparer(avec: true) }
            }
            .alert("Exporter", isPresented: $question) {
                Button(avecMots) { preparer(avec: true) }
                Button("Sans les fichiers joints") { preparer(avec: false) }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text(questionMots)
            }
            .fileExporter(isPresented: Binding(get: { fichier != nil }, set: { if !$0 { rendre() } }),
                          document: fichier, contentType: fichier?.zip == true ? .zip : .json,
                          defaultFilename: fichier?.nom) { r in
                // U40 : un export qui échoue le dit (il était ignoré).
                if case .failure(let e) = r, (e as NSError).code != NSUserCancelledError {
                    DispatchQueue.main.async { echecExport = e.localizedDescription }
                } else if manquants > 0 { DispatchQueue.main.async { alerteManquants = true } }
            }
            .modifier(EnTravail(mot: "Préparation de l’export…", actif: prepare))
            .alert("L’export n’a pas pu être écrit", isPresented: Binding(get: { echecExport != nil }, set: { if !$0 { echecExport = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(echecExport ?? "") }
            .alert("Fichiers absents de l’appareil", isPresented: $alerteManquants) {
                Button("OK", role: .cancel) { manquants = 0 }
            } message: {
                // PDF, vidéos et images dont le fichier n'est pas encore reçu (A1559).
                Text("\(manquants) fichier\(manquants > 1 ? "s ne sont" : " n’est") pas encore sur cet appareil : \(manquants > 1 ? "ils manquent" : "il manque") dans l’export. Refaites-le quand tout sera reçu.")
            }
    }
    @State private var alerteManquants = false
    @State private var prepare = false
    @State private var echecExport: String?

    private var avecMots: String { joints.documents + joints.videos > 0 ? "Avec les fichiers joints (.zip)" : "Avec les fichiers joints" }
    private var questionMots: String {
        let j = joints
        return "Ce contenu a " + Echange.jointsEnMots(j) + ". Les inclure dans le fichier exporté ?"
            + (j.documents + j.videos > 0 ? " Avec les documents et les vidéos, le fichier est une archive .zip, à réimporter telle quelle." : "")
            + " Sans, le fichier ne garde que le texte."
    }

    private func preparer(avec: Bool) {
        guard !prepare else { return }
        let nom = base ?? Echange.nomDeFichier(ids?.first.flatMap { bibliotheque.element($0)?.titre } ?? "")
        let x = bibliotheque.preparerExport(ids, base: nom, avecJoints: avec)
        prepare = true
        Task {
            let r = await Task.detached(priority: .userInitiated) { Result { try x.ecrire() } }.value
            prepare = false
            switch r {
            case .success(let u):
                manquants = x.manquants
                fichier = FichierExport(url: u, nom: x.nom, zip: x.zip)
            case .failure(let e): echecExport = e.localizedDescription
            }
        }
    }
    /// Le panneau est refermé, le fichier est où on l'a mis : le nôtre s'en va.
    private func rendre() {
        if let u = fichier?.url { DispatchQueue.main.asyncAfter(deadline: .now() + 5) { ExportPret.effacer(u) } }
        fichier = nil
    }
}

/// Le système copie le fichier déjà écrit : ses octets ne repassent pas par la mémoire.
struct FichierExport: FileDocument {
    static let readableContentTypes: [UTType] = [.json, .zip]
    var url: URL
    var nom: String
    var zip: Bool
    init(url: URL, nom: String, zip: Bool) { self.url = url; self.nom = nom; self.zip = zip }
    init(configuration: ReadConfiguration) throws { throw CocoaError(.featureUnsupported) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { try FileWrapper(url: url) }
}

/// Un travail qui dure se dit, par-dessus la page ; un travail bref ne clignote pas.
struct EnTravail: ViewModifier {
    let mot: String
    let actif: Bool
    @State private var visible = false
    func body(content: Content) -> some View {
        content
            .overlay {
                if visible {
                    ProgressView(mot).font(.ui(Mesure.tBody, .semibold)).fixedSize()
                        .padding(Mesure.cardPad).background(.regularMaterial, in: .rect(cornerRadius: Mesure.cardR))
                }
            }
            .task(id: actif) {
                guard actif else { visible = false; return }
                try? await Task.sleep(for: .milliseconds(400))
                if !Task.isCancelled { visible = true }
            }
    }
}

/// « Importer un fichier… » (A1012) : un .json ou un .zip de l'app (PWA comprise), lu SANS rien écrire, puis l'atelier.
struct PorteImport: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Binding var presente: Bool
    /// La bibliothèque d'où l'on importe : la destination proposée.
    var espace: String? = nil
    @State private var lot: LotImport?
    @State private var refus: String?
    @State private var incomplet: LotImport?
    @State private var lit = false

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: Self.fichierEssai == nil ? $presente : .constant(false),
                          allowedContentTypes: [.json, .zip, .data], allowsMultipleSelection: true) { r in
                guard case .success(let urls) = r, let nom = urls.first?.lastPathComponent else { return }
                lire(nom: nom) {
                    var ds: [Data] = []
                    for url in urls {
                        let ok = url.startAccessingSecurityScopedResource()
                        defer { if ok { url.stopAccessingSecurityScopedResource() } }
                        guard let d = Echange.ouvrir(url) else { return nil }
                        ds.append(d)
                    }
                    return ds
                }
            }
            // L'essai des commandes (`natif/Essais`) donne son fichier : le panneau du système, hors de l'app, est sauté.
            .onChange(of: presente) { _, v in
                guard v, let d = Self.fichierEssai else { return }
                presente = false
                lire(nom: "essai.json") { [d] }
            }
            .modifier(EnTravail(mot: "Lecture du fichier…", actif: lit))
            .sheet(item: $lot) { l in AtelierImport(lot: l, espace: espace).couvreLaFenetre() }
            .modifier(ExportIncomplet(incomplet: $incomplet, lot: $lot))
            .alert("Importer", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(refus ?? "") }
    }
}

extension PorteImport {
    /// Le fichier que l'essai fait importer (`AIDES_ESSAI_IMPORT`, en base 64) ; jamais posé hors de l'essai.
    static let fichierEssai: Data? = ProcessInfo.processInfo.environment["AIDES_ESSAI_IMPORT"].flatMap { Data(base64Encoded: $0) }

    /// Hors du fil principal : ouvrir un gros fichier (parfois à descendre d'iCloud) et le relire figeait l'écran (A2101).
    private func lire(nom: String, _ octets: @escaping @Sendable () -> [Data]?) {
        guard !bibliotheque.aidesFermees, !bibliotheque.protocolesFermes else { refus = DisqueFerme.mot; return }
        guard !lit else { return }
        lit = true
        Task {
            let r = await LotImport.lire(nom: nom, octets)
            lit = false
            switch r {
            case .success(let l): if l.manque.isEmpty { lot = l } else { incomplet = l }
            case .failure(let e): refus = e.phrase
            }
        }
    }
}

struct LotImport: Identifiable {
    let id = UUID()
    let lot: Echange.Lot
    let nom: String
    /// Les fichiers du même export qui n'ont pas été choisis (A1555).
    var manque: [Int] = []

    @concurrent static func lire(nom: String, _ octets: @Sendable () -> [Data]?) async -> Result<LotImport, Echange.Refus> {
        guard let ds = octets() else { return .failure(.illisible) }
        return Echange.lire(fichiers: ds).map { LotImport(lot: $0.lot, nom: nom, manque: $0.manque) }
    }
}

/// « Export incomplet » (A1555) : dit avant toute écriture ; on annule, ou on importe sans ces pièces.
private struct ExportIncomplet: ViewModifier {
    @Binding var incomplet: LotImport?
    @Binding var lot: LotImport?
    func body(content: Content) -> some View {
        content.alert("Export incomplet", isPresented: Binding(get: { incomplet != nil }, set: { if !$0 { incomplet = nil } }), presenting: incomplet) { l in
            Button("Importer sans") { lot = l }
            Button("Annuler", role: .cancel) {}
        } message: { l in Text(Echange.manqueEnMots(l.manque, sur: l.lot.serie?.n ?? 0)) }
    }
}

/// L'ATELIER D'IMPORT (A129, A159, A753 ; redessiné en A2051) : on voit ce qu'on écrit avant de l'écrire. La bibliothèque
/// de destination en tête, puis une rangée par élément du fichier ; la rangée entière ouvre son sort (Ajouter, Remplacer,
/// Ignorer) et sa catégorie. Le bouton du pied dit combien entrent ; ce qui n'est pas entré se dit ensuite.
struct AtelierImport: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let lot: LotImport
    @State private var espace: String?
    @State private var rangees: [RangeeImport] = []
    @State private var sorts: [String: Sort] = [:]
    @State private var destinations: [String: DestinationImport] = [:]
    @State private var confirmerRemplacer = false
    @State private var rapport: String?

    enum Sort: Hashable { case ajouter, remplacer, ignorer }

    init(lot: LotImport, espace: String? = nil) { self.lot = lot; _espace = State(initialValue: espace) }

    private var gardees: Set<String> { Set(rangees.filter { sort($0) != .ignorer }.map(\.cle)) }
    private func sort(_ r: RangeeImport) -> Sort { sorts[r.cle] ?? .ajouter }
    private var ecrites: [BibliothequePartagee] { bibliotheque.envoi.partagees.filter(\.peutModifier) }
    private var categories: [Categorie] { bibliotheque.categories.filter { ($0.bibliotheque ?? "") == (espace ?? "") } }

    var body: some View {
        NavigationStack {
            List {
                if !ecrites.isEmpty {
                    Section {
                        Picker("Bibliothèque", selection: $espace) {
                            Text("Perso").tag(String?.none)
                            ForEach(ecrites) { Text($0.nom.isEmpty ? "Sans nom" : $0.nom).tag(String?.some($0.id)) }
                        }
                    } header: { TeteReglages("Arrivent dans") }
                    .rangeePWA()
                }
                Section {
                    ForEach(rangees) { ligne($0) }
                    if rangees.count > 1 {
                        GesteReglage(titre: gardees.isEmpty ? "Tout reprendre" : "Tout ignorer") {
                            let v: Sort = gardees.isEmpty ? .ajouter : .ignorer
                            for r in rangees { sorts[r.cle] = v }
                        }
                    }
                } header: { TeteReglages(enTete) } footer: {
                    if rangees.contains(where: \.doublon) { NoteReglages("Remplacer garde l’ancienne version, dans « Versions précédentes ».") }
                }
                .rangeePWA()
                if rangees.count > 1 && nPresents > 0 {
                    Section { GesteReglage(titre: "Remplacer toute la bibliothèque…", retire: true) { confirmerRemplacer = true }.disabled(gardees.isEmpty) } footer: {
                        NoteReglages("Ce qu’elle contient aujourd’hui irait à la corbeille.")
                    }
                    .rangeePWA()
                }
            }
            .pageDeReglages("Importer")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                let n = gardees.count
                Button { ecrire(toutRemplacer: false) } label: {
                    Text(n == 0 ? "Rien à importer" : "Importer \(n) élément\(n > 1 ? "s" : "")").frame(maxWidth: .infinity)
                }
                .buttonStyle(.pwaPlein).disabled(n == 0)
                .largeurBornee(560)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Color.Contrat.amb)
            }
            // Une alerte, pas une feuille d'actions : sur iPhone, iOS 26+ ancre la feuille en bulle et n'y dessine plus le
            // bouton d'annulation. Une question qui envoie tout à la corbeille garde son « Annuler » visible.
            .alert("Remplacer toute la bibliothèque ?", isPresented: $confirmerRemplacer) {
                Button("Tout remplacer", role: .destructive) { ecrire(toutRemplacer: true) }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Toutes les aides" + (gardees.contains { $0.hasPrefix("p:") } ? " et tous les protocoles" : "") + " de « \(nomEspace) » iront à la corbeille, puis seront remplacés par ce que vous importez. Ils s’y reprennent pendant \(bibliotheque.joursCorbeille) jours.")
            }
            .alert("Import terminé", isPresented: Binding(get: { rapport != nil }, set: { if !$0 { rapport = nil; fermer() } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(rapport ?? "") }
        }
        .tint(Color.Contrat.act)
        .onAppear {
            guard rangees.isEmpty else { return }
            if !bibliotheque.ecritDans(espace) { espace = nil }
            rangees = bibliotheque.rangeesImport(lot.lot)
        }
        // Une catégorie choisie appartient à la bibliothèque d'avant : celle du fichier reprend.
        .onChange(of: espace) { _, _ in destinations = destinations.filter { if case .categorie = $0.value { false } else { true } } }
    }

    private var nomEspace: String { bibliotheque.nomBibliotheque(espace) }
    private var nPresents: Int {
        bibliotheque.aides.filter { $0.commun.supprimeLe == nil && $0.commun.bibliotheque == espace }.count
            + bibliotheque.protocoles.filter { $0.commun.supprimeLe == nil && $0.commun.bibliotheque == espace }.count
    }

    private var enTete: String {
        let na = lot.lot.fiches.count, np = lot.lot.protocoles.count
        let quoi = [na > 0 ? "\(na) aide\(na > 1 ? "s" : "")" : nil, np > 0 ? "\(np) protocole\(np > 1 ? "s" : "")" : nil].compactMap { $0 }
        return quoi.joined(separator: " et ") + " dans « \(lot.nom) »"
    }

    /// Remplacer n'est offert que là où l'on écrit : l'élément déjà présent garde sa bibliothèque.
    private func remplacable(_ r: RangeeImport) -> Bool {
        r.doublon && (bibliotheque.element(r.element.id).map { bibliotheque.ecritDans($0.commun.bibliotheque) } ?? false)
    }

    private func ligne(_ r: RangeeImport) -> some View {
        let s = sort(r), proto = !r.element.estAide
        let titre = r.element.commun.titre.isEmpty ? "Sans titre" : r.element.commun.titre
        return Menu {
            Picker("À l’import", selection: Binding(get: { sort(r) }, set: { sorts[r.cle] = $0 })) {
                Text(r.doublon ? "Ajouter une copie" : "Ajouter").tag(Sort.ajouter)
                if remplacable(r) { Text("Remplacer celui de l’appareil").tag(Sort.remplacer) }
                Text("Ignorer").tag(Sort.ignorer)
            }
            .pickerStyle(.inline)
            Menu("Catégorie", systemImage: "tag") {
                Picker("Catégorie", selection: Binding(get: { destinations[r.cle] ?? .garder }, set: { destinations[r.cle] = $0 })) {
                    if let c = r.categorieFichier { Text("Celle du fichier : \(c)").tag(DestinationImport.garder) }
                    ForEach(categories) { Text($0.nom).tag(DestinationImport.categorie($0.id)) }
                    Text("Sans catégorie").tag(r.categorieFichier == nil ? DestinationImport.garder : .aucune)
                }
                .pickerStyle(.inline)
            }
        } label: {
            HStack(spacing: 8) {
                RangeeReglage(titre: titre, icone: proto ? "doc.text" : "list.bullet.rectangle",
                              sous: ["Catégorie : " + categorieMots(r), r.doublon ? "△ déjà sur l’appareil" : "",
                                     r.coupe ? "△ texte trop long : la fin sera coupée" : ""].filter { !$0.isEmpty }.joined(separator: "\n"),
                              valeur: s == .ajouter ? "Ajouter" : s == .remplacer ? "Remplacer" : "Ignorer")
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .opacity(s == .ignorer ? 0.55 : 1)
        .accessibilityLabel((proto ? "Protocole, " : "Aide, ") + titre)
        .accessibilityValue([s == .ajouter ? "Ajouter" : s == .remplacer ? "Remplacer" : "Ignorer", "Catégorie : " + categorieMots(r), r.doublon ? "déjà sur l’appareil" : ""].filter { !$0.isEmpty }.joined(separator: ", "))
    }

    private func categorieMots(_ r: RangeeImport) -> String {
        switch destinations[r.cle] ?? .garder {
        case .garder: return r.categorieFichier ?? "aucune"
        case .categorie(let id): return bibliotheque.categorie(id)?.nom ?? "aucune"
        case .aucune: return "aucune"
        }
    }

    private func ecrire(toutRemplacer: Bool) {
        let r = bibliotheque.importer(lot.lot, garder: gardees, destinations: destinations, remplacerTout: toutRemplacer,
                                      remplacer: Set(rangees.filter { sort($0) == .remplacer }.map(\.cle)), espace: espace)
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
    @State private var incomplet: LotImport?

    func body(content: Content) -> some View {
        content
            .dropDestination(for: FichierDepose.self) { items, _ in
                guard libre, let f = items.first else { return false }
                let ds = items.map(\.donnees)
                Task {
                    switch await LotImport.lire(nom: f.nom, { ds }) {
                    case .success(let l): if l.manque.isEmpty { lot = l } else { incomplet = l }
                    case .failure(let e): refus = e.phrase
                    }
                }
                return true
            }
            .sheet(item: $lot) { l in AtelierImport(lot: l).couvreLaFenetre() }
            .modifier(ExportIncomplet(incomplet: $incomplet, lot: $lot))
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
