import SwiftUI
import WidgetKit
import ActivityKit
import AppIntents
import AidesMoteur

/// L'extension de widgets : l'activité en direct d'une session (écran verrouillé, Dynamic Island).
@main
struct AidesActiviteBundle: WidgetBundle {
    var body: some Widget {
        ActiviteSessionWidget()
        AccesDirectWidget()
    }
}

/// L'activité en direct (A2060). Dans l'ordre : le temps et ce qui arrive au bout ; les gestes, avec ce qui est à faire
/// maintenant ; le bloc. À l'échéance, elle passe à l'ambre et dit depuis quand — même app endormie : `staleDate` est
/// l'heure de l'échéance, et le système redessine quand elle passe (`isStale`).
struct ActiviteSessionWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ActiviteSession.self) { ctx in
            VueActivite(ctx: ctx)
        } dynamicIsland: { ctx in
            let v = Lu(ctx)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { BoutonVu(v: v) { TeteTemps(v: v, taille: 44) }.padding(.leading, 4) }
                DynamicIslandExpandedRegion(.trailing) {
                    TempsActivite(v: v, corps: 30, depuis: true).padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) { MotsActivite(v: v, bas: 14).frame(maxWidth: .infinity, alignment: .leading) }
                DynamicIslandExpandedRegion(.bottom) {
                    if v.o.gestes.isEmpty { FilActivite(v: v).padding(.horizontal, 4) } else { GestesActivite(v: v, haut: 58).padding(.top, 4) }
                }
            } compactLeading: {
                AnneauTemps(v: v, taille: 26)
            } compactTrailing: {
                TempsActivite(v: v, corps: 15, signe: true)
            } minimal: {
                AnneauTemps(v: v, taille: 26)
            }
            .keylineTint(!v.ambre ? Color.Contrat.ok : Color.Contrat.warnLine)
        }
        // L'Apple Watch (lot 12, A2021) : la même activité dans la Smart Stack du poignet, en petit.
        .supplementalActivityFamilies([.small, .medium])
    }
}

/// Ce que l'activité lit : l'état envoyé par l'app, et l'échéance passée depuis.
struct Lu {
    let o: CoupDOeil
    let attributs: ActiviteSession
    /// L'échéance passée d'un minuteur simple, nil sinon : le temps monte depuis elle.
    let du: Date?
    /// L'heure où un cycle est reparti seul (A2064) : ce qu'il fallait faire se dit en ambre, mais le temps est celui du NOUVEAU
    /// cycle. Vrai aussi longtemps que la carte reste affichée : l'app endormie ne la redessine pas.
    let relance: Date?
    let bloque: Bool
    /// « RACS » touché une fois : la carte demande confirmation (A2065).
    let demande: Date?
    let refus: String?
    /// App endormie : le système ne redessinera plus cette carte, et son temps s'arrêtera à 0:00 à la fin de ce cycle. Les
    /// heures d'après restent justes (A2170).
    let puis: String?
    /// Une échéance à voir.
    var ambre: Bool { du != nil || relance != nil }
    /// L'heure que « Vu » acquitte.
    var aVoir: Date? { du ?? relance }

    init(_ c: ActivityViewContext<ActiviteSession>) {
        var x = c.state.oeil, r = c.state.annonce
        var passe: Date?, suivantes: [Date] = []
        // Périmée : l'échéance est passée (à une seconde près : le système peut dessiner juste avant), ou la demande a expiré.
        if c.isStale, x.phase == .marche, let fin = x.fin, Date.now > fin.addingTimeInterval(-1) {
            if x.boucle {
                x = x.rattrape(max(.now, fin))
                r = x.fin?.addingTimeInterval(-x.duree)
                suivantes = x.echeancesSuivantes()
            } else { passe = fin }
        }
        o = x; attributs = c.attributes; bloque = c.state.bloque
        du = x.echeance ?? passe
        relance = du == nil && x.phase == .marche && x.boucle ? r : nil
        demande = c.isStale || c.state.bloque || !x.peutArreter ? nil : c.state.demande
        refus = c.isStale ? nil : c.state.refus
        puis = suivantes.isEmpty ? nil : "Puis " + suivantes.map { $0.formatted(date: .omitted, time: .shortened) }.joined(separator: ", ")
    }

    var lignes: (haut: String, bas: String) {
        if let refus { return ("△ Non noté", refus) }
        if let relance { return ("△ \(o.tete) depuis \(relance.formatted(date: .omitted, time: .shortened))", o.mot.isEmpty ? "Cycle terminé" : o.motBref) }
        return o.lignes(du: du)
    }
    func agir(_ q: AgirMinuteur.Quoi, _ heure: Date? = nil) -> AgirMinuteur {
        AgirMinuteur(q, aide: attributs.aideId, session: attributs.sessionId, minuteur: o.minuteur ?? "", heure: heure)
    }
}

/// L'écran verrouillé (`.medium`) et la Smart Stack de l'Apple Watch (`.small`). Moins de 160 pt de haut, la limite du
/// système : au-delà, il coupe.
struct VueActivite: View {
    @Environment(\.activityFamily) private var famille
    let ctx: ActivityViewContext<ActiviteSession>

    var body: some View {
        let v = Lu(ctx)
        if famille == .small { petite(v) } else { grande(v) }
    }

    /// La hauteur est comptée : 8 + 52 + 8 + 80 + 6 = 154 pt dans tous les états, pour 160 permis (A2068). La tête a une
    /// hauteur FIXE : un nom sur deux lignes ou « depuis » au-dessus du temps ne poussent plus la carte hors de sa limite.
    private static let tete: CGFloat = 52

    private func grande(_ v: Lu) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            BoutonVu(v: v) {
                HStack(spacing: 11) {
                    TeteTemps(v: v, taille: 50)
                    MotsActivite(v: v).frame(maxWidth: .infinity, alignment: .leading)
                    TempsActivite(v: v, corps: 42, depuis: true)
                }
                .padding(.horizontal, 7)
                .frame(height: Self.tete)
                .contentShape(.rect)
            }
            if let d = v.demande {
                ConfirmerArret(v: v, demande: d)
            } else {
                HStack(spacing: 8) {
                    if v.o.gestes.isEmpty {
                        FilActivite(v: v).padding(.horizontal, 7)
                    } else {
                        GestesActivite(v: v, haut: CaseCycle.haut)
                    }
                    CaseCycle(v: v)
                }
            }
        }
        .padding(.horizontal, 6).padding(.top, 8).padding(.bottom, v.o.gestes.isEmpty && !CaseCycle.montree(v) ? 12 : 6)
        .dynamicTypeSize(...DynamicTypeSize.large)
        .activityBackgroundTint(!v.ambre ? Color.Contrat.work : Color.Contrat.warnSoft)
        .activitySystemActionForegroundColor(Color.Contrat.ink)
    }

    private func petite(_ v: Lu) -> some View {
        let pret = v.o.gestes.first(where: \.pret)
        let l = v.lignes
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                AnneauTemps(v: v, taille: 32)
                VStack(alignment: .leading, spacing: 0) {
                    Text(l.haut).font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(!v.ambre ? Color.Contrat.ink2 : Color.Contrat.warnLine).lineLimit(1).minimumScaleFactor(0.85)
                    TempsActivite(v: v, corps: 30, aligne: .leading)
                }
            }
            // Une échéance passe avant un geste : c'est elle qu'il faut lire.
            Text(!v.ambre && v.refus == nil ? pret.map { $0.nom + "\u{00A0}: maintenant" } ?? l.bas : l.bas)
                .font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(v.ambre ? Color.Contrat.warnLine : pret != nil ? Color.Contrat.act : Color.Contrat.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .environment(\.colorScheme, .dark)
    }
}

private struct MotsActivite: View {
    let v: Lu
    var bas: CGFloat = 16
    var body: some View {
        let l = v.o.gestes.isEmpty && !v.ambre && v.refus == nil ? sansGeste : v.lignes
        VStack(alignment: .leading, spacing: 1) {
            Text((v.refus == nil ? aide : "") + l.haut).font(.system(size: 13, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.85)
                .foregroundStyle(v.ambre || v.refus != nil ? Color.Contrat.warnLine : v.o.phase == .marche || v.o.phase == .arrete ? Color.Contrat.ok : Color.Contrat.ink2)
            // Sur deux lignes, un point de moins : la tête n'a que 52 pt.
            Group {
                if let puis = v.puis {
                    Text(l.bas).font(.system(size: min(bas, 15), weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
                    Text(puis).font(.system(size: 13, weight: .semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
                } else {
                    ViewThatFits(in: .horizontal) {
                        Text(l.bas).font(.system(size: bas, weight: .semibold)).lineLimit(1)
                        Text(l.bas).font(.system(size: min(bas, 15), weight: .semibold)).lineLimit(2).minimumScaleFactor(0.75)
                    }
                }
            }
            .foregroundStyle(v.ambre || v.refus != nil ? Color.Contrat.warnLine : Color.Contrat.ink)
        }
        .accessibilityElement(children: .combine)
    }

    /// Le bloc est sur le fil, dessous : ici, le titre de l'aide prend sa place.
    private var sansGeste: (haut: String, bas: String) {
        let l = v.o.lignes(du: nil), t = v.attributs.titre
        switch v.o.phase {
        case .sans: return (l.haut, t)
        case .marche where !v.o.boucle, .chrono, .pret: return (t, l.bas)
        default: return (l.haut + " · " + t, l.bas)
        }
    }

    /// « ACR · » : le code de l'aide, s'il est court ; un titre entier prendrait la place du cycle.
    private var aide: String {
        (v.o.exercice ? "Exercice · " : "") + (!v.ambre && !v.o.gestes.isEmpty && v.attributs.titre.count <= 8 ? v.attributs.titre + " · " : "")
    }
}

/// Le temps qui mène. À l'échéance, il monte : « △ 0:12 » en compact, sous « depuis » en grand.
///
/// Sa largeur est RÉSERVÉE par un gabarit invisible : un `Text` qui compte prend toute la place offerte, et s'écrit
/// « 1:… » quand un voisin la lui prend (îlot déplié). Avec des heures, le corps baisse au lieu d'élargir.
private struct TempsActivite: View {
    let v: Lu
    let corps: CGFloat
    var signe = false
    var depuis = false
    var aligne: TextAlignment = .trailing

    var body: some View {
        let encre = v.du != nil ? Color.Contrat.warnLine : v.o.phase == .pause || v.o.phase == .pret ? Color.Contrat.ink2 : Color.Contrat.ink
        let bord: HorizontalAlignment = aligne == .leading ? .leading : .trailing
        VStack(alignment: bord, spacing: corps > 34 ? -5 : 0) {
            if v.du != nil && depuis { Text("depuis").font(.system(size: 13, weight: .semibold)).fixedSize() }
            HStack(spacing: 2) {
                if v.ambre && signe { Text("△").fixedSize() }
                Text(heures ? "0:00:00" : "00:00").monospacedDigit().fixedSize().hidden()
                    .overlay(alignment: Alignment(horizontal: bord, vertical: .center)) {
                        TempsOeil(o: v.o, du: v.du).monospacedDigit().multilineTextAlignment(aligne)
                    }
            }
            .font(.system(size: (v.du != nil && corps > 34 ? corps - 8 : corps) * (heures ? 0.74 : 1), weight: .bold))
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .foregroundStyle(encre)
        .layoutPriority(1)
    }

    /// Un temps qui monte garde de l'avance : la carte peut rester dix minutes sans être redessinée.
    private var heures: Bool {
        if let d = v.du ?? ([.echu, .arrete, .chrono].contains(v.o.phase) ? v.o.depuis : nil) { return Date.now.timeIntervalSince(d) >= 3000 }
        return (v.o.phase == .marche ? v.o.duree : v.o.fige) >= 3600
    }
}

/// Les deux premiers gestes comptés ; au-delà, l'app. Pour un pouce ganté, un véhicule qui roule (A2062) : TOUTE la tuile
/// compte, elle prend la moitié basse de la carte, et la bande entre les deux ne fait rien. Appuis bloqués dans l'app : un
/// cadenas à la place du « ＋ », et plus de bouton.
private struct GestesActivite: View {
    let v: Lu
    let haut: CGFloat
    /// À côté de « RACS », les tuiles sont plus étroites : le nom d'abord ; toute la tuile se touche de toute façon.
    private var rond: CGFloat { haut > 60 && v.o.gestes.count > 1 && CaseCycle.montree(v) ? 36 : 44 }
    var body: some View {
        if !v.o.gestes.isEmpty {
            // L'ordre de l'aide, toujours le même : une tuile qui changerait de place se toucherait par erreur.
            let g = Array(v.o.gestes.prefix(2))
            HStack(spacing: CaseCycle.montree(v) && haut > 60 ? 8 : 10) {
                ForEach(g) { x in
                    if v.bloque {
                        tuile(x).accessibilityElement(children: .combine).accessibilityHint("Appuis bloqués dans l’app")
                    } else {
                        Button(intent: CompterGeste(aide: v.attributs.aideId, session: v.attributs.sessionId, geste: x.id, avant: x.compte)) { tuile(x) }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Compter : \(x.nom), \(x.compte)\(x.pret ? ", maintenant" : "")")
                    }
                }
            }
        }
    }

    private func compte(_ x: CoupDOeil.Geste, _ corps: CGFloat) -> some View {
        Text("\(x.compte)").font(.system(size: corps, weight: .bold)).monospacedDigit().foregroundStyle(Color.Contrat.ink)
    }

    @ViewBuilder private var plus: some View {
        if v.bloque {
            Image(systemName: "lock.fill").font(.system(size: 17)).foregroundStyle(Color.Contrat.ink2).padding(.trailing, 6)
        } else {
            Image(systemName: "plus").font(.system(size: 21, weight: .bold)).foregroundStyle(Color.Contrat.onPrimary)
                .frame(width: rond, height: rond).background(Color.Contrat.act, in: .circle)
        }
    }

    private func tuile(_ x: CoupDOeil.Geste) -> some View {
        Group {
            if haut > 60 {
                // Le nom prend toute la largeur ; le « ＋ » est à côté du compte (A2067 : « Chocs déliv… »).
                VStack(alignment: .leading, spacing: 0) {
                    Text(x.nom).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.ink)
                    HStack(spacing: 4) {
                        VStack(alignment: .leading, spacing: 0) { compte(x, 27); EtatGeste(g: x) }
                        Spacer(minLength: 0)
                        plus
                    }
                }
            } else {
                // L'îlot déplié n'a pas trois lignes de haut : le compte et l'état se partagent la seconde.
                HStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(x.nom).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.ink)
                        HStack(alignment: .firstTextBaseline, spacing: 5) { compte(x, 20).fixedSize(); EtatGeste(g: x) }
                    }
                    Spacer(minLength: 0)
                    plus
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.75)
        .padding(.leading, 12).padding(.trailing, 9)
        .frame(maxWidth: .infinity, minHeight: haut, maxHeight: haut)
        .background(x.pret ? Color.Contrat.primarySoft : Color.Contrat.amb2, in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
    }
}

/// « Vu » (A2064) : à l'échéance, tout le haut de la carte se touche, et le dit à gauche. Appuis bloqués : rien.
private struct BoutonVu<Contenu: View>: View {
    let v: Lu
    @ViewBuilder let contenu: Contenu
    var body: some View {
        if let h = v.aVoir, !v.bloque {
            Button(intent: v.agir(.vu, h)) { contenu }.buttonStyle(.plain)
                .accessibilityLabel("Vu : \(v.lignes.bas)").accessibilityHint("Arrête l’alarme de ce minuteur")
        } else { contenu }
    }
}

/// L'anneau, et à l'échéance le « ✓ Vu » à sa place.
private struct TeteTemps: View {
    let v: Lu
    let taille: CGFloat
    var body: some View {
        if v.ambre, !v.bloque {
            VStack(spacing: 0) {
                Image(systemName: "checkmark").font(.system(size: taille * 0.34, weight: .bold))
                Text("Vu").font(.system(size: taille * 0.3, weight: .bold))
            }
            .foregroundStyle(Color.Contrat.warnSoft)
            .frame(width: taille, height: taille)
            .background(Color.Contrat.warnLine, in: .circle)
        } else { AnneauTemps(v: v, taille: taille) }
    }
}

/// La case du cycle, à droite des gestes (A2065) : le mot d'arrêt de l'auteur (« RACS »), qui demande confirmation, ou celui de
/// reprise (« Nouvel arrêt ») une fois le cycle arrêté : au même endroit, d'un seul toucher. Avant le premier cycle, « Démarrer »,
/// en bleu : c'est l'action attendue (A2068).
private struct CaseCycle: View {
    let v: Lu
    /// La hauteur de la rangée du bas : gestes, case du cycle, confirmation.
    static let haut: CGFloat = 80
    static func montree(_ v: Lu) -> Bool { !v.bloque && (v.o.peutArreter || v.o.peutDemarrer || v.o.phase == .arrete) }
    var body: some View {
        if Self.montree(v) {
            let arrete = v.o.phase == .arrete, pret = v.o.peutDemarrer
            Button(intent: v.agir(pret ? .demarrer : arrete ? .reprendre : .demander)) {
                VStack(spacing: 4) {
                    Image(systemName: pret ? "play.fill" : arrete ? "arrow.counterclockwise" : "stop.fill").font(.system(size: 17, weight: .bold))
                    Text(mot).font(.system(size: 14, weight: .bold)).lineLimit(pret ? 1 : 3).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                }
                .foregroundStyle(pret ? Color.Contrat.onPrimary : Color.Contrat.ink)
                .padding(.horizontal, 4)
                .frame(width: 66, height: Self.haut)
                .background(pret ? Color.Contrat.act : Color.Contrat.amb2, in: .rect(cornerRadius: 20))
                .contentShape(.rect(cornerRadius: 20))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(pret ? "Démarrer : \(v.o.tete)" : arrete ? mot : "\(mot), à confirmer")
        }
    }
    private var mot: String { v.o.peutDemarrer ? "Démarrer" : v.o.phase == .arrete ? (v.o.reprise.isEmpty ? "Reprise" : v.o.reprise) : v.o.arret }
}

/// La confirmation prend toute la rangée. « Annuler » est là où était « RACS », sous le doigt : un double appui n'arrête rien.
private struct ConfirmerArret: View {
    let v: Lu
    let demande: Date
    var body: some View {
        HStack(spacing: 10) {
            Button(intent: v.agir(.confirmer, demande)) {
                VStack(spacing: 6) {
                    Text("Confirmer\u{00A0}: \(v.o.arret)").font(.system(size: 19, weight: .bold)).lineLimit(2).minimumScaleFactor(0.7)
                    ProgressView(timerInterval: demande...demande.addingTimeInterval(DemandeArret.duree), countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
                        .progressViewStyle(.linear).tint(Color.Contrat.onPrimary).frame(maxWidth: 130)
                }
                .foregroundStyle(Color.Contrat.onPrimary)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: CaseCycle.haut, maxHeight: CaseCycle.haut)
                .background(Color.Contrat.act, in: .rect(cornerRadius: 20))
                .contentShape(.rect(cornerRadius: 20))
            }
            .accessibilityLabel("Confirmer : \(v.o.arret)")
            Button(intent: v.agir(.annuler)) {
                Text("Annuler").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.ink)
                    .frame(width: 100, height: CaseCycle.haut)
                    .background(Color.Contrat.amb2, in: .rect(cornerRadius: 20))
                    .contentShape(.rect(cornerRadius: 20))
            }
        }
        .buttonStyle(.plain)
    }
}

/// Une aide qui ne compte aucun geste laisse libre la place des « ＋ » : le parcours s'y met (A2063). Un point par passage
/// fait, le bloc où l'on est, et la suite. Il se lit ; toucher la carte ouvre l'app, comme partout ailleurs.
private struct FilActivite: View {
    let v: Lu
    var body: some View {
        if !v.o.bloc.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    // Quatre points au plus : au-delà, ils prendraient la place du titre.
                    ForEach(0..<min(4, v.o.passes), id: \.self) { _ in
                        Circle().fill(Color.Contrat.ink2).frame(width: 9, height: 9)
                        Capsule().fill(Color.Contrat.ink2.opacity(0.45)).frame(width: 9, height: 2)
                    }
                    Text(v.o.bloc).font(.system(size: 16, weight: .semibold)).lineLimit(2).minimumScaleFactor(0.8)
                        .foregroundStyle(Color.Contrat.onPrimary)
                        .padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: 36)
                        .background(Color.Contrat.act, in: .rect(cornerRadius: 18))
                }
                if !v.o.ensuite.isEmpty {
                    Text("Ensuite\u{00A0}: \(Text(v.o.ensuite).fontWeight(.semibold))").font(.system(size: 14))
                        .foregroundStyle(Color.Contrat.ink2).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Vous êtes à : \(v.o.bloc)" + (v.o.ensuite.isEmpty ? "" : ". Ensuite : \(v.o.ensuite)"))
        }
    }
}

/// « maintenant », « il y a 0:35 », « dans 2:10 ».
private struct EtatGeste: View {
    let g: CoupDOeil.Geste
    var body: some View {
        Group {
            if g.pret {
                Text("maintenant").fontWeight(.semibold).foregroundStyle(Color.Contrat.act)
            } else if let a = g.attendu, a > .now {
                Text("dans \(Text(timerInterval: min(Date.now, a)...a, countsDown: true))").foregroundStyle(Color.Contrat.ink2)
            } else if let d = g.dernier {
                Text("il y a \(Text(d, style: .timer))").foregroundStyle(Color.Contrat.ink2)
            } else {
                Text("pas encore").foregroundStyle(Color.Contrat.ink2)
            }
        }
        .font(.system(size: 13)).monospacedDigit()
    }
}

/// Le logo de l'app, dont l'arc se vide tout seul. Le système n'anime dans une activité que ses propres jauges : celle-ci
/// est tournée d'un quart de tour (l'arc du logo part de trois heures), compte sur 360° un temps qui n'en occupe que 300,
/// et se découpe à la forme exacte de l'arc. À l'échéance, tout est plein et ambre, sans coche.
struct AnneauTemps: View {
    let v: Lu
    let taille: CGFloat

    var body: some View {
        if v.du == nil, v.o.phase == .marche, let fin = v.o.fin {
            let w = AnneauSession.trait(taille), k = taille / 504
            ZStack {
                ProgressView(timerInterval: fin.addingTimeInterval(-max(1, v.o.duree) * 1.2)...fin, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
                    .progressViewStyle(.circular).tint(Color.Contrat.ok)
                    .frame(width: (416 + w) * k, height: (416 + w) * k)
                    .rotationEffect(.degrees(90))
                    .offset(x: -16 * k, y: 24 * k)
                    .frame(width: taille, height: taille)
                    .mask { AnneauMarque().stroke(.black, lineWidth: w * k) }
                PoussoirMarque(trait: w).fill(Color.Contrat.ink)
                CocheMarque().stroke(Color.Contrat.ink, style: StrokeStyle(lineWidth: (w - 4) * k, lineJoin: .bevel))
            }
            .frame(width: taille, height: taille)
            .accessibilityHidden(true)
        } else {
            AnneauSession(part: v.o.phase == .pause && v.o.duree > 0 ? v.o.fige / v.o.duree : nil, echu: v.du != nil, taille: taille, logo: true)
        }
    }
}
