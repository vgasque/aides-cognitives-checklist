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
                let j = Echange.joints(liste)
                if j.images + j.documents > 0 { question = true } else { preparer(avec: true) }
            }
            .confirmationDialog("Exporter", isPresented: $question, titleVisibility: .visible) {
                Button(avecMots) { preparer(avec: true) }
                Button("Sans les fichiers joints") { preparer(avec: false) }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text(questionMots)
            }
            .fileExporter(isPresented: Binding(get: { fichier != nil }, set: { if !$0 { fichier = nil } }),
                          document: fichier, contentType: fichier?.zip == true ? .zip : .json,
                          defaultFilename: fichier?.nom) { _ in
                if manquants > 0 { DispatchQueue.main.async { alerteManquants = true } }
            }
            .alert("Documents absents de l’appareil", isPresented: $alerteManquants) {
                Button("OK", role: .cancel) { manquants = 0 }
            } message: {
                Text("\(manquants) document\(manquants > 1 ? "s" : "") PDF pas encore sur cet appareil : référence\(manquants > 1 ? "s" : "") exportée\(manquants > 1 ? "s" : "") sans le fichier.")
            }
    }
    @State private var alerteManquants = false

    private var liste: [Aide] { ids.map { $0.compactMap { bibliotheque.aide($0) } } ?? bibliotheque.aides.filter { $0.commun.supprimeLe == nil } }
    private var avecMots: String {
        liste.contains(where: { !$0.commun.documents.isEmpty }) ? "Avec les fichiers joints (.zip)" : "Avec les fichiers joints"
    }
    private var questionMots: String {
        let zip = liste.contains(where: { !$0.commun.documents.isEmpty })
        return "Ce contenu a " + Echange.jointsEnMots(Echange.joints(liste)) + ". Les inclure dans le fichier exporté ?"
            + (zip ? " Avec les documents, le fichier est une archive .zip, à réimporter telle quelle." : "")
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
            .fileImporter(isPresented: $presente, allowedContentTypes: [.json, .zip, .data]) { r in
                guard case .success(let url) = r else { return }
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                guard let d = try? Data(contentsOf: url) else { refus = Echange.Refus.illisible.phrase; return }
                switch Echange.lire(d) {
                case .success(let l): lot = LotImport(lot: l, nom: url.lastPathComponent)
                case .failure(let e): refus = e.phrase
                }
            }
            .sheet(item: $lot) { l in AtelierImport(lot: l) }
            .alert("Importer", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(refus ?? "") }
    }
}

struct LotImport: Identifiable {
    let id = UUID()
    let lot: Echange.Lot
    let nom: String
}

/// L'ATELIER D'IMPORT (A129, A159, A753) : on voit ce qu'on écrit avant de l'écrire. Une rangée par aide du fichier,
/// cochée d'office, son état et sa catégorie ; une aide déjà sur l'appareil le dit ; la catégorie se change par
/// rangée. « Importer » écrit en une fois et dit ce qui n'est pas entré.
struct AtelierImport: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let lot: LotImport
    @State private var rangees: [RangeeImport] = []
    @State private var coches: Set<Int> = []
    @State private var destinations: [Int: DestinationImport] = [:]
    @State private var remplacerDoublons = false
    @State private var fusionOuRemplacer = false
    @State private var confirmerRemplacer = false
    @State private var rapport: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(rangees) { r in ligne(r) }
                } header: {
                    HStack {
                        Text(rangees.count > 1 ? "\(rangees.count) aides dans « \(lot.nom) »" : "1 aide dans « \(lot.nom) »")
                        Spacer()
                        if rangees.count > 1 {
                            Button(coches.count == rangees.count ? "Tout décocher" : "Tout cocher") {
                                coches = coches.count == rangees.count ? [] : Set(rangees.map(\.index))
                            }
                            .font(.ui(Mesure.tMeta, .semibold))
                        }
                    }
                } footer: {
                    if !lot.lot.protocoles.isEmpty {
                        Text("△ \(lot.lot.protocoles.count) protocole\(lot.lot.protocoles.count > 1 ? "s" : "") dans ce fichier : l’app ne les affiche pas encore, ils ne seront pas importés.")
                            .foregroundStyle(Color.Contrat.warn)
                    }
                }
                if nDoublons > 0 {
                    Section {
                        Picker("Déjà sur l’appareil", selection: $remplacerDoublons) {
                            Text("Garder les deux").tag(false)
                            Text("Remplacer les existantes").tag(true)
                        }
                    } footer: {
                        Text(nDoublons > 1 ? "\(nDoublons) aides cochées sont déjà sur l’appareil (même identifiant)."
                                           : "1 aide cochée est déjà sur l’appareil (même identifiant).")
                    }
                }
            }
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
            .confirmationDialog("Import de \(coches.count) éléments.", isPresented: $fusionOuRemplacer, titleVisibility: .visible) {
                Button("Fusionner avec votre bibliothèque") { ecrire(toutRemplacer: false) }
                Button("Remplacer votre bibliothèque", role: .destructive) { confirmerRemplacer = true }
                Button("Annuler", role: .cancel) {}
            }
            .confirmationDialog("Remplacer la bibliothèque", isPresented: $confirmerRemplacer, titleVisibility: .visible) {
                Button("Tout remplacer", role: .destructive) { ecrire(toutRemplacer: true) }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Toutes les aides de l’appareil iront à la corbeille, puis seront remplacées par les \(coches.count) éléments cochés. Elles s’y reprennent pendant \(bibliotheque.joursCorbeille) jours.")
            }
            .alert("Import terminé", isPresented: Binding(get: { rapport != nil }, set: { if !$0 { rapport = nil; fermer() } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(rapport ?? "") }
        }
        .tint(Color.Contrat.act)
        .onAppear {
            rangees = bibliotheque.rangeesImport(lot.lot)
            coches = Set(rangees.map(\.index))
        }
    }

    private var nDoublons: Int { rangees.filter { $0.doublon && coches.contains($0.index) }.count }

    private func ligne(_ r: RangeeImport) -> some View {
        let coche = coches.contains(r.index)
        return HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button {
                if coche { coches.remove(r.index) } else { coches.insert(r.index) }
            } label: {
                Image(systemName: coche ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20)).foregroundStyle(coche ? Color.Contrat.act : Color.Contrat.ink3)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(coche ? "Décocher" : "Cocher")
            VStack(alignment: .leading, spacing: 3) {
                Text(r.aide.titre.isEmpty ? "Sans titre" : r.aide.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(etat(r)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                if r.doublon {
                    Text("△ Déjà sur l’appareil").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.warn)
                }
                Menu {
                    if let c = r.categorieFichier { Button("Celle du fichier : \(c)") { destinations[r.index] = .garder } }
                    ForEach(bibliotheque.categories) { c in Button(c.nom) { destinations[r.index] = .categorie(c.id) } }
                    Button("Sans catégorie") { destinations[r.index] = .aucune }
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
        let c = r.aide.commun
        return [c.statut == .aRelire ? "À relire" : c.statut.mot, c.code].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func categorieMots(_ r: RangeeImport) -> String {
        switch destinations[r.index] ?? .garder {
        case .garder: return r.categorieFichier ?? "aucune"
        case .categorie(let id): return bibliotheque.categorie(id)?.nom ?? "aucune"
        case .aucune: return "aucune"
        }
    }

    private func importer() {
        let pleine = bibliotheque.aides.contains { $0.commun.supprimeLe == nil }
        if coches.count > 1 && pleine { fusionOuRemplacer = true } else { ecrire(toutRemplacer: false) }
    }

    private func ecrire(toutRemplacer: Bool) {
        let r = bibliotheque.importer(lot.lot, garder: coches.sorted(), destinations: destinations,
                                      remplacerDoublons: remplacerDoublons, remplacerTout: toutRemplacer)
        rapport = r.phrase
    }
}
