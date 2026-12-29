import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class RulesTests: XCTestCase {
    private func room() -> LevelData {
        Rooms.build { b in
            b.flat(4000)
            b.hazard(.thorns, Rect(minX: 600, minY: 0, maxX: 660, maxY: 14))
            b.chestnuts(from: Vec2(1000, 26), count: 45, step: Vec2(24, 0))
            b.checkpoint(x: 900)
        }
    }

    func testDamageCostsAQuillAndGivesInvulnerability() {
        var w = GameWorld(level: room())
        let seen = w.run(right, until: { $0.player.quills < Tuning.maxQuills })
        XCTAssertTrue(seen)
        XCTAssertEqual(w.player.quills, Tuning.maxQuills - 1)
        XCTAssertEqual(w.player.invulnerable, Tuning.invulnerableTime, accuracy: 0.02)
        XCTAssertFalse(w.hurt(from: w.player.pos), "no damage while invulnerable")
        XCTAssertEqual(w.player.quills, Tuning.maxQuills - 1)
    }

    func testDamageWithNoQuillsReturnsToTheCheckpointWithoutEndingTheRun() {
        var w = GameWorld(level: room())
        w.player.pos.x = 1000
        w.settleOnGround()
        w.step(idle)
        XCTAssertEqual(w.checkpoint, -1)
        w.player.pos.x = 905
        w.settleOnGround()
        w.step(idle)
        XCTAssertEqual(w.checkpoint, 0)
        w.player.pos.x = 2500
        w.settleOnGround()
        w.player.quills = 0
        XCTAssertTrue(w.hurt(from: w.player.pos))
        XCTAssertEqual(w.player.pos.x, 900, accuracy: 0.01)
        XCTAssertEqual(w.player.quills, Tuning.respawnQuills)
        XCTAssertFalse(w.finished)
    }

    func testTwentyChestnutsGrowAQuillBack() {
        var w = GameWorld(level: room())
        w.player.pos.x = 960
        w.settleOnGround()
        w.player.quills = 3
        w.player.invulnerable = 0
        var grown = 0
        for _ in 0..<(6 * 120) {
            w.step(right)
            grown += w.events.filter { $0 == .quillGrown }.count
        }
        XCTAssertEqual(w.chestnuts, 45)
        XCTAssertEqual(grown, 2)
        XCTAssertEqual(w.player.quills, 5)
    }

    func testChestnutsCountForScoreWhenQuillsAreFull() {
        var w = GameWorld(level: room())
        w.player.pos.x = 960
        w.settleOnGround()
        w.run(right, seconds: 6)
        XCTAssertEqual(w.player.quills, Tuning.maxQuills)
        XCTAssertEqual(w.player.chestnutBank, 0)
        XCTAssertGreaterThanOrEqual(w.score, 45 * 10)
    }

    func testFlowRisesWithChainsAndFallsWhenStanding() {
        var w = GameWorld(level: room())
        XCTAssertEqual(w.flowLevel, 1)
        for _ in 0..<25 { w.addFlow(0.1) }
        XCTAssertEqual(w.flowLevel, 3)
        w.addFlow(5)
        XCTAssertEqual(w.flowLevel, 4)
        XCTAssertEqual(w.bestFlowLevel, 4)
        w.run(idle, seconds: 8)
        XCTAssertEqual(w.flowLevel, 1)
    }

    func testFlowNeverChangesTopSpeed() {
        var calm = GameWorld(level: Rooms.flat())
        var flowing = GameWorld(level: Rooms.flat())
        flowing.addFlow(3.9)
        for _ in 0..<360 {
            calm.step(right)
            flowing.addFlow(0.5)
            flowing.step(right)
        }
        XCTAssertEqual(flowing.flowLevel, 4)
        XCTAssertEqual(calm.player.pos.x, flowing.player.pos.x, accuracy: 1e-9)
    }

    func testDamageDropsAFlowLevel() {
        var w = GameWorld(level: Rooms.flat())
        w.addFlow(2.5)
        XCTAssertEqual(w.flowLevel, 3)
        w.hurt(from: w.player.pos)
        XCTAssertEqual(w.flowLevel, 2)
    }

    func testReachingTheGateFinishesAndStopsTheClock() {
        let level = Rooms.build { b in b.flat(900) }
        var w = GameWorld(level: level)
        XCTAssertTrue(w.run(right, until: { $0.finished }))
        let time = w.time
        w.run(right, seconds: 1)
        XCTAssertEqual(w.time, time)
        XCTAssertLessThan(w.player.speed, 5, "Pico stops by himself after the gate")
    }

    func testFallingIntoAPitCostsAQuillAndRespawns() {
        let level = Rooms.build { b in
            b.flat(700)
            b.gap(400)
            b.flat(900)
        }
        var w = GameWorld(level: level)
        let seen = w.run(right, seconds: 6)
        XCTAssertTrue(seen.contains(.respawn))
        XCTAssertLessThan(w.player.quills, Tuning.maxQuills)
    }

    func testShellAbsorbsOneHit() {
        var w = GameWorld(level: Rooms.flat())
        w.player.shell = true
        XCTAssertFalse(w.hurt(from: w.player.pos))
        XCTAssertEqual(w.player.quills, Tuning.maxQuills)
        XCTAssertFalse(w.player.shell)
    }

    func testInvincibleOptionPreventsDamage() {
        var w = GameWorld(level: room(), options: RunOptions(invincible: true))
        w.run(right, seconds: 4)
        XCTAssertEqual(w.player.quills, Tuning.maxQuills)
    }

    func testOneTouchModeRunsByItself() {
        var w = GameWorld(level: Rooms.flat(), options: RunOptions(autoRun: true))
        w.run(idle, seconds: 2)
        XCTAssertGreaterThan(w.player.pos.x, 500)
    }

    func testCurledPicoBreaksAMouseAndAStandingOneIsHurt() {
        let level = Rooms.build { b in
            b.flat(3000)
            b.enemy(.windupMouse, at: Vec2(700, 16), range: 4)
        }
        var roller = GameWorld(level: level)
        roller.run(right, seconds: 1)
        var beaten = false
        for _ in 0..<360 {
            roller.step(InputFrame(moveX: 1, down: true))
            if roller.events.contains(.enemyDefeated(.windupMouse, roller.enemies[0].pos)) { beaten = true }
        }
        XCTAssertTrue(beaten)
        XCTAssertEqual(roller.player.quills, Tuning.maxQuills)

        var walker = GameWorld(level: level)
        walker.run(right, seconds: 3)
        XCTAssertEqual(walker.player.quills, Tuning.maxQuills - 1)
        XCTAssertTrue(walker.enemies[0].alive)
    }
}
