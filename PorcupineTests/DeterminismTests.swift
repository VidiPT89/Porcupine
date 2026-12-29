import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class DeterminismTests: XCTestCase {
    /// Random but repeatable button mashing, biased to keep moving right.
    static func mash(seed: UInt64, steps: Int) -> [InputFrame] {
        var rng = SeededRandom(seed: seed)
        var frames: [InputFrame] = []
        var current = InputFrame.none
        for i in 0..<steps {
            if i % 9 == 0 {
                let roll = rng.int(10)
                current = InputFrame(moveX: roll < 6 ? 1 : (roll < 8 ? -1 : 0),
                                     down: rng.int(5) == 0,
                                     jump: rng.int(3) == 0,
                                     quill: rng.int(6) == 0)
            }
            frames.append(current)
        }
        return frames
    }

    func testTheSameInputsAlwaysGiveTheSameRun() {
        let level = TrainingRoom.make()
        let frames = Self.mash(seed: 42, steps: 60 * 120)
        var a = GameWorld(level: level)
        var b = GameWorld(level: level)
        for f in frames { a.step(f) }
        for f in frames { b.step(f) }
        XCTAssertEqual(a.player, b.player)
        XCTAssertEqual(a.score, b.score)
        XCTAssertEqual(a.chestnutTaken, b.chestnutTaken)
        XCTAssertEqual(a.flow, b.flow)
    }

    func testARecordingReplaysExactly() {
        let level = TrainingRoom.make()
        let frames = Self.mash(seed: 7, steps: 30 * 120)
        var live = GameWorld(level: level)
        var recording = InputRecording()
        for f in frames {
            live.step(f)
            recording.append(f)
        }
        XCTAssertEqual(recording.count, frames.count)
        XCTAssertLessThan(recording.runs.count, frames.count / 2, "runs of equal inputs are stored once")

        let data = try! JSONEncoder().encode(recording)
        let loaded = try! JSONDecoder().decode(InputRecording.self, from: data)
        XCTAssertTrue(loaded.isCurrent)
        var replay = GameWorld(level: level)
        for f in loaded.frames { replay.step(f) }
        XCTAssertEqual(replay.player, live.player)
    }

    func testCopiesOfAWorldEvolveIndependently() {
        var a = GameWorld(level: TrainingRoom.make())
        a.run(right, seconds: 1)
        var b = a
        b.run(right, seconds: 1)
        XCTAssertGreaterThan(b.player.pos.x, a.player.pos.x + 100)
        a.run(right, seconds: 1)
        XCTAssertEqual(a.player, b.player)
    }

    func testPicoNeverEndsUpInsideTheGround() {
        let level = TrainingRoom.make()
        for seed in 1...40 {
            var w = GameWorld(level: level, options: RunOptions(invincible: true))
            for f in Self.mash(seed: UInt64(seed), steps: 40 * 120) {
                w.step(f)
                let p = w.player.pos
                XCTAssertTrue(p.x.isFinite && p.y.isFinite)
                if isInsideSolid(p, level: level) {
                    XCTFail("seed \(seed): inside the ground at \(p) on step \(w.tick)")
                    return
                }
                XCTAssertTrue(Rect(minX: level.bounds.minX - 400, minY: level.bounds.minY - 400, maxX: level.bounds.maxX + 400, maxY: level.bounds.maxY + 400).contains(p) || p.y < level.bounds.minY,
                              "seed \(seed): left the level at \(p)")
            }
        }
    }

    func testTopSpeedNeverPassesThroughWallsOrFloors() {
        // Thin floors and walls hit at the highest speeds the engine allows.
        let level = Rooms.build { b in
            b.flat(3000)
            b.box(Vec2(2000, 0), width: 12, height: 300, material: .stone)
            b.box(Vec2(400, 200), width: 600, height: 10, material: .stone)
        }
        var w = GameWorld(level: level)
        w.player.pos.x = 1200
        w.settleOnGround()
        w.player.gs = Tuning.maxRoll
        w.player.curl = .roll
        w.run(idle, seconds: 3)
        XCTAssertLessThan(w.player.pos.x, 2000)

        var faller = GameWorld(level: level)
        faller.player.pos = Vec2(700, 900)
        faller.player.grounded = false
        faller.player.vel = Vec2(0, -Tuning.maxFallSpeed)
        faller.run(idle, seconds: 2)
        XCTAssertEqual(faller.player.pos.y, 210 + Tuning.bodyRadius, accuracy: 0.5)

        var riser = GameWorld(level: level)
        riser.player.pos = Vec2(700, 100)
        riser.player.grounded = false
        riser.player.vel = Vec2(0, 900)
        var top = 0.0
        for _ in 0..<120 {
            riser.step(idle)
            top = max(top, riser.player.pos.y)
        }
        XCTAssertLessThan(top, 200)
    }
}
