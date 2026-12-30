import Foundation

/// World 3: mirrors of shallow water, heaps of salt and roofs of glass. Everything is a little slippery.
enum GlassSaltpans {
    /// Still pans to wade through, glass roofs above them and a first can with a shield.
    static func level1() -> LevelData {
        var b = LevelBuilder(id: "salt-1", world: 3, index: 0, material: .salt)
        b.flat(360)
        b.chestnutsOnGround(from: 200, to: 340)
        // The first pan is safe: nothing in it but water.
        Pieces.shallows(&b, width: 420)
        b.hill(280, 50)
        b.hill(280, -40)
        b.flat(220)
        Pieces.roofs(&b, material: .glass)
        b.enemyOnGround(.shieldCan, x: b.x - 700, range: 120)
        b.checkpoint(x: b.x - 60)

        // A can patrols the second pan, where running is slow.
        Pieces.shallows(&b, width: 560)
        b.enemyOnGround(.shieldCan, x: b.x - 420, range: 150)
        TrailChunks.kicker(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.underpass(&b, bridge: .glass)
        b.enemy(.umbrella, at: Vec2(b.x - 150, b.y + 170), range: 100)
        TrailChunks.lookoutLoop(&b)
        b.burr(Vec2(b.x - 100, b.y + 22))
        b.checkpoint(x: b.x - 60)

        Pieces.awnings(&b, material: .glass)
        b.enemyOnGround(.shieldCan, x: b.x - 280, range: 100)
        b.ease(560, -220)
        b.chestnutsOnGround(from: b.x - 540, to: b.x - 20, spacing: 48)
        b.flat(160)
        b.hill(300, 50)
        b.flat(400)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        return b.finish(parTime: 26)
    }

    /// Heaps of salt to climb and slide down, with rings over the widest pan.
    static func level2() -> LevelData {
        var b = LevelBuilder(id: "salt-2", world: 3, index: 1, material: .salt)
        b.flat(380)
        b.chestnutsOnGround(from: 200, to: 360)
        // Three heaps, each higher than the last.
        for k in 0..<3 {
            let x0 = b.x
            b.hill(360, 70 + Double(k) * 30)
            b.chestnutsOnGround(from: x0 + 20, to: b.x - 20, spacing: 44)
            b.flat(160)
        }
        b.enemyOnGround(.hopClock, x: b.x - 80, range: 60)
        Pieces.ringsWithSpark(&b)
        b.enemyOnGround(.shieldCan, x: b.x - 560, range: 130)
        b.checkpoint(x: b.x - 60)

        // A long sheet of glass over the water: fast, and hard to stop on.
        b.flat(260)
        b.spring(at: Vec2(b.x - 60, b.y + 10))
        b.island(at: Vec2(b.x + 40, b.y + 250), material: .glass) { t in
            t.flat(520)
            t.ease(320, -70)
        }
        b.chestnuts(from: Vec2(b.x + 70, b.y + 276), count: 14)
        let pan = b.x
        b.flat(1100)
        b.zone(.shallows, Rect(minX: pan + 80, minY: b.y - 2, maxX: b.x - 160, maxY: b.y + 22))
        b.chestnutsOnGround(from: pan + 120, to: b.x - 200, spacing: 60)
        b.enemyOnGround(.shieldCan, x: b.x - 520, range: 160)
        b.checkpoint(x: b.x - 60)

        TrailChunks.thorns(&b)
        Pieces.climb(&b, tall: false)
        b.enemyOnGround(.hopClock, x: b.x - 280, range: 100)
        b.checkpoint(x: b.x - 60)

        TrailChunks.doubleRings(&b)
        Pieces.shallows(&b, width: 480)
        b.enemyOnGround(.shieldCan, x: b.x - 380, range: 140)
        Pieces.underpass(&b, bridge: .glass)
        b.checkpoint(x: b.x - 60)

        // The last heap, and a loop at the bottom of it.
        b.ease(300, 140)
        b.flat(200)
        let last = b.x
        b.ease(700, -320)
        b.chestnutsOnGround(from: last + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(520)
        b.chestnutsOnGround(from: b.x - 300, to: b.x - 20)
        return b.finish(parTime: 26)
    }

    /// The old windmill, and the crab that has moved into it.
    static func level3() -> LevelData {
        var b = LevelBuilder(id: "salt-3", world: 3, index: 2, material: .salt)
        b.flat(400)
        b.chestnutsOnGround(from: 200, to: 380)
        b.hill(320, 70)
        b.flat(200)
        Pieces.awnings(&b, material: .glass)
        b.enemyOnGround(.shieldCan, x: b.x - 300, range: 110)
        TrailChunks.kicker(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.ringsWithSpark(&b)
        b.enemyOnGround(.hopClock, x: b.x - 600, range: 100)
        Pieces.shallows(&b, width: 460)
        b.enemyOnGround(.shieldCan, x: b.x - 360, range: 130)
        b.checkpoint(x: b.x - 60)

        Pieces.underpass(&b, bridge: .glass)
        b.burr(Vec2(b.x - 160, b.y + 22))
        b.checkpoint(x: b.x - 80)

        Pieces.arena(&b, boss: "crab")
        return b.finish(parTime: 47)
    }
}
