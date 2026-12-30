import Foundation

/// Builds every sound from arithmetic. Nothing here touches the audio hardware, so it can run on any queue.
enum Synth {
    static let rate = 44_100.0

    static func hz(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }

    /// Renders `seconds` of sound from a function of time.
    static func render(_ seconds: Double, _ f: (Double) -> Double) -> [Float] {
        let n = Int(seconds * rate)
        var out = [Float](repeating: 0, count: n)
        for i in 0..<n { out[i] = Float(f(Double(i) / rate)) }
        return out
    }

    /// Fast attack, exponential decay.
    static func env(_ t: Double, attack: Double = 0.004, decay: Double) -> Double {
        t < attack ? t / attack : exp(-(t - attack) / decay)
    }

    static func sine(_ phase: Double) -> Double { sin(2 * .pi * phase) }
    static func tri(_ phase: Double) -> Double { 4 * abs(phase - (phase + 0.5).rounded(.down)) - 1 }
    static func saw(_ phase: Double) -> Double { 2 * (phase - (phase + 0.5).rounded(.down)) }

    /// A sweep from f0 to f1 over `seconds`, as a phase accumulator.
    static func sweep(_ seconds: Double, from f0: Double, to f1: Double, shape: (Double) -> Double = sine,
                      decay: Double, gain: Double = 1) -> [Float] {
        var phase = 0.0
        let n = Int(seconds * rate)
        var out = [Float](repeating: 0, count: n)
        for i in 0..<n {
            let k = Double(i) / Double(max(1, n - 1))
            let f = f0 * pow(f1 / f0, k)
            phase += f / rate
            let t = Double(i) / rate
            let fade = min(1, Double(n - i) / (0.01 * rate))
            out[i] = Float(shape(phase) * env(t, decay: decay) * gain * fade)
        }
        return out
    }

    /// Filtered noise: `colour` near 0 is a dull thump, near 1 a bright hiss.
    static func noise(_ seconds: Double, colour: Double, decay: Double, gain: Double = 1, seed: UInt64 = 5) -> [Float] {
        var rng = SeededRandom(seed: seed)
        var low = 0.0
        let n = Int(seconds * rate)
        var out = [Float](repeating: 0, count: n)
        for i in 0..<n {
            let white = rng.range(-1, 1)
            low += (white - low) * colour
            let t = Double(i) / rate
            let fade = min(1, Double(n - i) / (0.01 * rate))
            out[i] = Float(low * env(t, attack: 0.002, decay: decay) * gain * fade)
        }
        return out
    }

    /// A plucked string (Karplus-Strong), the voice of the guitar.
    static func pluck(_ midi: Double, seconds: Double, bright: Double = 0.5, gain: Double = 1, seed: UInt64 = 3) -> [Float] {
        let period = max(2, Int(rate / hz(midi)))
        var rng = SeededRandom(seed: seed &+ UInt64(midi * 10))
        var line = [Double](repeating: 0, count: period)
        var last = 0.0
        for i in 0..<period {
            // Soften the initial burst so low notes are round rather than harsh.
            let white = rng.range(-1, 1)
            last += (white - last) * (0.35 + 0.6 * bright)
            line[i] = last
        }
        let n = Int(seconds * rate)
        var out = [Float](repeating: 0, count: n)
        var idx = 0
        let damp = 0.996 - 0.004 * (1 - bright)
        for i in 0..<n {
            let next = (idx + 1) % period
            let v = line[idx]
            line[idx] = (line[idx] + line[next]) * 0.5 * damp
            idx = next
            let fade = min(1, Double(n - i) / (0.02 * rate))
            out[i] = Float(v * gain * fade)
        }
        return out
    }

    /// A soft bell: a sine with a few harmonics that die away at different speeds.
    static func bell(_ midi: Double, seconds: Double, gain: Double = 1) -> [Float] {
        let f = hz(midi)
        return render(seconds) { t in
            let fade = min(1, (seconds - t) / 0.02)
            return (sine(f * t) * env(t, decay: seconds * 0.35)
                + 0.4 * sine(2 * f * t) * env(t, decay: seconds * 0.2)
                + 0.2 * sine(3.01 * f * t) * env(t, decay: seconds * 0.12)) * gain * 0.6 * fade
        }
    }

    /// Reeds with a slow tremolo, the voice of the accordion.
    static func reed(_ midi: Double, seconds: Double, gain: Double = 1) -> [Float] {
        let f = hz(midi)
        var low = 0.0
        return render(seconds) { t in
            let raw = saw(f * t) * 0.5 + saw(f * 1.006 * t) * 0.5 + 0.3 * tri(2 * f * t)
            low += (raw - low) * 0.18
            let swell = min(1, t / 0.06) * min(1, (seconds - t) / 0.09)
            let tremolo = 0.85 + 0.15 * sine(5.5 * t)
            return low * swell * tremolo * gain * 0.5
        }
    }

    static func mix(_ parts: [(offset: Double, samples: [Float])], seconds: Double? = nil) -> [Float] {
        let length = parts.map { Int($0.offset * rate) + $0.samples.count }.max() ?? 0
        var out = [Float](repeating: 0, count: seconds.map { Int($0 * rate) } ?? length)
        for part in parts {
            let start = Int(part.offset * rate)
            for (i, v) in part.samples.enumerated() where start + i < out.count { out[start + i] += v }
        }
        return out
    }

    /// Adds a note into a loop, wrapping its tail around to the start so the loop has no seam.
    static func addLooped(_ note: [Float], into loop: inout [Float], at seconds: Double) {
        guard !loop.isEmpty else { return }
        var i = Int(seconds * rate) % loop.count
        for v in note {
            loop[i] += v
            i += 1
            if i == loop.count { i = 0 }
        }
    }

    static func limit(_ samples: inout [Float], peak: Float = 0.9) {
        var top: Float = 0
        for v in samples { top = max(top, abs(v)) }
        guard top > peak else { return }
        let k = peak / top
        for i in samples.indices { samples[i] *= k }
    }
}

enum SoundEffect: Hashable {
    case jump, wallJump, land, bump, roll, dashCharge(Int), dashRelease, hook, hookRelease, grip, burst, burstDenied
    case hurt, respawn, chestnut(Int), burr, spark, checkpoint, spring, enemyDefeated, enemyAlert, goal
    case quillGrown, power, flowUp(Int), tap, back, step

    static var all: [SoundEffect] {
        var list: [SoundEffect] = [.jump, .wallJump, .land, .bump, .roll, .dashRelease, .hook, .hookRelease, .grip, .burst,
                                   .burstDenied, .hurt, .respawn, .burr, .spark, .checkpoint, .spring, .enemyDefeated,
                                   .enemyAlert, .goal, .quillGrown, .power, .tap, .back, .step]
        list += (1...3).map { .dashCharge($0) }
        list += (0..<SoundEffect.scale.count).map { .chestnut($0) }
        list += (2...4).map { .flowUp($0) }
        return list
    }

    /// Chestnuts picked up in a row climb this scale: D major pentatonic over two octaves.
    static let scale: [Double] = [74, 76, 78, 81, 83, 86, 88, 90, 93, 95]

    func samples() -> [Float] {
        var out: [Float]
        switch self {
        case .jump:
            out = Synth.sweep(0.16, from: 330, to: 640, shape: Synth.tri, decay: 0.09, gain: 0.5)
        case .wallJump:
            out = Synth.mix([(0, Synth.sweep(0.16, from: 420, to: 820, shape: Synth.tri, decay: 0.09, gain: 0.45)),
                             (0, Synth.noise(0.05, colour: 0.5, decay: 0.02, gain: 0.3))])
        case .land:
            out = Synth.mix([(0, Synth.noise(0.1, colour: 0.08, decay: 0.035, gain: 1.6)),
                             (0, Synth.sweep(0.1, from: 120, to: 70, decay: 0.04, gain: 0.5))])
        case .bump:
            out = Synth.mix([(0, Synth.noise(0.12, colour: 0.12, decay: 0.04, gain: 1.6)),
                             (0, Synth.sweep(0.14, from: 160, to: 60, decay: 0.05, gain: 0.7))])
        case .roll:
            out = Synth.sweep(0.2, from: 180, to: 420, shape: Synth.saw, decay: 0.1, gain: 0.22)
        case .dashCharge(let level):
            let f = [300.0, 400, 540][max(0, min(2, level - 1))]
            out = Synth.sweep(0.12, from: f, to: f * 1.5, shape: Synth.tri, decay: 0.07, gain: 0.45)
        case .dashRelease:
            out = Synth.mix([(0, Synth.noise(0.32, colour: 0.4, decay: 0.12, gain: 0.7, seed: 9)),
                             (0, Synth.sweep(0.3, from: 700, to: 180, shape: Synth.saw, decay: 0.12, gain: 0.25))])
        case .hook:
            out = Synth.mix([(0, Synth.pluck(81, seconds: 0.3, bright: 0.9, gain: 0.6)),
                             (0, Synth.noise(0.04, colour: 0.7, decay: 0.015, gain: 0.35))])
        case .hookRelease:
            out = Synth.noise(0.2, colour: 0.3, decay: 0.08, gain: 0.5, seed: 11)
        case .grip:
            out = Synth.mix([(0, Synth.noise(0.06, colour: 0.25, decay: 0.02, gain: 1.0)),
                             (0, Synth.sweep(0.08, from: 240, to: 180, decay: 0.03, gain: 0.5))])
        case .burst:
            out = Synth.mix([(0, Synth.noise(0.3, colour: 0.6, decay: 0.09, gain: 0.7, seed: 13)),
                             (0, Synth.bell(86, seconds: 0.4, gain: 0.5)), (0.02, Synth.bell(93, seconds: 0.4, gain: 0.4))])
        case .burstDenied:
            out = Synth.sweep(0.12, from: 200, to: 150, shape: Synth.tri, decay: 0.06, gain: 0.4)
        case .hurt:
            out = Synth.mix([(0, Synth.sweep(0.14, from: 420, to: 300, shape: Synth.saw, decay: 0.08, gain: 0.3)),
                             (0.1, Synth.sweep(0.2, from: 300, to: 160, shape: Synth.saw, decay: 0.1, gain: 0.3))])
        case .respawn:
            out = Synth.mix([(0, Synth.bell(69, seconds: 0.3, gain: 0.4)), (0.12, Synth.bell(74, seconds: 0.4, gain: 0.4))])
        case .chestnut(let n):
            let note = SoundEffect.scale[max(0, min(SoundEffect.scale.count - 1, n))]
            out = Synth.mix([(0, Synth.bell(note, seconds: 0.22, gain: 0.5)),
                             (0, Synth.pluck(note - 12, seconds: 0.18, bright: 0.8, gain: 0.25))])
        case .burr:
            out = Synth.mix([(0, Synth.noise(0.12, colour: 0.7, decay: 0.04, gain: 0.5, seed: 17)),
                             (0.03, Synth.bell(74, seconds: 0.2, gain: 0.4)), (0.09, Synth.bell(78, seconds: 0.2, gain: 0.4)),
                             (0.15, Synth.bell(81, seconds: 0.3, gain: 0.4))])
        case .spark:
            out = Synth.mix([(0, Synth.bell(74, seconds: 0.5, gain: 0.4)), (0.08, Synth.bell(78, seconds: 0.5, gain: 0.4)),
                             (0.16, Synth.bell(81, seconds: 0.5, gain: 0.4)), (0.24, Synth.bell(86, seconds: 0.9, gain: 0.5))])
        case .checkpoint:
            out = Synth.mix([(0, Synth.bell(69, seconds: 0.4, gain: 0.45)), (0.13, Synth.bell(74, seconds: 0.6, gain: 0.45))])
        case .spring:
            out = Synth.sweep(0.28, from: 190, to: 560, shape: Synth.tri, decay: 0.13, gain: 0.5)
        case .enemyDefeated:
            out = Synth.mix([(0, Synth.render(0.3) { t in
                (Synth.sine(520 * t) + 0.6 * Synth.sine(1435 * t) + 0.35 * Synth.sine(2808 * t)) * Synth.env(t, decay: 0.07) * 0.3
            }), (0, Synth.noise(0.06, colour: 0.8, decay: 0.02, gain: 0.3, seed: 19)),
            (0.09, Synth.pluck(86, seconds: 0.15, bright: 1, gain: 0.3))])
        case .enemyAlert:
            out = Synth.mix([(0, Synth.sweep(0.07, from: 880, to: 880, shape: Synth.tri, decay: 0.05, gain: 0.3)),
                             (0.09, Synth.sweep(0.07, from: 1100, to: 1100, shape: Synth.tri, decay: 0.05, gain: 0.3))])
        case .goal:
            let notes: [(Double, Double)] = [(0, 74), (0.12, 78), (0.24, 81), (0.36, 86), (0.6, 90), (0.6, 86), (0.6, 81)]
            out = Synth.mix(notes.map { ($0.0, Synth.mix([(0, Synth.pluck($0.1, seconds: 1.2, bright: 0.8, gain: 0.45)),
                                                         (0, Synth.bell($0.1, seconds: 1.0, gain: 0.3))])) })
        case .quillGrown:
            out = Synth.mix([(0, Synth.pluck(78, seconds: 0.2, bright: 0.9, gain: 0.5)), (0.08, Synth.pluck(86, seconds: 0.35, bright: 0.9, gain: 0.5))])
        case .power:
            out = Synth.mix((0..<5).map { (Double($0) * 0.05, Synth.bell(74 + Double($0) * 4, seconds: 0.3, gain: 0.35)) })
        case .flowUp(let level):
            let top = [81.0, 86, 90][max(0, min(2, level - 2))]
            out = Synth.mix([(0, Synth.pluck(top - 12, seconds: 0.5, bright: 0.8, gain: 0.4)),
                             (0.05, Synth.pluck(top - 5, seconds: 0.5, bright: 0.8, gain: 0.4)),
                             (0.1, Synth.pluck(top, seconds: 0.7, bright: 0.9, gain: 0.5))])
        case .tap:
            out = Synth.pluck(86, seconds: 0.09, bright: 0.7, gain: 0.45)
        case .back:
            out = Synth.pluck(78, seconds: 0.09, bright: 0.6, gain: 0.45)
        case .step:
            out = Synth.noise(0.035, colour: 0.2, decay: 0.012, gain: 0.7, seed: 23)
        }
        Synth.limit(&out)
        return out
    }
}

/// A piece of music as four layers of equal length. Layer 1 always plays; the others join as the Flow rises.
struct MusicTheme: Hashable {
    var bpm: Double
    /// Root, third and fifth of each bar's chord, as MIDI notes around octave 3.
    var chords: [[Double]]
    /// Melody per bar, eight eighth-notes each; 0 is a rest.
    var melody: [[Double]]
    var bright: Double

    static let menu = MusicTheme(
        bpm: 84,
        chords: [[50, 54, 57], [47, 50, 54], [43, 47, 50], [45, 49, 52]],
        melody: [[78, 0, 0, 81, 0, 0, 78, 0], [74, 0, 0, 78, 0, 0, 0, 0], [79, 0, 0, 83, 0, 0, 79, 0], [76, 0, 0, 73, 0, 0, 0, 0]],
        bright: 0.35)

    static let mistyRidge = MusicTheme(
        bpm: 132,
        chords: [[50, 54, 57], [45, 49, 52], [47, 50, 54], [43, 47, 50], [50, 54, 57], [43, 47, 50], [45, 49, 52], [50, 54, 57]],
        melody: [[78, 0, 81, 0, 78, 76, 74, 0], [76, 0, 73, 0, 76, 0, 69, 0], [74, 0, 78, 0, 83, 81, 78, 0], [79, 0, 71, 0, 74, 0, 0, 0],
                 [78, 0, 81, 0, 86, 0, 81, 78], [79, 0, 83, 0, 79, 76, 74, 0], [76, 0, 81, 0, 85, 83, 81, 76], [74, 0, 0, 0, 69, 0, 74, 0]],
        bright: 0.6)

    /// A minor, with a lilt, for the alleys of the Tilework Quarter.
    static let tilework = MusicTheme(
        bpm: 126,
        chords: [[45, 48, 52], [50, 53, 57], [52, 56, 59], [45, 48, 52], [53, 57, 60], [48, 52, 55], [50, 53, 57], [52, 56, 59]],
        melody: [[76, 0, 72, 76, 81, 0, 76, 0], [77, 0, 74, 0, 77, 81, 77, 0], [76, 0, 80, 0, 83, 0, 80, 76], [81, 0, 0, 76, 72, 0, 69, 0],
                 [84, 0, 81, 0, 77, 0, 81, 84], [79, 0, 76, 0, 72, 76, 79, 0], [77, 0, 74, 77, 81, 0, 77, 74], [76, 0, 80, 0, 76, 0, 0, 0]],
        bright: 0.5)

    /// Slow and glassy, in G major, for the Glass Saltpans.
    static let saltpans = MusicTheme(
        bpm: 112,
        chords: [[43, 47, 50], [48, 52, 55], [45, 48, 52], [50, 54, 57], [43, 47, 50], [52, 55, 59], [48, 52, 55], [50, 54, 57]],
        melody: [[79, 0, 0, 83, 0, 86, 0, 0], [84, 0, 79, 0, 0, 76, 0, 0], [81, 0, 0, 84, 0, 88, 0, 84], [86, 0, 0, 0, 81, 0, 78, 0],
                 [83, 0, 86, 0, 91, 0, 0, 86], [88, 0, 0, 83, 0, 79, 0, 0], [84, 0, 88, 0, 84, 0, 79, 76], [78, 0, 0, 81, 0, 0, 0, 0]],
        bright: 0.8)

    /// A lazy swing in E major, for the heat of the Cork Plains.
    static let corkPlains = MusicTheme(
        bpm: 120,
        chords: [[52, 56, 59], [57, 61, 64], [52, 56, 59], [59, 63, 66], [49, 52, 56], [57, 61, 64], [59, 63, 66], [52, 56, 59]],
        melody: [[76, 0, 80, 83, 0, 80, 76, 0], [81, 0, 85, 0, 81, 0, 76, 0], [83, 80, 0, 76, 0, 80, 83, 0], [87, 0, 83, 0, 78, 0, 0, 0],
                 [80, 0, 85, 0, 88, 0, 85, 80], [81, 0, 85, 88, 0, 85, 81, 0], [83, 0, 87, 0, 90, 87, 83, 0], [88, 0, 0, 83, 80, 0, 76, 0]],
        bright: 0.45)

    /// Rolling and urgent, in D minor, for the waves of Giant's Coast.
    static let coast = MusicTheme(
        bpm: 144,
        chords: [[50, 53, 57], [48, 52, 55], [46, 50, 53], [45, 49, 52], [50, 53, 57], [53, 57, 60], [48, 52, 55], [45, 49, 52]],
        melody: [[74, 77, 81, 77, 74, 77, 81, 0], [72, 76, 79, 76, 72, 0, 79, 0], [70, 74, 77, 74, 70, 74, 77, 0], [73, 0, 76, 0, 81, 0, 0, 0],
                 [81, 0, 86, 0, 81, 77, 74, 0], [84, 0, 81, 0, 77, 0, 81, 84], [79, 76, 72, 76, 79, 0, 84, 0], [81, 0, 0, 76, 73, 0, 69, 0]],
        bright: 0.7)

    /// Ticking like clockwork, in B minor, for the Great Lantern.
    static let lantern = MusicTheme(
        bpm: 138,
        chords: [[47, 50, 54], [43, 47, 50], [45, 49, 52], [42, 46, 49], [47, 50, 54], [52, 55, 59], [43, 47, 50], [42, 46, 49]],
        melody: [[83, 0, 78, 0, 83, 0, 86, 0], [79, 0, 74, 0, 79, 0, 83, 0], [81, 0, 76, 0, 81, 0, 85, 0], [78, 0, 0, 82, 0, 85, 0, 0],
                 [86, 83, 0, 78, 0, 83, 86, 0], [88, 0, 83, 0, 79, 0, 83, 88], [86, 0, 83, 0, 79, 0, 74, 0], [78, 0, 82, 0, 85, 0, 90, 0]],
        bright: 0.9)

    /// Faster and in a minor key, for the showdowns.
    static let showdown = MusicTheme(
        bpm: 156,
        chords: [[50, 53, 57], [46, 50, 53], [48, 52, 55], [45, 49, 52], [50, 53, 57], [43, 46, 50], [45, 49, 52], [45, 49, 52]],
        melody: [[74, 0, 77, 0, 81, 0, 77, 74], [70, 0, 74, 0, 77, 0, 74, 0], [72, 0, 76, 0, 79, 0, 76, 72], [73, 0, 76, 0, 81, 0, 0, 0],
                 [81, 0, 77, 0, 74, 0, 77, 81], [79, 0, 74, 0, 70, 0, 74, 0], [76, 0, 73, 0, 69, 0, 73, 76], [81, 0, 0, 80, 81, 0, 0, 0]],
        bright: 0.85)

    static func world(_ world: Int) -> MusicTheme {
        switch world {
        case 2: return .tilework
        case 3: return .saltpans
        case 4: return .corkPlains
        case 5: return .coast
        case 6: return .lantern
        default: return .mistyRidge
        }
    }

    var seconds: Double { Double(chords.count) * 4 * 60 / bpm }

    func layers() -> [[Float]] {
        let beat = 60 / bpm
        let eighth = beat / 2
        let n = Int(seconds * Synth.rate)
        var guitar = [Float](repeating: 0, count: n)
        var bass = [Float](repeating: 0, count: n)
        var reeds = [Float](repeating: 0, count: n)
        var top = [Float](repeating: 0, count: n)
        var rng = SeededRandom(seed: UInt64(bpm) &* 131)

        for (bar, chord) in chords.enumerated() {
            let t0 = Double(bar) * 4 * beat
            // Fingerpicked arpeggio.
            let pattern = [chord[0] + 12, chord[2] + 12, chord[1] + 24, chord[2] + 12, chord[0] + 24, chord[2] + 12, chord[1] + 24, chord[2] + 12]
            for (i, note) in pattern.enumerated() {
                let accent = i % 4 == 0 ? 0.5 : 0.34
                Synth.addLooped(Synth.pluck(note, seconds: beat * 1.6, bright: bright, gain: accent, seed: UInt64(bar * 8 + i)),
                                into: &guitar, at: t0 + Double(i) * eighth)
            }
            // Bass on one and three, with a soft thump under it.
            for (i, step) in [0, 2].enumerated() {
                let note = (i == 0 ? chord[0] : chord[2] - 12) - 12
                Synth.addLooped(Synth.pluck(note, seconds: beat * 1.8, bright: 0.2, gain: 0.7, seed: 41), into: &bass, at: t0 + Double(step) * beat)
                Synth.addLooped(Synth.sweep(0.12, from: 110, to: 52, decay: 0.05, gain: 0.55), into: &bass, at: t0 + Double(step) * beat)
            }
            // Accordion chord held through the bar.
            for note in chord {
                Synth.addLooped(Synth.reed(note + 12, seconds: beat * 3.8, gain: 0.16), into: &reeds, at: t0)
            }
            // Melody on a brighter string, with a shaker under it.
            for (i, note) in melody[bar % melody.count].enumerated() where note > 0 {
                Synth.addLooped(Synth.pluck(note, seconds: beat * 1.4, bright: 0.95, gain: 0.42, seed: UInt64(900 + bar * 8 + i)),
                                into: &top, at: t0 + Double(i) * eighth)
                Synth.addLooped(Synth.reed(note, seconds: eighth * 1.6, gain: 0.07), into: &reeds, at: t0 + Double(i) * eighth)
            }
            for i in 0..<16 {
                let gain = i % 4 == 2 ? 0.2 : 0.09
                Synth.addLooped(Synth.noise(0.05, colour: 0.9, decay: 0.014, gain: gain, seed: rng.next()), into: &top, at: t0 + Double(i) * eighth / 2)
            }
        }
        var all = [guitar, bass, reeds, top]
        for i in all.indices { Synth.limit(&all[i], peak: 0.8) }
        return all
    }
}
