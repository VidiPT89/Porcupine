import Foundation

/// World 6: Dr. Pega's tower of brass and glass, high above the clouds.
enum GreatLantern {
    /// The machine rooms: everything Pico has met so far, bolted together.
    static func level1() -> LevelData {
        var b = LevelBuilder(id: "lantern-1", world: 6, index: 0, material: .brass)
        b.flat(360)
        b.chestnutsOnGround(from: 200, to: 340)
        Pieces.thermal(&b, material: .glass)
        b.enemyOnGround(.shieldCan, x: b.x - 260, range: 110)
        Pieces.bounce(&b, material: .glass)
        b.enemy(.spyLamp, at: Vec2(b.x - 420, b.y + 90), range: 0)
        b.enemyOnGround(.windupMouse, x: b.x - 260, range: 110)
        b.checkpoint(x: b.x - 60)

        TrailChunks.doubleRings(&b)
        Pieces.climb(&b, tall: true)
        b.enemyOnGround(.trickSpring, x: b.x - 260, range: 0)
        b.checkpoint(x: b.x - 60)

        TrailChunks.kicker(&b)
        b.enemyOnGround(.sawTop, x: b.x - 80, range: 60)
        Pieces.underpass(&b, bridge: .glass)
        b.enemy(.umbrella, at: Vec2(b.x - 150, b.y + 170), range: 100)
        b.checkpoint(x: b.x - 60)

        TrailChunks.lookoutLoop(&b)
        b.enemyOnGround(.spitterPot, x: b.x - 60, range: 0)
        b.flat(460)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        return b.finish(parTime: 28)
    }

    /// Up the inside of the tower, on glass and hot air.
    static func level2() -> LevelData {
        var b = LevelBuilder(id: "lantern-2", world: 6, index: 1, material: .brass)
        b.flat(380)
        b.chestnutsOnGround(from: 200, to: 360)
        // A coal from the lamp room: for a while, contraptions cannot touch Pico.
        b.power(.ember, at: Vec2(300, b.y + 40))
        // Glass steps going up, each one a little slippery.
        for k in 0..<3 {
            b.ease(280, 110)
            b.flat(240)
            if k == 1 { b.enemyOnGround(.hopClock, x: b.x - 110, range: 70) }
        }
        Pieces.roofs(&b, material: .glass)
        b.enemyOnGround(.shieldCan, x: b.x - 900, range: 130)
        b.enemyOnGround(.trickSpring, x: b.x - 420, range: 0)
        b.checkpoint(x: b.x - 60)

        Pieces.thermal(&b, material: .glass)
        b.enemy(.spyLamp, at: Vec2(b.x - 300, b.y + 90), range: 0)
        b.enemyOnGround(.windupMouse, x: b.x - 200, range: 100)
        TrailChunks.thorns(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.ringsWithSpark(&b)
        b.enemyOnGround(.sawTop, x: b.x - 560, range: 110)
        Pieces.bounce(&b, material: .glass)
        TrailChunks.staircase(&b)
        b.checkpoint(x: b.x - 60)

        // The long slide down the outside of the tower, with the whole sky below.
        b.ease(300, 140)
        b.flat(200)
        let last = b.x
        b.ease(900, -420)
        b.chestnutsOnGround(from: last + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(240)
        b.loop(radius: 96)
        b.flat(520)
        b.chestnutsOnGround(from: b.x - 300, to: b.x - 20)
        return b.finish(parTime: 40)
    }

    /// The lamp room at the top, and Dr. Pega in his flying machine.
    static func level3() -> LevelData {
        var b = LevelBuilder(id: "lantern-3", world: 6, index: 2, material: .brass)
        b.flat(400)
        b.chestnutsOnGround(from: 200, to: 380)
        Pieces.thermal(&b, material: .glass)
        b.enemyOnGround(.shieldCan, x: b.x - 260, range: 110)
        TrailChunks.rings(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.climb(&b, tall: false)
        b.enemyOnGround(.trickSpring, x: b.x - 260, range: 0)
        Pieces.bounce(&b, material: .glass)
        b.enemy(.spyLamp, at: Vec2(b.x - 420, b.y + 90), range: 0)
        b.enemyOnGround(.windupMouse, x: b.x - 260, range: 110)
        b.checkpoint(x: b.x - 60)

        Pieces.awnings(&b, material: .glass)
        b.enemyOnGround(.sawTop, x: b.x - 300, range: 90)
        b.burr(Vec2(b.x - 120, b.y + 22))
        b.burr(Vec2(b.x - 60, b.y + 22))
        b.checkpoint(x: b.x - 80)

        Pieces.arena(&b, boss: "pega")
        return b.finish(parTime: 57)
    }
}
