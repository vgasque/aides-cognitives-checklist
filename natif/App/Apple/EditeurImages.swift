import SwiftUI
import PhotosUI
import ImageIO
import UniformTypeIdentifiers
import AidesModele
import AidesMoteur
import AidesBibliotheque

// « SCHÉMAS & CAPTURES » DANS L'ÉDITEUR D'AIDE (A2005) — la carte de la PWA : ajouter une image (réduite sur
// l'appareil comme `downscale` : 1180 px, qualité 0,78, WebP sinon JPEG), toucher une vignette ouvre sa feuille
// (Légende, « Affichée dans », « Remplacer… », « Retirer de l'aide »), et le poids compté comme `imgsOctets` /
// `imgJauge` : ambre à 80 %, rien de plus au-delà de 10 Mo — toujours dit en mots, avec un glyphe.

enum Reduction {
    /// `_imgEncode` : plus grand côté borné, l'orientation de l'appareil photo appliquée ; nil si illisible.
    static func reduire(_ data: Data, cote: Int = Images.cote, qualite: Double = Images.qualite) -> (donnees: String, l: Int, h: Int)? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                     kCGImageSourceCreateThumbnailWithTransform: true,
                                     kCGImageSourceThumbnailMaxPixelSize: cote,
                                     kCGImageSourceShouldCacheImmediately: true]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        for (type, mime) in [(UTType.webP, "image/webp"), (UTType.jpeg, "image/jpeg")] {
            let out = NSMutableData()
            guard let dst = CGImageDestinationCreateWithData(out, type.identifier as CFString, 1, nil) else { continue }
            CGImageDestinationAddImage(dst, cg, [kCGImageDestinationLossyCompressionQuality: qualite] as CFDictionary)
            if CGImageDestinationFinalize(dst), out.length > 0 {
                return (Images.dataURL(out as Data, mime: mime), cg.width, cg.height)
            }
        }
        return nil
    }
}

struct SectionImages: View {
    let ed: EditeurAide
    @State private var choix: PhotosPickerItem?
    @State private var fichiers = false
    @State private var ouverte: ImageJointe?
    @State private var refus: String?
    @State private var enCours = false

    private var aide: Aide { ed.brouillon }

    var body: some View {
        Section {
            if !aide.commun.images.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10, alignment: .top)], alignment: .leading, spacing: 10) {
                    ForEach(aide.commun.images) { im in
                        Button { ouverte = im } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Color.clear.aspectRatio(4 / 3, contentMode: .fit)
                                    .overlay { VueImage(donnees: im.donnees, l: im.l, h: im.h, remplir: true) }
                                    .clipShape(.rect(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.Contrat.line, lineWidth: 1))
                                let b = aide.blocAffichant(im)
                                Text(im.legende.isEmpty ? (b == nil ? "Sans légende" : "Dans « \(titre(b!)) »") : im.legende)
                                    .font(.ui(Mesure.tCap, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                                    .lineLimit(2)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(im.legende.isEmpty ? "Image" : im.legende)
                        .accessibilityHint("Légende, bloc, remplacer ou retirer")
                    }
                }
                .padding(.vertical, 6)
            }
            if Images.jauge(Images.poids(aide)) != .plein && aide.commun.images.count < Images.maxNombre {
                Menu {
                    PhotosPicker(selection: $choix, matching: .images) { Label("Photos", systemImage: "photo.on.rectangle") }
                    Button { fichiers = true } label: { Label("Fichiers…", systemImage: "folder") }
                } label: {
                    Label(enCours ? "Préparation de l’image…" : "Ajouter une image", systemImage: "plus")
                }
                .foregroundStyle(Color.Contrat.act)
                .disabled(enCours)
            }
        } header: { Text("Schémas & captures") } footer: { pied }
        .onChange(of: choix) { _, item in
            guard let item else { return }
            choix = nil
            Task { if let d = try? await item.loadTransferable(type: Data.self) { await ajouter(d) } else { refus = "△ Cette image n’a pas pu être lue." } }
        }
        .fileImporter(isPresented: $fichiers, allowedContentTypes: [.image]) { r in
            guard case .success(let url) = r else { return }
            let acces = url.startAccessingSecurityScopedResource()
            defer { if acces { url.stopAccessingSecurityScopedResource() } }
            if let d = try? Data(contentsOf: url) { Task { await ajouter(d) } } else { refus = "△ Ce fichier n’a pas pu être lu." }
        }
        .sheet(item: $ouverte) { im in FeuilleImage(ed: ed, id: im.id) }
    }

    @ViewBuilder private var pied: some View {
        let n = Images.poids(aide)
        let total = "\(Images.mo(n)) sur \(Images.mo(Images.maxAide))"
        VStack(alignment: .leading, spacing: 4) {
            if let refus { Text(refus).foregroundStyle(Color.Contrat.warn) }
            switch Images.jauge(n) {
            case .ok:
                Text(aide.commun.images.isEmpty
                     ? "Un schéma, une capture : touchez-la ensuite pour l’afficher dans un bloc."
                     : "Images : \(total). Une image affichée dans un bloc compte deux fois.")
            case .proche:
                Text("△ Images : \(total), proche de la limite.").foregroundStyle(Color.Contrat.warn)
            case .plein:
                Text("△ Images : \(total). Au-delà de la limite, aucune image de plus ; retirez-en une ou remplacez-la.")
                    .foregroundStyle(Color.Contrat.warn)
            }
        }
    }

    private func titre(_ b: Bloc) -> String { b.titre.isEmpty ? "Bloc sans titre" : b.titre }

    @MainActor private func ajouter(_ d: Data) async {
        enCours = true; refus = nil
        let r = await Task.detached(priority: .userInitiated) { Reduction.reduire(d) }.value
        enCours = false
        guard let r else { refus = "△ Cette image n’a pas pu être lue."; return }
        var ok = false
        ed.modifier(nil) { ok = $0.ajouterImage(r.donnees, l: r.l, h: r.h) != nil }
        if !ok { refus = "△ Image non ajoutée : la limite de \(Images.mo(Images.maxAide)) ou de \(Images.maxNombre) images serait dépassée." }
    }
}

/// La feuille d'une image (`galClick` de la PWA).
struct FeuilleImage: View {
    let ed: EditeurAide
    let id: String
    @Environment(\.dismiss) private var fermer
    @State private var choix: PhotosPickerItem?
    @State private var refus: String?

    private var im: ImageJointe? { ed.brouillon.commun.images.first { $0.id == id } }

    var body: some View {
        NavigationStack {
            Form {
                if let im {
                    Section {
                        VueImage(donnees: im.donnees, l: im.l, h: im.h)
                            .frame(maxHeight: 260).frame(maxWidth: .infinity)
                            .clipShape(.rect(cornerRadius: 8))
                    }
                    Section("Légende") {
                        TextField("Ce que montre l’image", text: ed.texte("img-\(id)", { a in a.commun.images.first { $0.id == id }?.legende ?? "" },
                                                                          { a, v in a.legender(id, v) }), axis: .vertical)
                            .lineLimit(1...4)
                    }
                    Section {
                        Picker("Affichée dans", selection: Binding(
                            get: { ed.brouillon.blocAffichant(im)?.id ?? "" },
                            set: { v in ed.modifier(nil) { $0.afficher(id, dans: v.isEmpty ? nil : v) } })) {
                            Text("Aucun bloc — la galerie seulement").tag("")
                            let plan = Plan(ed.brouillon)
                            ForEach(ed.brouillon.blocs) { b in
                                let n = plan.numero(b.id)
                                Text((n.map { "Bloc \($0) · " } ?? "") + (b.titre.isEmpty ? "Sans titre" : b.titre)).tag(b.id)
                            }
                        }
                        .pickerStyle(.inline)
                    } footer: { Text("En tête du bloc, pendant la session. Une image ne s’affiche que dans un bloc à la fois.") }
                    Section {
                        PhotosPicker(selection: $choix, matching: .images) { Label("Remplacer…", systemImage: "arrow.triangle.2.circlepath") }
                        Button(role: .destructive) {
                            ed.modifier(nil) { $0.retirerImage(id) }
                            fermer()
                        } label: { Label("Retirer de l’aide", systemImage: "trash") }
                    } footer: {
                        if let refus { Text(refus).foregroundStyle(Color.Contrat.warn) }
                        else { Text("Le bloc qui l’affiche suit l’image remplacée.") }
                    }
                }
            }
            .navigationTitle("Image")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
        }
        .onChange(of: choix) { _, item in
            guard let item else { return }
            choix = nil
            Task { @MainActor in
                guard let d = try? await item.loadTransferable(type: Data.self),
                      let r = await Task.detached(priority: .userInitiated, operation: { Reduction.reduire(d) }).value
                else { refus = "△ Cette image n’a pas pu être lue."; return }
                ed.modifier(nil) { $0.remplacerImage(id, par: r.donnees, l: r.l, h: r.h) }
            }
        }
    }
}
