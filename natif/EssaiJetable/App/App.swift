// JETABLE : un toucher qui prend un paragraphe, les poignées et l'appui long vivent-ils ensemble dans PDFKit ? À supprimer après l'essai.
import SwiftUI
import PDFKit

@main struct Jetable: App { var body: some Scene { WindowGroup { Ecran().ignoresSafeArea() } } }
struct Ecran: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Page { Page() }
    func updateUIViewController(_ c: Page, context: Context) {}
}

final class Page: UIViewController, UIGestureRecognizerDelegate {
    let v = PDFView(), temoin = UILabel(), dessiner = UIButton(type: .system), trait = UIPanGestureRecognizer(), crayon = UIPanGestureRecognizer()
    let nos = ProcessInfo.processInfo.arguments.contains("-poignees")
    var debut = UIView(), fin = UIView(), prise: (page: PDFPage, a: CGPoint, b: CGPoint)?, touchers = 0, changements = 0, traits = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGray5
        v.document = PDFDocument(data: Self.pdf()); v.autoScales = true; v.displayMode = .singlePageContinuous
        temoin.font = .systemFont(ofSize: 9); temoin.numberOfLines = 0; temoin.accessibilityIdentifier = "temoin"
        dessiner.setTitle("Dessiner", for: .normal)
        dessiner.addAction(UIAction { [weak self] _ in self?.bascule() }, for: .touchUpInside)
        for x in [v, temoin, dessiner] as [UIView] { x.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(x) }
        let s = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: s.topAnchor), v.leadingAnchor.constraint(equalTo: s.leadingAnchor), v.trailingAnchor.constraint(equalTo: s.trailingAnchor),
            v.bottomAnchor.constraint(equalTo: temoin.topAnchor), temoin.heightAnchor.constraint(equalToConstant: 90), temoin.leadingAnchor.constraint(equalTo: s.leadingAnchor),
            temoin.trailingAnchor.constraint(equalTo: dessiner.leadingAnchor), temoin.bottomAnchor.constraint(equalTo: s.bottomAnchor),
            dessiner.trailingAnchor.constraint(equalTo: s.trailingAnchor), dessiner.widthAnchor.constraint(equalToConstant: 90), dessiner.centerYAnchor.constraint(equalTo: temoin.centerYAnchor)])
        let t = UITapGestureRecognizer(target: self, action: #selector(toucher(_:))); t.delegate = self; v.addGestureRecognizer(t)
        trait.addTarget(self, action: #selector(tracer(_:))); trait.delegate = self; trait.isEnabled = false; trait.maximumNumberOfTouches = 1; v.addGestureRecognizer(trait)
        // Le bord gauche touche comme un crayon : il trace, le doigt défile partout ailleurs (A2140).
        crayon.addTarget(self, action: #selector(tracer(_:))); crayon.delegate = self; v.addGestureRecognizer(crayon)
        for (i, p) in [debut, fin].enumerated() {
            p.frame = CGRect(x: 0, y: 0, width: 44, height: 44); p.isHidden = true
            p.accessibilityIdentifier = i == 0 ? "debut" : "fin"; p.isAccessibilityElement = true
            let d = UIView(frame: CGRect(x: 15, y: 15, width: 14, height: 14)); d.backgroundColor = .systemRed; d.layer.cornerRadius = 7; p.addSubview(d)
            p.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(tirer(_:)))); view.addSubview(p)
        }
        NotificationCenter.default.addObserver(forName: .PDFViewSelectionChanged, object: v, queue: .main) { [weak self] _ in self?.changements += 1 }
        Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.dire() }
    }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive t: UITouch) -> Bool {
        let bord = t.location(in: v).x < v.bounds.width * 0.15
        if g === crayon { defileur(v)?.panGestureRecognizer.isEnabled = !bord; return bord }
        return true
    }
    func defileur(_ x: UIView) -> UIScrollView? { (x as? UIScrollView) ?? x.subviews.lazy.compactMap { self.defileur($0) }.first }
    func classes(_ x: UIView) -> [String] { ["\(type(of: x))" + (x.isHidden ? "(caché)" : "")] + x.subviews.flatMap { classes($0) } }
    func dire() {
        placer()
        let c = classes(v).filter { $0.contains("elect") || $0.contains("andle") || $0.contains("rabber") || $0.contains("ollipop") || $0.contains("ursor") || $0.contains("enu") }
        let t = "sel=[\(v.currentSelection?.string?.replacingOccurrences(of: "\n", with: "/") ?? "")] touchers=\(touchers) changements=\(changements) traits=\(traits) zoom=\(String(format: "%.2f", v.scaleFactor / max(v.scaleFactorForSizeToFit, 0.01))) y=\(Int(defileur(v)?.contentOffset.y ?? -1)) page=\(v.currentPage?.label ?? "?") vues=\(Set(c).sorted())"
        if temoin.text != t { temoin.text = t; temoin.accessibilityLabel = t }
    }

    @objc func toucher(_ g: UITapGestureRecognizer) {
        touchers += 1
        let q = g.location(in: v)
        guard !trait.isEnabled, let p = v.page(for: q, nearest: false), let s = paragraphe(p, v.convert(q, to: p)) else { return }
        poser(s, p)
    }
    /// Les lignes voisines, même bord gauche, même corps, sans blanc entre elles.
    func paragraphe(_ p: PDFPage, _ q: CGPoint) -> PDFSelection? {
        let L = (p.selection(for: p.bounds(for: .cropBox))?.selectionsByLine() ?? []).map { ($0, $0.bounds(for: p)) }.sorted { $0.1.maxY > $1.1.maxY }
        guard let i = L.firstIndex(where: { $0.1.insetBy(dx: -8, dy: -4).contains(q) }) else { return nil }
        func suite(_ a: CGRect, _ b: CGRect) -> Bool { abs(a.minX - b.minX) < 14 && abs(a.height - b.height) < 3 && a.minY - b.maxY < a.height * 0.6 }
        var a = i, b = i
        while a > 0, suite(L[a - 1].1, L[a].1) { a -= 1 }
        while b + 1 < L.count, suite(L[b].1, L[b + 1].1) { b += 1 }
        let r = L[a].0.copy() as! PDFSelection
        for k in a...b where k != a { r.add(L[k].0) }
        return r
    }
    func poser(_ s: PDFSelection, _ p: PDFPage) {
        v.setCurrentSelection(s, animate: false)
        let l = s.selectionsByLine(); guard let x = l.first?.bounds(for: p), let y = l.last?.bounds(for: p) else { return }
        prise = (p, CGPoint(x: x.minX, y: x.midY), CGPoint(x: y.maxX, y: y.midY)); placer()
    }
    func placer() {
        guard nos, let (p, a, b) = prise, v.currentSelection != nil else { debut.isHidden = true; fin.isHidden = true; return }
        debut.isHidden = false; fin.isHidden = false
        debut.center = v.convert(v.convert(a, from: p), to: view); fin.center = v.convert(v.convert(b, from: p), to: view)
    }
    @objc func tirer(_ g: UIPanGestureRecognizer) {
        guard let (p, a, b) = prise else { return }
        let q = v.convert(g.location(in: v), to: p)
        if let s = g.view === debut ? p.selection(from: q, to: b) : p.selection(from: a, to: q) { poser(s, p) }
    }
    func bascule() { trait.isEnabled.toggle(); dessiner.setTitle(trait.isEnabled ? "Fini" : "Dessiner", for: .normal); defileur(v)?.panGestureRecognizer.minimumNumberOfTouches = trait.isEnabled ? 2 : 1 }
    @objc func tracer(_ g: UIPanGestureRecognizer) { if g.state == .ended { traits += 1; defileur(v)?.panGestureRecognizer.isEnabled = true } }

    static func pdf() -> Data {
        UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842)).pdfData { c in
            for n in 1...4 {
                c.beginPage()
                ("Document d’essai, page \(n)" as NSString).draw(at: CGPoint(x: 60, y: 60), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 24)])
                for k in 0..<5 {
                    let t = "Paragraphe \(k + 1) de la page \(n). Il compte plusieurs lignes, pour voir ce que prend un simple toucher et ce que les poignées y changent ensuite, mot par mot ou ligne par ligne."
                    (t as NSString).draw(in: CGRect(x: 60, y: 120 + k * 120, width: 475, height: 100), withAttributes: [.font: UIFont.systemFont(ofSize: 16)])
                }
            }
        }
    }
}
