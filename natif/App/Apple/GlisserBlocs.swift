import SwiftUI
import AidesModele
import AidesBibliotheque
#if canImport(UIKit)
import UIKit
#endif

// LE GLISSER DE L'ÉDITEUR DE PROTOCOLE (A2044) — ce que la PWA fait (A1246, A1257, A612, A847, A848, A1239, A1242) avec
// les gestes d'iOS : un appui long prend le bloc, la puce ou l'image sous le doigt ; une ligne bleue dit où il se posera,
// et une étiquette ce que la pose écrira. Relâcher sans avoir bougé le garde en main : on touche alors l'endroit voulu,
// sans tenir (gants, tremblement). Une pose = une écriture = un ↶. Au Mac, on tire à la souris.

@MainActor @Observable
final class GlisserBlocs {
    struct EnCours: Equatable {
        var prise: MD.Prise
        var nom: String
        /// En main sans le doigt : on touche l'endroit où poser.
        var tenu = false
        /// Pour une puce : sa liste, qu'on peut prendre entière.
        var liste: Int?
    }
    struct Cible: Equatable {
        var depot: MD.Depot
        /// Une ligne (hauteur nulle), ou un cadre : l'intérieur d'une puce ou d'une case.
        var cadre: CGRect
        var mot: String
    }
    private(set) var enCours: EnCours?
    private(set) var cible: Cible?
    /// Où est le doigt dans la page.
    private(set) var doigt: CGPoint = .zero

    @ObservationIgnored let seance: SeanceBlocs
    /// Le haut de la page et la place visible, dans la fenêtre ; le défilement. Relevés sans redessiner.
    @ObservationIgnored var origine: CGPoint = .zero
    @ObservationIgnored var fenetre: CGRect = .zero
    @ObservationIgnored var defile: CGFloat = 0
    @ObservationIgnored var defileMax: CGFloat = 0
    @ObservationIgnored private var global: CGPoint = .zero
    @ObservationIgnored private var depart: CGPoint = .zero
    @ObservationIgnored private var bouge = false
    @ObservationIgnored private(set) var finie = Date.distantPast

    init(_ s: SeanceBlocs) { seance = s }

    var sousLeDoigt: Bool { enCours != nil && enCours?.tenu == false }
    private func page(_ g: CGPoint) -> CGPoint { CGPoint(x: g.x - origine.x, y: g.y - origine.y) }

    // MARK: - Prendre

    /// Ce qu'il y a sous le doigt : l'image d'une puce ou d'une case, la puce, sinon le bloc (ou les blocs choisis).
    @discardableResult func prendre(_ g: CGPoint) -> Bool {
        guard enCours == nil else { return false }
        let p = page(g)
        guard let r = seance.rangees.first(where: { !$0.ouvert && seance.releve($0.id).bloc.insetBy(dx: -60, dy: -3).contains(p) }) else { return false }
        let rel = seance.releve(r.id)
        let i = seance.fermer(garde: r.i)
        var prise: MD.Prise = .blocs([i]), liste: Int?
        if seance.plusieurs, seance.choisis.contains(r.i) { prise = .blocs(seance.choisis.sorted()) }
        else if let m = rel.medias.first(where: { $0.value.contains(p) }) { prise = .media(bloc: i, m.key) }
        else if r.genre.liste, let q = rel.puces.values.filter({ $0.rect.insetBy(dx: -60, dy: -3).contains(p) }).min(by: { $0.rect.height < $1.rect.height }) {
            prise = .puce(bloc: i, k: q.k); liste = i
        }
        seance.lacher()
        return commencer(prise, liste: liste, g)
    }
    /// « Déplacer… » : le bloc est en main, on touche où le poser.
    func tenir(_ prise: MD.Prise) { if commencer(prise, liste: nil, global) { enCours?.tenu = true } }
    private func commencer(_ prise: MD.Prise, liste: Int?, _ g: CGPoint) -> Bool {
        let nom = MD.nomPrise(seance.texte, prise)
        enCours = EnCours(prise: prise, nom: nom.isEmpty ? "Bloc" : nom, liste: liste)
        global = g; depart = g; bouge = false; doigt = page(g); cible = nil
        Retour.jouer(.plus)
        return true
    }
    func touteLaListe() {
        guard let i = enCours?.liste else { return }
        enCours?.prise = .blocs([i]); enCours?.liste = nil
        enCours?.nom = "Toute la liste"
        cible = nil
    }

    // MARK: - Mener

    func bouger(_ g: CGPoint) {
        guard enCours != nil else { return }
        global = g
        if !bouge, hypot(g.x - depart.x, g.y - depart.y) > 10 { bouge = true }
        suivre()
    }
    private func suivre() {
        doigt = page(global)
        guard bouge else { return }
        let c = viser(doigt)
        if c?.depot != cible?.depot { Retour.jouer(.selection) }
        if c != cible { cible = c }
    }
    /// Lâcher : poser, ou garder en main si le doigt n'a pas bougé.
    func lacher() {
        guard let e = enCours, !e.tenu else { return }
        finie = .now
        guard bouge else { enCours?.tenu = true; return }
        poser(e.prise, cible)
    }
    /// En main sans le doigt : l'endroit touché.
    func toucher(_ g: CGPoint) {
        guard let e = enCours, e.tenu else { return }
        global = g; doigt = page(g)
        poser(e.prise, viser(doigt))
    }
    func poserEn(_ d: MD.Depot) { if let e = enCours { poser(e.prise, Cible(depot: d, cadre: .zero, mot: "")) } }
    private func poser(_ p: MD.Prise, _ c: Cible?) {
        enCours = nil; cible = nil; finie = .now
        guard let c else { return }
        seance.deposer(p, c.depot)
        Retour.jouer(.succes)
    }
    func annuler() { enCours = nil; cible = nil; finie = .now }

    /// Aux bords, la page défile : 90 à 840 points par seconde selon la profondeur du doigt (A1251). Rend le nouveau
    /// défilement, ou nil s'il n'y a rien à faire.
    func avancer(_ dt: Double) -> CGFloat? {
        guard sousLeDoigt, bouge, fenetre.height > 0 else { return nil }
        let zone: CGFloat = min(96, fenetre.height / 5)
        let haut = (fenetre.minY + zone - global.y) / zone, bas = (global.y - (fenetre.maxY - zone)) / zone
        let k = haut > 0 ? -min(1, haut) : bas > 0 ? min(1, bas) : 0
        guard k != 0 else { return nil }
        let y = min(max(0, defile + (k < 0 ? -1 : 1) * (90 + 750 * k * k) * dt), defileMax)
        return abs(y - defile) > 0.1 ? y : nil
    }
    /// La page a bougé sous le doigt.
    func apresDefilement() { if sousLeDoigt { suivre() } }

    // MARK: - Viser

    /// Les blocs pris eux-mêmes ne sont pas des destinations.
    func pris(_ i: Int) -> Bool { if case .blocs(let ids)? = enCours?.prise { return ids.contains(i) }; return false }

    /// Poser là ne changerait rien : la place que les blocs pris occupent déjà ne s'offre pas (comme l'éditeur d'aide). Pris
    /// en plusieurs endroits, ils peuvent encore se réunir là où est l'un d'eux.
    func surPlace(_ k: Int) -> Bool {
        guard case .blocs(let ids)? = enCours?.prise, let a = ids.min(), let b = ids.max() else { return false }
        if b - a + 1 == Set(ids).count { return k >= a && k <= b + 1 }
        return pris(k) && pris(k - 1)
    }

    func viser(_ p: CGPoint) -> Cible? {
        guard let e = enCours else { return nil }
        let t = seance.texte, R = seance.rangees
        guard !R.isEmpty else { return nil }
        let V = MD.vise(t, e.prise)
        func rendre(_ d: MD.Depot, _ c: CGRect) -> Cible { Cible(depot: d, cadre: c, mot: MD.motDepot(t, e.prise, d)) }

        if let r = R.first(where: { seance.releve($0.id).bloc.insetBy(dx: 0, dy: -4).contains(CGPoint(x: seance.releve($0.id).bloc.midX, y: p.y)) }), !pris(r.i) {
            let rel = seance.releve(r.id)
            // Le bord d'un bloc reste « avant » ou « après » lui.
            let bord = p.y < rel.bloc.minY + 10 || p.y > rel.bloc.maxY - 10
            let P = MD.plages(t)
            let enListe = r.genre.liste && P.indices.contains(r.i) && MD.estListe(t, P[r.i])
            if V.dedans, !bord {
                if let c = rel.cases.first(where: { $0.value.contains(p) }) { return rendre(.dansCase(bloc: r.i, r: c.key[0], c: c.key[1]), c.value) }
                if enListe,
                   let q = rel.puces.values.filter({ $0.rect.minY <= p.y && p.y <= $0.rect.maxY }).min(by: { $0.rect.height < $1.rect.height }) {
                    return rendre(.dansPuce(bloc: r.i, k: q.k), q.rect)
                }
            }
            if V.puces, enListe, let c = ligneDeListe(r, rel, p, e.prise) {
                return rendre(c.0, c.1)
            }
        }
        // Entre deux blocs : le rang du premier dont le milieu est sous le doigt.
        let k = R.firstIndex { p.y < seance.releve($0.id).bloc.midY } ?? R.count
        return rendre(.entre(k), interstice(k))
    }
    /// La ligne entre les blocs k-1 et k.
    func interstice(_ k: Int) -> CGRect {
        let R = seance.rangees
        let a = k > 0 && k <= R.count ? seance.releve(R[k - 1].id).bloc : nil, b = k < R.count ? seance.releve(R[k].id).bloc : nil
        let y = a.flatMap { x in b.map { (x.maxY + $0.minY) / 2 } ?? x.maxY + 4 } ?? (b?.minY ?? 0) - 6
        let c = a ?? b ?? .zero
        return CGRect(x: c.minX, y: y, width: c.width, height: 0)
    }
    /// Un repère avant chaque puce, un à la fin de chaque (sous-)liste ; à la même hauteur, le doigt choisit le niveau : le
    /// moins retiré à gauche.
    private func ligneDeListe(_ r: SeanceBlocs.Rangee, _ rel: ReleveBloc, _ p: CGPoint, _ prise: MD.Prise) -> (MD.Depot, CGRect)? {
        var C: [(d: MD.Depot, x: CGFloat, y: CGFloat, l: CGFloat)] = []
        for q in rel.puces.values {
            if case .puce(let i, let k) = prise, i == r.i, let moi = rel.puces[k], k != q.k, moi.rect.contains(CGPoint(x: q.rect.midX, y: q.rect.midY)) { continue }
            C.append((.puce(bloc: r.i, k: q.k, apres: false), q.rect.minX, q.rect.minY - 3, q.rect.width))
            if q.derniere { C.append((.puce(bloc: r.i, k: q.k, apres: true), q.rect.minX, q.rect.maxY + 3, q.rect.width)) }
        }
        guard let y = C.min(by: { abs($0.y - p.y) < abs($1.y - p.y) })?.y else { return nil }
        let M = C.filter { abs($0.y - y) < 8 }.sorted { $0.x < $1.x }
        guard let c = M.last(where: { $0.x <= p.x + 6 }) ?? M.first else { return nil }
        return (c.d, CGRect(x: c.x, y: c.y, width: c.l, height: 0))
    }
}

// MARK: - Ce qui se voit

/// La ligne de pose et son étiquette, et ce qu'on tient, sous le doigt.
struct CalqueGlisser: View {
    let glisser: GlisserBlocs
    @Environment(\.accessibilityReduceMotion) private var calme

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            if let c = glisser.cible {
                if c.cadre.height > 0 {
                    RoundedRectangle(cornerRadius: Mesure.r1).strokeBorder(Color.Contrat.act, lineWidth: 2.5)
                        .background(Color.Contrat.act.opacity(0.08), in: .rect(cornerRadius: Mesure.r1))
                        .frame(width: c.cadre.width + 8, height: c.cadre.height + 6)
                        .offset(x: c.cadre.minX - 4, y: c.cadre.minY - 3)
                } else {
                    Capsule().fill(Color.Contrat.act).frame(width: max(40, c.cadre.width), height: 4)
                        .offset(x: c.cadre.minX, y: c.cadre.minY - 2)
                }
                Text(c.mot).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.onPrimary)
                    .lineLimit(1).padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Color.Contrat.act, in: .capsule)
                    .offset(x: c.cadre.minX, y: c.cadre.minY - (c.cadre.height > 0 ? 34 : 32))
            }
            if let e = glisser.enCours, !e.tenu {
                Text(e.nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(1)
                    .padding(.horizontal, 14).frame(height: 40).frame(maxWidth: 240, alignment: .leading).fixedSize(horizontal: true, vertical: false)
                    .flottantPWA(Capsule())
                    .offset(x: max(0, glisser.doigt.x - 60), y: glisser.doigt.y + 28)
            }
        }
        .animation(Mouvement.ou(Mouvement.court, calme: calme), value: glisser.cible)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// En main sans le doigt : « Poser ici » entre les blocs. Une puce ou une case se touche directement.
struct PosesIci: View {
    let glisser: GlisserBlocs
    let seance: SeanceBlocs
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear.allowsHitTesting(false)
            // Lue UNE fois : `poserEn` vide `enCours`, et une rangée redessinée juste après la relisait (arrêt de l'app, 31/12).
            if let main = glisser.enCours, main.tenu {
                ForEach(0...seance.rangees.count, id: \.self) { k in
                    if !glisser.surPlace(k) {
                        let c = glisser.interstice(k)
                        Button { glisser.poserEn(.entre(k)) } label: {
                            HStack(spacing: 8) {
                                Text("Poser ici").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.act)
                                    .padding(.horizontal, 10).frame(height: 24).background(Color.Contrat.primarySoft, in: .capsule)
                                Rectangle().fill(Color.Contrat.act.opacity(0.5)).frame(height: 1.5)
                            }
                            .frame(width: max(0, c.width), height: 44).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Poser ici, " + MD.motDepot(seance.texte, main.prise, .entre(k)))
                        .offset(x: c.minX, y: c.minY - 22)
                    }
                }
            }
        }
    }
}

/// À la place de la barre : ce qu'on tient, prendre la liste entière, annuler.
struct BandeauGlisser: View {
    let glisser: GlisserBlocs
    var body: some View {
        if let e = glisser.enCours {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(1)
                    Text(e.tenu ? "Touchez l’endroit où le poser" : "Relâchez pour poser").font(.ui(Mesure.tMeta, .regular))
                        .foregroundStyle(Color.Contrat.ink2).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if e.liste != nil && e.tenu { Button("Toute la liste") { glisser.touteLaListe() }.buttonStyle(.pwaContour).controlSize(.small) }
                Button("Annuler") { glisser.annuler() }.buttonStyle(.pwaContour).controlSize(.small)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.leading, 18).padding(.trailing, 8).padding(.vertical, 8)
            .flottantPWA(.rect(cornerRadius: Mesure.cardR))
        }
    }
}

// MARK: - Le geste

#if canImport(UIKit)
/// Un appui long du système, sur toute la page : il cède au défilement tant qu'il n'a pas pris, et laisse le champ ouvert
/// à son propre appui long (la loupe, la sélection).
struct AppuiGlisser: UIGestureRecognizerRepresentable {
    let glisser: GlisserBlocs

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Garde { Garde() }
    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let r = UILongPressGestureRecognizer()
        r.minimumPressDuration = 0.4
        r.allowableMovement = 12
        r.delegate = context.coordinator
        return r
    }
    func handleUIGestureRecognizerAction(_ r: UILongPressGestureRecognizer, context: Context) {
        let p = context.converter.location(in: .global)
        switch r.state {
        case .began: if glisser.enCours == nil { glisser.prendre(p) }
        case .changed: if glisser.sousLeDoigt { glisser.bouger(p) }
        case .ended: glisser.lacher()
        case .cancelled, .failed: if glisser.sousLeDoigt { glisser.annuler() }
        default: break
        }
    }
    final class Garde: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive t: UITouch) -> Bool {
            var v = t.view
            while let x = v { if x is UITextView || x is UITextField { return false }; v = x.superview }
            return true
        }
    }
}
#endif

extension View {
    /// Le geste sur la page (iPhone, iPad).
    @ViewBuilder func glisserAppui(_ g: GlisserBlocs) -> some View {
        #if canImport(UIKit)
        gesture(AppuiGlisser(glisser: g))
        #else
        self
        #endif
    }
    /// Le geste sur un bloc (Mac) : tirer à la souris.
    @ViewBuilder func glisserSouris(_ g: GlisserBlocs) -> some View {
        #if canImport(UIKit)
        self
        #else
        gesture(DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .onChanged { v in
                if g.enCours == nil { g.prendre(v.startLocation) }
                if g.sousLeDoigt { g.bouger(v.location) }
            }
            .onEnded { _ in g.lacher() })
        #endif
    }
}
