import Foundation
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

/// Plays a level by trial and error, to prove that it can be finished and that a spark can be reached.
/// It tries many short random plans from the current moment, keeps the one that gets furthest
/// without being sent back to a checkpoint, commits to its first half and repeats.
struct LevelSolver {
    var trials = 48
    var horizon = 168
    var commit = 60
    var maxSeconds = 240.0
    var seed: UInt64 = 7
    /// Tries the plain plans first and only searches at random when they get nowhere. Much faster on easy ground.
    var quick = false

    enum Goal {
        case gate
        /// Visit each point in order (within `radius`), ending at the last one.
        case route([Vec2], radius: Double)
    }

    /// Where the last failed search stopped, for diagnosing a level.
    static var lastFailure = ""

    private struct Plan {
        var frames: [InputFrame]
    }

    private func randomPlan(_ rng: inout SeededRandom, toward: Int, length: Int) -> Plan {
        var frames: [InputFrame] = []
        frames.reserveCapacity(length)
        while frames.count < length {
            let n = 6 + rng.int(40)
            let r = rng.unit()
            let move = r < 0.74 ? toward : (r < 0.88 ? 0 : -toward)
            let f = InputFrame(moveX: move, down: rng.unit() < 0.12, jump: rng.unit() < 0.4, quill: rng.unit() < 0.22)
            for _ in 0..<n where frames.count < length { frames.append(f) }
        }
        return Plan(frames: frames)
    }

    private func steady(toward: Int, length: Int, jump: Bool = false, down: Bool = false, quill: Bool = false) -> Plan {
        Plan(frames: [InputFrame](repeating: InputFrame(moveX: toward, down: down, jump: jump, quill: quill), count: length))
    }

    /// Returns the inputs of a successful run, or nil when no way through was found.
    func solve(_ level: LevelData, goal: Goal, options: RunOptions = RunOptions()) -> [InputFrame]? {
        var world = GameWorld(level: level, options: options)
        var rng = SeededRandom(seed: seed)
        var out: [InputFrame] = []
        var next = 0
        var points: [Vec2] = []
        var radius = 40.0
        if case .route(let p, let r) = goal { points = p; radius = r }

        // The last point has to be touched closely enough to pick up what is there.
        func reach(_ n: Int) -> Double { n == points.count - 1 ? min(radius, 20) : radius }

        func done(_ w: GameWorld, _ n: Int) -> Bool {
            switch goal {
            case .gate: return w.finished
            case .route: return n >= points.count
            }
        }

        func score(_ w: GameWorld, _ n: Int, died: Bool, doneAt: Int?) -> Double {
            var s = 0.0
            switch goal {
            case .gate:
                s = LevelSolver.progress(w)
                // A showdown blocks the way: progress there is the damage done, not the distance covered.
                if let b = w.boss, b.active || b.defeated {
                    s = b.home.x - abs(w.player.pos.x - (b.home.x - 200)) * 0.2 + Double(b.maxHealth - b.health) * 20_000
                    if b.defeated { s = w.player.pos.x + Double(b.maxHealth) * 20_000 + 5_000 }
                }
            case .route:
                s = Double(n) * 100_000
                if n < points.count { s -= w.player.pos.distance(to: points[n]) }
            }
            if let doneAt { s += 10_000_000 - Double(doneAt) }
            if died { s -= 1_000_000 }
            s -= Double(w.hits) * 150
            return s
        }

        var bestEver = -Double.infinity
        var stale = 0
        let limit = Int(maxSeconds * Tuning.stepRate)
        while out.count < limit {
            let target: Double
            switch goal {
            case .gate: target = level.goal.x + 100
            case .route: target = points[min(next, points.count - 1)].x
            }
            let toward = target >= world.player.pos.x ? 1 : -1
            var plans = [
                steady(toward: toward, length: horizon),
                steady(toward: toward, length: horizon, jump: true),
                steady(toward: toward, length: horizon, down: true),
                steady(toward: toward, length: horizon, jump: true, quill: true),
            ]
            let steadyCount = plans.count
            if !quick {
                for _ in 0..<trials { plans.append(randomPlan(&rng, toward: toward, length: horizon)) }
            }
            let startScore = score(world, next, died: false, doneAt: nil)

            var best = -Double.infinity
            var bestPlan = plans[0]
            var bestCut = commit
            var index = 0
            while index < plans.count {
                let plan = plans[index]
                index += 1
                var w = world
                var n = next
                var died = false
                var doneAt: Int?
                for (i, f) in plan.frames.enumerated() {
                    w.step(f)
                    if w.events.contains(.respawn) { died = true; break }
                    if n < points.count, w.player.pos.distance(to: points[n]) <= reach(n) { n += 1 }
                    if done(w, n) { doneAt = i + 1; break }
                }
                let s = score(w, n, died: died, doneAt: doneAt)
                if s > best {
                    best = s
                    bestPlan = plan
                    bestCut = doneAt ?? commit
                }
                // In quick mode, widen the search only when the plain plans made no headway.
                if quick && index == steadyCount && plans.count == steadyCount && best < startScore + 60 {
                    for _ in 0..<trials { plans.append(randomPlan(&rng, toward: toward, length: horizon)) }
                }
            }
            for f in bestPlan.frames.prefix(bestCut) {
                world.step(f)
                out.append(f)
                if next < points.count, world.player.pos.distance(to: points[next]) <= reach(next) { next += 1 }
                if done(world, next) { return out }
            }
            if best > bestEver + 1 {
                bestEver = best
                stale = 0
            } else {
                stale += 1
                if stale > 90 { break }
            }
        }
        LevelSolver.lastFailure = "waypoint \(next) of \(points.count), at (\(Int(world.player.pos.x)), \(Int(world.player.pos.y))) after \(out.count / 120) s"
        return nil
    }

    /// How far along the level Pico is. Inside a loop the distance travelled around it counts,
    /// because there the way forward runs backwards for a while.
    static func progress(_ w: GameWorld) -> Double {
        let p = w.player.pos
        var s = p.x
        for (i, loop) in w.level.loops.enumerated() {
            let r = loop.radius
            let d = p - loop.center
            let inside = abs(d.x) <= r + 8 && d.y > -r - 24 && d.y < r + 24
            let phase = w.view.loopPhase[i]
            if !inside {
                if phase == 1 { s += 3 * r }
                continue
            }
            let angle = atan2(d.y, d.x)
            if phase == 0 {
                // From the bottom, up the right side, to the top.
                var t = angle + Double.pi / 2
                if t > Double.pi { t -= 2 * Double.pi }
                if t > 0 { s = loop.center.x + t / Double.pi * 2 * r }
            } else {
                // From the top, down the left side, and out along the bottom.
                var t = angle - Double.pi / 2
                if t < 0 { t += 2 * Double.pi }
                s = loop.center.x + 2 * r + min(t, 1.2 * Double.pi) / Double.pi * 2 * r
            }
        }
        return s
    }

    /// Replays inputs and reports what the run achieved.
    static func replay(_ frames: [InputFrame], level: LevelData, options: RunOptions = RunOptions()) -> GameWorld {
        var w = GameWorld(level: level, options: options)
        for f in frames {
            w.step(f)
            if w.finished { break }
        }
        return w
    }
}
