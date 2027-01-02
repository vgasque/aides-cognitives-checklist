import SwiftUI
import PDFKit
import PhotosUI
import AidesModele
import AidesBibliotheque
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

// LE PIED D'UN DOCUMENT (A2211, amende A2045) — une seule rangée, à une seule place, dans le lecteur comme à côté d'un
// protocole : les outils ; ou ce qu'on peut faire du texte choisi ; ou de l’annotation choisie.
// « Au protocole » est à côté, à la demande : annoter n’ouvre jamais rien. La hauteur ne change jamais : la page ne bouge pas sous le
// doigt ni sous la pointe. Les réglages de l'outil en main s'ouvrent au-dessus, en le retouchant.

/// Un passage prêt à partir dans le protocole, et sa source.
struct PassagePret { let texte: String; let source: Provenance; var image: Data? = nil }

/// Ce que « Au protocole » fait d'un passage ; nil là où le document n'est pas à un protocole qu'on écrit.
struct VersProtocole {
    /// La ligne après laquelle il ira (vide : à la fin), et si elle a été choisie : elle se remplace alors, ou se complète. Lues
    /// seulement quand on les montre : le document ne se redessine pas à chaque lettre écrite en face.
    var ou: () -> (apres: String, choisie: Bool) = { ("", false) }
    let prendre: (EditeurProtocole.Prise, PassagePret) -> Void
}

/// Ce que l'éditeur d'à côté vient de faire, au-dessus de la rangée, et de quoi l'annuler.
struct AvisDuPied { let texte: String; let annuler: (() -> Void)?; let fini: () -> Void }

/// La hauteur de la rangée, et sa marge dessous.
private let hauteurPied: CGFloat = 54

extension View {
    /// Une rangée du pied : même hauteur, même marge, quoi qu'elle porte.
    func rangeeDuPied() -> some View {
        frame(maxWidth: .infinity).frame(height: hauteurPied).padding(.horizontal, 12).padding(.bottom, 8)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

struct PiedDocument<Repos: View>: View {
    @Bindable var annot: AnnotateurPDF
    let lien: LienPDF
    /// En session (ou sur l'image d'une aide) : on lit et on copie, rien d'autre.
    var lecture = false
    var protocole: VersProtocole?
    /// À côté d'un protocole, ⌘Z, ⌘C et les autres touches sont au texte qu'on écrit.
    var aCote = false
    var avis: AvisDuPied?
    /// Ce que montre le pied quand on lit.
    @ViewBuilder let repos: Repos

    @Environment(Bibliotheque.self) private var bib
    /// Les réglages de l'outil en main, ouverts en le retouchant.
    @State private var reglages = false
    /// Les six couleurs à la place des gestes d'une annotation, le temps d'en toucher une.
    @State private var couleurs = false
    /// « Au protocole » touché : on dit ce que le passage devient.
    @State private var pret: PassagePret?
    @State private var portee: (id: String, pourMoi: Bool, n: Int)?

    private enum Mode: Equatable { case passage, choisie(String), palette, repos }
    private var mode: Mode {
        if lien.texteChoisi, !annot.surImage { return .passage }
        if !lecture {
            if annot.actif { return annot.choisie.map { .choisie($0.id) } ?? .palette }
        }
        return .repos
    }

    var body: some View {
        let m = mode
        HStack(spacing: 8) {
            if pret != nil { capsule { prises } }
            else {
                switch m {
                case .passage: capsule { passage }.modifier(SourdAuDebut(cle: m))
                case .choisie: if let x = annot.choisie { capsule { rangee(x) } }
                case .palette: capsule { outils }
                case .repos: repos
                }
                if m != .repos, !lecture, !annot.surImage, protocole != nil { versLeProtocole }
            }
        }
        .rangeeDuPied()
        .overlay(alignment: .top) { dessus(m).alignmentGuide(.top) { $0[.bottom] + 8 } }
        .onChange(of: m) { _, _ in couleurs = false; pret = nil; if m != .palette { reglages = false } }
        .onChange(of: lien.texteChoisi) { _, oui in
            guard oui else { return }
            Task { try? await Task.sleep(for: .milliseconds(350)); lien.degager(hauteurPied + 56) }
        }
        // A1522 : une note qui a des réponses prévient avant de changer d'espace.
        .alert(portee?.pourMoi == true ? "Garder cette note pour vous ?" : "Partager cette note avec l’équipe ?",
               isPresented: Binding(get: { portee != nil }, set: { if !$0 { portee = nil } }), presenting: portee) { c in
            Button(c.pourMoi ? "Garder pour moi" : "Partager", role: .destructive) { annot.changerPortee(c.id, pourMoi: c.pourMoi) }
            Button("Annuler", role: .cancel) {}
        } message: { c in
            Text(c.n > 1 ? "Ses \(c.n) réponses seront détachées : elles ne s’afficheront plus ici."
                         : "Sa réponse sera détachée : elle ne s’affichera plus ici.")
        }
    }

    private func capsule<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        HStack(spacing: 0) { c() }
            .padding(.horizontal, 6).frame(height: hauteurPied).frame(maxWidth: 580)
            .verreDeLecture(RoundedRectangle(cornerRadius: hauteurPied / 2))
            // Sur une page blanche, le verre n'a pas de bord.
            .overlay(RoundedRectangle(cornerRadius: hauteurPied / 2).strokeBorder(Color.Contrat.line, lineWidth: 1).allowsHitTesting(false))
            .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
    }

    // MARK: au protocole, à la demande

    /// Ce que « Au protocole » prendrait : le texte choisi, l'annotation choisie, sinon ce qu'on vient d'annoter.
    private var aPrendre: [Annotation] { annot.choisie.map { [$0] } ?? annot.aPrendre }
    /// À côté des outils, toujours là, toujours à la même place. Il ne s'ouvre jamais seul : annoter ne demande rien.
    private var versLeProtocole: some View {
        let rien = !lien.texteChoisi && aPrendre.isEmpty
        return Button(action: auProtocole) {
            VStack(spacing: 2) {
                Image(systemName: "text.append").font(.system(size: 18, weight: .medium))
                Text("Protocole").font(.ui(Mesure.tMeta, .semibold)).lineLimit(1).minimumScaleFactor(0.9)
            }
            .foregroundStyle(rien ? Color.Contrat.ink2 : Color.Contrat.act)
            .padding(.horizontal, 6).frame(width: 72, height: hauteurPied).contentShape(.rect)
        }
        .buttonStyle(.appui())
        .verreDeLecture(RoundedRectangle(cornerRadius: hauteurPied / 2))
        .overlay(RoundedRectangle(cornerRadius: hauteurPied / 2).strokeBorder(Color.Contrat.line, lineWidth: 1).allowsHitTesting(false))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
        .accessibilityLabel("Au protocole").accessibilityValue(rien ? "Rien à envoyer" : "")
    }
    private func auProtocole() {
        reglages = false
        if lien.texteChoisi { pret = lien.passage(annot); return }
        let X = aPrendre
        guard let v = protocole, let x = X.first else {
            annot.annonce = "Annotez ou choisissez un passage\u{00A0}: «\u{00A0}Protocole\u{00A0}» l’enverra."; return
        }
        if annot.porteUnDessin(x) {
            // Un dessin part tel quel, en image : rien à lui demander.
            guard let p = annot.dessinEnImage(X) else { annot.annonce = "△ Ce dessin n’a pas pu être mis en image."; return }
            annot.selection = nil; annot.oublierLesRecentes()
            v.prendre(.poser(.texte), p)
        } else if let p = annot.passage(x) { pret = p } else { annot.annonce = AnnotateurPDF.illisible }
    }

    // MARK: au-dessus de la rangée

    @ViewBuilder private func dessus(_ m: Mode) -> some View {
        if m == .palette, reglages, aDesReglages {
            HStack(spacing: 4) {
                pastilles(annot.couleur) { annot.couleur = $0 }
                if annot.outil == .pen || annot.outil == .shp { epaisseur(annot.epaisseur) { annot.epaisseur = $0 } }
                if annot.outil == .txt { corps(annot.reglages.corps) { annot.reglages.corps = $0 } }
            }
            .padding(.horizontal, 8).frame(maxWidth: 420).bandeau()
        } else if let p = pret, let v = protocole {
            let c = v.ou()
            VStack(spacing: 0) {
                // Ce qui part : il a pu être annoté plus haut dans la page.
                Text("«\u{00A0}" + p.texte.split(whereSeparator: \.isWhitespace).joined(separator: " ") + "\u{00A0}»")
                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink).lineLimit(2).multilineTextAlignment(.center)
                    .padding(.horizontal, 12).padding(.top, 10)
                Text(c.apres.isEmpty ? "À la fin du protocole" : (c.choisie ? "Ligne choisie : " : "Après : ") + c.apres)
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2).lineLimit(1).truncationMode(.tail)
                    .padding(.horizontal, 12).frame(minHeight: 34)
                if c.choisie {
                    HStack(spacing: 0) {
                        air; mot("Remplacer la ligne", Color.Contrat.act) { poser(.remplacer) }
                        air; mot("Compléter", Color.Contrat.act) { poser(.completer) }; air
                    }
                }
            }
            .padding(.horizontal, 6).frame(maxWidth: 420).bandeau()
        } else if let a = avis {
            HStack(spacing: 4) {
                Text(a.texte).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink).lineLimit(2).padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let annuler = a.annuler { mot("Annuler", Color.Contrat.act, annuler) }
            }
            .padding(.leading, 16).padding(.trailing, 8).frame(maxWidth: 420).bandeau()
            // Autre chose s'ouvre ici avant la fin : l'avis s'en va, il ne revient pas.
            .task(id: a.texte) {
                AccessibilityNotification.Announcement(a.texte).post()
                try? await Task.sleep(for: .seconds(a.annuler == nil ? 3.5 : 6)); a.fini()
            }
        } else { AnnonceAnnotation(annot: annot) }
    }

    // MARK: le texte choisi

    @ViewBuilder private var passage: some View {
        air
        if !lecture {
            mot("Surligner") { _ = marquer() }
            air
            mot("Note") { if let x = marquer() { annot.noteACote(x) } }
        }
        air
        mot("Copier") {
            guard let t = lien.passage(annot)?.texte else { return }
            #if canImport(UIKit)
            UIPasteboard.general.string = t
            #else
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString(t, forType: .string)
            #endif
            lien.lacher()
            annot.annonce = "Copié"
        }
        .keyboardShortcut(touche("c", .command))
        air
    }
    /// L'air entre deux mots : chacun garde sa largeur, le plus long ne se coupe pas.
    private var air: some View { Spacer(minLength: 0) }
    private func marquer() -> Annotation? {
        lien.entier()
        let l = lien.lignes()
        let x = annot.marquer("hl", lignes: l.map { ($0.page, $0.rect) }, passage: lien.vue?.currentSelection?.string ?? "")
        lien.lacher()
        return x
    }

    // MARK: ce qu'il devient

    @ViewBuilder private var prises: some View {
        geste("Revenir", "chevron.left", Color.Contrat.ink2) { pret = nil }
        air; mot("Titre", Color.Contrat.act) { poser(.poser(.titre)) }
        air; mot("Texte", Color.Contrat.act) { poser(.poser(.texte)) }
        air; mot("Puce", Color.Contrat.act) { poser(.poser(.puce)) }
        air; mot("Attention", Color.Contrat.act) { poser(.poser(.attention)) }
    }
    private func poser(_ k: EditeurProtocole.Prise) {
        guard let p = pret, let v = protocole else { return }
        pret = nil
        lien.lacher(); annot.selection = nil; annot.oublierLesRecentes()
        v.prendre(k, p)
    }

    // MARK: les outils

    @ViewBuilder private var outils: some View {
        outil("sel"); if !annot.surImage { outil("hl") }
        outil("pen"); outil("note")
        if let e = annot.reglages.extra, !annot.surImage || !["ul", "st"].contains(e) { outil(e) }
        Button { annot.annuler() } label: { dessinOutil("arrow.uturn.backward", false, annot.peutAnnuler ? Color.Contrat.ink : Color.Contrat.ink3) }
            .buttonStyle(.appui(0.94)).disabled(!annot.peutAnnuler).keyboardShortcut(touche("z", .command)).accessibilityLabel("Annuler")
        menuPlus
    }
    private var aDesReglages: Bool { ![.sel, .note, .gom].contains(annot.outil) }
    private func outil(_ cle: String) -> some View {
        let on = annot.enMain == cle, d = OutilPDF.de(cle)
        return Button {
            Retour.jouer(.selection)
            if on { if aDesReglages { reglages.toggle() } } else { prendre(cle) }
        } label: { dessinOutil(d.symbole, on) }
            .buttonStyle(.appui(0.94)).accessibilityLabel(d.nom).accessibilityAddTraits(on ? .isSelected : [])
            .accessibilityHint(on && aDesReglages ? "Ouvre ses réglages" : "")
    }
    private func prendre(_ cle: String) {
        reglages = false
        lien.lacher()
        annot.prendreOutil(cle)
        if let c = OutilPDF.de(cle).consigne, OutilPDF.aDire(cle) { annot.annonce = cle == "sel" && annot.surImage ? "Touchez une annotation" : c }
    }
    private func dessinOutil(_ symbole: String, _ on: Bool, _ encre: Color = Color.Contrat.ink) -> some View {
        Image(systemName: symbole).font(.system(size: 20, weight: .medium))
            .foregroundStyle(on ? Color.Contrat.onPrimary : encre)
            .frame(maxWidth: 44).frame(height: 44)
            .background(on ? Color.Contrat.act : .clear, in: .rect(cornerRadius: 16))
            .frame(maxWidth: .infinity, minHeight: hauteurPied).contentShape(.rect)
    }
    /// Le reste : ce qu'on prend ici rejoint la rangée.
    private var menuPlus: some View {
        Menu {
            Section {
                choix("gom"); choix("txt")
                Menu("Formes", systemImage: "square.on.circle") { ForEach(Annotation.formes, id: \.self) { choix($0) } }
                choix("mk")
                if !annot.surImage { choix("ul"); choix("st") }
            }
            Section {
                Button("Une photo", systemImage: "photo") { annot.demande = .photo }
                Menu("Tampon", systemImage: "seal") {
                    ForEach(Annotation.tampons + [Annotation.tamponDuJour(.now)], id: \.self) { t in Button(t) { annot.demande = .tampon(t) } }
                }
                if bib.signature == nil {
                    Button("Signature…", systemImage: "signature") { annot.demande = .nouvelleSignature }
                } else {
                    Button("Ma signature", systemImage: "signature") { annot.demande = .signature }
                    Button("Refaire ma signature…", systemImage: "arrow.counterclockwise") { annot.demande = .nouvelleSignature }
                }
            }
            Section {
                Button("Rétablir", systemImage: "arrow.uturn.forward") { annot.annuler(true) }
                    .disabled(!annot.peutRetablir).keyboardShortcut(touche("z", [.command, .shift]))
                if annot.peutLib {
                    Menu {
                        ChoixPortee(titre: "Ce que j’ajoute est", pourMoi: annot.portee == nil, equipe: annot.nomBibliotheque) { annot.choisirPortee(pourMoi: $0) }
                    } label: {
                        Label(annot.portee == nil ? "Pour moi" : "Pour l’équipe", systemImage: annot.portee == nil ? "person" : "person.2")
                    }
                }
                #if os(iOS)
                // Seul un iPad a un Apple Pencil : ailleurs, le doigt annote toujours.
                if UIDevice.current.userInterfaceIdiom == .pad { Toggle("Annoter au doigt", systemImage: "hand.draw", isOn: $annot.reglages.auDoigt) }
                #endif
            }
        } label: { dessinOutil("ellipsis", false) }
            .menuOrder(.fixed).buttonStyle(.plain).tint(Color.Contrat.ink)
            .accessibilityLabel("Plus d’outils")
    }
    private func choix(_ cle: String) -> some View {
        let d = OutilPDF.de(cle)
        return Button(d.nom, systemImage: d.symbole) { prendre(cle) }
    }

    // MARK: une annotation

    /// Celle qu'on vient de choisir. Seulement ce que `annDroit` permet (U12) ; celle d'un autre dit de
    /// qui elle est.
    @ViewBuilder private func rangee(_ x: Annotation) -> some View {
        let d = annot.droit(x)
        if couleurs, d.modifier {
            pastilles(x.c) { annot.recolorer(x.id, $0); couleurs = false }.frame(maxWidth: .infinity)
        } else {
            geste("Revenir aux outils", "chevron.left", Color.Contrat.ink2) { annot.quitterLeChoix() }
            if d.modifier {
                if x.t != "img" {
                    Button { couleurs = true } label: { pastille(x.c, 24).frame(width: 44, height: hauteurPied).contentShape(.rect) }
                        .buttonStyle(.appui()).accessibilityLabel("Couleur")
                        .accessibilityValue(Annotation.couleurs.first { $0.cle == x.c }?.nom ?? "")
                }
                if x.t == "txt" { corps(x.corps) { annot.changerCorps(x.id, $0) } }
                else if x.ps != nil || x.g != nil { epaisseur(x.w) { annot.changerEpaisseur(x.id, $0) } }
            } else {
                Text(OutilPDF.nom(x) + " de " + annot.qui(x)).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(2).padding(.leading, 8)
            }
            if x.t == "note" { geste("Ouvrir la note", "text.bubble") { annot.noteOuverte = x.id } }
            else if x.q != nil { mot("Note") { annot.noteACote(x) } }
            Spacer(minLength: 0)
            if d.supprimer {
                geste("Supprimer l’annotation", "trash", Color.Contrat.crit) { annot.supprimer(x.id) }.keyboardShortcut(touche(.delete, .command))
            }
            if d.modifier { menuAnnotation(x) }
        }
    }
    private func menuAnnotation(_ x: Annotation) -> some View {
        Menu {
            if x.t == "txt" {
                Button("Modifier le texte", systemImage: "pencil") { annot.aEcrire = (x.p, CGPoint(x: x.r?[0] ?? 0, y: x.r?[3] ?? 0), x) }
            }
            Button("Dupliquer", systemImage: "plus.square.on.square") { annot.dupliquer(x.id, page: annot.boiteDePage(x)) }.keyboardShortcut(touche("d", .command))
            if annot.peutLib {
                ChoixPortee(titre: "Cette annotation est", pourMoi: x.s == nil, equipe: annot.nomBibliotheque) { moi in
                    let n = annot.reponsesDetachees(x.id)
                    if n > 0 { portee = (x.id, moi, n) } else { annot.changerPortee(x.id, pourMoi: moi) }
                }
            }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 18, weight: .medium)).foregroundStyle(Color.Contrat.ink)
                .frame(width: 44, height: hauteurPied).contentShape(.rect)
        }
        .menuOrder(.fixed).buttonStyle(.plain).tint(Color.Contrat.ink)
        .accessibilityLabel("Plus, annotation")
    }

    // MARK: les pièces

    private func touche(_ k: KeyEquivalent, _ m: EventModifiers) -> KeyboardShortcut? { aCote ? nil : KeyboardShortcut(k, modifiers: m) }

    private func mot(_ nom: String, _ encre: Color = Color.Contrat.ink, _ agir: @escaping () -> Void) -> some View {
        Button(action: agir) {
            Text(nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(encre).lineLimit(1).minimumScaleFactor(0.8)
                .padding(.horizontal, 8).frame(minWidth: 44, minHeight: 46).contentShape(.rect)
        }
        .buttonStyle(.appui())
    }
    private func geste(_ nom: String, _ symbole: String, _ encre: Color = Color.Contrat.ink, _ agir: @escaping () -> Void) -> some View {
        Button(action: agir) {
            Image(systemName: symbole).font(.system(size: 18, weight: .medium)).foregroundStyle(encre)
                .frame(width: 44, height: hauteurPied).contentShape(.rect)
        }
        .buttonStyle(.appui()).accessibilityLabel(nom)
    }
    private func pastilles(_ c: String, _ choisir: @escaping (String) -> Void) -> some View {
        HStack(spacing: 0) {
            ForEach(Annotation.couleurs, id: \.cle) { e in
                let on = e.cle == c
                Button { choisir(e.cle) } label: {
                    pastille(e.cle, 22).padding(4)
                        .overlay(Circle().strokeBorder(on ? Color.Contrat.act : .clear, lineWidth: 2.5))
                        .frame(maxWidth: .infinity, minHeight: 46).contentShape(.rect)
                }
                .buttonStyle(.appui()).accessibilityLabel(e.nom).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .frame(maxWidth: 320)
    }
    private func pastille(_ c: String, _ d: CGFloat) -> some View {
        Circle().fill(Color(cgColor: DessinAnnotation.couleur(c))).frame(width: d, height: d)
            .overlay(Circle().strokeBorder(Color.Contrat.ink3.opacity(0.6), lineWidth: 1))
    }
    /// Trois épaisseurs, un seul bouton : chaque toucher passe à la suivante.
    private func epaisseur(_ w: Int, _ choisir: @escaping (Int) -> Void) -> some View {
        Button { choisir((w + 1) % 3) } label: {
            Capsule().fill(Color.Contrat.ink).frame(width: 24, height: [2, 4, 8][min(max(w, 0), 2)])
                .frame(width: 44, height: 46).contentShape(.rect)
        }
        .buttonStyle(.appui()).accessibilityLabel("Épaisseur").accessibilityValue(["fine", "moyenne", "forte"][min(max(w, 0), 2)])
    }
    private func corps(_ pt: Int, _ choisir: @escaping (Int) -> Void) -> some View {
        let C = Annotation.corps, i = C.lastIndex { $0 <= pt } ?? 0
        return HStack(spacing: 0) {
            pas("A−", "Texte plus petit", i > 0) { choisir(C[max(0, i - 1)]) }
            Text("\(pt)").font(.ui(Mesure.tBody, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2).frame(minWidth: 24)
                .accessibilityLabel("Taille \(pt) points")
            pas("A+", "Texte plus grand", i < C.count - 1) { choisir(C[min(C.count - 1, i + 1)]) }
        }
    }
    private func pas(_ s: String, _ nom: String, _ actif: Bool, _ agir: @escaping () -> Void) -> some View {
        Button(action: agir) {
            Text(s).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(actif ? Color.Contrat.ink : Color.Contrat.ink3)
                .frame(width: 40, height: 46).contentShape(.rect)
        }
        .buttonStyle(.appui()).disabled(!actif).accessibilityLabel(nom)
    }
}

/// Le nom, le dessin et la consigne de chaque outil ; la clé est celle de la nature qu'il pose.
@MainActor enum OutilPDF {
    static func de(_ cle: String) -> (nom: String, symbole: String, consigne: String?) {
        switch cle {
        case "sel": ("Choisir", "cursorarrow", "Touchez un paragraphe, ou une annotation")
        case "hl": ("Surligner", "highlighter", nil)
        case "ul": ("Souligner", "underline", nil)
        case "st": ("Barrer", "strikethrough", nil)
        case "pen": ("Stylo", "pencil.tip", nil)
        case "mk": ("Marqueur", "paintbrush.pointed", nil)
        case "note": ("Note", "text.bubble", "Touchez la page, là où la note doit aller")
        case "txt": ("Texte", "textformat", "Touchez la page, là où le texte doit aller")
        case "gom": ("Gomme", "eraser", "Passez sur un trait pour l’enlever en entier")
        default: (Annotation.nomForme[cle] ?? cle, ["rect": "rectangle", "ell": "oval", "line": "line.diagonal", "arr": "arrow.up.right"][cle] ?? "rectangle", nil)
        }
    }
    /// Une consigne se dit une fois par lancement.
    private static var dites: Set<String> = []
    static func aDire(_ cle: String) -> Bool { dites.insert(cle).inserted }

    static func nom(_ x: Annotation) -> String {
        let m = Annotation.mot[x.t] ?? "annotation"
        return x.sg == true ? "Signature" : m.prefix(1).uppercased() + m.dropFirst()
    }
}

/// Une rangée qui vient d'arriver sous le doigt ne l'écoute pas tout de suite : le toucher visait la précédente.
private struct SourdAuDebut<Cle: Equatable>: ViewModifier {
    let cle: Cle
    @State private var sourd = true
    func body(content: Content) -> some View {
        content
            .overlay { if sourd { Color.clear.contentShape(.rect).onTapGesture {}.accessibilityHidden(true) } }
            .task(id: cle) {
                sourd = true
                try? await Task.sleep(for: .milliseconds(600))
                if !Task.isCancelled { sourd = false }
            }
    }
}
private extension View {
    /// Ce qui s'ouvre au-dessus de la rangée : un fond plein, la page ne se lit pas au travers.
    func bandeau() -> some View {
        background(Color.Contrat.work, in: .rect(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Color.Contrat.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
            .padding(.horizontal, 12)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// Ce que le document vient de faire, en une ligne qui s'efface, au-dessus de la rangée : en haut, elle cachait le titre.
struct AnnonceAnnotation: View {
    let annot: AnnotateurPDF
    var body: some View {
        if let a = annot.annonce {
            Text(a).font(.ui(Mesure.tBody, .medium)).multilineTextAlignment(.center)
                .foregroundStyle(Color.Contrat.ink).padding(.horizontal, 18).padding(.vertical, 10).bandeau()
                .transition(.opacity).allowsHitTesting(false)
                .task(id: a) {
                    AccessibilityNotification.Announcement(a).post()
                    try? await Task.sleep(for: .seconds(3)); if annot.annonce == a { annot.annonce = nil }
                }
        }
    }
}

/// Ce que les outils ouvrent : une note, un texte, une photo, la signature. Les mêmes dans le lecteur et à côté d'un protocole.
struct SaisiesAnnotation: ViewModifier {
    @Bindable var annot: AnnotateurPDF
    let lien: LienPDF
    var lecture = false
    /// Une autre feuille est ouverte : la note attend qu'elle se ferme.
    var occupe = false
    @Environment(Bibliotheque.self) private var bib
    @State private var signature = false
    @State private var photos = false
    @State private var photo: PhotosPickerItem?

    func body(content: Content) -> some View {
        content
            .onChange(of: annot.demande) { _, d in
                guard let d else { return }
                annot.demande = nil
                switch d {
                case .photo: photos = true
                case .tampon(let t): poser(.tampon(t))
                case .signature: if let s = bib.signature { poser(.signature(s)) } else { signature = true }
                case .nouvelleSignature: signature = true
                }
            }
            // Par l'élément, et le brouillon vidé à la fermeture réelle (essai iPhone : vidé par `onDisappear`
            // dès l'ouverture, la note neuve s'ouvrait en « Répondre… »).
            .sheet(item: Binding(get: { occupe ? nil : annot.noteOuverte.map(IdNote.init) }, set: { if $0 == nil { annot.fermerNote() } }),
                   onDismiss: { annot.fermerNote() }) { n in
                FeuilleNote(annot: annot, id: n.id, lecture: lecture).modifier(AvecLeTemps())
            }
            .sheet(isPresented: Binding(get: { annot.aEcrire != nil }, set: { if !$0 { annot.aEcrire = nil } })) {
                if let e = annot.aEcrire { FeuilleTexteAnnotation(annot: annot, page: e.page, point: e.point, ancienne: e.ancienne) }
            }
            .sheet(isPresented: $signature) { FeuilleSignature { s in bib.signature = s; poser(.signature(s)) } }
            .photosPicker(isPresented: $photos, selection: $photo, matching: .images)
            .onChange(of: photo) { _, item in
                guard let item else { return }
                Task {
                    if let d = try? await item.loadTransferable(type: Data.self), let im = ImageAnnotation.reduite(d) { poser(.image(im)) }
                    else { annot.annonce = "△ Image illisible ou trop lourde." }
                    photo = nil
                }
            }
    }
    private func poser(_ a: AnnotateurPDF.Ajout) {
        guard let c = lien.centre(), let b = annot.pdf?.page(at: c.page)?.bounds(for: .cropBox) else { return }
        annot.poser(a, page: c.page, centre: c.point, boite: b)
        Retour.jouer(.selection)
    }
}

/// « Pour l'équipe » ou « Pour moi » (`annScMenu`) : les deux mêmes rangées, pour ce qu'on pose et pour ce qui est posé.
struct ChoixPortee: View {
    let titre: String
    let pourMoi: Bool
    let equipe: String
    let choisir: (Bool) -> Void
    var body: some View {
        Section(titre) {
            Toggle(isOn: Binding(get: { !pourMoi }, set: { _ in if pourMoi { choisir(false) } })) {
                Label { Text("Pour l’équipe"); Text(equipe) } icon: { Image(systemName: "person.2") }
            }
            Toggle(isOn: Binding(get: { pourMoi }, set: { _ in if !pourMoi { choisir(true) } })) { Label("Pour moi", systemImage: "person") }
        }
    }
}

// MARK: - La liste

/// La liste des annotations (A1498) : Toutes · Les miennes · Équipe, dans l'ordre du document ; une rangée y mène.
struct ListeAnnotations: View {
    let annot: AnnotateurPDF
    let nombreDePages: Int
    let ouvrir: (EtatAnnotations.Rangee) -> Void
    /// La boîte de la page d'une annotation : l'étendue de chaque rangée se dit aux essais en part de la largeur de sa page.
    let pageDe: (Annotation) -> CGRect?
    @Environment(\.dismiss) private var fermer
    @State private var filtre: EtatAnnotations.Filtre = .tout

    var body: some View {
        NavigationStack {
            let L = annot.liste(filtre)
            ScrollView {
                VStack(spacing: Mesure.gapGroupe) {
                    if annot.liste(.lib).isEmpty == false {
                        Picker("Montrer", selection: $filtre) {
                            Text("Toutes").tag(EtatAnnotations.Filtre.tout)
                            Text("Les miennes").tag(EtatAnnotations.Filtre.moi)
                            Text("Équipe").tag(EtatAnnotations.Filtre.lib)
                        }
                        .pickerStyle(.segmented).labelsHidden()
                    }
                    if L.isEmpty {
                        Text("Aucune annotation ici.").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.vertical, 24)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(L, id: \.x.id) { r in
                                rangee(r)
                                if r.x.id != L.last?.x.id { FiletRangee(retrait: Mesure.cardPad + 26) }
                            }
                        }
                        .carte()
                    }
                    if annot.ailleurs > 0 {
                        Text("△ \(annot.ailleurs) annotation\(annot.ailleurs > 1 ? "s ont été posées" : " a été posée") sur une autre version de ce fichier : gardée\(annot.ailleurs > 1 ? "s" : ""), pas montrée\(annot.ailleurs > 1 ? "s" : "").")
                            .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Mesure.cardPad)
                    }
                }
                .padding(16)
            }
            .background(Color.Contrat.amb)
            .navigationTitle("Annotations")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 480)
        #endif
    }

    private func rangee(_ r: EtatAnnotations.Rangee) -> some View {
        let mot = Annotation.mot[r.x.t] ?? "annotation"
        let texte = r.x.qt ?? r.x.tx
        return Button { ouvrir(r); fermer() } label: {
            HStack(spacing: 12) {
                Circle().fill(r.x.t == "img" ? Color.Contrat.ink3 : Color(cgColor: DessinAnnotation.couleur(r.x.c))).frame(width: 14, height: 14)
                    .overlay(Circle().strokeBorder(Color.Contrat.ink3.opacity(0.6), lineWidth: 1))
                VStack(alignment: .leading, spacing: 3) {
                    Text(texte ?? OutilPDF.nom(r.x)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        .lineLimit(3).multilineTextAlignment(.leading)
                    Text(sous(r, texte == nil ? nil : mot)).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
            }
            .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12).frame(minHeight: Mesure.rowH)
            .contentShape(.rect)
        }
        .buttonStyle(.appui(0.98))
        .accessibilityElement(children: .combine)
        .accessibilityValue(TemoinsEssai.actif ? etendue(r.x) : "")
    }
    /// « Surlignage de C. Martin, pour l'équipe, page 1, 1 réponse ».
    private func sous(_ r: EtatAnnotations.Rangee, _ mot: String?) -> String {
        var o = [r.x.s == nil ? "Pour vous seul" : "De \(annot.qui(r.x)), pour l’équipe"]
        if let mot { o.insert(mot.prefix(1).uppercased() + mot.dropFirst(), at: 0); o[1] = o[1].prefix(1).lowercased() + o[1].dropFirst() }
        if nombreDePages > 1 { o.append("page \(r.p + 1)") }
        if r.n > 0 { o.append("\(r.n) réponse\(r.n > 1 ? "s" : "")") }
        return o.joined(separator: ", ")
    }
    /// « étendue 42 % » : la largeur de l'annotation sur celle de sa page (ce que mesure l'essai d'un trait).
    private func etendue(_ x: Annotation) -> String {
        guard let r = pageDe(x), r.width > 0 else { return "" }
        let b = Annotations.boiteNue(x)
        guard b[2].isFinite, b[0].isFinite else { return "" }
        return "étendue \(Int((100 * (b[2] - b[0]) / Double(r.width)).rounded())) %"
    }
}

// MARK: - Une note et son fil

/// Une note et son fil (A1497) : la note, ses réponses, « Répondre… ». Une réponse commencée est gardée tant que le document
/// reste ouvert ; une note vide n'est pas posée. En session, elle se lit seulement.
struct FeuilleNote: View {
    let annot: AnnotateurPDF
    let id: String
    let lecture: Bool
    /// Figée à l'ouverture : une note neuve le reste jusqu'à ce que la feuille se ferme.
    @State private var neuve: Bool
    init(annot: AnnotateurPDF, id: String, lecture: Bool = false) {
        self.annot = annot; self.id = id; self.lecture = lecture
        _neuve = State(initialValue: annot.brouillonNote?.id == id)
    }
    @Environment(\.dismiss) private var fermer
    @State private var saisie = ""
    @State private var modif: String?
    @State private var texteModif = ""
    @State private var quitter = false
    @FocusState private var auClavier: Bool

    private var vide: Bool { saisie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(annot.note(id)?.s == nil ? "Pour vous seul." : lecture ? "Pour l’équipe." : "Pour l’équipe : chacun peut répondre.")
                        .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                    if !neuve {
                        ForEach(annot.fil(id), id: \.id) { message($0) }
                    }
                    if !lecture {
                        TextField(neuve ? "Écrire la note…" : "Répondre…", text: $saisie, axis: .vertical)
                            .lineLimit(3...8).focused($auClavier).champPWA()
                        LongueurMax(texte: saisie, max: 2000)
                        Button {
                            annot.ecrireNote(id, texte: saisie); saisie = ""; annot.garderEbauche(id, nil)
                            Retour.jouer(.succes)
                            if neuve { fermer() }
                        } label: { Text(neuve ? "Poser la note" : "Répondre").frame(maxWidth: .infinity) }
                            .buttonStyle(.pwaPlein).disabled(vide)
                    }
                }
                .padding(16)
            }
            .background(Color.Contrat.amb)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(neuve ? "Nouvelle note" : "Note")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer", systemImage: "xmark") { if neuve && !vide { quitter = true } else { fermer() } }
                }
            }
            // U11 : une réponse commencée reste pour ce fil ; une note neuve n'existe pas encore, on demande.
            .interactiveDismissDisabled(neuve && !vide)
            .onAppear {
                if neuve { auClavier = true } else if saisie.isEmpty { saisie = annot.ebauche(id) ?? "" }
            }
            .onChange(of: saisie) { _, v in if !neuve { annot.garderEbauche(id, v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : v) } }
            // Un message qu'on modifiait est gardé aussi : rouvrir « Modifier » le retrouve.
            .onChange(of: texteModif) { _, v in if let m = modif { annot.garderEbauche("m:" + m, v == annot.note(m)?.tx ? nil : v) } }
            .alert("Poser cette note ?", isPresented: $quitter) {
                Button("Poser la note") { annot.ecrireNote(id, texte: saisie); fermer() }
                Button("Ne pas la poser", role: .destructive) { fermer() }
                Button("Continuer d’écrire", role: .cancel) {}
            }
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 420)
        #endif
    }

    private func message(_ m: Annotation) -> some View {
        let d = annot.droit(m), qui = annot.qui(m)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(qui.prefix(1).uppercased() + qui.dropFirst()).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(Date(timeIntervalSince1970: m.at / 1000).formatted(date: .abbreviated, time: .shortened))
                    .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                Spacer(minLength: 0)
                if !lecture, d.modifier || d.supprimer, modif != m.id {
                    Menu {
                        if d.modifier { Button("Modifier", systemImage: "pencil") { texteModif = annot.ebauche("m:" + m.id) ?? m.tx ?? ""; modif = m.id } }
                        if d.supprimer {
                            Button(m.t == "note" ? "Supprimer la note" : "Supprimer la réponse", systemImage: "trash", role: .destructive) {
                                annot.supprimer(m.id); if m.t == "note" { fermer() }
                            }.tint(Color.Contrat.crit)
                        }
                    } label: {
                        Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                            .frame(width: 44, height: 44).contentShape(.rect)
                    }
                    .buttonStyle(.plain).padding(.vertical, -10).padding(.trailing, -12)
                    .accessibilityLabel(m.t == "note" ? "Plus, note" : "Plus, réponse")
                }
            }
            if modif == m.id {
                TextField("Message", text: $texteModif, axis: .vertical).lineLimit(2...8).champPWA()
                LongueurMax(texte: texteModif, max: 2000)
                HStack(spacing: 10) {
                    Button("Annuler") { modif = nil; annot.garderEbauche("m:" + m.id, nil) }.buttonStyle(.pwaContour).controlSize(.small)
                    Button("Enregistrer") { annot.modifierTexte(m.id, texteModif); modif = nil; annot.garderEbauche("m:" + m.id, nil) }
                        .buttonStyle(.pwaPlein).controlSize(.small)
                }
            } else {
                Text(m.tx ?? "").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Mesure.cardPad)
        .carte()
        .padding(.leading, m.t == "rep" ? 20 : 0)
    }
}

// MARK: - Le texte sur la page

/// Le texte posé sur la page (outil « Écrire ») : écrit, modifié ; vidé, il est retiré.
struct FeuilleTexteAnnotation: View {
    let annot: AnnotateurPDF
    let page: Int
    let point: CGPoint
    let ancienne: Annotation?
    @Environment(\.dismiss) private var fermer
    @State private var texte = ""
    @FocusState private var auClavier: Bool
    private var vide: Bool { texte.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                TextField("Texte", text: $texte, axis: .vertical).lineLimit(3...12).focused($auClavier).champPWA().padding(16)
                LongueurMax(texte: texte, max: 2000).padding(.horizontal, 16)
            }
            .background(Color.Contrat.amb)
            .navigationTitle(ancienne == nil ? "Écrire sur la page" : "Modifier le texte")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler", systemImage: "xmark") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(ancienne == nil ? "Poser" : "Enregistrer") { annot.ecrire(texte, page: page, point: point, ancienne: ancienne); fermer() }
                        .disabled(ancienne == nil && vide)
                }
            }
            .interactiveDismissDisabled(!vide && texte != ancienne?.tx)
            .onAppear { texte = ancienne?.tx ?? ""; auClavier = true }
        }
        .presentationDetents([.height(280), .large])
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 240)
        #endif
    }
}

// MARK: - La signature

/// Tracée une fois au doigt, gardée sur cet appareil seulement, posée ensuite d'un toucher (A1499).
struct FeuilleSignature: View {
    let garder: (SignatureTracee) -> Void
    @Environment(\.dismiss) private var fermer
    @State private var traits: [[CGPoint]] = []
    @State private var enCours: [CGPoint] = []
    private static let taille = CGSize(width: 320, height: 150)

    private var signature: SignatureTracee? {
        guard traits.reduce(0, { $0 + $1.count }) > 2 else { return nil }
        return SignatureTracee(ps: traits.map { l in l.flatMap { [Double($0.x), Double($0.y)] } }, w: Self.taille.width, h: Self.taille.height)?.rognee
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Canvas { c, t in
                    var ligne = Path()
                    ligne.move(to: CGPoint(x: 20, y: t.height * 0.78)); ligne.addLine(to: CGPoint(x: t.width - 20, y: t.height * 0.78))
                    c.stroke(ligne, with: .color(Color(white: 0.8)), lineWidth: 1)
                    for l in traits + [enCours] where !l.isEmpty {
                        var p = Path(); p.addLines(l.count == 1 ? [l[0], CGPoint(x: l[0].x + 0.5, y: l[0].y)] : l)
                        c.stroke(p, with: .color(Color(white: 0.13)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    }
                }
                .frame(width: Self.taille.width, height: Self.taille.height)
                .background(.white, in: .rect(cornerRadius: Mesure.cardR))
                .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.fieldBd, lineWidth: 1))
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { enCours.append(CGPoint(x: min(max($0.location.x, 0), Self.taille.width), y: min(max($0.location.y, 0), Self.taille.height))) }
                    .onEnded { _ in if traits.count < 60 { traits.append(Array(enCours.prefix(2900))) }; enCours = [] })
                .accessibilityLabel("Cadre de signature").accessibilityAddTraits(.allowsDirectInteraction)
                Text("Tracée une fois, gardée sur cet appareil seulement.").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                VStack(spacing: 10) {
                    Button { if let s = signature { garder(s); fermer() } } label: { Text("Poser sur la page").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaPlein).disabled(signature == nil)
                    Button { traits = [] } label: { Text("Recommencer").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaContour).disabled(traits.isEmpty)
                }
                .frame(maxWidth: 420)
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.Contrat.amb)
            .navigationTitle("Ma signature")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        // Un trait vers le bas ne tire jamais la feuille (A1511).
        .interactiveDismissDisabled()
        .presentationDetents([.height(440)])
        #if os(macOS)
        .frame(width: 440, height: 440)
        #endif
    }
}
