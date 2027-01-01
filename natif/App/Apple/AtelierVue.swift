import SwiftUI
import PDFKit
import AidesModele
import AidesBibliotheque
import AidesCompte

// ÉCRIRE UN PROTOCOLE À CÔTÉ DE SON PDF (A2211) — l'atelier de la PWA (A1585-A1588) au dessin d'iOS. En grand, le document à gauche
// et la page de l'éditeur à droite ; au téléphone, l'un OU l'autre, et au pied de chacun la porte vers l'autre. On sélectionne un
// passage, on dit ce qu'il devient : il va sous la ligne où l'on en est, avec sa page. Jamais pendant une session (règle 11).

/// Ce qui ouvre l'éditeur à côté d'un document : celui-ci, ou un PDF à choisir dans ses fichiers.
enum DepartAtelier: Equatable { case document(String), choisir }

/// Le document posé à côté du texte.
@MainActor @Observable final class AtelierCote {
    private(set) var document: AidesModele.Document?
    /// Au téléphone : le document est à l'écran, ou c'est le protocole.
    var devant = false
    private(set) var pdf: PDFDocument?
    private(set) var annot: AnnotateurPDF?
    private(set) var illisible = false
    var lien = LienPDF()
    /// La page où le document s'ouvre, et se rouvre quand la fenêtre change de forme (comptée de 0).
    var page = 0
    var annonce: String?
    /// Un passage demandé avant que le document soit prêt.
    private var attend: Provenance?

    func ouvrir(_ d: AidesModele.Document, page p: Int) {
        guard document?.id != d.id else { return }
        document = d; page = p; pdf = nil; annot = nil; illisible = false; lien = LienPDF(); attend = nil
    }
    func ranger() { document = nil; devant = false; pdf = nil; annot = nil; lien = LienPDF(); attend = nil }

    /// Vrai quand il n'y a plus rien à attendre.
    func charger(_ bib: Bibliotheque, moi: String?) -> Bool {
        guard let d = document, pdf == nil, !illisible else { return true }
        guard let o = bib.document(d.id) else { return false }
        guard let p = PDFDocument(data: o) else { illisible = true; return true }
        let a = AnnotateurPDF(attId: d.id, empreinte: p.empreinteAnnotations(o), bib: bib, moi: moi)
        a.pdf = p
        a.sources = SourcesSurPDF()
        annot = a; pdf = p
        return true
    }

    /// Le passage sélectionné, et sa source : la page, la place de chaque ligne, le texte mot pour mot (`atlPrendre`).
    func passage() -> (texte: String, source: Provenance)? {
        guard let d = document, let v = lien.vue, let sel = v.currentSelection, let doc = v.document, let p = sel.pages.first else { return nil }
        let brut = sel.string ?? ""
        var g: [Double] = []
        for l in sel.selectionsByLine() where l.pages.contains(p) && g.count < Provenance.placesMax {
            let r = l.bounds(for: p)
            guard r.width > 0.5 else { continue }
            g += Annotations.coins(r.minX, r.minY, r.maxX, r.maxY, quart: p.rotation / 90).map { ($0 * 100).rounded() / 100 }
        }
        let mots = brut.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        var o: [String: JSON] = ["k": .string("pdf"), "d": .string(d.id), "p": .number(Double(doc.index(for: p))), "q": .string(mots),
                                 "n": .string(d.nom), "at": .number(Date.now.timeIntervalSince1970 * 1000)]
        if !g.isEmpty { o["g"] = .array(g.map { .number($0) }) }
        if let e = annot?.empreinte { o["f"] = .string(e) }
        return Provenance(.object(o)).map { (brut, $0) }
    }
    func lacherLaSelection() { lien.vue?.clearSelection(); lien.texteChoisi = false }

    /// Où est la sélection dans la vue, pour poser les gestes à côté d'elle.
    func cadreChoisi() -> CGRect? {
        guard let v = lien.vue, let sel = v.currentSelection else { return nil }
        var r = CGRect.null
        for p in sel.pages { r = r.union(v.convert(sel.bounds(for: p), from: p)) }
        guard !r.isNull, r.intersects(v.bounds) else { return nil }
        #if os(macOS)
        if !v.isFlipped { r.origin.y = v.bounds.height - r.maxY }
        #endif
        return r
    }

    /// `atlVersPassage` : la page, le passage au tiers haut de l'écran, encadré un instant. D'un autre fichier que celui où il a
    /// été pris, sa place ne veut plus rien dire : la page seule.
    func montrer(_ s: Provenance) {
        guard let pdf, let v = lien.vue, let annot else { attend = s; return }
        attend = nil
        guard let n = s.page, let p = pdf.page(at: n) else { return }
        guard let g = s.places, annot.memeFichier(s) else { v.go(to: p); return }
        var r = CGRect.null
        for i in stride(from: 0, to: g.count - 1, by: 2) { r = r.union(CGRect(x: g[i], y: g[i + 1], width: 0, height: 0)) }
        if p.rotation == 0, v.scaleFactor > 0 {
            let haut = min(p.bounds(for: .cropBox).maxY, r.maxY + v.bounds.height * 0.3 / v.scaleFactor)
            v.go(to: PDFDestination(page: p, at: CGPoint(x: kPDFDestinationUnspecifiedValue, y: haut)))
        } else { v.go(to: r, on: p) }
        annot.sources?.cadre = s
        Task { [weak annot] in
            try? await Task.sleep(for: .seconds(2.4))
            if annot?.sources?.cadre == s { annot?.sources?.cadre = nil }
        }
    }
    /// Le document vient d'arriver à l'écran : ce qu'on attendait de lui.
    func estPret() { if let s = attend { montrer(s) } }
}

// MARK: - Le document

/// Le document à côté du texte : la page, les gestes près de ce qu'on sélectionne. `enTete` : son nom en haut du volet (en grand ;
/// au téléphone il est dans la barre).
struct VoletPDF: View {
    let cote: AtelierCote
    let seance: SeanceBlocs
    let titre: TitreDuPDF?
    let prendre: (EditeurProtocole.Prise) -> Void
    let versLigne: (OrigineLigne) -> Void
    @Environment(Bibliotheque.self) private var bib
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(\.accessibilityReduceMotion) private var calme
    @State private var place: CGRect?
    @State private var bulle = CGSize(width: 340, height: 48)

    var body: some View {
        VStack(spacing: 0) {
            if let titre { titre.padding(.vertical, 6) }
            page.frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
        }
        .background(Color.Contrat.amb2)
        .background { SuiviDesPassages(seance: seance, cote: cote) }
        .task(id: cote.document?.id) {
            while !cote.charger(bib, moi: compte.session?.utilisateur) {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
            }
            cote.annot?.touchePassage = versLigne
        }
        .onChange(of: cote.lien.page) { _, p in if let p { cote.page = p } }
    }

    @ViewBuilder private var page: some View {
        if let pdf = cote.pdf, let annot = cote.annot {
            VuePDF(pdf: pdf, page: cote.page + 1, cherche: "", allerA: nil, annot: annot, lien: cote.lien)
                .id(ObjectIdentifier(pdf))
                .overlay { gestes }
                .overlay(alignment: .top) { annonce }
                // La vue vient d'être faite : PDFKit ne sait aller à une place qu'une fois posé.
                .task(id: ObjectIdentifier(pdf)) { try? await Task.sleep(for: .milliseconds(350)); cote.estPret() }
                .task(id: cote.lien.texteChoisi) { await suivreLaSelection() }
        } else if cote.illisible {
            CarteVide(titre: "△ Ce fichier ne peut pas être lu", phrase: "Il est gardé tel quel.") {}.padding(20)
        } else if let d = cote.document, !bib.documentPresent(d.id) {
            let vient = synchro.enReception(d.id)
            CarteVide(titre: vient ? "↓ Document en réception" : "△ Document pas sur cet appareil",
                      phrase: vient ? "Il s’ouvrira dès son arrivée." : "Il arrivera avec la synchronisation.") {}.padding(20)
        } else { ProgressView() }
    }

    /// Les gestes attendent que la sélection, ou la page, ne bouge plus.
    private func suivreLaSelection() async {
        guard cote.lien.texteChoisi else { place = nil; return }
        var avant: CGRect?
        while !Task.isCancelled {
            let r = cote.cadreChoisi()
            if r == nil || r == avant { if place != r { place = r } } else if place != nil { place = nil }
            avant = r
            try? await Task.sleep(for: .milliseconds(140))
        }
    }
    private var gestes: some View {
        GeometryReader { g in
            if let r = place {
                BarrePassage(modifiable: seance.cibleModifiable, prendre: prendre)
                    .onGeometryChange(for: CGSize.self) { $0.size } action: { bulle = $0 }
                    .frame(maxWidth: max(200, g.size.width - 16))
                    .position(x: milieu(r, g.size.width), y: hauteur(r, g.size.height))
                    .transition(.opacity)
            }
        }
        .animation(Mouvement.ou(Mouvement.court, calme: calme), value: place)
    }
    private func milieu(_ r: CGRect, _ l: CGFloat) -> CGFloat {
        let demi = bulle.width / 2 + 8
        return l <= demi * 2 ? l / 2 : min(max(r.midX, demi), l - demi)
    }
    /// Sous la sélection ; le menu du système se met au-dessus, et dessous quand elle est tout en haut : on lui laisse sa place.
    private func hauteur(_ r: CGRect, _ h: CGFloat) -> CGFloat {
        let demi = bulle.height / 2
        return max(demi + 8, min(h - demi - 8, r.maxY + 18 + demi + (r.minY < 64 ? 56 : 0)))
    }
    @ViewBuilder private var annonce: some View {
        if let a = cote.annonce {
            Text(a).font(.ui(Mesure.tBody, .medium)).multilineTextAlignment(.center)
                .padding(.horizontal, 18).padding(.vertical, 10)
                .verreDeLecture(RoundedRectangle(cornerRadius: 22)).padding(16)
                .allowsHitTesting(false)
                .task(id: a) {
                    AccessibilityNotification.Announcement(a).post()
                    try? await Task.sleep(for: .seconds(3.5)); if cote.annonce == a { cote.annonce = nil }
                }
        }
    }
}

/// Les passages déjà dans le protocole, tenus à jour dans la marge du document. À part : le volet ne se redessine pas à la frappe.
private struct SuiviDesPassages: View {
    let seance: SeanceBlocs
    let cote: AtelierCote
    var body: some View {
        let pris = cote.document.map { seance.passagesPris($0.id) } ?? []
        Color.clear
            .onChange(of: pris, initial: true) { _, p in cote.annot?.sources?.passages = p }
            .onChange(of: cote.pdf == nil) { _, _ in cote.annot?.sources?.passages = pris }
            .accessibilityHidden(true)
    }
}

/// « Titre · Texte · Puce · Attention », et pour une ligne qu'on a choisie « Remplacer la ligne » et « Compléter » (`atlBulleHtml`).
private struct BarrePassage: View {
    let modifiable: Bool
    let prendre: (EditeurProtocole.Prise) -> Void
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                geste("Titre", .poser(.titre)); geste("Texte", .poser(.texte)); geste("Puce", .poser(.puce)); geste("Attention", .poser(.attention))
            }
            if modifiable {
                Rectangle().fill(Color.Contrat.line).frame(height: 1)
                HStack(spacing: 0) { geste("Remplacer la ligne", .remplacer); geste("Compléter", .completer) }
            }
        }
        .fixedSize()
        .padding(.horizontal, 6)
        .background(Color.Contrat.work, in: .rect(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.Contrat.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
    private func geste(_ nom: String, _ k: EditeurProtocole.Prise) -> some View {
        Button { prendre(k) } label: {
            Text(nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                .padding(.horizontal, 13).frame(minHeight: 48).frame(maxWidth: .infinity).contentShape(.rect)
        }
        .buttonStyle(.appui())
    }
}

/// Le nom du document et sa page ; un toucher en change, en joint un autre, ou le range.
struct TitreDuPDF: View {
    let cote: AtelierCote
    let documents: [AidesModele.Document]
    let choisir: (AidesModele.Document?) -> Void
    let ranger: () -> Void

    var body: some View {
        Menu {
            if documents.count > 1 {
                Picker("Document", selection: Binding(get: { cote.document?.id ?? "" }, set: { id in choisir(documents.first { $0.id == id }) })) {
                    ForEach(documents) { Text(Bibliotheque.nomPDF($0.nom)).tag($0.id) }
                }
                .pickerStyle(.inline)
            }
            Button("Un autre PDF…", systemImage: "plus") { choisir(nil) }
            Button("Ranger le PDF", systemImage: "xmark.rectangle", action: ranger)
        } label: {
            HStack(spacing: 8) {
                VStack(spacing: 0) {
                    Text(Bibliotheque.nomPDF(cote.document?.nom ?? "")).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(1)
                    Text(Self.page(cote)).font(.ui(Mesure.tMeta, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                }
                Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.Contrat.ink2).accessibilityHidden(true)
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(maxWidth: 260, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Document à côté").accessibilityValue(Bibliotheque.nomPDF(cote.document?.nom ?? "") + ", " + Self.page(cote))
    }
    static func page(_ c: AtelierCote) -> String {
        guard let n = c.pdf?.pageCount else { return "PDF" }
        return "Page \(min(c.page + 1, n)) sur \(n)"
    }
}

// MARK: - Le pied, au téléphone

/// Ce qu'il y a de l'autre côté, et le bouton qui y mène.
private struct PiedAtelier: View {
    let petit: String, mot: String, bouton: String, plein: Bool
    let toucher: () -> Void
    let aller: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Button(action: toucher) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(petit).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    Text(mot).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(1)
                }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(.appui())
            .accessibilityElement(children: .combine)
            if plein { Button(bouton, action: aller).buttonStyle(.pwaPlein).controlSize(.small) }
            else { Button(bouton, action: aller).buttonStyle(.pwaContour).controlSize(.small) }
        }
        .padding(.leading, 20).padding(.trailing, 10).padding(.vertical, 8)
        .verreDeLecture(RoundedRectangle(cornerRadius: 32))
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

/// Sous le document : la ligne où ira le passage, et le retour au protocole.
struct PiedDuDocument: View {
    let seance: SeanceBlocs
    let ouvrirLaLigne: (Int) -> Void
    let protocole: () -> Void
    var body: some View {
        let c = seance.cible
        PiedAtelier(petit: c.texte.isEmpty ? "Le prochain passage" : c.touchee ? "Ligne choisie" : "Après", mot: c.texte.isEmpty ? "ouvre le protocole" : c.texte,
                    bouton: "Protocole", plein: true, toucher: { ouvrirLaLigne(c.ligne) }, aller: protocole)
            .padding(.horizontal, 12).padding(.bottom, 8).padding(.top, 6)
    }
}
/// Sous le protocole : le document et sa page. Pendant qu'on écrit, une seule pastille, pour laisser la place au clavier.
struct PiedDuProtocole: View {
    let cote: AtelierCote
    let seance: SeanceBlocs
    let ouvrir: () -> Void
    var body: some View {
        if seance.ouvert != nil {
            Button(action: ouvrir) {
                Label(TitreDuPDF.page(cote), systemImage: "doc.richtext").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                    .padding(.horizontal, 14).frame(minHeight: 44).flottantPWA(Capsule()).contentShape(.capsule)
            }
            .buttonStyle(.appui()).accessibilityLabel("Ouvrir le PDF")
            .frame(maxWidth: .infinity, alignment: .trailing)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        } else if seance.choisi == nil, !seance.plusieurs {
            PiedAtelier(petit: TitreDuPDF.page(cote), mot: Bibliotheque.nomPDF(cote.document?.nom ?? ""), bouton: "Ouvrir le PDF", plein: false, toucher: ouvrir, aller: ouvrir)
        }
    }
}

/// La poignée entre les deux volets.
struct PoigneeDesVolets: View {
    @Binding var part: Double
    let largeur: CGFloat
    @State private var depart: Double?
    static let bornes = 0.35...0.62
    var body: some View {
        Capsule().fill(Color.Contrat.ctlLine).frame(width: 5, height: 56)
            .frame(width: 14).frame(maxHeight: .infinity)
            .contentShape(Rectangle().inset(by: -10))
            .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                .onChanged { v in
                    let d = depart ?? part; if depart == nil { depart = d }
                    part = borner(d + v.translation.width / max(1, largeur))
                }
                .onEnded { _ in depart = nil })
            .accessibilityElement()
            .accessibilityLabel("Largeur du document").accessibilityValue("\(Int((part * 100).rounded())) %")
            .accessibilityAdjustableAction { d in part = borner(part + (d == .increment ? 0.05 : -0.05)) }
    }
    private func borner(_ x: Double) -> Double { min(Self.bornes.upperBound, max(Self.bornes.lowerBound, x)) }
}

/// Les questions de l'atelier, et le lecteur ouvert sur un passage. À part du corps de l'éditeur, déjà long à compiler.
struct QuestionsAtelier: ViewModifier {
    @Binding var message: String?
    @Binding var change: Bool
    @Binding var repartir: Bool
    @Binding var lu: DocOuvert?
    let remplacer: () -> Void
    let repartirDuPublie: () -> Void
    func body(content: Content) -> some View {
        content
            .alert("À côté du PDF", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(message ?? "") }
            .alert("Ce protocole a changé entre-temps", isPresented: $change) {
                Button("Remplacer", role: .destructive, action: remplacer)
                Button("Continuer d’écrire", role: .cancel) {}
            } message: { Text("Le remplacer par votre version\u{00A0}? L’autre reste dans «\u{00A0}Versions précédentes\u{00A0}».") }
            .alert("Repartir de la version enregistrée\u{00A0}?", isPresented: $repartir) {
                Button("Repartir", role: .destructive, action: repartirDuPublie)
                Button("Continuer d’écrire", role: .cancel) {}
            } message: { Text("La mise à jour en cours ne sera pas gardée.") }
            .pleinEcranPDF(item: $lu)
    }
}

// MARK: - Dans la page de l'éditeur

/// Ce que la page de l'éditeur montre de l'atelier.
struct PageAtelier {
    var aPart: Bool
    /// Un document est à côté du texte : on marque où ira le prochain passage.
    var ouvert: Bool
    var documents: [AidesModele.Document]
    /// Écrire à côté de ce document ; nil : un autre, à choisir.
    var ecrire: (AidesModele.Document?) -> Void
    var voir: (OrigineLigne) -> Void
    var repartir: () -> Void
}

/// Sous le titre : la mise à jour gardée à part, et la porte vers le document.
struct TeteAtelier: View {
    let atelier: PageAtelier
    var body: some View {
        if atelier.aPart {
            Menu {
                Button("Repartir de la version enregistrée…", systemImage: "arrow.counterclockwise", role: .destructive, action: atelier.repartir).tint(Color.Contrat.crit)
            } label: {
                rangee("Mise à jour gardée à part jusqu’à «\u{00A0}Terminer\u{00A0}»", "tray.full", Color.Contrat.ink2, chevron: true)
            }
            .buttonStyle(.plain)
        }
        if !atelier.ouvert {
            if atelier.documents.isEmpty {
                Button { atelier.ecrire(nil) } label: { rangee("Écrire à côté d’un PDF…", "doc.richtext", Color.Contrat.act, chevron: false) }
                    .buttonStyle(.appui())
            } else {
                Menu {
                    ForEach(atelier.documents) { d in Button(Bibliotheque.nomPDF(d.nom), systemImage: "doc.richtext") { atelier.ecrire(d) } }
                    Button("Un autre PDF…", systemImage: "plus") { atelier.ecrire(nil) }
                } label: { rangee("Écrire à côté d’un PDF…", "doc.richtext", Color.Contrat.act, chevron: true) }
                .buttonStyle(.plain)
            }
        }
    }
    private func rangee(_ t: String, _ icone: String, _ c: Color, chevron: Bool) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icone).font(.system(size: 14, weight: .medium)).accessibilityHidden(true)
            Text(t).font(.ui(Mesure.tBody, .medium)).multilineTextAlignment(.leading)
            if chevron { Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).accessibilityHidden(true) }
        }
        .foregroundStyle(c).frame(minHeight: 44).contentShape(.rect)
    }
}

/// La place de chaque puce dans son bloc, pour poser dans la marge ce qui s'y rapporte.
struct AncresPuces: PreferenceKey {
    static var defaultValue: [Int: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) { value.merge(nextValue()) { a, _ in a } }
}
extension View {
    @ViewBuilder func ancrerPuce(_ k: Int?) -> some View {
        if let k { transformAnchorPreference(key: AncresPuces.self, value: .bounds) { v, a in v[k] = a } } else { self }
    }
}

/// La marge d'un bloc fermé (`srcPeins`) : la page d'où vient chaque ligne, et le trait de celle où ira le prochain passage.
struct MargeDuBloc: View {
    let origines: [OrigineLigne]
    /// nil : la cible n'est pas ici ; sinon la puce, ou le bloc entier.
    let cible: (oui: Bool, puce: Int?)
    let haut: CGFloat
    let ancres: [Int: Anchor<CGRect>]
    let voir: (OrigineLigne) -> Void

    /// La place que la marge prend à droite du texte.
    static func largeur(_ o: [OrigineLigne]) -> CGFloat { o.isEmpty ? 0 : o.contains(where: \.reformulee) ? 84 : 64 }

    private struct Groupe: Identifiable { let id: Int; var o: [OrigineLigne] }
    /// Une pastille par ligne : plusieurs sources se choisissent dans son menu.
    private var groupes: [Groupe] {
        var G: [Groupe] = []
        for o in origines {
            let k = o.puce.flatMap { ancres[$0] == nil ? nil : $0 } ?? -1
            if let i = G.firstIndex(where: { $0.id == k }) { G[i].o.append(o) } else { G.append(Groupe(id: k, o: [o])) }
        }
        return G
    }

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .topTrailing) {
                Color.clear.allowsHitTesting(false)
                ForEach(groupes) { x in
                    pastille(x.o).offset(y: (ancres[x.id].map { g[$0].minY } ?? haut) - 3)
                }
            }
            if cible.oui {
                let r = cible.puce.flatMap { ancres[$0] }.map { g[$0] } ?? CGRect(x: 0, y: haut, width: g.size.width, height: max(20, g.size.height - haut - 8))
                Capsule().fill(Color.Contrat.act).frame(width: 3, height: max(18, r.height)).offset(x: -11, y: r.minY)
                    .allowsHitTesting(false).accessibilityElement().accessibilityLabel("Le prochain passage ira après cette ligne")
            }
        }
    }

    @ViewBuilder private func pastille(_ o: [OrigineLigne]) -> some View {
        let un = o[0], reformulee = o.contains(where: \.reformulee)
        let vue = VStack(alignment: .trailing, spacing: 0) {
            Text(court(un) + (o.count > 1 ? "\u{00A0}+\(o.count - 1)" : "")).font(.ui(Mesure.tMeta, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.act)
                .padding(.horizontal, 9).frame(minHeight: 27).background(Color.Contrat.primarySoft, in: .capsule)
            if reformulee { Text("reformulée").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.trailing, 2) }
        }
        .fixedSize().padding(.leading, 12).contentShape(.rect)
        .dynamicTypeSize(...DynamicTypeSize.large)
        Group {
            if o.count == 1 { Button { voir(un) } label: { vue } } else {
                Menu { ForEach(o) { x in Button(auMenu(x)) { voir(x) } } } label: { vue }
            }
        }
        .buttonStyle(.appui())
        .accessibilityLabel(dit(un, reformulee))
    }
    private func auMenu(_ x: OrigineLigne) -> String {
        guard let n = x.source.nom else { return x.mot }
        return x.mot + ", " + Bibliotheque.nomPDF(n)
    }
    private func dit(_ o: OrigineLigne, _ reformulee: Bool) -> String {
        let nom = Bibliotheque.nomPDF(o.source.nom ?? "son document")
        let d = o.source.page.map { "Page \($0 + 1) de \(nom)" } ?? "Vient de \(nom)"
        return d + (reformulee ? ", reformulée" : "") + "\u{00A0}: voir le passage"
    }
    private func court(_ o: OrigineLigne) -> String { o.source.page.map { "p.\u{00A0}\($0 + 1)" } ?? "PDF" }
}

// MARK: - « Modifier » propose une source

/// En lecture, un protocole qui porte un PDF : le texte seul, ou le document à côté.
struct FeuilleModifier: View {
    enum Choix { case texte, cote(DepartAtelier) }
    let protocole: Protocole
    let choisir: (Choix) -> Void
    @Environment(\.dismiss) private var fermer

    var body: some View {
        NavigationStack {
            List {
                Section { rangee("Le texte seul", "L’éditeur, sur toute la largeur", "text.alignleft", .texte) }.rangeePWA()
                Section {
                    ForEach(protocole.commun.documents) { d in
                        rangee(Bibliotheque.nomPDF(d.nom), "Déjà joint", "doc.richtext", .cote(.document(d.id)))
                    }
                    rangee("Un autre PDF…", "Il sera joint à ce protocole", "plus", .cote(.choisir))
                } header: { Text("Avec un PDF à côté") } footer: {
                    if protocole.commun.statut != .brouillon { Text("Le protocole enregistré ne change pas avant «\u{00A0}Terminer\u{00A0}».") }
                }
                .rangeePWA()
            }
            .pageDeReglages("Modifier")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        .tint(Color.Contrat.act)
        .presentationDetents([.medium, .large])
    }
    private func rangee(_ t: String, _ sous: String, _ icone: String, _ c: Choix) -> some View {
        Button { choisir(c) } label: {
            HStack(spacing: 14) {
                Image(systemName: icone).font(.system(size: 20)).foregroundStyle(Color.Contrat.act).frame(width: 30).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 52).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t).accessibilityHint(sous)
    }
}
