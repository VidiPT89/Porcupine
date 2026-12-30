import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class BossTests: XCTestCase {
    private func arena() -> LevelData {
        Rooms.build { b in
            b.flat(1400)
            b.boss("kettle", x: b.x - 110)
        }
    }

    /// Stands Pico in the arena, out of the machine's reach.
    private func fight() -> GameWorld {
        var w = GameWorld(level: arena())
        w.options.invincible = true
        w.player.pos.x = w.boss!.home.x - 400
        w.settleOnGround()
        w.step(.none)
        return w
    }

    func testTheGateStaysShutUntilTheMachineIsBeaten() {
        var w = GameWorld(level: arena())
        w.options.invincible = true
        w.player.pos = w.level.goal + Vec2(40, 40)
        w.run(.none, seconds: 0.5)
        XCTAssertFalse(w.finished)
        w.boss!.defeated = true
        w.run(.none, seconds: 0.2)
        XCTAssertTrue(w.finished)
    }

    func testTheMachineWaitsUntilPicoEntersTheArena() {
        var w = GameWorld(level: arena())
        w.run(.none, seconds: 3)
        XCTAssertFalse(w.boss!.active)
        XCTAssertTrue(w.shots.isEmpty)
    }

    func testItWarnsBeforeEveryAttack() {
        var w = fight()
        var order: [String] = []
        for _ in 0..<(6 * 120) {
            w.step(.none)
            for e in w.events {
                if case .enemyAlert = e { order.append("warn") }
                if case .enemyAttack = e { order.append("attack") }
            }
        }
        XCTAssertGreaterThanOrEqual(order.count, 2)
        for (i, what) in order.enumerated() { XCTAssertEqual(what, i % 2 == 0 ? "warn" : "attack") }
    }

    func testItOnlyTakesDamageWhileTired() {
        var w = fight()
        w.options.invincible = false
        // Touching it while it rests hurts Pico and leaves the machine untouched.
        w.player.pos = w.boss!.pos + Vec2(-50, 0)
        w.player.curl = .jump
        w.player.grounded = false
        w.step(.none)
        XCTAssertEqual(w.boss!.health, w.boss!.maxHealth)
        XCTAssertEqual(w.player.quills, Tuning.maxQuills - 1)

        var t = fight()
        XCTAssertTrue(t.run(.none, until: { $0.boss!.vulnerable }, limit: 8))
        t.player.pos = t.boss!.pos + Vec2(-50, 0)
        t.player.curl = .jump
        t.player.grounded = false
        t.step(.none)
        XCTAssertEqual(t.boss!.health, t.boss!.maxHealth - 1)
        XCTAssertEqual(t.boss!.phase, .stunned)
    }

    func testAnUncurledPicoCannotHurtIt() {
        var w = fight()
        XCTAssertTrue(w.run(.none, until: { $0.boss!.vulnerable }, limit: 8))
        w.player.pos = w.boss!.pos + Vec2(-50, 0)
        w.player.curl = .none
        w.step(.none)
        XCTAssertEqual(w.boss!.health, w.boss!.maxHealth)
    }

    func testTheFightEndsAndTheStagesAdvance() {
        var w = fight()
        var stages: Set<Int> = [w.boss!.stage]
        var hits = 0
        for _ in 0..<(120 * 120) where !w.boss!.defeated {
            if w.boss!.vulnerable {
                w.player.pos = w.boss!.pos + Vec2(-50, 0)
                w.player.curl = .jump
                w.player.grounded = false
                w.player.invulnerable = 0
            } else {
                w.player.pos = Vec2(w.boss!.home.x - 420, w.boss!.home.y)
            }
            let before = w.boss!.health
            w.step(.none)
            if w.boss!.health < before { hits += 1 }
            stages.insert(w.boss!.stage)
        }
        XCTAssertTrue(w.boss!.defeated)
        XCTAssertEqual(hits, w.boss!.maxHealth)
        XCTAssertEqual(stages, [0, 1, 2])
        XCTAssertTrue(w.shots.isEmpty, "its shots vanish with it")
    }

    func testABurstAlsoCountsWhileItIsTired() {
        var w = fight()
        XCTAssertTrue(w.run(.none, until: { $0.boss!.vulnerable }, limit: 8))
        w.burstBoss(at: w.boss!.pos + Vec2(-60, 0))
        XCTAssertEqual(w.boss!.health, w.boss!.maxHealth - 1)
    }

    func testFallingBackToTheCheckpointKeepsTheDamageDone() {
        var w = fight()
        XCTAssertTrue(w.run(.none, until: { $0.boss!.vulnerable }, limit: 8))
        w.burstBoss(at: w.boss!.pos)
        w.respawn()
        XCTAssertEqual(w.boss!.health, w.boss!.maxHealth - 1)
        XCTAssertFalse(w.boss!.active)
    }
}

final class OneTouchTests: XCTestCase {
    /// One-touch mode only ever runs forwards, so the showdown has to turn Pico around for it.
    func testEveryLevelCanBeFinishedInOneTouchMode() {
        for info in LevelCatalog.levels {
            let level = LevelCatalog.level(info.id)!
            let run = LevelSolver().solve(level, goal: .gate, options: RunOptions(autoRun: true))
            XCTAssertNotNil(run, "\(info.id) cannot be finished in one-touch mode: \(LevelSolver.lastFailure)")
        }
    }
}

final class RushTests: XCTestCase {
    func testEveryShowdownOfTheRushCanBeWon() {
        XCTAssertEqual(BossSpec.kinds.count, 6)
        for stage in BossSpec.kinds.indices {
            let level = Pieces.rushLevel(stage)
            XCTAssertEqual(level.boss, BossSpec.kinds[stage])
            XCTAssertEqual(level.world, stage + 1)
            var solver = LevelSolver()
            solver.quick = true
            XCTAssertNotNil(solver.solve(level, goal: .gate), "showdown \(stage) of the rush cannot be won: \(LevelSolver.lastFailure)")
        }
    }

    func testTheRushRecordsTheBestTotalAndOpensAfterTheAdventure() {
        var save = SaveGame()
        XCTAssertFalse(save.rushUnlocked)
        for info in LevelCatalog.levels { save.levels[info.id, default: LevelRecord()].completed = true }
        XCTAssertTrue(save.rushUnlocked)
        XCTAssertFalse(save.completeRush(time: 200, assisted: false), "the first total is not a record beaten")
        XCTAssertFalse(save.completeRush(time: 150, assisted: true), "assisted totals are not recorded")
        XCTAssertEqual(save.stats.rushBest, 200)
        XCTAssertTrue(save.completeRush(time: 180, assisted: false))
        XCTAssertFalse(save.completeRush(time: 190, assisted: false))
        XCTAssertEqual(save.stats.rushBest, 180)
    }

    func testEveryShowdownHasANameAndEveryWorldEndsInOne() {
        for kind in BossSpec.kinds {
            XCTAssertNotNil(BossSpec.spec(kind))
            XCTAssertFalse(Texts.bossName(kind, .pt).isEmpty)
            XCTAssertFalse(Texts.bossName(kind, .en).isEmpty)
        }
        for world in 1...6 {
            let last = LevelCatalog.levels(inWorld: world).last
            XCTAssertEqual(last.flatMap { LevelCatalog.level($0.id)?.boss }, BossSpec.kinds[world - 1])
        }
    }
}
