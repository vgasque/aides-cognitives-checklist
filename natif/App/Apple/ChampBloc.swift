import SwiftUI
import AidesModele
import AidesBibliotheque
#if canImport(UIKit)
import UIKit
private typealias PoliceTexte = UIFont
private typealias CouleurTexte = UIColor
#else
import AppKit
private typealias PoliceTexte = NSFont
private typealias CouleurTexte = NSColor
#endif

// LE CHAMP D'UN BLOC OUVERT (A2044) — le texte se lit et s'écrit au même dessin que la lecture : gras, liens et puces
// sont montrés, leurs marqueurs Markdown réduits à rien. Quand le curseur est dedans, ils paraissent en gris : on voit ce
// qu'on corrige. Un même champ sert tous les blocs, l'un après l'autre : le clavier ne se ferme pas entre deux.

/// Le texte du champ, dessiné.
@MainActor
private struct DessinChamp {
    let genre: MD.Genre
    let images: [ImageJointe]
    let taille: DynamicTypeSize

    private func police(_ t: CGFloat, _ g: PoliceTexte.Weight) -> PoliceTexte {
        .systemFont(ofSize: Mesureur.echelle(t, taille: taille), weight: g)
    }
    private func italique(_ f: PoliceTexte) -> PoliceTexte {
        #if canImport(UIKit)
        guard let d = f.fontDescriptor.withSymbolicTraits(f.fontDescriptor.symbolicTraits.union(.traitItalic)) else { return f }
        return UIFont(descriptor: d, size: f.pointSize)
        #else
        return NSFontManager.shared.convert(f, toHaveTrait: .italicFontMask)
        #endif
    }
    private var corps: CGFloat { genre == .h1 ? 24 : genre == .h2 ? Mesure.tStep : Mesure.tItem }
    private var graisse: PoliceTexte.Weight { genre == .h1 ? .bold : genre.titre ? .semibold : .regular }
    private var encre: CouleurTexte { CouleurTexte(Color.Contrat.ink) }

    var base: [NSAttributedString.Key: Any] {
        let p = NSMutableParagraphStyle(); p.lineSpacing = genre.titre ? 0 : genre.liste ? 3 : 5
        let f = genre == .code ? PoliceTexte.monospacedSystemFont(ofSize: Mesureur.echelle(Mesure.tBody, taille: taille), weight: .regular) : police(corps, graisse)
        return [.font: f, .foregroundColor: encre, .paragraphStyle: p]
    }

    func peindre(_ s: NSTextStorage, sel: NSRange) {
        let v = s.string, tout = NSRange(location: 0, length: s.length)
        s.beginEditing()
        s.setAttributes(base, range: tout)
        if genre != .code {
            let marques = MD.marques(v, liste: genre.liste)
            if genre.liste { lignes(s, marques) }
            for m in marques { marque(s, m, sel: sel) }
        }
        s.endEditing()
    }

    private func cache(_ s: NSTextStorage, _ de: Int, _ n: Int) {
        guard n > 0 else { return }
        s.addAttributes([.font: PoliceTexte.systemFont(ofSize: 0.1), .foregroundColor: CouleurTexte.clear], range: NSRange(location: de, length: n))
    }

    /// Les retraits d'une liste : la puce pend dans la marge, la suite s'aligne sur le texte.
    private func lignes(_ s: NSTextStorage, _ marques: [MD.Marque]) {
        let v = s.string as NSString
        var o = 0, retrait: CGFloat = 22
        let gras = police(corps, .bold)
        while o <= v.length {
            var fin = v.range(of: "\n", range: NSRange(location: o, length: v.length - o)).location
            if fin == NSNotFound { fin = v.length }
            let l = v.substring(with: NSRange(location: o, length: fin - o)) as NSString
            var esp = 0; while esp < l.length, l.character(at: esp) == 32 { esp += 1 }
            let p = NSMutableParagraphStyle(); p.lineSpacing = 3; p.paragraphSpacing = 7
            if let m = marques.first(where: { $0.style == .puce && $0.de >= o && $0.a <= fin }) {
                let tache = marques.contains { $0.style == .tache && $0.de == m.a }
                let marge = CGFloat(esp / 4) * 22
                let mot = v.substring(with: NSRange(location: m.de, length: m.a - m.de)) as NSString
                let large = mot.size(withAttributes: [.font: gras]).width
                let voulu: CGFloat = tache ? 0 : max(22, large)
                p.firstLineHeadIndent = marge
                p.headIndent = marge + (tache ? 30 : voulu)
                retrait = p.headIndent
                if tache { cache(s, m.de, m.a - m.de) }
                else {
                    s.addAttributes([.font: gras, .foregroundColor: CouleurTexte(Color.Contrat.ink3)], range: NSRange(location: m.de, length: m.a - m.de))
                    s.addAttribute(.kern, value: voulu - large, range: NSRange(location: m.a - 1, length: 1))
                }
            } else {
                p.firstLineHeadIndent = retrait; p.headIndent = retrait
            }
            cache(s, o, esp)
            s.addAttribute(.paragraphStyle, value: p, range: NSRange(location: o, length: min(fin + 1, v.length) - o))
            o = fin + 1
        }
    }

    private func marque(_ s: NSTextStorage, _ m: MD.Marque, sel: NSRange) {
        let r = NSRange(location: m.de, length: m.a - m.de)
        let dedans = sel.location <= m.a && NSMaxRange(sel) >= m.de
        let cœur = NSRange(location: m.de + m.ouvre, length: max(0, r.length - m.ouvre - m.ferme))
        func polices(_ f: (PoliceTexte) -> PoliceTexte) {
            s.enumerateAttribute(.font, in: cœur) { x, q, _ in if let x = x as? PoliceTexte { s.addAttribute(.font, value: f(x), range: q) } }
        }
        switch m.style {
        case .puce: return
        case .tache:
            let fait = m.cible == "✓"
            s.addAttributes([.font: police(20, .semibold), .foregroundColor: CouleurTexte(fait ? Color.Contrat.ok : Color.Contrat.ctlLine)],
                            range: NSRange(location: m.de + 1, length: 1))
            cache(s, m.de, 1); cache(s, m.de + 2, 1)
            s.addAttribute(.kern, value: 6, range: NSRange(location: m.de + 1, length: 1))
            return
        case .media:
            cache(s, m.de + 1, m.ferme)
            let pj = NSTextAttachment()
            if let im = images.first(where: { $0.id == m.cible }), let d = ImagesDecodees.image(im.donnees, cote: 480) {
                let l: CGFloat = 120, h = im.l > 0 && im.h > 0 ? min(160, l * CGFloat(im.h) / CGFloat(im.l)) : 80
                pj.image = d; pj.bounds = CGRect(x: 0, y: 0, width: l, height: h)
            } else {
                #if canImport(UIKit)
                pj.image = UIImage(systemName: "photo")
                #else
                pj.image = NSImage(systemSymbolName: "photo", accessibilityDescription: "Média")
                #endif
                pj.bounds = CGRect(x: 0, y: -4, width: 28, height: 22)
            }
            s.addAttribute(.attachment, value: pj, range: NSRange(location: m.de, length: 1))
            return
        case .gras: polices { .systemFont(ofSize: $0.pointSize, weight: .bold) }
        case .italique: polices(italique)
        case .barre: s.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: cœur)
        case .surligne: s.addAttribute(.backgroundColor, value: CouleurTexte(Color.Contrat.line), range: cœur)
        case .code:
            polices { .monospacedSystemFont(ofSize: $0.pointSize * 0.92, weight: .medium) }
            s.addAttribute(.backgroundColor, value: CouleurTexte(Color.Contrat.amb2), range: cœur)
        case .lien:
            s.addAttributes([.foregroundColor: CouleurTexte(Color.Contrat.act), .underlineStyle: NSUnderlineStyle.single.rawValue], range: cœur)
        }
        let tete = NSRange(location: m.de, length: m.ouvre), fin = NSRange(location: m.a - m.ferme, length: m.ferme)
        for q in [tete, fin] where q.length > 0 {
            if dedans {
                s.addAttributes([.foregroundColor: CouleurTexte(Color.Contrat.ink3), .font: police(corps, .regular)], range: q)
                s.removeAttribute(.backgroundColor, range: q)
            } else { cache(s, q.location, q.length) }
        }
    }

    /// Le curseur ne se pose ni avant une puce, ni dans l'adresse d'une vignette. `avant` : d'où il vient.
    static func recaler(_ v: NSString, _ p: Int, avant: Int) -> Int {
        let p = min(p, v.length)
        var ls = p; while ls > 0, v.character(at: ls - 1) != 10 { ls -= 1 }
        var fin = p; while fin < v.length, v.character(at: fin) != 10 { fin += 1 }
        let l = v.substring(with: NSRange(location: ls, length: fin - ls))
        let ms = MD.marques(l, liste: true)
        var libre = 0
        if ms.contains(where: { $0.style == .media }) { libre = (l as NSString).length }
        else if let t = ms.first(where: { $0.style == .tache }) { libre = t.a }
        else if let q = ms.first(where: { $0.style == .puce }) { libre = q.a }
        guard p < ls + libre else { return p }
        return avant == ls + libre && p == avant - 1 ? (ls > 0 ? ls - 1 : ls + libre) : ls + libre
    }
}

/// Ce que le champ rend à la séance, commun à l'iPhone et au Mac.
@MainActor final class MeneurChamp: NSObject {
    var seance: SeanceBlocs
    var ajouter: () -> Void = {}
    fileprivate var dessin: DessinChamp?
    var ecriture = -1, clavier = 0
    var occupe = false
    var dernier = 0

    init(_ s: SeanceBlocs) { seance = s }
}

struct ChampBloc {
    let seance: SeanceBlocs
    let genre: MD.Genre
    let ecriture: Int
    let clavier: Int
    let images: [ImageJointe]
    let taille: DynamicTypeSize
    /// « / » dans un bloc vide ouvre le choix des types (A1267).
    let ajouter: () -> Void

    @MainActor func makeCoordinator() -> MeneurChamp { MeneurChamp(seance) }
    @MainActor fileprivate var dessin: DessinChamp { DessinChamp(genre: genre, images: images, taille: taille) }
}

#if canImport(UIKit)
extension ChampBloc: UIViewRepresentable {
    func makeUIView(context: Context) -> ZoneBloc {
        let v = ZoneBloc()
        v.isScrollEnabled = false
        v.backgroundColor = .clear
        v.textContainerInset = .zero
        v.textContainer.lineFragmentPadding = 0
        v.adjustsFontForContentSizeCategory = false
        // Le Markdown se tape : ni guillemets ni tirets « intelligents », qui casseraient « --- » et les adresses.
        v.smartDashesType = .no; v.smartQuotesType = .no; v.smartInsertDeleteType = .no
        v.tintColor = UIColor(Color.Contrat.act)
        v.accessibilityLabel = "Texte du bloc"
        v.accessibilityIdentifier = "bloc-ouvert"
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        v.delegate = context.coordinator
        v.meneur = context.coordinator
        return v
    }

    func updateUIView(_ v: ZoneBloc, context: Context) {
        let m = context.coordinator
        m.seance = seance; m.ajouter = ajouter
        let change = m.dessin.map { $0.genre != genre || $0.taille != taille || $0.images.count != images.count } ?? true
        m.dessin = dessin
        if m.ecriture != ecriture, let o = seance.ouvert {
            m.ecriture = ecriture
            m.poser(v, o)
        } else if change { m.repeindre(v) }
        if m.clavier != clavier {
            m.clavier = clavier
            let veut = seance.veutClavier
            // Hors de la mise à jour : prendre le clavier relance une mise en page.
            Task { @MainActor in
                if veut, !v.isFirstResponder, v.window != nil { v.becomeFirstResponder() }
                else if !veut, v.isFirstResponder { v.resignFirstResponder() }
            }
        }
    }

    func sizeThatFits(_ p: ProposedViewSize, uiView v: ZoneBloc, context: Context) -> CGSize? {
        let l = p.width.map { $0.isFinite ? $0 : 320 } ?? 320
        return CGSize(width: l, height: ceil(v.sizeThatFits(CGSize(width: l, height: .greatestFiniteMagnitude)).height))
    }
}

/// Le champ : ses touches passent d'abord par la séance.
final class ZoneBloc: UITextView {
    weak var meneur: MeneurChamp?
    // ↶ est celui de l'éditeur (une écriture = un pas), pas celui du champ.
    override var undoManager: UndoManager? { nil }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil, meneur?.seance.veutClavier == true, !isFirstResponder { becomeFirstResponder() }
    }
    override func deleteBackward() {
        if markedTextRange == nil, selectedRange.length == 0, meneur?.seance.touche(.effacer) == true { return }
        super.deleteBackward()
    }
    private func ligneDuCurseur(premiere: Bool) -> Bool {
        guard let r = selectedTextRange else { return false }
        let c = caretRect(for: premiere ? r.start : r.end)
        let b = caretRect(for: premiere ? beginningOfDocument : endOfDocument)
        return abs(c.midY - b.midY) < max(4, c.height / 2)
    }
    override var keyCommands: [UIKeyCommand]? {
        var k: [(String, UIKeyModifierFlags)] = [("\t", UIKeyModifierFlags()), ("\t", .shift), ("\r", .shift), (UIKeyCommand.inputEscape, []),
                 (UIKeyCommand.inputUpArrow, .alternate), (UIKeyCommand.inputDownArrow, .alternate)]
        if ligneDuCurseur(premiere: true) { k.append((UIKeyCommand.inputUpArrow, [])) }
        if ligneDuCurseur(premiere: false) { k.append((UIKeyCommand.inputDownArrow, [])) }
        return k.map { i, m in
            let c = UIKeyCommand(input: i, modifierFlags: m, action: #selector(touche(_:)))
            c.wantsPriorityOverSystemBehavior = true
            return c
        }
    }
    @objc private func touche(_ c: UIKeyCommand) {
        guard let s = meneur?.seance else { return }
        switch (c.input, c.modifierFlags) {
        case ("\t", .shift): _ = s.touche(.tabArriere)
        case ("\t", _): _ = s.touche(.tab)
        case ("\r", _): _ = s.touche(.aLaLigne)
        case (UIKeyCommand.inputEscape, _): _ = s.touche(.echap)
        case (UIKeyCommand.inputUpArrow, .alternate): _ = s.touche(.monterLigne)
        case (UIKeyCommand.inputDownArrow, .alternate): _ = s.touche(.descendreLigne)
        case (UIKeyCommand.inputUpArrow, _): if !s.touche(.haut) { selectedRange = NSRange(location: 0, length: 0) }
        case (UIKeyCommand.inputDownArrow, _): if !s.touche(.bas) { selectedRange = NSRange(location: textStorage.length, length: 0) }
        default: break
        }
    }
}

extension MeneurChamp: UITextViewDelegate {
    func poser(_ v: ZoneBloc, _ o: SeanceBlocs.Ouvert) {
        occupe = true
        defer { occupe = false }
        if v.text != o.champ { v.text = o.champ }
        dessin?.peindre(v.textStorage, sel: NSRange(location: o.de, length: max(0, o.a - o.de)))
        v.typingAttributes = dessin?.base ?? [:]
        v.selectedRange = NSRange(location: min(o.de, v.textStorage.length), length: max(0, min(o.a, v.textStorage.length) - o.de))
        dernier = v.selectedRange.location
        v.invalidateIntrinsicContentSize()
        if let p = o.point {
            // Le curseur là où le doigt a touché : le bloc ouvert a le dessin du bloc fermé.
            Task { @MainActor [weak self, weak v] in
                guard let self, let v, v.window != nil else { return }
                v.layoutIfNeeded()
                if let x = v.closestPosition(to: v.convert(p, from: nil)) {
                    let k = DessinChamp.recaler(v.text as NSString, v.offset(from: v.beginningOfDocument, to: x), avant: -1)
                    v.selectedRange = NSRange(location: k, length: 0)
                    self.textViewDidChangeSelection(v)
                }
            }
        }
    }
    func repeindre(_ v: UITextView) {
        guard v.markedTextRange == nil else { return }
        let s = v.selectedRange
        occupe = true
        dessin?.peindre(v.textStorage, sel: s)
        v.typingAttributes = dessin?.base ?? [:]
        if v.selectedRange != s { v.selectedRange = s }
        occupe = false
    }
    func textView(_ v: UITextView, shouldChangeTextIn r: NSRange, replacementText t: String) -> Bool {
        guard v.markedTextRange == nil else { return true }
        if t == "\n" {
            seance.choisir(r.location, NSMaxRange(r))
            return !seance.touche(.entree)
        }
        if t == "/", (v.text ?? "").isEmpty, seance.genre == .p { ajouter(); return false }
        return true
    }
    func textViewDidChange(_ v: UITextView) {
        guard !occupe, v.markedTextRange == nil else { return }
        let s = v.selectedRange
        seance.frappe(v.text, de: s.location, a: NSMaxRange(s))
        // La séance a réécrit le champ (un « ## » tapé) : la mise à jour qui suit le pose.
        if seance.ouvert?.ecriture == ecriture { repeindre(v); v.invalidateIntrinsicContentSize() }
        dernier = s.location
    }
    func textViewDidChangeSelection(_ v: UITextView) {
        guard !occupe, v.markedTextRange == nil else { return }
        var s = v.selectedRange
        if s.length == 0, dessin?.genre.liste == true {
            let k = DessinChamp.recaler(v.text as NSString, s.location, avant: dernier)
            if k != s.location { s = NSRange(location: k, length: 0); occupe = true; v.selectedRange = s; occupe = false }
        }
        dernier = s.location
        seance.choisir(s.location, NSMaxRange(s))
        repeindre(v)
    }
}
#else
extension ChampBloc: NSViewRepresentable {
    func makeNSView(context: Context) -> ZoneBloc {
        let v = ZoneBloc(usingTextLayoutManager: false)
        v.isRichText = false
        v.drawsBackground = false
        v.textContainerInset = .zero
        v.textContainer?.lineFragmentPadding = 0
        v.textContainer?.widthTracksTextView = true
        v.isVerticallyResizable = true
        v.isAutomaticQuoteSubstitutionEnabled = false
        v.isAutomaticDashSubstitutionEnabled = false
        v.isAutomaticTextReplacementEnabled = false
        v.allowsUndo = false
        v.insertionPointColor = NSColor(Color.Contrat.act)
        v.setAccessibilityLabel("Texte du bloc")
        v.setAccessibilityIdentifier("bloc-ouvert")
        v.delegate = context.coordinator
        v.meneur = context.coordinator
        return v
    }

    func updateNSView(_ v: ZoneBloc, context: Context) {
        let m = context.coordinator
        m.seance = seance; m.ajouter = ajouter
        let change = m.dessin.map { $0.genre != genre || $0.images.count != images.count } ?? true
        m.dessin = dessin
        if m.ecriture != ecriture, let o = seance.ouvert {
            m.ecriture = ecriture
            m.poser(v, o)
        } else if change { m.repeindre(v) }
        if m.clavier != clavier {
            m.clavier = clavier
            let veut = seance.veutClavier
            Task { @MainActor in
                guard let f = v.window else { return }
                if veut { if f.firstResponder !== v { f.makeFirstResponder(v) } } else if f.firstResponder === v { f.makeFirstResponder(nil) }
            }
        }
    }

    func sizeThatFits(_ p: ProposedViewSize, nsView v: ZoneBloc, context: Context) -> CGSize? {
        let l = p.width.map { $0.isFinite ? $0 : 480 } ?? 480
        guard let c = v.textContainer, let g = v.layoutManager else { return nil }
        if c.size.width != l { c.size = CGSize(width: l, height: .greatestFiniteMagnitude) }
        g.ensureLayout(for: c)
        return CGSize(width: l, height: ceil(max(g.usedRect(for: c).height, g.extraLineFragmentRect.maxY, 20)))
    }
}

final class ZoneBloc: NSTextView {
    weak var meneur: MeneurChamp?
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window, meneur?.seance.veutClavier == true { window.makeFirstResponder(self) }
    }
}

extension MeneurChamp: NSTextViewDelegate {
    func poser(_ v: ZoneBloc, _ o: SeanceBlocs.Ouvert) {
        guard let s = v.textStorage else { return }
        occupe = true
        defer { occupe = false }
        if v.string != o.champ { v.string = o.champ }
        dessin?.peindre(s, sel: NSRange(location: o.de, length: max(0, o.a - o.de)))
        v.typingAttributes = dessin?.base ?? [:]
        v.setSelectedRange(NSRange(location: min(o.de, s.length), length: max(0, min(o.a, s.length) - o.de)))
        dernier = v.selectedRange().location
        v.invalidateIntrinsicContentSize()
        if let p = o.point {
            Task { @MainActor [weak self, weak v] in
                guard let self, let v, let f = v.window?.contentView else { return }
                // Le repère de SwiftUI part du haut de la fenêtre.
                let q = v.convert(f.isFlipped ? p : CGPoint(x: p.x, y: f.bounds.height - p.y), from: f)
                let k = DessinChamp.recaler(v.string as NSString, v.characterIndexForInsertion(at: q), avant: -1)
                v.setSelectedRange(NSRange(location: k, length: 0))
                self.selectionVue(v)
            }
        }
    }
    func repeindre(_ v: NSTextView) {
        guard !v.hasMarkedText(), let s = v.textStorage else { return }
        let r = v.selectedRange()
        occupe = true
        dessin?.peindre(s, sel: r)
        v.typingAttributes = dessin?.base ?? [:]
        if v.selectedRange() != r { v.setSelectedRange(r) }
        occupe = false
    }
    func textView(_ v: NSTextView, shouldChangeTextIn r: NSRange, replacementString t: String?) -> Bool {
        if t == "/", v.string.isEmpty, seance.genre == .p { ajouter(); return false }
        return true
    }
    func textDidChange(_ n: Notification) {
        guard !occupe, let v = n.object as? NSTextView, !v.hasMarkedText() else { return }
        let s = v.selectedRange()
        seance.frappe(v.string, de: s.location, a: NSMaxRange(s))
        if seance.ouvert?.ecriture == ecriture { repeindre(v); v.invalidateIntrinsicContentSize() }
        dernier = s.location
    }
    func textViewDidChangeSelection(_ n: Notification) {
        guard !occupe, let v = n.object as? NSTextView, !v.hasMarkedText() else { return }
        selectionVue(v)
    }
    private func selectionVue(_ v: NSTextView) {
        var s = v.selectedRange()
        if s.length == 0, dessin?.genre.liste == true {
            let k = DessinChamp.recaler(v.string as NSString, s.location, avant: dernier)
            if k != s.location { s = NSRange(location: k, length: 0); occupe = true; v.setSelectedRange(s); occupe = false }
        }
        dernier = s.location
        seance.choisir(s.location, NSMaxRange(s))
        repeindre(v)
    }
    private func surLeBord(_ v: NSTextView, haut: Bool) -> Bool {
        guard let g = v.layoutManager, g.numberOfGlyphs > 0 else { return true }
        let n = (v.string as NSString).length, p = v.selectedRange().location
        func ligne(_ c: Int) -> CGRect {
            c >= n && g.extraLineFragmentRect.height > 0 ? g.extraLineFragmentRect
                : g.lineFragmentRect(forGlyphAt: g.glyphIndexForCharacter(at: Swift.min(c, n - 1)), effectiveRange: nil)
        }
        return abs(ligne(p).midY - ligne(haut ? 0 : n).midY) < 2
    }
    func textView(_ v: NSTextView, doCommandBy c: Selector) -> Bool {
        guard !v.hasMarkedText() else { return false }
        switch c {
        case #selector(NSResponder.insertNewline(_:)):
            return seance.touche(NSApp.currentEvent?.modifierFlags.contains(.shift) == true ? .aLaLigne : .entree)
        case #selector(NSResponder.insertLineBreak(_:)), #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)): return seance.touche(.aLaLigne)
        case #selector(NSResponder.deleteBackward(_:)): return v.selectedRange().length == 0 && seance.touche(.effacer)
        case #selector(NSResponder.insertTab(_:)): return seance.touche(.tab)
        case #selector(NSResponder.insertBacktab(_:)): return seance.touche(.tabArriere)
        case #selector(NSResponder.cancelOperation(_:)): return seance.touche(.echap)
        case #selector(NSResponder.moveUp(_:)): return surLeBord(v, haut: true) && seance.touche(.haut)
        case #selector(NSResponder.moveDown(_:)): return surLeBord(v, haut: false) && seance.touche(.bas)
        case #selector(NSResponder.moveBackward(_:)), #selector(NSResponder.moveToBeginningOfParagraph(_:)):
            guard NSApp.currentEvent?.modifierFlags.contains(.option) == true, NSApp.currentEvent?.specialKey == .upArrow else { return false }
            return seance.touche(.monterLigne)
        case #selector(NSResponder.moveForward(_:)), #selector(NSResponder.moveToEndOfParagraph(_:)):
            guard NSApp.currentEvent?.modifierFlags.contains(.option) == true, NSApp.currentEvent?.specialKey == .downArrow else { return false }
            return seance.touche(.descendreLigne)
        default: return false
        }
    }
}
#endif
