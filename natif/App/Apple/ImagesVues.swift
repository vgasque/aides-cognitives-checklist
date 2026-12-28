import SwiftUI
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

/// Décoder une data-URL coûte : une fois par image et par lancement. La clé évite de hacher des mégaoctets.
enum ImagesDecodees {
    nonisolated(unsafe) private static let cache: NSCache<NSString, ImagePlateforme> = {
        let c = NSCache<NSString, ImagePlateforme>(); c.totalCostLimit = 96 * 1024 * 1024; return c
    }()
    static func cle(_ d: String) -> NSString { "\(d.utf8.count):\(d.prefix(48)):\(d.suffix(48))" as NSString }
    static func image(_ d: String) -> ImagePlateforme? {
        let k = cle(d)
        if let im = cache.object(forKey: k) { return im }
        guard let o = Images.octets(d), let im = ImagePlateforme(data: o) else { return nil }
        cache.setObject(im, forKey: k, cost: o.count)
        return im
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

/// Une image affichée : décodée, ou son réceptacle à sa proportion quand elle est illisible.
struct VueImage: View {
    let donnees: String
    var l = 0, h = 0
    var remplir = false

    var body: some View {
        if let im = ImagesDecodees.image(donnees) {
            Image(plateforme: im).resizable().aspectRatio(contentMode: remplir ? .fill : .fit)
        } else {
            Receptacle(l: l, h: h, mots: "△ Image illisible")
        }
    }
}

/// A781 : la place exacte d'une image qui n'est pas là, avec un glyphe et des mots (jamais une couleur seule).
struct Receptacle: View {
    var l = 0, h = 0
    var mots = "△ Pas sur cet appareil"
    var body: some View {
        ZStack {
            Color.Contrat.amb2
            Text(mots).font(.ui(Mesure.tCap, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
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
            Receptacle(l: at.l, h: at.h).clipShape(.rect(cornerRadius: 8))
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
                    Receptacle(l: 4, h: 3).clipShape(.rect(cornerRadius: 8))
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

struct Agrandie: Identifiable {
    let id = UUID()
    let donnees: String
    let legende: String
}

extension View {
    /// `openLightbox` : l'image entière, pinçable, sa légende, « Fermer ».
    func agrandissement(_ a: Binding<Agrandie?>) -> some View {
        #if os(macOS)
        sheet(item: a) { VueAgrandie(a: $0).frame(minWidth: 640, minHeight: 480) }
        #else
        fullScreenCover(item: a) { VueAgrandie(a: $0) }
        #endif
    }
}

struct VueAgrandie: View {
    let a: Agrandie
    @Environment(\.dismiss) private var fermer
    @State private var echelle: CGFloat = 1
    @State private var base: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button { fermer() } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .bold)).foregroundStyle(Color.Contrat.lbInk)
                        .frame(width: 46, height: 46).background(.white.opacity(0.15), in: .circle)
                }
                .buttonStyle(.plain).padding(.trailing, 16).padding(.top, 14)
                .keyboardShortcut(.cancelAction).accessibilityLabel("Fermer")
            }
            GeometryReader { g in
                ScrollView([.horizontal, .vertical], showsIndicators: false) {
                    VueImage(donnees: a.donnees)
                        .frame(width: g.size.width * echelle, height: g.size.height * echelle)
                }
                .defaultScrollAnchor(.center)
                .gesture(MagnifyGesture()
                    .onChanged { echelle = min(6, max(1, base * $0.magnification)) }
                    .onEnded { _ in base = echelle })
                .onTapGesture(count: 2) { withAnimation(.snappy) { echelle = echelle > 1 ? 1 : 2.5; base = echelle } }
            }
            if !a.legende.isEmpty {
                Text(a.legende).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.lbCap)
                    .multilineTextAlignment(.center).frame(maxWidth: 600).padding(16)
            }
        }
        .background(Color.Contrat.scrimFull)
        .accessibilityAction(.escape) { fermer() }
    }
}
