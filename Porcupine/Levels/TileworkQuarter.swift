import Foundation

/// World 2: steep alleys, awnings, rooftops and a tram that has lost its driver.
enum TileworkQuarter {
    /// Three ledges like awnings, with a spark above the last one.
    private static func awnings(_ b: inout LevelBuilder) {
        let s = Vec2(b.x, b.y)
        b.ledge(s + Vec2(40, 84), width: 110)
        b.ledge(s + Vec2(200, 160), width: 110)
        b.ledge(s + Vec2(380, 160), width: 110)
        b.spark(s + Vec2(435, 210))
        b.data.sparkGuides.append([s + Vec2(95, 110), s + Vec2(255, 186), s + Vec2(435, 200)])
        b.chestnuts(from: s + Vec2(215, 186), count: 3)
        b.flat(620)
    }

    /// Two wooden scaffolds close together: climb between them to the roof and the spark.
    private static func houses(_ b: inout LevelBuilder, tall: Bool) {
        let t = Vec2(b.x, b.y)
        let roof = tall ? 400.0 : 300.0
        b.box(t + Vec2(0, 84), width: 40, height: roof + 30, material: .wood)
        b.box(t + Vec2(150, 84), width: 40, height: roof - 84, material: .wood)
        b.island(at: t + Vec2(190, roof), thickness: 40, material: .wood) { $0.flat(tall ? 240 : 220) }
        b.chestnuts(from: t + Vec2(95, 100), count: tall ? 7 : 5, step: Vec2(0, 44))
        if tall {
            b.spark(t + Vec2(380, 440))
            b.data.sparkGuides.append([t + Vec2(95, 16), t + Vec2(95, 180), t + Vec2(95, 330), t + Vec2(240, 422), t + Vec2(380, 440)])
        } else {
            b.spark(t + Vec2(360, 340))
            b.data.sparkGuides.append([t + Vec2(95, 16), t + Vec2(95, 230), t + Vec2(240, 322), t + Vec2(360, 340)])
        }
        b.flat(740)
    }

    /// A passage under a footbridge hides a spark; the bridge is the quick way.
    private static func underpass(_ b: inout LevelBuilder) {
        let dip = Vec2(b.x, b.y)
        b.ease(200, -110)
        b.flat(420)
        b.ease(200, 110)
        b.box(dip + Vec2(120, -44), width: 580, height: 44, material: .stone)
        b.spark(dip + Vec2(410, -88))
        b.chestnuts(from: dip + Vec2(250, -86), count: 5)
        b.chestnuts(from: dip + Vec2(460, -86), count: 5)
        b.data.sparkGuides.append([dip + Vec2(120, -70), dip + Vec2(410, -90)])
        b.chestnuts(from: dip + Vec2(160, 26), count: 16)
        b.flat(300)
    }

    /// Steep alleys: steps down the hill, awnings and a first climb between houses.
    static func level1() -> LevelData {
        var b = LevelBuilder(id: "tiles-1", world: 2, index: 0, material: .tile)
        b.flat(360)
        b.chestnutsOnGround(from: 200, to: 340)
        // The alley drops in three flights.
        for k in 0..<3 {
            let x0 = b.x
            b.ease(260, -90)
            b.flat(240)
            b.chestnutsOnGround(from: x0 + 20, to: b.x - 20, spacing: 44)
            if k == 1 { b.enemyOnGround(.hopClock, x: b.x - 110, range: 70) }
        }
        b.flat(200)
        awnings(&b)
        b.enemyOnGround(.sawTop, x: b.x - 300, range: 90)
        b.checkpoint(x: b.x - 60)

        // Cobbled bumps, then the long street down into a loop.
        b.hill(280, 50)
        b.hill(280, -40)
        b.flat(200)
        b.ease(300, 140)
        b.flat(220)
        let drop = b.x
        b.ease(700, -320)
        b.chestnutsOnGround(from: drop + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(380)
        b.burr(Vec2(b.x - 180, b.y + 22))
        b.checkpoint(x: b.x - 80)

        // Rings over three flower beds full of thorns.
        TrailChunks.doubleRings(&b)
        b.ease(360, 150)
        b.flat(200)
        houses(&b, tall: false)
        b.enemyOnGround(.hopClock, x: b.x - 280, range: 100)
        b.flat(200)
        b.checkpoint(x: b.x - 60)
        TrailChunks.stones(&b)
        b.ease(360, 150)
        b.flat(200)

        underpass(&b)
        b.enemy(.umbrella, at: Vec2(b.x - 150, b.y + 170), range: 100)
        b.checkpoint(x: b.x - 60)

        // A washing line flings Pico over the last street.
        b.flat(220)
        b.spring(at: Vec2(b.x - 60, b.y + 10))
        b.island(at: Vec2(b.x + 40, b.y + 250), material: .stone) { t in
            t.flat(220)
            t.ease(300, -60)
        }
        b.chestnuts(from: Vec2(b.x + 70, b.y + 276), count: 6)
        b.flat(640)
        b.enemyOnGround(.sawTop, x: b.x - 320, range: 110)
        b.ease(560, -220)
        b.chestnutsOnGround(from: b.x - 540, to: b.x - 20, spacing: 48)
        b.flat(160)
        b.hill(300, 50)
        b.flat(400)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        return b.finish(parTime: 23)
    }

    /// Over the rooftops: washing lines, chimneys and rings between the houses.
    static func level2() -> LevelData {
        var b = LevelBuilder(id: "tiles-2", world: 2, index: 1, material: .tile)
        b.flat(420)
        b.chestnutsOnGround(from: 200, to: 400)

        // Up a washing line to the first roof, where a spark sits by the chimney.
        b.spring(at: Vec2(b.x - 60, b.y + 10))
        let roof = Vec2(b.x + 40, b.y + 250)
        b.island(at: roof, material: .stone) { $0.flat(300) }
        b.chestnuts(from: roof + Vec2(30, 26), count: 5)
        b.spark(roof + Vec2(230, 60))
        b.data.sparkGuides.append([Vec2(b.x - 60, b.y + 30), roof + Vec2(80, 26), roof + Vec2(230, 50)])
        // Two more roofs carry on above the street; the street itself is the slow way.
        b.island(at: roof + Vec2(420, -30), material: .stone) { $0.flat(300) }
        b.island(at: roof + Vec2(840, -60), material: .stone) { $0.flat(300) }
        b.chestnuts(from: roof + Vec2(450, -4), count: 8)
        b.chestnuts(from: roof + Vec2(870, -34), count: 8)
        b.flat(1500)
        b.enemyOnGround(.hopClock, x: b.x - 1000, range: 110)
        b.enemyOnGround(.sawTop, x: b.x - 480, range: 110)
        b.chestnutsOnGround(from: b.x - 1300, to: b.x - 100, spacing: 60)
        b.checkpoint(x: b.x - 60)

        // A dip between two squares, then a ramp into the open air.
        b.ease(480, -190)
        b.flat(140)
        b.hill(300, 60)
        b.flat(120)
        b.ease(480, 190)
        b.flat(240)
        let x0 = b.x
        b.ease(420, -150)
        b.chestnutsOnGround(from: x0 + 30, to: b.x - 20, spacing: 44)
        b.flat(80)
        let base = b.y
        b.launch(radius: 200, angle: 34)
        let kick = b.cursor
        b.chestnutArc(from: kick + Vec2(40, 40), to: kick + Vec2(460, -20), height: 130, count: 11)
        b.step(-(kick.y - base))
        b.flat(700)
        b.ease(300, 150)
        b.flat(360)
        b.checkpoint(x: b.x - 120)

        // Rings between the houses; a balcony high on the far side holds the second spark.
        let edge = b.y
        b.launch(radius: 150, angle: 30)
        let lip = b.cursor
        b.hook(lip + Vec2(160, 150))
        b.hook(lip + Vec2(420, 160))
        b.hook(lip + Vec2(680, 160))
        b.chestnutArc(from: lip + Vec2(70, 30), to: lip + Vec2(250, 30), height: -50, count: 6)
        b.chestnutArc(from: lip + Vec2(330, 40), to: lip + Vec2(510, 40), height: -50, count: 6)
        b.chestnutArc(from: lip + Vec2(590, 40), to: lip + Vec2(770, 40), height: -50, count: 6)
        b.island(at: lip + Vec2(800, 200), material: .stone) { $0.flat(180) }
        b.spark(lip + Vec2(900, 240))
        b.data.sparkGuides.append([lip + Vec2(160, 70), lip + Vec2(420, 80), lip + Vec2(680, 90), lip + Vec2(840, 226), lip + Vec2(900, 240)])
        b.gap(900, rise: edge - lip.y)
        b.flat(460)
        b.checkpoint(x: b.x - 320)

        houses(&b, tall: true)
        b.enemyOnGround(.hopClock, x: b.x - 260, range: 110)

        // Down the last street, through a loop, to the gate.
        b.ease(300, 140)
        b.flat(200)
        let last = b.x
        b.ease(700, -320)
        b.chestnutsOnGround(from: last + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(520)
        b.chestnutsOnGround(from: b.x - 300, to: b.x - 20)
        return b.finish(parTime: 28)
    }

    /// The tram depot, and the Runaway Tram itself.
    static func level3() -> LevelData {
        var b = LevelBuilder(id: "tiles-3", world: 2, index: 2, material: .tile)
        b.flat(420)
        b.chestnutsOnGround(from: 200, to: 400)
        b.ease(400, -130)
        b.flat(340)
        b.enemyOnGround(.sawTop, x: b.x - 160, range: 110)
        b.flat(200)

        // Rings over the tracks, with the first spark past the second one.
        let floor = b.y
        b.launch(radius: 150, angle: 32)
        let lip = b.cursor
        b.hook(lip + Vec2(150, 150))
        b.hook(lip + Vec2(400, 165))
        b.spark(lip + Vec2(560, 150))
        b.data.sparkGuides.append([lip + Vec2(150, 70), lip + Vec2(400, 85), lip + Vec2(560, 150)])
        b.chestnutArc(from: lip + Vec2(60, 30), to: lip + Vec2(240, 30), height: -50, count: 6)
        b.step(-(lip.y - floor) - 50)
        b.flat(720)
        b.enemyOnGround(.hopClock, x: b.x - 380, range: 100)
        b.ease(220, 50)
        b.flat(260)
        b.checkpoint(x: b.x - 120)

        awnings(&b)
        b.enemyOnGround(.sawTop, x: b.x - 300, range: 90)

        // The depot ramp, a loop, and the passage under the platform.
        b.ease(300, 140)
        b.flat(200)
        let drop = b.x
        b.ease(700, -320)
        b.chestnutsOnGround(from: drop + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(360)
        underpass(&b)
        b.burr(Vec2(b.x - 160, b.y + 22))
        b.checkpoint(x: b.x - 80)

        // The depot floor: long and level, with room to jump the tram when it charges.
        b.ease(260, -60)
        b.flat(1000)
        b.boss("tram", x: b.x - 120)
        return b.finish(parTime: 50)
    }
}
