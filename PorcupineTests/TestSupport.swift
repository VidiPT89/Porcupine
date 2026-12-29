import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

let right = InputFrame(moveX: 1)
let left = InputFrame(moveX: -1)
let idle = InputFrame.none

extension GameWorld {
    /// Steps with the same input for a number of seconds and returns every event seen.
    @discardableResult
    mutating func run(_ input: InputFrame, seconds: Double) -> [GameEvent] {
        var seen: [GameEvent] = []
        for _ in 0..<Int((seconds * Tuning.stepRate).rounded()) {
            step(input)
            seen.append(contentsOf: events)
        }
        return seen
    }

    /// Steps until `done` holds or the time runs out. Returns true when it held.
    @discardableResult
    mutating func run(_ input: InputFrame, until done: (GameWorld) -> Bool, limit: Double = 10) -> Bool {
        for _ in 0..<Int(limit * Tuning.stepRate) {
            step(input)
            if done(self) { return true }
        }
        return false
    }
}

enum Rooms {
    /// A long level floor with nothing on it.
    static func flat(length: Double = 6000, material: Material = .grass) -> LevelData {
        var b = LevelBuilder(id: "flat", world: 0, index: 0, material: material)
        b.flat(length)
        return b.finish(parTime: 30)
    }

    static func build(_ body: (inout LevelBuilder) -> Void) -> LevelData {
        var b = LevelBuilder(id: "room", world: 0, index: 0)
        body(&b)
        return b.finish(parTime: 30)
    }
}

/// True when the point lies inside any closed, fixed piece of ground.
func isInsideSolid(_ p: Vec2, level: LevelData) -> Bool {
    for chain in level.chains where chain.closed && chain.kind == .solid && chain.platform < 0 {
        let pts = chain.points
        var inside = false
        var j = pts.count - 1
        for i in 0..<pts.count {
            let a = pts[i], b = pts[j]
            if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x {
                inside.toggle()
            }
            j = i
        }
        if inside { return true }
    }
    return false
}
