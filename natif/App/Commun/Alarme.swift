import Foundation
#if canImport(AudioToolbox)
import AudioToolbox
#endif
#if os(watchOS)
import WatchKit
#endif

/// Le signal d'échéance d'un minuteur. Lot 0 : son et vibration système quand l'app est au
/// premier plan. Les notifications locales (app en arrière-plan, écran verrouillé) et l'activité
/// en direct sur l'écran verrouillé arrivent au lot 2.
enum Alarme {
    static func sonner() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.notification)
        #elseif os(iOS)
        AudioServicesPlayAlertSound(SystemSoundID(1005))
        #elseif os(macOS)
        AudioServicesPlayAlertSound(kSystemSoundID_UserPreferredAlert)
        #endif
    }
}
