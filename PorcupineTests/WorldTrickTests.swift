import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

/// The tricks of worlds three to six: the wave, hot air, bouncy lines and shallow water.
final class WorldTrickTests: XCTestCase {
    private func shore(tide: Bool) -> LevelData {
        var level = Rooms.build { b in
            b.flat(9000)
            b.checkpoint(x: 1200)
        }
        level.tide = tide
        return level
    }

    func testTheWaveWaitsForPicoToSetOff() {
        var w = GameWorld(level: shore(tide: true))
        _ = w.run(idle, seconds: 6)
        XCTAssertEqual(w.hits, 0, "standing at the start is safe")
    }

    func testTheWaveCatchesWhoeverStopsAndSendsThemBackWithoutEndingTheRun() {
        var w = GameWorld(level: shore(tide: true))
        XCTAssertTrue(w.run(right, until: { $0.player.pos.x > 1500 }))
        XCTAssertEqual(w.hits, 0)
        XCTAssertTrue(w.run(idle, until: { $0.hits > 0 }, limit: 8), "the wave never arrived")
        XCTAssertFalse(w.finished)
        XCTAssertEqual(w.checkpoint, 0)
        XCTAssertLessThan(w.player.pos.x, 1300, "Pico goes back to the checkpoint")
        XCTAssertLessThan(w.chaserX, w.player.pos.x - 300, "the wave gives room again after a catch")
    }

    func testBeingSentBackByAnythingElseAlsoMovesTheWaveBack() {
        var w = GameWorld(level: shore(tide: true))
        XCTAssertTrue(w.run(right, until: { $0.player.pos.x > 3500 }))
        let before = w.hits
        w.respawn()
        w.step(idle)
        XCTAssertEqual(w.hits, before, "the wave must not catch Pico the moment he is sent back")
        XCTAssertLessThan(w.chaserX, w.player.pos.x - 300)
    }

    func testRunningFlatOutStaysAheadOfTheWave() {
        var w = GameWorld(level: shore(tide: true))
        _ = w.run(right, seconds: 12)
        XCTAssertEqual(w.hits, 0)
    }

    func testLevelsWithoutTheWaveHaveNone() {
        var w = GameWorld(level: shore(tide: false))
        XCTAssertTrue(w.run(right, until: { $0.player.pos.x > 1500 }))
        _ = w.run(idle, seconds: 8)
        XCTAssertEqual(w.hits, 0)
    }

    func testHotAirLiftsPicoHigherThanAJump() {
        func peak(draft: Bool) -> Double {
            let level = Rooms.build { b in
                b.flat(3000)
                if draft { b.zone(.updraft, Rect(minX: 500, minY: 0, maxX: 700, maxY: 500), vector: Vec2(0, 2700)) }
            }
            var w = GameWorld(level: level)
            w.player.pos.x = 600
            w.settleOnGround()
            var top = 0.0
            for i in 0..<240 {
                w.step(i < 20 ? InputFrame(jump: true) : idle)
                top = max(top, w.player.pos.y)
            }
            return top
        }
        XCTAssertGreaterThan(peak(draft: true), peak(draft: false) + 150)
    }

    func testABouncyLineThrowsPicoUp() {
        let level = Rooms.build { b in
            b.flat(3000)
            b.zone(.bouncy, Rect(minX: 500, minY: 0, maxX: 700, maxY: 30), vector: Vec2(0, 860))
        }
        var w = GameWorld(level: level)
        XCTAssertTrue(w.run(right, until: { $0.player.pos.x > 480 }))
        XCTAssertTrue(w.run(right, until: { $0.player.pos.y > 150 }, limit: 3), "the line did not throw Pico")
    }

    func testShallowWaterSlowsARunButNotARoll() {
        func speed(rolling: Bool) -> Double {
            let level = Rooms.build { b in
                b.flat(6000)
                b.zone(.shallows, Rect(minX: 1500, minY: -10, maxX: 4500, maxY: 30))
            }
            var w = GameWorld(level: level)
            XCTAssertTrue(w.run(right, until: { $0.player.pos.x > 1400 }))
            _ = w.run(rolling ? InputFrame(moveX: 1, down: true) : right, seconds: 1.2)
            return abs(w.player.gs)
        }
        XCTAssertLessThanOrEqual(speed(rolling: false), 245)
        XCTAssertGreaterThan(speed(rolling: true), 250)
    }

    func testEveryContraptionAndEveryTrickIsUsedInTheAdventure() {
        var kinds = Set<EnemyKind>()
        var zones = Set<ZoneKind>()
        var powers = Set<PowerKind>()
        var tide = false
        for info in LevelCatalog.levels {
            guard let level = LevelCatalog.level(info.id) else { continue }
            level.enemies.forEach { kinds.insert($0.kind) }
            level.zones.forEach { zones.insert($0.kind) }
            level.powerUps.forEach { powers.insert($0.kind) }
            tide = tide || level.tide
        }
        XCTAssertEqual(kinds.count, 8, "the Adventure promises eight contraptions")
        XCTAssertEqual(zones, [.updraft, .bouncy, .shallows])
        XCTAssertEqual(powers, [.magnet, .shell, .wind, .ember])
        XCTAssertTrue(tide)
    }

    func testASaveFromBeforeTheNewWorldsKeepsItsAchievements() {
        var save = SaveGame()
        save.achievements = ["sparks-9", "chestnuts-2500", "gone-for-good"]
        save.normaliseCosmetics()
        XCTAssertEqual(Set(save.achievements), ["sparks-27", "chestnuts-2500"])
        XCTAssertLessThanOrEqual(save.achievements.count, Achievements.all.count)
    }
}
