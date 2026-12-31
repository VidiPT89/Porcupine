import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class MovementTests: XCTestCase {
    func testRunningAcceleratesToTopSpeedAndStaysThere() {
        var w = GameWorld(level: Rooms.flat())
        XCTAssertTrue(w.player.grounded)
        w.run(right, seconds: 0.3)
        XCTAssertEqual(w.player.gs, Tuning.groundAccel * 0.3, accuracy: 6)
        w.run(right, seconds: 2)
        XCTAssertEqual(w.player.gs, Tuning.maxRunFlat, accuracy: 0.001)
    }

    func testFrictionAndBrakingStopPico() {
        var w = GameWorld(level: Rooms.flat())
        w.run(right, seconds: 2)
        w.run(idle, seconds: 0.5)
        XCTAssertEqual(w.player.gs, Tuning.maxRunFlat - Tuning.friction * 0.5, accuracy: 6)
        w.run(right, seconds: 2)
        w.run(left, seconds: 0.2)
        XCTAssertLessThan(w.player.gs, Tuning.maxRunFlat - Tuning.brake * 0.2 + 20)
    }

    func testFullJumpReachesItsHeight() {
        var w = GameWorld(level: Rooms.flat())
        let floor = w.player.pos.y
        var top = floor
        for _ in 0..<240 {
            w.step(InputFrame(jump: true))
            top = max(top, w.player.pos.y)
        }
        let expected = Tuning.jumpSpeed * Tuning.jumpSpeed / (2 * Tuning.gravity)
        XCTAssertEqual(top - floor, expected, accuracy: 4)
        XCTAssertTrue(w.player.grounded)
    }

    func testReleasingEarlyCutsTheJump() {
        var w = GameWorld(level: Rooms.flat())
        let floor = w.player.pos.y
        var top = floor
        for i in 0..<240 {
            w.step(InputFrame(jump: i < 6))
            top = max(top, w.player.pos.y)
        }
        XCTAssertLessThan(top - floor, 70)
        XCTAssertGreaterThan(top - floor, 20)
    }

    func testCoyoteTimeAllowsALateJump() {
        let level = Rooms.build { b in
            b.flat(600)
            b.step(-300)
            b.flat(2000)
        }
        func jumpAfterLeaving(_ delay: Double) -> Bool {
            var w = GameWorld(level: level)
            w.run(right, until: { !$0.player.grounded })
            w.run(right, seconds: delay)
            w.step(InputFrame(moveX: 1, jump: true))
            w.step(InputFrame(moveX: 1, jump: true))
            return w.player.vel.y > 0
        }
        XCTAssertTrue(jumpAfterLeaving(0.07))
        XCTAssertFalse(jumpAfterLeaving(0.16))
    }

    func testJumpPressedJustBeforeLandingStillJumps() {
        var w = GameWorld(level: Rooms.flat())
        w.run(InputFrame(jump: true), seconds: 0.2)
        w.run(idle, until: { !$0.player.grounded && $0.player.vel.y < 0 && $0.player.pos.y - Tuning.bodyRadius < 6 })
        XCTAssertFalse(w.player.grounded)
        var jumped = false
        for _ in 0..<30 {
            w.step(InputFrame(jump: true))
            if w.events.contains(.jump) { jumped = true }
        }
        XCTAssertTrue(jumped)
    }

    func testCornerCorrectionSavesAJumpThatClipsALedge() {
        // A block hangs overhead; Pico stands so that only a few points of his head are under it.
        let level = Rooms.build { b in
            b.flat(2000)
            b.box(Vec2(400, 70), width: 200, height: 40, material: .stone)
        }
        var w = GameWorld(level: level)
        w.player.pos.x = 400 - Tuning.bodyRadius + 4
        w.settleOnGround()
        var top = 0.0
        for _ in 0..<120 {
            w.step(InputFrame(jump: true))
            top = max(top, w.player.pos.y)
        }
        XCTAssertGreaterThan(top, 130, "the jump should slide past the corner instead of stopping at it")
    }

    func testRunningDownhillGoesFasterThanOnFlatButWithinTheCap() {
        let level = Rooms.build { b in
            b.flat(600)
            b.slope(1600, -700)
            b.flat(2000)
        }
        var w = GameWorld(level: level)
        var fastest = 0.0
        for _ in 0..<(6 * 120) {
            w.step(right)
            fastest = max(fastest, w.player.gs)
        }
        XCTAssertGreaterThan(fastest, Tuning.maxRunFlat + 80)
        XCTAssertLessThanOrEqual(fastest, Tuning.maxRunDownhill + 0.001)
    }

    func testRollingDownhillBeatsRunning() {
        let level = Rooms.build { b in
            b.flat(600)
            b.slope(1600, -700)
            b.flat(3000)
        }
        var runner = GameWorld(level: level)
        var roller = GameWorld(level: level)
        var fastestRoll = 0.0
        for i in 0..<(6 * 120) {
            runner.step(right)
            roller.step(InputFrame(moveX: 1, down: i > 120))
            fastestRoll = max(fastestRoll, roller.player.gs)
        }
        XCTAssertEqual(roller.player.curl, .roll)
        XCTAssertGreaterThan(roller.player.pos.x, runner.player.pos.x)
        XCTAssertGreaterThan(fastestRoll, Tuning.maxRunDownhill)
        XCTAssertLessThanOrEqual(fastestRoll, Tuning.maxRoll + 0.001)
    }

    func testClimbingCostsSpeed() {
        let level = Rooms.build { b in
            b.flat(900)
            b.slope(700, 300)
            b.flat(1000)
        }
        var w = GameWorld(level: level)
        w.run(right, until: { $0.player.normal.y < 0.99 })
        XCTAssertEqual(w.player.gs, Tuning.maxRunFlat, accuracy: 2)
        w.run(right, seconds: 0.8)
        XCTAssertLessThan(w.player.gs, Tuning.maxRunFlat - 60)
        XCTAssertGreaterThan(w.player.gs, 120, "a gentle hill slows Pico but does not stop him")
    }

    func testPicoStandsStillOnAGentleSlope() {
        let level = Rooms.build { b in
            b.slope(2000, -300)
            b.flat(500)
        }
        var w = GameWorld(level: level)
        let x = w.player.pos.x
        w.run(idle, seconds: 2)
        XCTAssertEqual(w.player.pos.x, x, accuracy: 0.5)
    }

    func testDashHasThreeLevels() {
        for (i, hold) in [0.3, 0.7, 1.2].enumerated() {
            var w = GameWorld(level: Rooms.flat())
            w.run(InputFrame(down: true), seconds: hold)
            XCTAssertTrue(w.player.crouching)
            XCTAssertEqual(w.player.chargeLevel, i + 1)
            w.step(idle)
            XCTAssertEqual(w.player.gs, Tuning.dashSpeeds[i], accuracy: 1)
            XCTAssertEqual(w.player.curl, .roll)
        }
        var w = GameWorld(level: Rooms.flat())
        w.run(InputFrame(down: true), seconds: 0.05)
        w.step(idle)
        XCTAssertEqual(w.player.gs, 0, accuracy: 0.001, "a tap is too short to dash")
    }

    func testLoopNeedsTheEntrySpeed() {
        let level = Rooms.build { b in
            b.flat(1400)
            b.loop(radius: 96)
            b.flat(1500)
        }
        let center = level.loops[0].center

        func attempt(speed: Double, rolled: Bool) -> (passed: Bool, events: [GameEvent]) {
            var w = GameWorld(level: level)
            w.player.pos.x = center.x - 30
            w.settleOnGround()
            w.player.gs = speed
            w.player.curl = rolled ? .roll : .none
            var seen: [GameEvent] = []
            var maxY = 0.0
            for _ in 0..<(5 * 120) {
                w.step(rolled ? idle : right)
                seen.append(contentsOf: w.events)
                maxY = max(maxY, w.player.pos.y)
                XCTAssertFalse(isInsideSolid(w.player.pos, level: level))
            }
            let over = seen.contains(.loop) && w.player.pos.x > center.x + 200 && maxY > center.y + 40
            return (over, seen)
        }

        XCTAssertTrue(attempt(speed: 500, rolled: false).passed, "500 pt/s running must clear a 96 pt loop")
        XCTAssertTrue(attempt(speed: 430, rolled: true).passed, "430 pt/s rolled must clear a 96 pt loop")
        XCTAssertTrue(attempt(speed: 330, rolled: true).passed, "a roll at running speed is enough for a 96 pt loop")
        XCTAssertFalse(attempt(speed: 190, rolled: true).events.contains(.loop), "a slow roll must not clear the loop")
    }

    func testTooSlowInALoopSlidesBackOut() {
        let level = Rooms.build { b in
            b.flat(1400)
            b.loop(radius: 96)
            b.flat(1500)
        }
        let center = level.loops[0].center
        var w = GameWorld(level: level)
        w.player.pos.x = center.x - 200
        w.settleOnGround()
        w.player.gs = 300
        w.player.curl = .roll
        var highest = 0.0
        for _ in 0..<(6 * 120) {
            w.step(idle)
            highest = max(highest, w.player.pos.y)
        }
        XCTAssertGreaterThan(highest, 40, "it should climb part of the way")
        XCTAssertLessThan(w.player.pos.x, center.x, "and come back the way it came")
        XCTAssertTrue(w.player.grounded)
    }

    func testLoopWorksInBothDirections() {
        let level = Rooms.build { b in
            b.flat(1400)
            b.loop(radius: 96)
            b.flat(1500)
        }
        let center = level.loops[0].center
        var w = GameWorld(level: level)
        w.player.pos.x = center.x + 130
        w.settleOnGround()
        w.view.loopPhase[0] = 1
        w.player.gs = -520
        w.player.curl = .roll
        let seen = w.run(idle, seconds: 3)
        XCTAssertTrue(seen.contains(.loop))
        XCTAssertLessThan(w.player.pos.x, center.x - 200)
    }

    func testWallsStopPicoWithoutLettingHimThrough() {
        let level = Rooms.build { b in
            b.flat(1200)
            b.step(200)
            b.flat(600)
        }
        var w = GameWorld(level: level)
        w.run(right, seconds: 6)
        XCTAssertEqual(w.player.pos.x, 1200 - Tuning.bodyRadius, accuracy: 0.5)
        XCTAssertEqual(w.player.gs, 0, accuracy: 20)
    }

    func testSlipperyGroundTakesLongerToStop() {
        var grass = GameWorld(level: Rooms.flat())
        var glass = GameWorld(level: Rooms.flat(material: .glass))
        for _ in 0..<360 { grass.step(right); glass.step(right) }
        grass.run(idle, seconds: 0.6)
        glass.run(idle, seconds: 0.6)
        XCTAssertLessThan(grass.player.gs, 150)
        XCTAssertGreaterThan(glass.player.gs, 250)
    }

    /// Jumping the instant he lands turned the speed of every fall into ground speed, without the
    /// limit the ground itself keeps, so hopping down a long slope went far faster than rolling it.
    func testHoppingDownASlopeIsNoFasterThanRollingIt() {
        let level = Rooms.build { b in
            b.flat(300)
            b.slope(6000, -3000)
            b.flat(600)
        }
        var w = GameWorld(level: level)
        w.player.pos.x = 100
        w.settleOnGround()
        var fastest = 0.0
        for i in 0..<(10 * 120) where w.player.pos.x < 6000 {
            w.step(InputFrame(moveX: 1, jump: i % 4 < 2))
            fastest = max(fastest, w.player.vel.x)
        }
        XCTAssertLessThan(fastest, Tuning.maxRoll * 1.5)
    }
}
