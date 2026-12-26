import SwiftUI
import WidgetKit
import ActivityKit

/// L'extension de widgets : l'activité en direct d'une session (écran verrouillé, Dynamic Island).
@main
struct AidesActiviteBundle: WidgetBundle {
    var body: some Widget { ActiviteSessionWidget() }
}

struct ActiviteSessionWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ActiviteSession.self) { ctx in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(ctx.attributes.titre).font(.headline).lineLimit(1)
                    if ctx.state.exercice { Text("· exercice").font(.subheadline).foregroundStyle(.secondary) }
                    Spacer()
                    if ctx.state.cycle > 0 { Text("Cycle \(ctx.state.cycle)").font(.subheadline.weight(.semibold)) }
                }
                if !ctx.state.bloc.isEmpty { Text(ctx.state.bloc).font(.subheadline).foregroundStyle(.secondary).lineLimit(1) }
                if let fin = ctx.state.fin, fin > .now {
                    HStack(alignment: .firstTextBaseline) {
                        Text(ctx.state.mot.isEmpty ? (ctx.state.minuteur ?? "Minuteur") : "\(ctx.state.mot) dans")
                            .font(.subheadline)
                        Spacer()
                        Text(timerInterval: Date.now...fin, countsDown: true)
                            .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .padding()
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(ctx.attributes.titre).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let fin = ctx.state.fin, fin > .now {
                        Text(timerInterval: Date.now...fin, countsDown: true).monospacedDigit().font(.title2.weight(.bold))
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(ctx.state.mot.isEmpty ? ctx.state.bloc : "\(ctx.state.mot) · \(ctx.state.bloc)").font(.subheadline).lineLimit(1)
                }
            } compactLeading: {
                Image(systemName: "waveform.path.ecg")
            } compactTrailing: {
                if let fin = ctx.state.fin, fin > .now {
                    Text(timerInterval: Date.now...fin, countsDown: true).monospacedDigit().frame(maxWidth: 52)
                } else if ctx.state.cycle > 0 {
                    Text("C\(ctx.state.cycle)")
                }
            } minimal: {
                Image(systemName: "waveform.path.ecg")
            }
        }
    }
}
