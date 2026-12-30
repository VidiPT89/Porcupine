import Foundation

/// World 5: cliffs, wet sand and waves as tall as houses.
enum GiantsCoast {
    /// Kelp stretched between the rocks throws Pico up the cliff; lamps on the path call the patrols.
    static func level1() -> LevelData {
        var b = LevelBuilder(id: "coast-1", world: 5, index: 0, material: .sand)
        b.flat(360)
        b.chestnutsOnGround(from: 200, to: 340)
        // The first bounce is alone on the beach.
        Pieces.bounce(&b, material: .stone)
        TrailChunks.hills(&b)
        b.enemy(.spyLamp, at: Vec2(b.x - 420, b.y + 90), range: 0)
        b.checkpoint(x: b.x - 60)

        Pieces.roofs(&b, material: .stone)
        b.enemyOnGround(.shieldCan, x: b.x - 900, range: 130)
        b.enemyOnGround(.windupMouse, x: b.x - 420, range: 110)
        b.enemy(.spyLamp, at: Vec2(b.x - 560, b.y + 90), range: 0)
        b.checkpoint(x: b.x - 60)

        // Down the cliff path, off a ramp and over the rock pools.
        TrailChunks.kicker(&b)
        Pieces.shallows(&b, width: 420)
        Pieces.ringsWithSpark(&b)
        b.enemyOnGround(.hopClock, x: b.x - 560, range: 100)
        b.checkpoint(x: b.x - 60)

        Pieces.climb(&b, tall: false)
        b.enemy(.umbrella, at: Vec2(b.x - 300, b.y + 170), range: 110)
        Pieces.bounce(&b, material: .stone)
        b.ease(560, -220)
        b.chestnutsOnGround(from: b.x - 540, to: b.x - 20, spacing: 48)
        b.flat(460)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        return b.finish(parTime: 24)
    }

    /// A wave follows Pico the whole way. There is no time to stand still.
    static func level2() -> LevelData {
        var b = LevelBuilder(id: "coast-2", world: 5, index: 1, material: .sand)
        b.data.tide = true
        b.flat(420)
        b.chestnutsOnGround(from: 200, to: 400)
        let first = b.x
        b.ease(600, -240)
        b.chestnutsOnGround(from: first + 40, to: b.x - 20, spacing: 48)
        b.flat(200)
        TrailChunks.hills(&b)
        Pieces.roofs(&b, material: .stone)
        b.checkpoint(x: b.x - 60)

        TrailChunks.kicker(&b)
        Pieces.bounce(&b, material: .stone)
        b.enemyOnGround(.windupMouse, x: b.x - 300, range: 110)
        b.checkpoint(x: b.x - 60)

        Pieces.ringsWithSpark(&b)
        TrailChunks.lookoutLoop(&b)
        b.checkpoint(x: b.x - 60)

        Pieces.underpass(&b)
        TrailChunks.valley(&b)
        b.checkpoint(x: b.x - 60)

        // The last run down to the harbour wall.
        b.ease(300, 140)
        b.flat(200)
        let last = b.x
        b.ease(700, -320)
        b.chestnutsOnGround(from: last + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(560)
        b.chestnutsOnGround(from: b.x - 300, to: b.x - 20)
        return b.finish(parTime: 37)
    }

    /// The harbour at the foot of the lighthouse, and the Brass Octopus in it.
    static func level3() -> LevelData {
        var b = LevelBuilder(id: "coast-3", world: 5, index: 2, material: .sand)
        b.flat(400)
        b.chestnutsOnGround(from: 200, to: 380)
        Pieces.bounce(&b, material: .stone)
        b.enemyOnGround(.shieldCan, x: b.x - 300, range: 120)
        Pieces.awnings(&b)
        b.enemy(.spyLamp, at: Vec2(b.x - 380, b.y + 90), range: 0)
        b.enemyOnGround(.windupMouse, x: b.x - 240, range: 100)
        b.checkpoint(x: b.x - 60)

        TrailChunks.doubleRings(&b)
        Pieces.climb(&b, tall: false)
        b.enemyOnGround(.hopClock, x: b.x - 280, range: 100)
        b.checkpoint(x: b.x - 60)

        Pieces.shallows(&b, width: 420)
        Pieces.underpass(&b)
        b.burr(Vec2(b.x - 160, b.y + 22))
        b.checkpoint(x: b.x - 80)

        Pieces.arena(&b, boss: "octopus")
        return b.finish(parTime: 53)
    }
}
