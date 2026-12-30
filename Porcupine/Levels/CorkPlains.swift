import Foundation

/// World 4: a golden plain of cork oaks, with bark to grip and hot air rising off the ground.
enum CorkPlains {
    /// Cork walls to climb in safety, a first thermal and a spring that is not what it seems.
    static func level1() -> LevelData {
        var b = LevelBuilder(id: "cork-1", world: 4, index: 0)
        b.flat(360)
        b.chestnutsOnGround(from: 200, to: 340)
        TrailChunks.hills(&b)
        Pieces.climb(&b, tall: false, material: .cork)
        b.checkpoint(x: b.x - 60)

        // The first thermal stands alone, with nothing near to hurt.
        Pieces.thermal(&b, material: .cork)
        b.flat(240)
        b.enemyOnGround(.trickSpring, x: b.x - 120, range: 0)
        TrailChunks.kicker(&b)
        b.checkpoint(x: b.x - 60)

        TrailChunks.trunk(&b)
        b.enemyOnGround(.windupMouse, x: b.x - 300, range: 110)
        TrailChunks.stones(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.underpass(&b, bridge: .cork)
        b.flat(240)
        b.enemyOnGround(.trickSpring, x: b.x - 120, range: 0)
        let last = b.x
        b.ease(700, -300)
        b.chestnutsOnGround(from: last + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(520)
        b.chestnutsOnGround(from: b.x - 300, to: b.x - 20)
        return b.finish(parTime: 26)
    }

    /// The hot wind: thermals one after another carry the high road over the plain.
    static func level2() -> LevelData {
        var b = LevelBuilder(id: "cork-2", world: 4, index: 1)
        b.flat(380)
        b.chestnutsOnGround(from: 200, to: 360)
        TrailChunks.valley(&b)

        // Two thermals in a row: the first lifts to a shelf, the second carries on from it.
        Pieces.thermal(&b, material: .cork)
        let s = Vec2(b.x - 160, b.y)
        b.zone(.updraft, Rect(minX: s.x - 130, minY: s.y + 330, maxX: s.x - 20, maxY: s.y + 620), vector: Vec2(0, 2700))
        b.island(at: s + Vec2(20, 540), material: .cork) { t in
            t.flat(360)
            t.ease(300, -80)
        }
        b.chestnuts(from: s + Vec2(50, 566), count: 10)
        b.power(.wind, at: s + Vec2(420, 560))
        b.flat(900)
        b.enemyOnGround(.trickSpring, x: b.x - 640, range: 0)
        b.enemyOnGround(.windupMouse, x: b.x - 300, range: 120)
        b.chestnutsOnGround(from: b.x - 800, to: b.x - 100, spacing: 60)
        b.checkpoint(x: b.x - 60)

        Pieces.climb(&b, tall: true, material: .cork)
        b.enemy(.umbrella, at: Vec2(b.x - 300, b.y + 170), range: 110)
        TrailChunks.staircase(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.ringsWithSpark(&b)
        b.enemyOnGround(.trickSpring, x: b.x - 520, range: 0)
        TrailChunks.thorns(&b)
        b.checkpoint(x: b.x - 60)

        TrailChunks.lookoutLoop(&b)
        b.enemyOnGround(.spitterPot, x: b.x - 60, range: 0)
        b.flat(420)
        b.hill(300, 50)
        b.flat(400)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        return b.finish(parTime: 30)
    }

    /// The threshing floor, where the Clockwork Reaper works day and night.
    static func level3() -> LevelData {
        var b = LevelBuilder(id: "cork-3", world: 4, index: 2)
        b.flat(400)
        b.chestnutsOnGround(from: 200, to: 380)
        Pieces.thermal(&b, material: .cork)
        b.enemyOnGround(.trickSpring, x: b.x - 200, range: 0)
        TrailChunks.logs(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.climb(&b, tall: false, material: .cork)
        b.enemyOnGround(.windupMouse, x: b.x - 300, range: 110)
        TrailChunks.kicker(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.awnings(&b, material: .cork)
        b.enemyOnGround(.sawTop, x: b.x - 300, range: 90)
        b.burr(Vec2(b.x - 120, b.y + 22))
        b.checkpoint(x: b.x - 80)

        Pieces.arena(&b, boss: "reaper")
        return b.finish(parTime: 64)
    }
}
