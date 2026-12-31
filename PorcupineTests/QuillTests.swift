import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class QuillTests: XCTestCase {
    private func hookRoom() -> LevelData {
        Rooms.build { b in
            b.flat(3000)
            b.hook(Vec2(700, 190))
        }
    }

    func testHookAttachesWithinRangeAndSwings() {
        var w = GameWorld(level: hookRoom())
        w.player.pos.x = 520
        w.settleOnGround()
        w.player.gs = 340
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.17)
        XCTAssertFalse(w.player.hooked)
        w.step(InputFrame(moveX: 1, quill: true))
        w.step(InputFrame(moveX: 1, quill: true))
        XCTAssertTrue(w.player.hooked)
        let hook = w.level.hooks[0]
        let rope = w.player.rope
        XCTAssertLessThanOrEqual(rope, Tuning.hookRange)
        for _ in 0..<60 {
            w.step(InputFrame(moveX: 1, quill: true))
            if !w.player.hooked { break }
            XCTAssertLessThanOrEqual(w.player.pos.distance(to: hook), rope + 0.01)
        }
    }

    func testReleasingTheHookKeepsTheMomentum() {
        var w = GameWorld(level: hookRoom())
        w.player.pos.x = 520
        w.settleOnGround()
        w.player.gs = 340
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.25)
        w.run(InputFrame(moveX: 1, quill: true), until: { $0.player.hooked && $0.player.pos.x > 700 && $0.player.vel.y > 60 }, limit: 3)
        XCTAssertTrue(w.player.hooked)
        let speed = w.player.vel.length
        w.step(InputFrame(moveX: 1))
        XCTAssertFalse(w.player.hooked)
        XCTAssertGreaterThan(w.player.vel.length, min(speed, Tuning.maxRoll) * 0.98)
        XCTAssertGreaterThan(w.player.vel.x, 150)
    }

    func testHookIsOutOfReachBeyondItsRange() {
        var w = GameWorld(level: hookRoom())
        w.player.pos.x = 700 - Tuning.hookRange - 120
        w.settleOnGround()
        w.player.quills = 5
        w.run(InputFrame(jump: true), seconds: 0.1)
        w.step(InputFrame(quill: true))
        XCTAssertFalse(w.player.hooked)
    }

    func testHookAimsAtTheRingAhead() {
        let level = Rooms.build { b in
            b.flat(3000)
            b.hook(Vec2(600, 170))
            b.hook(Vec2(800, 170))
        }
        var w = GameWorld(level: level)
        w.player.pos = Vec2(705, 80)
        w.player.grounded = false
        w.player.vel = Vec2(300, 0)
        XCTAssertEqual(w.findHook(range: Tuning.hookRange, skip: -1), 1, "moving right picks the ring ahead even though the other is slightly nearer")
        w.player.vel = Vec2(-300, 0)
        XCTAssertEqual(w.findHook(range: Tuning.hookRange, skip: -1), 0)
    }

    private func corkRoom() -> LevelData {
        Rooms.build { b in
            b.flat(3000)
            b.box(Vec2(600, 0), width: 40, height: 500, material: .cork)
            b.box(Vec2(380, 120), width: 40, height: 500, material: .cork)
            b.box(Vec2(1400, 0), width: 40, height: 500, material: .stone)
        }
    }

    func testGripHoldsACorkWallThenLetsGo() {
        var w = GameWorld(level: corkRoom())
        w.player.pos.x = 540
        w.settleOnGround()
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.3)
        w.run(InputFrame(moveX: 1, quill: true), seconds: 0.05)
        XCTAssertTrue(w.player.isGripping)
        let held = w.player.pos
        w.run(idle, seconds: 1.0)
        XCTAssertTrue(w.player.isGripping)
        XCTAssertEqual(w.player.pos.y, held.y, accuracy: 0.001)
        w.run(idle, seconds: 0.3)
        XCTAssertFalse(w.player.isGripping, "the grip lasts 1.2 s")
    }

    func testAShaftIsClimbedWithTheJumpButtonAlone() {
        // The trunk of the ridge levels: two hanging wooden walls with a gap between them.
        let level = Rooms.build { b in
            b.flat(600)
            b.box(Vec2(600, 60), width: 40, height: 354, material: .wood)
            b.box(Vec2(750, 60), width: 40, height: 354, material: .wood)
            b.flat(900)
        }
        var w = GameWorld(level: level)
        w.player.pos.x = 690
        w.settleOnGround()
        var highest = 0.0
        var grips = 0
        var held = false
        for i in 0..<(6 * 120) {
            // One jump leaning right to reach the wood, then nothing but short taps of the jump button.
            let first = i < 50
            w.step(InputFrame(moveX: first ? 1 : 0, jump: first || i % 24 < 5))
            if w.events.contains(.grip) { grips += 1 }
            held = held || w.player.isGripping
            highest = max(highest, w.player.pos.y)
        }
        XCTAssertTrue(held, "jumping into a wooden wall must be enough to grip it")
        XCTAssertGreaterThanOrEqual(grips, 3)
        XCTAssertGreaterThan(highest, 330, "tapping jump should carry Pico up the shaft")
    }

    func testFlyingIntoStoneDoesNotGrip() {
        var w = GameWorld(level: corkRoom())
        w.player.pos.x = 1340
        w.settleOnGround()
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.6)
        XCTAssertFalse(w.player.isGripping)
    }

    func testJumpingUpToARingCatchesItWithoutTheQuillButton() {
        var w = GameWorld(level: hookRoom())
        w.player.pos.x = 520
        w.settleOnGround()
        w.player.gs = 340
        w.run(InputFrame(moveX: 1, jump: true), until: { $0.player.hooked }, limit: 1)
        XCTAssertTrue(w.player.hooked, "a jump towards the ring is enough")
        // Nothing held: he stays on the ring.
        w.run(idle, seconds: 1.5)
        XCTAssertTrue(w.player.hooked)
        // Jump lets go, and the same ring does not catch him again on the way down.
        w.step(InputFrame(jump: true))
        XCTAssertFalse(w.player.hooked)
        w.run(idle, until: { $0.player.grounded }, limit: 3)
        XCTAssertTrue(w.player.grounded)
    }

    /// The rows of rings over a drop, played the simple way: run, jump near the lip, and press jump
    /// on each ring with no sense of timing at all.
    func testARowOfRingsIsCrossedWithoutTiming() {
        for id in ["ridge-2", "tiles-2"] {
            let level = LevelCatalog.level(id)!
            let rings = level.hooks
            for release in [10.0, 40.0, 70.0, 100.0, -1.0] {
                for back in stride(from: 40.0, through: 340.0, by: 30.0) {
                    var w = GameWorld(level: level)
                    let floor = w.terrain.raycast(from: Vec2(rings[0].x - 420, rings[0].y + 600), dir: Vec2(0, -1), maxDistance: 5000,
                                                  view: w.view, accept: { $0.n.y > 0.5 })!
                    w.player.pos = floor.point + Vec2(0, 20)
                    w.settleOnGround()
                    w.player.gs = 340
                    var crossed = false
                    for _ in 0..<(14 * 120) {
                        var frame = InputFrame(moveX: 1)
                        if !w.player.hooked && w.player.grounded && w.player.pos.x >= rings[0].x - back && w.player.pos.x < rings.last!.x {
                            frame.jump = true
                        }
                        if !w.player.hooked && !w.player.grounded && w.player.vel.y > 0 { frame.jump = true }
                        if w.player.hooked {
                            let ring = rings[w.player.hookIndex]
                            if release >= 0 {
                                if w.player.vel.x > 0 && w.player.pos.x > ring.x + release { frame.jump = true }
                            } else if w.player.hookTime > 0.3 && Int(w.player.hookTime * 120) % 90 == 0 {
                                frame.jump = true
                            }
                        }
                        w.step(frame)
                        if w.player.grounded && w.player.pos.x > rings.last!.x + 150 { crossed = true; break }
                        if w.player.pos.y < level.killY + 50 { break }
                    }
                    XCTAssertTrue(crossed, "\(id): jumping \(Int(back)) before the first ring, letting go at \(Int(release))")
                }
            }
        }
    }

    /// On the ramp down to a low bridge, with the speed of the descent, a jump used to be a hop
    /// that bounced off the bridge: the run downhill took the height out of it, every time.
    func testAJumpOffADownhillRunStillClearsALowBridge() {
        let level = Rooms.build { b in
            b.flat(600)
            Pieces.underpass(&b, bridge: .wood)
            b.flat(600)
        }
        for back in [20.0, 35.0, 50.0] {
            var w = GameWorld(level: level)
            w.player.pos = Vec2(600 + 120 - back, 0)
            w.settleOnGround()
            w.player.gs = 220
            let onTop = w.run(InputFrame(moveX: 1, jump: true), until: {
                $0.player.grounded && $0.player.pos.y > -10 && $0.player.pos.x > 720 && $0.player.pos.x < 1300
            }, limit: 2)
            XCTAssertTrue(onTop, "jumping \(Int(back)) before the bridge must land on top of it")
        }
    }

    func testHintsNameWhatLiesAhead() {
        var w = GameWorld(level: hookRoom())
        w.player.pos.x = 100
        w.settleOnGround()
        XCTAssertNil(w.hintAhead(), "nothing near yet")
        w.player.pos.x = 450
        XCTAssertEqual(w.hintAhead(), .ring)
        w.player.pos.x = 900
        XCTAssertNil(w.hintAhead(), "a ring behind him is not worth a word")

        var c = GameWorld(level: corkRoom())
        c.player.pos.x = 400
        c.settleOnGround()
        XCTAssertEqual(c.hintAhead(), .climb)
    }

    func testHoldingDownPassesUnderARing() {
        var w = GameWorld(level: hookRoom())
        w.player.pos.x = 520
        w.settleOnGround()
        w.player.gs = 340
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.05)
        w.run(InputFrame(moveX: 1, down: true), seconds: 1.2)
        XCTAssertFalse(w.player.hooked)
    }

    func testAWoodenWallLowEnoughToJumpIsJumpedNotGripped() {
        for height in [100.0, 120.0, 130.0] {
            let level = Rooms.build { b in
                b.flat(3000)
                b.box(Vec2(600, 0), width: 60, height: height, material: .wood)
            }
            var w = GameWorld(level: level)
            w.player.pos.x = 580
            w.settleOnGround()
            w.run(InputFrame(moveX: 1, jump: true), seconds: 1.5)
            XCTAssertGreaterThan(w.player.pos.x, 680, "a \(Int(height)) pt wooden wall is cleared with a held jump")
        }
    }

    func testHoldingDownKeepsPicoOffTheWall() {
        var w = GameWorld(level: corkRoom())
        w.player.pos.x = 540
        w.settleOnGround()
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.1)
        w.run(InputFrame(moveX: 1, down: true), seconds: 0.5)
        XCTAssertFalse(w.player.isGripping)
    }

    func testJumpWindsTheDashWhileCurledOnTheSpot() {
        let level = Rooms.build { b in b.flat(4000) }
        var w = GameWorld(level: level)
        w.player.pos.x = 500
        w.settleOnGround()
        w.run(InputFrame(down: true), seconds: 0.05)
        XCTAssertTrue(w.player.crouching)
        for expected in 1...3 {
            w.run(InputFrame(down: true), seconds: Tuning.dashWindGap)
            w.step(InputFrame(down: true, jump: true))
            w.step(InputFrame(down: true))
            XCTAssertTrue(w.player.grounded, "a press of jump while curled must not jump")
            XCTAssertEqual(w.player.chargeLevel, expected)
        }
        w.step(idle)
        XCTAssertEqual(abs(w.player.gs), Tuning.dashSpeeds[2], accuracy: 1)
        XCTAssertTrue(w.player.isCurled)
    }

    func testPressesFasterThanAThumbDoNotWindTheDashAtOnce() {
        let level = Rooms.build { b in b.flat(4000) }
        var w = GameWorld(level: level)
        w.player.pos.x = 500
        w.settleOnGround()
        w.run(InputFrame(down: true), seconds: 0.02)
        for _ in 0..<4 {
            w.step(InputFrame(down: true, jump: true))
            w.step(InputFrame(down: true))
        }
        XCTAssertLessThan(w.player.chargeLevel, 2, "eight frames are not enough to wind the dash right up")
        XCTAssertTrue(w.player.grounded)
    }

    func testTheStormWaitsBeforeItSetsOff() {
        let level = Rooms.build { b in b.flat(9000) }
        var w = GameWorld(level: level, options: RunOptions(chaser: true))
        w.player.pos.x = 500
        w.settleOnGround()
        w.run(idle, seconds: Tuning.chaserHeadStart)
        let waiting = w.chaserX
        XCTAssertFalse(w.caught)
        w.run(idle, seconds: 1)
        XCTAssertGreaterThan(w.chaserX, waiting, "after the wait the storm moves")
        w.run(idle, seconds: 6)
        XCTAssertTrue(w.caught, "standing still is still the end of the run")
    }

    func testAFullRunOnLevelGroundGoesRoundTwoLoops() {
        for rolling in [false, true] {
            let level = Rooms.build { b in
                b.flat(700)
                b.loop(radius: 96)
                b.flat(240)
                b.loop(radius: 96)
                b.flat(1500)
            }
            var w = GameWorld(level: level)
            // Rolling starts once he is up to speed, as a player would do it.
            XCTAssertTrue(w.run(right, until: { $0.player.pos.x > 560 }))
            let input = rolling ? InputFrame(moveX: 1, down: true) : right
            XCTAssertTrue(w.run(input, until: { $0.player.pos.x > 700 + 240 * 2 + 240 + 200 }, limit: 10),
                          "Pico did not get round the loops \(rolling ? "rolling" : "running")")
        }
    }

    func testPushingForwardGoesRoundALoopFromAStandstill() {
        let level = Rooms.build { b in
            b.flat(400)
            b.loop(radius: 96)
            b.flat(900)
        }
        let centre = level.loops[0].center.x
        // From the foot of the loop, from its very bottom and from part of the way up the far side.
        for offset in [-110.0, -40.0, 0.0, 40.0] {
            var w = GameWorld(level: level)
            w.player.pos = Vec2(centre + offset, 40)
            w.settleOnGround()
            XCTAssertTrue(w.run(right, until: { $0.player.grounded && $0.player.pos.x > centre + 300 }, limit: 6),
                          "starting \(Int(offset)) from the middle of the loop, pushing right must get round and out")
        }
    }

    func testStoneCannotBeGripped() {
        var w = GameWorld(level: corkRoom())
        w.player.pos.x = 1340
        w.settleOnGround()
        w.player.quills = 1
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.3)
        w.run(InputFrame(moveX: 1, quill: true), seconds: 0.05)
        XCTAssertFalse(w.player.isGripping)
    }

    func testWallJumpsClimbBetweenTwoCorkWalls() {
        var w = GameWorld(level: corkRoom())
        w.player.pos.x = 540
        w.settleOnGround()
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.3)
        var highest = 0.0
        var grips = 0
        for _ in 0..<(8 * 120) {
            var input = InputFrame(quill: !w.player.isGripping)
            if w.player.isGripping && w.player.gripTimer < Tuning.gripTime - 0.1 { input.jump = true }
            w.step(input)
            if w.events.contains(.grip) { grips += 1 }
            highest = max(highest, w.player.pos.y)
        }
        XCTAssertGreaterThan(grips, 3)
        XCTAssertGreaterThan(highest, 420, "alternating walls should carry Pico up the shaft")
    }

    func testTheSameWallCannotBeGrippedTwiceInARow() {
        let level = Rooms.build { b in
            b.flat(3000)
            b.box(Vec2(600, 0), width: 40, height: 900, material: .cork)
        }
        var w = GameWorld(level: level)
        w.player.pos.x = 540
        w.settleOnGround()
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.3)
        var grips = 0
        for _ in 0..<(5 * 120) {
            var input = InputFrame(moveX: 1, quill: !w.player.isGripping)
            if w.player.isGripping && w.player.gripTimer < Tuning.gripTime - 0.1 { input.jump = true }
            w.step(input)
            if w.events.contains(.grip) { grips += 1 }
            if w.player.grounded { break }
        }
        XCTAssertEqual(grips, 1)
    }

    func testBurstCostsAQuillAndWorksOncePerJump() {
        var w = GameWorld(level: Rooms.flat())
        w.run(InputFrame(jump: true), seconds: 0.2)
        w.step(InputFrame(quill: true))
        XCTAssertTrue(w.events.contains { if case .burst = $0 { return true } else { return false } })
        XCTAssertEqual(w.player.quills, Tuning.maxQuills - 1)
        w.step(idle)
        w.step(InputFrame(quill: true))
        XCTAssertEqual(w.player.quills, Tuning.maxQuills - 1, "only one burst per jump")
        w.run(idle, until: { $0.player.grounded })
        w.run(InputFrame(jump: true), seconds: 0.2)
        w.step(InputFrame(quill: true))
        XCTAssertEqual(w.player.quills, Tuning.maxQuills - 2)
    }

    func testBurstIsRefusedWithOneQuillLeft() {
        var w = GameWorld(level: Rooms.flat())
        w.player.quills = 1
        w.run(InputFrame(jump: true), seconds: 0.2)
        w.step(InputFrame(quill: true))
        XCTAssertEqual(w.player.quills, 1)
        XCTAssertTrue(w.events.contains(.burstDenied))
    }

    func testBurstBreaksNearbyContraptions() {
        let level = Rooms.build { b in
            b.flat(3000)
            b.enemy(.sawTop, at: Vec2(500, 16), range: 10)
            b.enemy(.windupMouse, at: Vec2(900, 16), range: 10)
        }
        var w = GameWorld(level: level)
        w.player.pos.x = 436
        w.settleOnGround()
        w.run(InputFrame(jump: true), seconds: 0.08)
        w.step(InputFrame(quill: true))
        XCTAssertFalse(w.enemies[0].alive)
        XCTAssertTrue(w.enemies[1].alive)
    }

    func testAButtonHeldThroughAHitIsNotANewPress() {
        var w = GameWorld(level: Rooms.flat())
        w.run(InputFrame(jump: true), seconds: 0.2)
        w.player.jumpBuffer = 0
        w.step(InputFrame(quill: true))
        let afterBurst = w.player.quills
        w.player.invulnerable = 0
        w.hurt(from: w.player.pos)
        XCTAssertEqual(w.player.quills, afterBurst - 1)
        w.player.burstUsed = false
        w.run(InputFrame(quill: true), seconds: 1)
        XCTAssertEqual(w.player.quills, afterBurst - 1, "holding the button through the stun must not burst again")
    }

    func testGrippingEndsCoyoteTime() {
        var w = GameWorld(level: corkRoom())
        w.player.pos.x = 540
        w.settleOnGround()
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.3)
        w.run(InputFrame(moveX: 1, quill: true), seconds: 0.05)
        XCTAssertTrue(w.player.isGripping)
        XCTAssertEqual(w.player.coyote, 0)
    }

    func testTappingARingDoesNotFarmFlow() {
        var w = GameWorld(level: hookRoom())
        w.player.pos.x = 600
        w.settleOnGround()
        w.run(InputFrame(jump: true), seconds: 0.2)
        for i in 0..<240 { w.step(InputFrame(quill: i % 6 < 3)) }
        XCTAssertLessThan(w.flow, 0.5)
        XCTAssertGreaterThanOrEqual(w.player.quills, Tuning.maxQuills - 1, "at most the one burst a jump allows")
    }

    func testTheTrainingShaftCanBeClimbed() {
        let level = TrainingRoom.make()
        guard let wall = level.chains.first(where: { $0.material == .cork }) else { return XCTFail("no cork") }
        let shaftX = wall.points.map(\.x).min()!
        var w = GameWorld(level: level)
        w.player.pos = Vec2(shaftX + 95, wall.points.map(\.y).min()! - 84 + 40)
        w.settleOnGround()
        let floor = w.player.pos.y
        w.run(InputFrame(moveX: 1, jump: true), seconds: 0.25)
        var top = floor
        for _ in 0..<(6 * 120) {
            var input = InputFrame(quill: true)
            if w.player.isGripping && w.player.gripTimer < Tuning.gripTime - 0.08 { input.jump = true }
            if !w.player.isGripping && w.player.pos.y > floor + 300 { input = InputFrame(moveX: 1) }
            w.step(input)
            top = max(top, w.player.pos.y)
            if w.player.grounded && w.player.pos.y > floor + 280 { break }
        }
        XCTAssertTrue(w.player.grounded && w.player.pos.y > floor + 280, "reached \(top - floor) above the floor")
    }
}
