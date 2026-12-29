import Foundation

/// The player's controls for one simulation step, packed into a byte so runs can be stored compactly.
struct InputFrame: Hashable, Codable {
    var raw: UInt8

    static let none = InputFrame(raw: 0)

    init(raw: UInt8) { self.raw = raw }

    init(moveX: Int = 0, down: Bool = false, jump: Bool = false, quill: Bool = false) {
        var r: UInt8 = 0
        if moveX > 0 { r |= 1 } else if moveX < 0 { r |= 2 }
        if down { r |= 4 }
        if jump { r |= 8 }
        if quill { r |= 16 }
        raw = r
    }

    var moveX: Int {
        get { raw & 1 != 0 ? 1 : (raw & 2 != 0 ? -1 : 0) }
        set { raw = (raw & ~3) | (newValue > 0 ? 1 : (newValue < 0 ? 2 : 0)) }
    }
    var down: Bool {
        get { raw & 4 != 0 }
        set { raw = newValue ? raw | 4 : raw & ~4 }
    }
    var jump: Bool {
        get { raw & 8 != 0 }
        set { raw = newValue ? raw | 8 : raw & ~8 }
    }
    var quill: Bool {
        get { raw & 16 != 0 }
        set { raw = newValue ? raw | 16 : raw & ~16 }
    }
}

/// A full run as run-length encoded inputs, tagged with the engine version that produced it.
struct InputRecording: Codable, Hashable {
    var engineVersion: Int = Tuning.engineVersion
    /// Pairs of (input byte, number of steps).
    var runs: [UInt16] = []
    private(set) var count = 0

    mutating func append(_ frame: InputFrame) {
        count += 1
        if runs.count >= 2, runs[runs.count - 2] == UInt16(frame.raw), runs[runs.count - 1] < UInt16.max {
            runs[runs.count - 1] += 1
        } else {
            runs.append(UInt16(frame.raw))
            runs.append(1)
        }
    }

    var frames: [InputFrame] {
        var out: [InputFrame] = []
        out.reserveCapacity(count)
        var i = 0
        while i + 1 < runs.count {
            let f = InputFrame(raw: UInt8(truncatingIfNeeded: runs[i]))
            for _ in 0..<Int(runs[i + 1]) { out.append(f) }
            i += 2
        }
        return out
    }

    var isCurrent: Bool { engineVersion == Tuning.engineVersion }

    init() {}

    init(frames: [InputFrame]) {
        for f in frames { append(f) }
    }
}

/// Things that happened during a step. Rendering, sound and haptics react to these; rules never read them.
enum GameEvent: Equatable {
    case jump
    case airJump
    case land(impact: Double)
    case rollStart
    case bump
    case dashCharge(level: Int)
    case dashRelease(level: Int)
    case hookAttach(Vec2)
    case hookRelease
    case grip
    case gripRelease
    case wallJump
    case burst(Vec2)
    case burstDenied
    case chestnut(Vec2, streak: Int)
    case burr(Vec2)
    case spark(Int, Vec2)
    case power(PowerKind)
    case powerEnd(PowerKind)
    case shellBroken
    case quillGrown
    case hurt
    case respawn
    case checkpoint(Int)
    case goal
    case caught
    case spring(Vec2)
    case loop
    case flowLevel(Int)
    case enemyAlert(Int)
    case enemyAttack(Int)
    case enemyDefeated(EnemyKind, Vec2)
    case bossHit(remaining: Int)
    case bossPhase(Int)
    case bossDefeated(Vec2)
}
