import Foundation
import AVFoundation

/// LES SONS DE LA SESSION (A1179, A1189, A1190, A1233) : une sortie, un volume.
///
/// Le signal d'avant (« ti-ti », deux notes brèves à 660 Hz), la fin d'un minuteur (les mêmes deux notes résolues par
/// une note tenue à 880 Hz, « ti-ti-taaa ») et le métronome (un clic carré à 1 000 Hz) sont synthétisés une fois, aux
/// valeurs de la PWA. Le métronome est UN tampon de la durée exacte d'un battement, joué en boucle par le moteur audio :
/// il ne dérive pas, et il bat écran verrouillé. Il ne mesure rien et ne juge rien : une cadence écrite par l'auteur.
///
/// Sur iPhone la session audio est « lecture » : l'interrupteur silencieux ne tait ni le métronome, ni le signal, ni
/// l'alarme (A1190). Au retour d'une autre app, le moteur interrompu est refait (A1189, A1233).
@MainActor
final class Son {
    static let partage = Son()

    /// `SON_VOL` : la crête commune du signal d'avant et de la fin.
    static let volume: Float = 0.7
    /// `METRO_VOL`.
    static let volumeMetronome: Float = 0.7

    let moteur = AVAudioEngine()
    private let signaux = AVAudioPlayerNode()
    private let battements = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var branche = false
    private var observateurs: [NSObjectProtocol] = []

    /// Le minuteur dont le métronome est DEMANDÉ, et sa cadence. Il le reste pendant une coupure (un appel, un casque qui
    /// se connecte) : c'est ce qui le fait repartir ensuite. `bat` dit s'il s'entend.
    private(set) var metronome: (minuteur: String, bpm: Int)?
    var bat: Bool { metronome != nil && moteur.isRunning && battements.isPlaying }
    /// Entre le début et la fin d'une interruption (un appel) : rien ne repart de soi-même, pas par-dessus la voix.
    private var interrompu = false

    private init() {
        let nc = NotificationCenter.default
        #if os(iOS) || os(watchOS)
        observateurs.append(nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { n in
            let debut = (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.began.rawValue
            MainActor.assumeIsolated { Son.partage.interruption(debut: debut) }
        })
        observateurs.append(nc.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { Son.partage.refaire() }
        })
        #endif
        // Un casque se connecte ou se coupe : le moteur s'arrête de lui-même, et personne ne le relançait.
        observateurs.append(nc.addObserver(forName: .AVAudioEngineConfigurationChange, object: moteur, queue: .main) { _ in
            MainActor.assumeIsolated { if !Son.partage.moteur.isRunning { Son.partage.refaire() } }
        })
    }

    // MARK: - Ce qu'on entend

    /// Le signal d'avant : deux notes brèves (`bipCourt`).
    func signalAvant() { jouer(Self.notes(format: format, deux: true, tenue: false)) }

    /// La fin d'un minuteur : « ti-ti-taaa » (`beep`).
    func fin() { jouer(Self.notes(format: format, deux: true, tenue: true)) }

    /// Le métronome du cycle : il bat tant qu'on ne l'arrête pas ; changer de cadence le refait.
    func battre(_ minuteur: String, bpm: Int) {
        guard (60...160).contains(bpm) else { return }
        if let m = metronome, m.minuteur == minuteur, m.bpm == bpm, bat { return }
        metronome = (minuteur, bpm)
        if preparer() { poserBattements() }
    }

    func arreterMetronome() {
        battements.stop()
        metronome = nil
    }

    /// Au retour au premier plan : le système ne promet pas d'annoncer la fin d'une interruption.
    func auPremierPlan() {
        interrompu = false
        if metronome != nil && !bat { refaire() }
    }

    // MARK: - Le moteur

    private func poserBattements() {
        guard let m = metronome else { return }
        battements.stop()
        battements.scheduleBuffer(Self.clic(format: format, bpm: m.bpm), at: nil, options: .loops)
        battements.play()
    }

    private func jouer(_ tampon: AVAudioPCMBuffer) {
        let relance = !moteur.isRunning
        guard preparer() else { return }
        // Un moteur qui s'est arrêté laisse ses lecteurs « en lecture » : ils repartent de zéro, le métronome avec.
        if relance { signaux.stop(); if metronome != nil && !interrompu { poserBattements() } }
        signaux.scheduleBuffer(tampon, at: nil)
        if !signaux.isPlaying { signaux.play() }
    }

    @discardableResult
    private func preparer() -> Bool {
        #if os(iOS) || os(watchOS)
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? s.setActive(true)
        #endif
        if !branche {
            if signaux.engine == nil { moteur.attach(signaux) }
            if battements.engine == nil { moteur.attach(battements) }
            moteur.connect(signaux, to: moteur.mainMixerNode, format: format)
            moteur.connect(battements, to: moteur.mainMixerNode, format: format)
            branche = true
        }
        if !moteur.isRunning {
            do { try moteur.start() } catch { return false }
        }
        return true
    }

    private func interruption(debut: Bool) {
        interrompu = debut
        if debut { battements.stop(); signaux.stop() } else { refaire() }
    }

    /// Un moteur arrêté par le système (appel, casque, autre app) : rebranché et relancé, le métronome repart s'il battait.
    private func refaire() {
        battements.stop(); signaux.stop()
        moteur.stop()
        branche = false
        if metronome != nil && !interrompu, preparer() { poserBattements() }
    }

    // MARK: - Synthèse (valeurs de la PWA)

    /// Deux notes de 140 ms à 660 Hz espacées de 220 ms ; puis, si `tenue`, une note à 880 Hz tenue 1,6 s.
    static func notes(format: AVAudioFormat, deux: Bool, tenue: Bool) -> AVAudioPCMBuffer {
        let sr = format.sampleRate
        let longueur = tenue ? 0.44 + 1.62 : 0.44
        let n = AVAudioFrameCount(longueur * sr)
        let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        b.frameLength = n
        let x = b.floatChannelData![0]
        for i in 0..<Int(n) {
            let t = Double(i) / sr
            var v: Double = 0
            for k in 0..<(deux ? 2 : 1) {
                let t0 = Double(k) * 0.22, u = t - t0
                if u >= 0 && u < 0.16 { v += enveloppe(u, attaque: 0.01, fin: 0.14) * sin(2 * .pi * 660 * u) }
            }
            if tenue {
                let u = t - 0.44
                if u >= 0 && u < 1.62 {
                    let e: Double = u < 0.02 ? u / 0.02 : (u < 1.4 ? 1 - 0.2 * (u - 0.02) / 1.38 : 0.8 * exp(-(u - 1.4) * 40))
                    v += e * sin(2 * .pi * 880 * u)
                }
            }
            x[i] = Float(v) * volume
        }
        return b
    }

    /// Un battement : un clic carré à 1 000 Hz (4 ms d'attaque, 70 ms de chute), puis le silence jusqu'au suivant.
    static func clic(format: AVAudioFormat, bpm: Int) -> AVAudioPCMBuffer {
        let sr = format.sampleRate
        let n = AVAudioFrameCount((60.0 / Double(bpm)) * sr)
        let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n)!
        b.frameLength = n
        let x = b.floatChannelData![0]
        for i in 0..<Int(n) {
            let u = Double(i) / sr
            guard u < 0.08 else { x[i] = 0; continue }
            let carre: Double = sin(2 * .pi * 1000 * u) >= 0 ? 1 : -1
            x[i] = Float(enveloppe(u, attaque: 0.004, fin: 0.07) * carre * 0.5) * volumeMetronome
        }
        return b
    }

    /// Montée linéaire puis chute exponentielle jusqu'à ~0 à `fin`.
    static func enveloppe(_ u: Double, attaque: Double, fin: Double) -> Double {
        if u < attaque { return u / attaque }
        if u >= fin { return 0 }
        return exp(-9.2 * (u - attaque) / (fin - attaque))   // 1 → 1e-4
    }
}
