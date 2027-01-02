import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesMoteur

/// LE BANDEAU DE SESSION (A2040) : tant qu'une session vit, il est là, hors de son écran, au bas de tout écran de l'app —
/// au-dessus des onglets sur iPhone (l'accessoire du système, comme le morceau en cours de Musique), au pied de la page
/// sur iPad et Mac, à côté de la barre latérale. L'anneau du logo s'y vide avec le temps qui reste. Un toucher ramène à la session.
/// Sa place est prise dès le début de la session : quand une alarme arrive, la même ligne passe à l'ambre avec « △ » et son
/// mot, sans que rien de touchable ne bouge (essai iPad : une bande apparue à l'échéance faisait toucher à côté).
struct BandeauSession: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    @Environment(PartageApp.self) private var partage
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    /// Ses 600 premières ms, il absorbe le toucher et ne fait rien : un doigt parti vers une rangée juste avant qu'il se pose
    /// rouvrait la session (essai en vidéo).
    @State private var apparu = Date.distantFuture
    static let garde: TimeInterval = 0.6

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
            let suivie = partage.rangee ? partage.invitee.flatMap { SessionsVives.meneuse($0, horloge, t: ctx.date) } : nil
            if let l = SessionsVives.meneuse(bibliotheque, horloge, t: ctx.date) {
                HStack(spacing: 0) {
                    ligne(l)
                    // Une session à soi et une session suivie : la sienne garde la ligne, l'autre reste à un toucher.
                    if suivie != nil {
                        Button(action: ouvrirSuivie) {
                            Image(systemName: "dot.radiowaves.left.and.right").font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.Contrat.act).frame(width: 48, height: 48).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Revenir à la session partagée")
                    }
                }
            } else if let l = suivie { ligne(l, suivie: true) }
        }
        .onAppear { apparu = .now }
    }

    /// Une session à montrer hors de son écran : la sienne, ou celle qu'on suit chez un autre (A2240).
    @MainActor static func utile(_ b: Bibliotheque, _ p: PartageApp) -> Bool { !b.sessions.isEmpty || p.rangee }

    private func ouvrirSuivie() {
        guard Date.now.timeIntervalSince(apparu) >= Self.garde else { return }
        partage.montrer()
    }

    /// Le partage fini ou l'accès retiré se dit ici aussi ; le toucher mène à l'écran qui le ferme.
    private var motSuivie: String {
        switch partage.relais.statut {
        case "active": "Partagée"
        case "revoked": "Accès retiré"
        default: "Partage terminé"
        }
    }

    private func ligne(_ l: SessionsVives.Ligne, suivie: Bool = false) -> some View {
        Button {
            if suivie { ouvrirSuivie(); return }
            guard Date.now.timeIntervalSince(apparu) >= Self.garde else { return }
            horloge.retirer(l.aide.id)
            aig?.reprendreSession = l.aide.id
        } label: {
            HStack(spacing: 12) {
                AnneauSession(part: l.part, echu: l.alarme != nil, taille: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(l.aide.titre.isEmpty ? "Sans titre" : l.aide.titre)
                        .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(suivie ? motSuivie + (partage.relais.statut == "active" ? "\u{00A0}· " + l.sous : "") : l.sous).font(.mono(Mesure.tMeta, l.alarme == nil ? .regular : .semibold))
                        .foregroundStyle(l.alarme == nil ? Color.Contrat.ink2 : Color.Contrat.warn)
                }
                .lineLimit(1).minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Image(systemName: "chevron.up").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background { if l.alarme != nil { Color.Contrat.warnSoft } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // Une ligne de barre : bornée, comme les onglets du système ; le contenu clinique n'y est pas.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityLabel(suivie ? "\(motSuivie), \(l.aide.titre). Revenir à la session partagée" : l.alarme.map { "Alarme — \($0), \(l.aide.titre). Reprendre la session" }
                            ?? "Session en cours, \(l.aide.titre). Revenir à la session")
    }
}

/// Le bandeau là où l'accessoire du système n'est pas : au pied de la page (iPad, Mac) et des pages sans onglets.
struct BandeauFlottant: View {
    var body: some View {
        BandeauSession()
            .clipShape(.capsule)
            .glassEffect(.regular.tint(Color.Contrat.work.opacity(0.88)).interactive(), in: .capsule)
            .frame(maxWidth: 560)
            .padding(.horizontal, 16).padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            // Le texte de la page s'efface avant le bandeau : il se lisait à moitié derrière lui.
            .background {
                VStack(spacing: 0) {
                    LinearGradient(colors: [Color.Contrat.amb.opacity(0), Color.Contrat.amb], startPoint: .top, endPoint: .bottom).frame(height: 14)
                    Color.Contrat.amb
                }
                    .padding(.top, -14).ignoresSafeArea(edges: .bottom).allowsHitTesting(false)
            }
    }
}

/// Une page poussée qui prend la place des onglets (l'entrée d'une aide, un protocole) : les onglets s'effacent sur iPhone,
/// et le bandeau, s'il y a une session, se pose au bas de la page.
struct PageSansOnglets: ViewModifier {
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(PartageApp.self) private var partage
    @Environment(\.essai) private var essai
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var largeur
    #endif
    @State private var compte = false

    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if largeur == .compact && !essai && BandeauSession.utile(bibliotheque, partage) { BandeauFlottant() }
            }
            .toolbar(largeur == .compact ? .hidden : .automatic, for: .tabBar)
            .onAppear { if !compte, let aig { compte = true; aig.sansOnglets += 1 } }
            .onDisappear { if compte, let aig { compte = false; aig.sansOnglets = max(0, aig.sansOnglets - 1) } }
        #else
        content
        #endif
    }
}

extension View {
    func pageSansOnglets() -> some View { modifier(PageSansOnglets()) }
}

/// Ce que les sessions vives ont à dire hors de leur écran. Ce qui sonne : les cycles échus et pas encore « Vu »
/// (`estEchu`), puis les échéances annoncées par l'horloge (cycle qui repart seul, `Horloge.annonces`).
enum SessionsVives {
    struct Alarme { let aide: Aide; let minuteur: Minuteur; let mot: String; var id: String { aide.id + ":" + minuteur.id } }

    @MainActor static func alarmes(_ b: Bibliotheque, _ h: Horloge, aide seule: String? = nil) -> [Alarme] {
        var out: [Alarme] = []
        for a0 in b.aides where seule == nil || a0.id == seule {
            guard let s = b.session(pour: a0) else { continue }
            let a = a0.avec(s)
            for m in a.minuteurs where s.estEchu(m.id, aide: a) && !(s.minuteurs[m.id]?.vu ?? false) {
                out.append(Alarme(aide: a, minuteur: m, mot: "△ " + (m.aEcheance.isEmpty ? Meneur.nom(m) + "\u{00A0}· échu" : m.aEcheance)))
            }
            for n in h.annonces where n.aide == a.id {
                guard let m = a.minuteurs.first(where: { $0.id == n.minuteur }), !out.contains(where: { $0.id == a.id + ":" + m.id }) else { continue }
                out.append(Alarme(aide: a, minuteur: m, mot: "△ " + (m.aEcheance.isEmpty ? Meneur.nom(m) + "\u{00A0}· cycle terminé" : m.aEcheance)))
            }
        }
        return out
    }

    /// La session du bandeau : celle qui sonne, sinon celle dont un minuteur finit le premier, sinon la plus récente.
    struct Ligne {
        let aide: Aide
        let part: Double?
        let sous: String
        /// Le mot de l'alarme, sans son signe (VoiceOver) ; nil quand rien ne sonne.
        let alarme: String?
    }

    @MainActor static func meneuse(_ b: Bibliotheque, _ h: Horloge, t: Date) -> Ligne? {
        let vives = b.aides.compactMap { a0 in b.session(pour: a0).map { (aide: a0.avec($0), session: $0) } }
        guard !vives.isEmpty else { return nil }
        let autres = vives.count > 1 ? "\u{00A0}· \(vives.count - 1) autre\(vives.count > 2 ? "s" : "") session\(vives.count > 2 ? "s" : "")" : ""
        let A = alarmes(b, h)
        if let a = A.first {
            return Ligne(aide: a.aide, part: 1, sous: a.mot + (A.count > 1 ? "\u{00A0}· \(A.count - 1) autre\(A.count > 2 ? "s" : "")" : autres),
                         alarme: String(a.mot.dropFirst(2)))
        }
        func reste(_ x: (aide: Aide, session: Session)) -> (m: Minuteur, r: TimeInterval)? {
            x.aide.minuteurs.compactMap { m -> (m: Minuteur, r: TimeInterval)? in
                guard x.session.minuteurs[m.id]?.enMarche == true, let r = x.session.restant(m.id, aide: x.aide, t: t) else { return nil }
                return (m, r)
            }.min { $0.r < $1.r }
        }
        let x = vives.min { p, q in
            switch (reste(p)?.r, reste(q)?.r) {
            case let (u?, v?): u < v
            case (_?, nil): true
            case (nil, _?): false
            default: p.session.debut > q.session.debut
            }
        }!
        if let y = reste(x) {
            let e = Conduite.motCourt(y.m)
            return Ligne(aide: x.aide, part: y.m.secondes > 0 ? y.r / Double(y.m.secondes) : nil,
                         sous: (e.isEmpty ? Meneur.nom(y.m) : e) + (e.isEmpty && y.m.nommeParSaDuree ? "\u{00A0}· " : " dans ") + mmss(y.r.rounded(.up)) + autres, alarme: nil)
        }
        return Ligne(aide: x.aide, part: nil, sous: (x.session.exercice ? "Exercice" : "Session en cours") + "\u{00A0}· "
                     + mmss(t.timeIntervalSince(x.session.debut)) + autres, alarme: nil)
    }
}
