import CoreHaptics
import UIKit

enum HapticKind {
    case tap, land(Double), dash(Int), hook, hit, burst, pickup, spark, checkpoint, victory
}

/// Vibration through Core Haptics, with the simpler UIKit generators on devices without it.
final class Haptics {
    static let shared = Haptics()

    var enabled = true
    private var engine: CHHapticEngine?
    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    private init() {}

    func prepare() {
        guard supported, engine == nil else { return }
        do {
            let e = try CHHapticEngine()
            e.isAutoShutdownEnabled = true
            e.playsHapticsOnly = true
            e.resetHandler = { [weak self] in try? self?.engine?.start() }
            e.stoppedHandler = { _ in }
            try e.start()
            engine = e
        } catch {
            engine = nil
        }
    }

    func play(_ kind: HapticKind) {
        guard enabled else { return }
        guard supported, let engine else {
            fallback(kind)
            return
        }
        var events: [CHHapticEvent] = []
        func beat(_ intensity: Double, _ sharpness: Double, at time: Double = 0) {
            events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(sharpness)),
            ], relativeTime: time))
        }
        switch kind {
        case .tap: beat(0.35, 0.6)
        case .land(let impact): beat(min(1, 0.25 + impact / 900), 0.25)
        case .dash(let level): beat(0.5 + 0.16 * Double(level), 0.5)
        case .hook: beat(0.6, 0.9)
        case .hit: beat(1, 0.4); beat(0.6, 0.2, at: 0.08)
        case .burst: beat(0.9, 0.8)
        case .pickup: beat(0.2, 0.9)
        case .spark: beat(0.5, 0.9); beat(0.8, 1, at: 0.1)
        case .checkpoint: beat(0.5, 0.5); beat(0.7, 0.7, at: 0.13)
        case .victory: beat(0.6, 0.5); beat(0.7, 0.6, at: 0.12); beat(0.8, 0.7, at: 0.24); beat(1, 0.9, at: 0.42)
        }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            try engine.start()
            try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch {
            fallback(kind)
        }
    }

    private func fallback(_ kind: HapticKind) {
        switch kind {
        case .hit, .burst, .dash: heavy.impactOccurred()
        case .victory, .spark, .checkpoint: notice.notificationOccurred(.success)
        case .pickup: break
        default: light.impactOccurred()
        }
    }
}
