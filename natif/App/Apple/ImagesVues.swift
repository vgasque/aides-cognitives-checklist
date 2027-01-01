import SwiftUI
import ImageIO
import AidesBibliotheque
import AidesCompte
import AidesModele
#if canImport(UIKit)
import UIKit
typealias ImagePlateforme = UIImage
#else
import AppKit
typealias ImagePlateforme = NSImage
#endif

// LES IMAGES D'UNE AIDE À L'ÉCRAN (A2005) : l'image d'un bloc (`.node-img`), la galerie « Schémas & captures »
// (`.gallery` / `.gthumb` / `.gcap`), l'image agrandie (`openLightbox`) et le réceptacle d'une image pas encore sur
// l'appareil (A781 : « △ pas sur cet appareil », jamais une case vide qui laisserait croire qu'il n'y a rien).

/// Décoder une data-URL coûte : une fois, hors du fil principal, et seulement près de l'écran (A2113). Une image de
/// 1 180 points de côté tient 5,5 Mo en mémoire quel que soit le poids de son fichier : la réserve se compte en PIXELS.
enum ImagesDecodees {
    nonisolated(unsafe) private static let cache: NSCache<NSString, ImagePlateforme> = {
        let c = NSCache<NSString, ImagePlateforme>(); c.totalCostLimit = 64 * 1024 * 1024; return c
    }()
    nonisolated(unsafe) private static let tailles = NSCache<NSString, NSValue>()
    static func cle(_ d: String) -> NSString { "\(d.utf8.count):\(d.prefix(48)):\(d.suffix(48))" as NSString }
    static func enMemoire(_ d: String) -> ImagePlateforme? { cache.object(forKey: cle(d)) }
    static func vider() { cache.removeAllObjects() }

    /// La taille en pixels, lue dans l'en-tête du fichier : la place exacte est tenue avant que l'image soit décodée.
    static func taille(_ d: String) -> CGSize? {
        let k = cle(d)
        if let t = tailles.object(forKey: k) {
            #if canImport(UIKit)
            return t.cgSizeValue
            #else
            return t.sizeValue
            #endif
        }
        guard let v = d.utf8.firstIndex(of: 0x2C) else { return nil }
        let debut = Data(d.utf8[d.utf8.index(after: v)...].prefix(64 * 1024))
        let s = CGImageSourceCreateIncremental(nil)
        if let o = Data(base64Encoded: debut.prefix(debut.count / 4 * 4)) { CGImageSourceUpdateData(s, o as CFData, false) }
        var t = mesure(s)
        if t == nil, let o = Images.octets(d), let e = CGImageSourceCreateWithData(o as CFData, nil) { t = mesure(e) }   // un en-tête très long
        guard let t else { return nil }
        #if canImport(UIKit)
        tailles.setObject(NSValue(cgSize: t), forKey: k)
        #else
        tailles.setObject(NSValue(size: t), forKey: k)
        #endif
        return t
    }
    private static func mesure(_ s: CGImageSource) -> CGSize? {
        guard let p = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any],
              let l = (p[kCGImagePropertyPixelWidth] as? NSNumber)?.doubleValue, let h = (p[kCGImagePropertyPixelHeight] as? NSNumber)?.doubleValue,
              l > 0, h > 0 else { return nil }
        // Une photo prise debout s'enregistre couchée, avec son sens à part.
        let couchee = ((p[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1) >= 5
        return couchee ? CGSize(width: h, height: l) : CGSize(width: l, height: h)
    }

    /// Décodée, à sa taille, `cote` points au plus sur son grand côté s'il est donné.
    static func image(_ d: String, cote: Int? = nil) -> ImagePlateforme? {
        let k = cote == nil ? cle(d) : "\(cote!)|\(cle(d))" as NSString
        if let im = cache.object(forKey: k) { return im }
        guard let o = Images.octets(d), let s = CGImageSourceCreateWithData(o as CFData, nil), let t = mesure(s) else { return nil }
        let grand = Int(max(t.width, t.height))
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: min(grand, cote ?? grand)]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(s, 0, options as CFDictionary) else { return nil }
        #if canImport(UIKit)
        let im = UIImage(cgImage: cg)
        #else
        let im = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        #endif
        cache.setObject(im, forKey: k, cost: cg.bytesPerRow * cg.height)
        return im
    }

    /// Ce qui traverse les fils : l'image ne change plus une fois décodée.
    struct Decodee: @unchecked Sendable { let im: ImagePlateforme? }
    static func decoder(_ d: String) async -> Decodee {
        await Task.detached(priority: .userInitiated) { Decodee(im: image(d)) }.value
    }
}

extension Image {
    init(plateforme im: ImagePlateforme) {
        #if canImport(UIKit)
        self.init(uiImage: im)
        #else
        self.init(nsImage: im)
        #endif
    }
}

/// Une image affichée, ou son réceptacle quand elle est illisible. Elle n'est décodée que près de l'écran et rendue dès
/// qu'elle s'en éloigne (A2113) : quatre protocoles illustrés lus à la suite gardaient près de 700 Mo. Sa place, elle, ne
/// bouge jamais : la proportion vient de l'en-tête du fichier.
struct VueImage: View {
    let donnees: String
    var l = 0, h = 0
    var remplir = false
    @State private var im: ImagePlateforme?
    @State private var proche = false
    @State private var illisible = false
    private struct Cle: Hashable { let d: NSString; let proche: Bool }

    private var proportion: CGFloat {
        if let t = ImagesDecodees.taille(donnees) { return t.width / t.height }
        return l > 0 && h > 0 ? CGFloat(l) / CGFloat(h) : 4 / 3
    }

    var body: some View {
        Group {
            if illisible {
                Receptacle(l: l, h: h, mots: "△ Image illisible")
            } else if let x = im {
                Image(plateforme: x).resizable().aspectRatio(contentMode: remplir ? .fill : .fit)
            } else {
                Color.Contrat.amb2.aspectRatio(proportion, contentMode: remplir ? .fill : .fit)
            }
        }
        // Un écran et demi d'avance, au-dessus comme au-dessous.
        .onGeometryChange(for: Bool.self) { g in let f = g.frame(in: .global); return f.maxY > -1400 && f.minY < 2800 } action: { proche = $0 }
        .task(id: Cle(d: ImagesDecodees.cle(donnees), proche: proche)) {
            guard proche else { im = nil; return }
            if let deja = ImagesDecodees.enMemoire(donnees) { im = deja; illisible = false; return }
            let x = await ImagesDecodees.decoder(donnees)
            guard !Task.isCancelled else { return }
            im = x.im; illisible = x.im == nil
        }
    }
}

/// A781 : la place exacte d'une image qui n'est pas là, avec un glyphe et des mots (jamais une couleur seule).
struct Receptacle: View {
    var l = 0, h = 0
    var mots = "△ Pas sur cet appareil"
    /// Le fichier attendu : pendant qu'il arrive, la place dit « En réception » (A781, A2098).
    var attendu: String?
    @Environment(Synchronisation.self) private var synchro: Synchronisation?
    private var dit: String { attendu.map { synchro?.enReception($0) == true } == true ? "↓ En réception" : mots }
    var body: some View {
        ZStack {
            Color.Contrat.amb2
            Text(dit).font(.ui(Mesure.tCap, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                .multilineTextAlignment(.center).padding(8)
        }
        .aspectRatio(l > 0 && h > 0 ? CGFloat(l) / CGFloat(h) : 4 / 3, contentMode: .fit)
    }
}

/// `.node-img` : l'image d'un bloc, pleine largeur, rayon 8, filet ; un toucher l'agrandit (geste demandé, pas une
/// fenêtre qui s'impose : la règle 11 tient).
struct ImageDuBloc: View {
    let aide: Aide
    let bloc: Bloc
    @State private var agrandie: Agrandie?

    var body: some View {
        if let d = bloc.image {
            Button { agrandie = Agrandie(donnees: d, legende: aide.commun.images.first { $0.donnees == d }?.legende ?? "") } label: {
                VueImage(donnees: d, l: bloc.imageL, h: bloc.imageH)
                    .frame(maxWidth: .infinity)
                    .clipShape(.rect(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.Contrat.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Image du bloc, agrandir")
            .agrandissement($agrandie)
        } else if let r = bloc.imageRef, let at = aide.commun.imagesEnAttente.first(where: { $0.id == r }) {
            Receptacle(l: at.l, h: at.h, attendu: at.id).clipShape(.rect(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.Contrat.line, lineWidth: 1))
        }
    }
}

/// « Schémas & captures » : vignettes en 4:3 de 120 pt au moins, légende dessous.
struct Galerie: View {
    let aide: Aide
    @State private var agrandie: Agrandie?

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10, alignment: .top)], alignment: .leading, spacing: 10) {
            ForEach(aide.commun.images) { im in
                VStack(alignment: .leading, spacing: 4) {
                    Button { agrandie = Agrandie(donnees: im.donnees, legende: im.legende) } label: { vignette(im.donnees, im.l, im.h) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(im.legende.isEmpty ? "Image, agrandir" : im.legende)
                    legende(im.legende)
                }
            }
            ForEach(aide.commun.imagesEnAttente) { at in
                VStack(alignment: .leading, spacing: 4) {
                    Receptacle(l: 4, h: 3, attendu: at.id).clipShape(.rect(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.Contrat.line, lineWidth: 1))
                    legende(at.legende)
                }
            }
        }
        .padding(.vertical, 8)
        .agrandissement($agrandie)
    }

    private func vignette(_ d: String, _ l: Int, _ h: Int) -> some View {
        Color.clear.aspectRatio(4 / 3, contentMode: .fit)
            .overlay { VueImage(donnees: d, l: l, h: h, remplir: true) }
            .clipShape(.rect(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.Contrat.line, lineWidth: 1))
    }
    @ViewBuilder private func legende(_ t: String) -> some View {
        if !t.isEmpty {
            Text(t).font(.ui(Mesure.tCap, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                .lineSpacing(1).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Une image ouverte en grand. Celle d'un protocole (`imageId`) s'annote ; celle d'une aide se regarde, comme dans la PWA
/// (A1563).
struct Agrandie: Identifiable {
    let id = UUID()
    let donnees: String
    let legende: String
    var imageId: String? = nil
    var element: String? = nil

    var doc: DocOuvert {
        DocOuvert(id: imageId ?? "", nom: legende.isEmpty ? "Image" : legende, page: nil, element: element, image: donnees)
    }
}

extension View {
    /// L'image entière dans la visionneuse des documents (A2045) : mêmes gestes, mêmes outils.
    func agrandissement(_ a: Binding<Agrandie?>) -> some View {
        #if os(macOS)
        sheet(item: a) { VisionneusePDF(doc: $0.doc).couvreLaFenetre() }
        #else
        fullScreenCover(item: a) { VisionneusePDF(doc: $0.doc).couvreLaFenetre() }
        #endif
    }
}

// LES DOCUMENTS D'UN ÉLÉMENT (A2141) : la rangée de la PWA (`attListHtml`), avec la première page en petit, et le trombone
// de la barre, qui ouvre les mêmes rangées à tout moment de la lecture.

/// La première page d'un PDF en 40 × 52 (`.att-thumb`) : dessinée une fois, hors du fil principal, puis gardée.
enum VignettesPDF {
    nonisolated(unsafe) private static let cache: NSCache<NSString, ImagePlateforme> = {
        let c = NSCache<NSString, ImagePlateforme>(); c.countLimit = 200; return c
    }()
    static let largeur: CGFloat = 40, hauteur: CGFloat = 52
    static func enMemoire(_ id: String) -> ImagePlateforme? { cache.object(forKey: id as NSString) }

    static func preparer(_ id: String, _ url: URL) async -> ImagesDecodees.Decodee {
        await Task.detached(priority: .utility) { ImagesDecodees.Decodee(im: dessiner(id, url)) }.value
    }
    /// Le haut de la page, à trois pixels par point. Core Graphics et non PDFKit : il se dessine sur n'importe quel fil.
    private static func dessiner(_ id: String, _ url: URL) -> ImagePlateforme? {
        if let deja = enMemoire(id) { return deja }
        guard let doc = CGPDFDocument(url as CFURL), let page = doc.page(at: 1) else { return nil }
        var t = page.getBoxRect(.cropBox).size
        if abs(page.rotationAngle) % 180 == 90 { t = CGSize(width: t.height, height: t.width) }
        guard t.width > 0, t.height > 0, t.width.isFinite, t.height.isFinite else { return nil }
        let l = Int(largeur * 3), h = Int(hauteur * 3)
        guard let ctx = CGContext(data: nil, width: l, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(CGColor(gray: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: l, height: h))
        // La page remplit la vignette et garde son haut (`object-fit:cover; object-position:top`).
        let e = max(CGFloat(l) / t.width, CGFloat(h) / t.height)
        ctx.translateBy(x: (CGFloat(l) - t.width * e) / 2, y: CGFloat(h) - t.height * e)
        ctx.scaleBy(x: e, y: e)
        ctx.concatenate(page.getDrawingTransform(.cropBox, rect: CGRect(origin: .zero, size: t), rotate: 0, preserveAspectRatio: true))
        ctx.interpolationQuality = .medium
        ctx.drawPDFPage(page)
        guard let cg = ctx.makeImage() else { return nil }
        #if canImport(UIKit)
        let im = UIImage(cgImage: cg)
        #else
        let im = NSImage(cgImage: cg, size: NSSize(width: largeur, height: hauteur))
        #endif
        cache.setObject(im, forKey: id as NSString)
        return im
    }
}

/// Un document joint : sa première page, son nom, son poids ; pas encore là, il le dit (`.att-cloud`, A781).
struct RangeePDF: View {
    let document: AidesModele.Document
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Synchronisation.self) private var synchro: Synchronisation?
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @State private var im: ImagePlateforme?
    @State private var absent = false
    private struct Cle: Hashable { let id: String; let enRoute: Bool }
    private var enRoute: Bool { synchro?.enReception(document.id) == true }
    private var poids: String { document.taille > 0 ? ByteCountFormatter.string(fromByteCount: Int64(document.taille), countStyle: .file) : "" }

    var body: some View {
        let nom = Bibliotheque.nomPDF(document.nom), grand = tailleTexte.isAccessibilitySize
        HStack(spacing: 12) {
            ZStack {
                Color.Contrat.amb2
                if let x = im ?? VignettesPDF.enMemoire(document.id) { Image(plateforme: x).resizable() }
                else { Image(systemName: "doc.richtext").font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.act) }
            }
            .frame(width: VignettesPDF.largeur, height: VignettesPDF.hauteur)
            .clipShape(.rect(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.Contrat.line, lineWidth: 1))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(nom).font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(grand ? nil : 2).multilineTextAlignment(.leading)
                if absent {
                    Text(enRoute ? "↓ en réception" : "△ pas sur cet appareil")
                        .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(enRoute ? Color.Contrat.ink2 : Color.Contrat.warn)
                }
                if grand { taille }
            }
            Spacer(minLength: 8)
            if !grand { taille }
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 8)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        // Un fichier qui vient d'arriver pose sa vignette sous les yeux (`refreshAttRow`).
        .task(id: Cle(id: document.id, enRoute: enRoute)) {
            if let deja = VignettesPDF.enMemoire(document.id) { im = deja; absent = false; return }
            guard let u = bibliotheque.adresseDocument(document.id) else { absent = true; return }
            absent = false
            let x = await VignettesPDF.preparer(document.id, u)
            if !Task.isCancelled { im = x.im }
        }
    }
    @ViewBuilder private var taille: some View {
        if !poids.isEmpty {
            Text(poids).font(.ui(Mesure.tMeta, .regular, relativeTo: .caption)).monospacedDigit().foregroundStyle(Color.Contrat.ink2).lineLimit(1)
        }
    }
}

/// Les rangées d'une carte « Documents », les mêmes dans la page et sous le trombone.
struct RangeesPDF: View {
    let documents: [AidesModele.Document]
    let ouvrir: (AidesModele.Document) -> Void
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(documents.enumerated()), id: \.element.id) { k, d in
                if k > 0 { FiletRangee(retrait: Mesure.cardPad + VignettesPDF.largeur + 12) }
                Button { ouvrir(d) } label: { RangeePDF(document: d) }.buttonStyle(.appui())
            }
        }
    }
}

/// Le trombone de la barre : un document s'ouvre tout de suite, plusieurs se choisissent.
struct BoutonDocuments: View {
    let documents: [AidesModele.Document]
    let element: String
    @Binding var pdf: DocOuvert?
    @State private var liste = false
    /// Choisi dans la liste : il s'ouvre quand elle a fini de se fermer, deux présentations ne se croisent pas.
    @State private var choisi: DocOuvert?

    private func ouvert(_ d: AidesModele.Document) -> DocOuvert { DocOuvert(id: d.id, nom: Bibliotheque.nomPDF(d.nom), page: nil, element: element) }

    var body: some View {
        Button { if documents.count == 1 { pdf = ouvert(documents[0]) } else { liste = true } } label: {
            HStack(spacing: 3) {
                Image(systemName: "paperclip")
                if documents.count > 1 { Text("\(documents.count)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit() }
            }
        }
        .accessibilityLabel("Documents du protocole")
        .accessibilityValue("\(documents.count)")
        .help("Documents")
        .popover(isPresented: $liste) {
            ScrollView {
                RangeesPDF(documents: documents) { choisi = ouvert($0); liste = false }.padding(.vertical, 8)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(width: 340).frame(maxHeight: 420).fixedSize(horizontal: false, vertical: true)
            .presentationCompactAdaptation(.popover)
            .onDisappear { if let c = choisi { choisi = nil; pdf = c } }
        }
    }
}

/// Les documents d'une aide, dans son menu ⋯ : avant la session et pendant.
struct MenuDocuments: View {
    let documents: [AidesModele.Document]
    let element: String
    @Binding var pdf: DocOuvert?
    private func ouvrir(_ d: AidesModele.Document) { pdf = DocOuvert(id: d.id, nom: Bibliotheque.nomPDF(d.nom), page: nil, element: element) }
    var body: some View {
        if documents.count == 1 {
            Button("Document\u{00A0}· \(Bibliotheque.nomPDF(documents[0].nom))", systemImage: "paperclip") { ouvrir(documents[0]) }
        } else if !documents.isEmpty {
            Menu("Documents\u{00A0}· \(documents.count)", systemImage: "paperclip") {
                ForEach(documents) { d in Button(Bibliotheque.nomPDF(d.nom)) { ouvrir(d) } }
            }
        }
    }
}
