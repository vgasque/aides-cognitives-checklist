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
                DynamicIslandExpandedRegion(.leading) { AnneauTemps(v: v, taille: 44).padding(.leading, 4) }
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
            .keylineTint(v.du == nil ? Color.Contrat.ok : Color.Contrat.warnLine)
        }
        // L'Apple Watch (lot 12, A2021) : la même activité dans la Smart Stack du poignet, en petit.
        .supplementalActivityFamilies([.small, .medium])
    }
}

/// Ce que l'activité lit : l'état envoyé par l'app, et l'échéance passée depuis.
struct Lu {
    let o: CoupDOeil
    let attributs: ActiviteSession
    /// L'échéance à dire, nil sinon.
    let du: Date?
    let bloque: Bool

    init(_ c: ActivityViewContext<ActiviteSession>) {
        o = c.state.oeil; attributs = c.attributes; bloque = c.state.bloque
        du = o.echeance ?? c.state.annonce ?? (c.isStale && o.phase == .marche ? o.fin : nil)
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

    private func grande(_ v: Lu) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 11) {
                AnneauTemps(v: v, taille: 50)
                MotsActivite(v: v).frame(maxWidth: .infinity, alignment: .leading)
                TempsActivite(v: v, corps: 42, depuis: true)
            }
            .padding(.horizontal, 7)
            if v.o.gestes.isEmpty {
                FilActivite(v: v).padding(.horizontal, 7)
            } else {
                GestesActivite(v: v, haut: 84)
            }
        }
        .padding(.horizontal, 6).padding(.top, 10).padding(.bottom, v.o.gestes.isEmpty ? 12 : 6)
        .dynamicTypeSize(...DynamicTypeSize.large)
        .activityBackgroundTint(v.du == nil ? Color.Contrat.work : Color.Contrat.warnSoft)
        .activitySystemActionForegroundColor(Color.Contrat.ink)
    }

    private func petite(_ v: Lu) -> some View {
        let pret = v.o.gestes.first(where: \.pret)
        let l = v.o.lignes(du: v.du)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                AnneauTemps(v: v, taille: 32)
                VStack(alignment: .leading, spacing: 0) {
                    Text(l.haut).font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(v.du == nil ? Color.Contrat.ink2 : Color.Contrat.warnLine).lineLimit(1).minimumScaleFactor(0.85)
                    TempsActivite(v: v, corps: 30, aligne: .leading)
                }
            }
            // Une échéance passe avant un geste : c'est elle qu'il faut lire.
            Text(v.du == nil ? pret.map { $0.nom + "\u{00A0}: maintenant" } ?? l.bas : l.bas)
                .font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(v.du != nil ? Color.Contrat.warnLine : pret != nil ? Color.Contrat.act : Color.Contrat.ink)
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
        let l = v.o.gestes.isEmpty && v.du == nil ? sansGeste : v.o.lignes(du: v.du)
        VStack(alignment: .leading, spacing: 1) {
            Text(aide + l.haut).font(.system(size: 13, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.85)
                .foregroundStyle(v.du != nil ? Color.Contrat.warnLine : v.o.phase == .marche || v.o.phase == .arrete ? Color.Contrat.ok : Color.Contrat.ink2)
            Text(l.bas).font(.system(size: bas, weight: .semibold)).lineLimit(2).minimumScaleFactor(0.8)
                .foregroundStyle(v.du != nil ? Color.Contrat.warnLine : Color.Contrat.ink)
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
        (v.o.exercice ? "Exercice · " : "") + (v.du == nil && !v.o.gestes.isEmpty && v.attributs.titre.count <= 8 ? v.attributs.titre + " · " : "")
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
        VStack(alignment: bord, spacing: 0) {
            if v.du != nil && depuis { Text("depuis").font(.system(size: 13, weight: .semibold)).fixedSize() }
            HStack(spacing: 2) {
                if v.du != nil && signe { Text("△").fixedSize() }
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
    var body: some View {
        if !v.o.gestes.isEmpty {
            // L'ordre de l'aide, toujours le même : une tuile qui changerait de place se toucherait par erreur.
            let g = Array(v.o.gestes.prefix(2))
            HStack(spacing: 10) {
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

    private func tuile(_ x: CoupDOeil.Geste) -> some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 0) {
                Text(x.nom).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.Contrat.ink)
                if haut > 80 {
                    compte(x, 27)
                    EtatGeste(g: x)
                } else {
                    // L'îlot déplié n'a pas trois lignes de haut : le compte et l'état se partagent la seconde.
                    HStack(alignment: .firstTextBaseline, spacing: 5) { compte(x, 20).fixedSize(); EtatGeste(g: x) }
                }
            }
            .lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            if v.bloque {
                Image(systemName: "lock.fill").font(.system(size: 17)).foregroundStyle(Color.Contrat.ink2).padding(.trailing, 6)
            } else {
                Image(systemName: "plus").font(.system(size: 21, weight: .bold)).foregroundStyle(Color.Contrat.onPrimary)
                    .frame(width: 44, height: 44).background(Color.Contrat.act, in: .circle)
            }
        }
        .padding(.leading, 12).padding(.trailing, 9)
        .frame(maxWidth: .infinity, minHeight: haut, maxHeight: haut)
        .background(x.pret ? Color.Contrat.primarySoft : Color.Contrat.amb2, in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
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
                Text("dans \(Text(timerInterval: Date.now...a, countsDown: true))").foregroundStyle(Color.Contrat.ink2)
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
