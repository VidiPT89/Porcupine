import Foundation

/// World 1, Misty Ridge: slopes, loops and hollow logs. It teaches every move without a word.
enum MistyRidge {
    static func level1() -> LevelData {
        var b = LevelBuilder(id: "ridge-1", world: 1, index: 0)

        // A safe meadow: run, then hop a mossy stone.
        b.flat(560)
        b.chestnutsOnGround(from: 240, to: 500)
        let stone = b.x
        b.box(Vec2(stone, 0), width: 72, height: 40, material: .stone)
        b.chestnutArc(from: Vec2(stone - 60, 40), to: Vec2(stone + 132, 40), height: 100, count: 7)
        b.flat(72 + 260)

        // The first slope: going down gives speed.
        b.ease(420, -140)
        b.chestnutsOnGround(from: b.x - 400, to: b.x - 20)
        b.flat(360)
        b.enemyOnGround(.windupMouse, x: b.x - 150, range: 90)

        // Two mossy stones in a row, with a contraption pacing between them.
        let stones = b.x
        b.box(Vec2(stones, b.y), width: 64, height: 44, material: .stone)
        b.box(Vec2(stones + 330, b.y), width: 64, height: 72, material: .stone)
        b.chestnutArc(from: Vec2(stones - 50, b.y + 40), to: Vec2(stones + 114, b.y + 40), height: 100, count: 6)
        b.chestnutArc(from: Vec2(stones + 270, b.y + 50), to: Vec2(stones + 454, b.y + 50), height: 120, count: 7)
        b.flat(620)
        b.enemyOnGround(.windupMouse, x: stones + 200, range: 80)

        // Rolling hills, and a burr that only opens for a curled Pico.
        b.hill(260, 54)
        b.hill(260, 54)
        b.chestnutsOnGround(from: b.x - 500, to: b.x - 20)
        b.flat(260)
        b.burr(Vec2(b.x - 120, b.y + 22))

        // Wooden ledges climb to a shelf with the first spark; the meadow carries on below.
        let s1 = Vec2(b.x, b.y)
        b.ledge(s1 + Vec2(40, 84), width: 110)
        b.ledge(s1 + Vec2(190, 162), width: 110)
        b.island(at: s1 + Vec2(340, 236)) { $0.flat(280) }
        b.chestnuts(from: s1 + Vec2(380, 262), count: 6)
        b.spark(s1 + Vec2(580, 276))
        b.data.sparkGuides.append([s1 + Vec2(95, 110), s1 + Vec2(245, 190), s1 + Vec2(400, 262), s1 + Vec2(580, 276)])
        b.flat(760)
        b.enemyOnGround(.windupMouse, x: s1.x + 430, range: 110)

        // Up to the lookout, then the long drop into the loop.
        b.ease(340, 170)
        b.flat(280)
        b.checkpoint(x: b.x - 170)
        let dropStart = b.x
        b.ease(680, -310)
        b.chestnutsOnGround(from: dropStart + 40, to: b.x - 20, spacing: 44)
        b.flat(60)
        let loopStart = b.x
        b.loop(radius: 96)
        b.chestnutArc(from: Vec2(loopStart + 60, b.y + 30), to: Vec2(loopStart + 180, b.y + 30), height: 150, count: 6)
        b.flat(340)

        // A hollow log: roll through it or run along the top.
        let log = Vec2(b.x, b.y)
        b.box(log + Vec2(0, 58), width: 420, height: 60, material: .wood)
        b.chestnuts(from: log + Vec2(30, 24), count: 13)
        b.chestnuts(from: log + Vec2(60, 146), count: 10)
        b.flat(420 + 320)
        b.checkpoint(x: b.x - 140)

        // Climbing rings over a dip. The high landing holds the second spark; the dip is the safe way.
        let floorY = b.y
        b.launch(radius: 150, angle: 32)
        let lip = b.cursor
        b.hook(lip + Vec2(150, 150))
        b.hook(lip + Vec2(400, 160))
        b.chestnutArc(from: lip + Vec2(60, 30), to: lip + Vec2(240, 30), height: -50, count: 6)
        b.chestnutArc(from: lip + Vec2(310, 40), to: lip + Vec2(490, 40), height: -50, count: 6)
        b.island(at: lip + Vec2(540, 70)) { $0.flat(320) }
        b.spark(lip + Vec2(720, 112))
        b.data.sparkGuides.append([lip + Vec2(150, 70), lip + Vec2(400, 80), lip + Vec2(600, 96), lip + Vec2(720, 112)])
        b.step(-(lip.y - floorY) - 70)
        b.flat(700)
        b.enemyOnGround(.windupMouse, x: b.x - 380, range: 120)
        b.chestnutsOnGround(from: b.x - 640, to: b.x - 60, spacing: 48)
        b.ease(260, 70)
        b.flat(360)

        // A standing hollow trunk: grip and wall-jump up the inside to the third spark.
        let shaft = Vec2(b.x, b.y)
        b.box(shaft + Vec2(0, 60), width: 40, height: 354, material: .wood)
        b.box(shaft + Vec2(150, 60), width: 40, height: 240, material: .wood)
        b.island(at: shaft + Vec2(190, 300), thickness: 40, material: .wood) { $0.flat(300) }
        b.chestnuts(from: shaft + Vec2(95, 100), count: 5, step: Vec2(0, 44))
        b.chestnuts(from: shaft + Vec2(230, 326), count: 6)
        b.spark(shaft + Vec2(440, 340))
        b.data.sparkGuides.append([shaft + Vec2(95, 16), shaft + Vec2(95, 230), shaft + Vec2(240, 322), shaft + Vec2(440, 340)])
        b.flat(820)
        b.checkpoint(x: b.x - 240)

        // Thorns to hop, with contraptions between them.
        b.ease(300, -90)
        b.flat(260)
        b.hazard(.thorns, Rect(minX: b.x - 160, minY: b.y, maxX: b.x - 96, maxY: b.y + 18))
        b.flat(340)
        b.enemyOnGround(.windupMouse, x: b.x - 170, range: 100)
        b.flat(260)
        b.hazard(.thorns, Rect(minX: b.x - 160, minY: b.y, maxX: b.x - 96, maxY: b.y + 18))
        b.flat(220)
        b.hill(320, 64)
        b.enemy(.umbrella, at: Vec2(b.x - 160, b.y + 190), range: 90)
        b.chestnutsOnGround(from: b.x - 300, to: b.x - 20)
        b.flat(240)
        b.spring(at: Vec2(b.x - 90, b.y + 10))
        b.ledge(Vec2(b.x - 20, b.y + 230), width: 150)
        b.chestnuts(from: Vec2(b.x + 5, b.y + 256), count: 4)
        b.power(.magnet, at: Vec2(b.x + 100, b.y + 262))
        b.flat(420)

        // A second valley: down, through a loop at full speed and out over rolling ground.
        b.ease(300, 140)
        b.flat(240)
        let valley = b.x
        b.ease(700, -320)
        b.chestnutsOnGround(from: valley + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        let loop2 = b.x
        b.loop(radius: 96)
        b.chestnutArc(from: Vec2(loop2 + 60, b.y + 30), to: Vec2(loop2 + 180, b.y + 30), height: 150, count: 6)
        b.flat(200)
        b.hill(280, -50)
        b.hill(280, 56)
        b.chestnutsOnGround(from: b.x - 540, to: b.x - 20, spacing: 40)
        b.flat(300)
        b.burr(Vec2(b.x - 150, b.y + 22))
        b.checkpoint(x: b.x - 60)

        // Three rings in a row over a bed of thorns; the ground beneath is slower but passable.
        let ringFloor = b.y
        b.launch(radius: 150, angle: 32)
        let lip3 = b.cursor
        b.hook(lip3 + Vec2(150, 150))
        b.hook(lip3 + Vec2(400, 165))
        b.hook(lip3 + Vec2(650, 165))
        b.chestnutArc(from: lip3 + Vec2(60, 30), to: lip3 + Vec2(240, 30), height: -50, count: 6)
        b.chestnutArc(from: lip3 + Vec2(310, 45), to: lip3 + Vec2(490, 45), height: -50, count: 6)
        b.chestnutArc(from: lip3 + Vec2(560, 45), to: lip3 + Vec2(740, 45), height: -50, count: 6)
        b.step(-(lip3.y - ringFloor) - 60)
        b.flat(900)
        for k in 0..<3 {
            let tx = lip3.x + 200 + Double(k) * 230
            b.hazard(.thorns, Rect(minX: tx, minY: b.y, maxX: tx + 64, maxY: b.y + 18))
        }
        b.ease(240, 60)
        b.flat(300)

        // The last hilltop: a long run down and a leap across the sky to the gate.
        b.ease(320, 160)
        b.flat(260)
        b.checkpoint(x: b.x - 150)
        let last = b.x
        b.ease(760, -340)
        b.chestnutsOnGround(from: last + 40, to: b.x - 20, spacing: 48)
        b.flat(80)
        let base = b.y
        b.launch(radius: 220, angle: 38)
        let lip2 = b.cursor
        b.chestnutArc(from: lip2 + Vec2(40, 50), to: lip2 + Vec2(620, -40), height: 170, count: 14)
        b.step(-(lip2.y - base))
        b.flat(900)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        return b.finish(parTime: 40)
    }

    /// Hollow logs, tall trunks and the first real drop.
    static func level2() -> LevelData {
        var b = LevelBuilder(id: "ridge-2", world: 1, index: 1)

        // Straight into a slope and a run of hollow logs.
        b.flat(360)
        b.chestnutsOnGround(from: 200, to: 340)
        b.ease(460, -170)
        b.chestnutsOnGround(from: b.x - 440, to: b.x - 20, spacing: 44)
        b.flat(120)
        for k in 0..<3 {
            let log = Vec2(b.x, b.y)
            b.box(log + Vec2(0, 56), width: 260, height: 56, material: .wood)
            b.chestnuts(from: log + Vec2(30, 24), count: 7)
            if k == 1 { b.chestnuts(from: log + Vec2(40, 138), count: 6) }
            b.flat(260 + 150)
        }
        b.enemyOnGround(.windupMouse, x: b.x - 80, range: 60)
        b.flat(200)

        // A teapot that spits: its warning comes before every shot.
        b.hill(300, 60)
        b.flat(420)
        b.enemyOnGround(.spitterPot, x: b.x - 120, range: 0)
        b.chestnutArc(from: Vec2(b.x - 320, b.y + 40), to: Vec2(b.x - 40, b.y + 40), height: 120, count: 8)
        b.flat(260)
        b.checkpoint(x: b.x - 120)

        // A tall trunk to climb on the inside. The first spark waits at the top; the ground route passes below.
        let trunk = Vec2(b.x, b.y)
        b.box(trunk + Vec2(0, 60), width: 40, height: 444, material: .wood)
        b.box(trunk + Vec2(150, 60), width: 40, height: 340, material: .wood)
        b.island(at: trunk + Vec2(190, 400), thickness: 40, material: .wood) { $0.flat(240) }
        b.chestnuts(from: trunk + Vec2(95, 100), count: 7, step: Vec2(0, 44))
        b.spark(trunk + Vec2(380, 440))
        b.data.sparkGuides.append([trunk + Vec2(95, 16), trunk + Vec2(95, 180), trunk + Vec2(95, 330), trunk + Vec2(240, 422), trunk + Vec2(380, 440)])
        b.flat(760)
        b.enemyOnGround(.windupMouse, x: trunk.x + 480, range: 110)

        // Two loops, one after the other.
        b.ease(320, 150)
        b.flat(220)
        let drop = b.x
        b.ease(720, -330)
        b.chestnutsOnGround(from: drop + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(120)
        b.loop(radius: 96)
        b.flat(360)
        b.burr(Vec2(b.x - 200, b.y + 22))
        b.checkpoint(x: b.x - 80)

        // The first real drop: rings carry Pico across. Missing them costs a quill, not the run.
        let edge = b.y
        b.launch(radius: 150, angle: 30)
        let lip = b.cursor
        b.hook(lip + Vec2(160, 150))
        b.hook(lip + Vec2(420, 160))
        b.hook(lip + Vec2(680, 160))
        b.chestnutArc(from: lip + Vec2(70, 30), to: lip + Vec2(250, 30), height: -50, count: 6)
        b.chestnutArc(from: lip + Vec2(330, 40), to: lip + Vec2(510, 40), height: -50, count: 6)
        b.chestnutArc(from: lip + Vec2(590, 40), to: lip + Vec2(770, 40), height: -50, count: 6)
        // High above the rings, a shelf with the second spark, reached by letting go late.
        b.island(at: lip + Vec2(800, 200), material: .wood) { $0.flat(180) }
        b.spark(lip + Vec2(900, 240))
        b.data.sparkGuides.append([lip + Vec2(160, 70), lip + Vec2(420, 80), lip + Vec2(680, 90), lip + Vec2(840, 226), lip + Vec2(900, 240)])
        b.gap(900, rise: edge - lip.y)
        b.flat(420)
        b.checkpoint(x: b.x - 300)

        // A low gallery under a wooden bridge hides the third spark; the bridge is the quick way.
        let dip = Vec2(b.x, b.y)
        b.ease(200, -110)
        b.flat(420)
        b.ease(200, 110)
        b.box(dip + Vec2(120, -44), width: 580, height: 44, material: .wood)
        b.spark(dip + Vec2(410, -88))
        b.chestnuts(from: dip + Vec2(250, -86), count: 5)
        b.chestnuts(from: dip + Vec2(460, -86), count: 5)
        b.data.sparkGuides.append([dip + Vec2(120, -70), dip + Vec2(410, -90)])
        b.chestnuts(from: dip + Vec2(160, 26), count: 16)
        b.flat(300)
        b.enemy(.umbrella, at: Vec2(b.x - 150, b.y + 170), range: 100)

        // A spring up to the treetops and a last long slope to the gate.
        b.flat(200)
        b.spring(at: Vec2(b.x - 60, b.y + 10))
        b.island(at: Vec2(b.x + 40, b.y + 250), material: .wood) { t in
            t.flat(200)
            t.ease(300, -60)
        }
        b.chestnuts(from: Vec2(b.x + 70, b.y + 276), count: 6)
        b.power(.wind, at: Vec2(b.x + 200, b.y + 290))
        b.flat(620)
        b.enemyOnGround(.windupMouse, x: b.x - 300, range: 120)
        b.ease(620, -240)
        b.chestnutsOnGround(from: b.x - 600, to: b.x - 20, spacing: 48)
        b.flat(160)
        b.hill(300, 50)
        b.flat(400)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        return b.finish(parTime: 26)
    }

    /// The climb to the Thunder Kettle, and the showdown itself.
    static func level3() -> LevelData {
        var b = LevelBuilder(id: "ridge-3", world: 1, index: 2)

        // Steam vents and spitting teapots on the way up.
        b.flat(420)
        b.chestnutsOnGround(from: 200, to: 400)
        b.ease(400, -120)
        b.flat(300)
        b.hazard(.steam, Rect(minX: b.x - 150, minY: b.y, maxX: b.x - 118, maxY: b.y + 70))
        b.flat(360)
        b.enemyOnGround(.spitterPot, x: b.x - 140, range: 0)
        b.chestnutArc(from: Vec2(b.x - 300, b.y + 40), to: Vec2(b.x - 20, b.y + 40), height: 120, count: 8)
        b.flat(260)

        // Ledges over a row of vents lead to the first spark.
        let vents = Vec2(b.x, b.y)
        b.ledge(vents + Vec2(40, 84), width: 110)
        b.ledge(vents + Vec2(200, 160), width: 110)
        b.ledge(vents + Vec2(380, 160), width: 110)
        b.spark(vents + Vec2(435, 210))
        b.data.sparkGuides.append([vents + Vec2(95, 110), vents + Vec2(255, 186), vents + Vec2(435, 200)])
        b.flat(620)
        b.hazard(.steam, Rect(minX: vents.x + 260, minY: vents.y, maxX: vents.x + 292, maxY: vents.y + 70))
        b.hazard(.steam, Rect(minX: vents.x + 460, minY: vents.y, maxX: vents.x + 492, maxY: vents.y + 70))
        b.checkpoint(x: b.x - 60)

        // Down through a loop and up a trunk for the second spark.
        b.ease(300, 140)
        b.flat(200)
        let drop = b.x
        b.ease(700, -320)
        b.chestnutsOnGround(from: drop + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        b.loop(radius: 96)
        b.flat(360)
        let trunk = Vec2(b.x, b.y)
        b.box(trunk + Vec2(0, 60), width: 40, height: 354, material: .wood)
        b.box(trunk + Vec2(150, 60), width: 40, height: 240, material: .wood)
        b.island(at: trunk + Vec2(190, 300), thickness: 40, material: .wood) { $0.flat(220) }
        b.chestnuts(from: trunk + Vec2(95, 100), count: 5, step: Vec2(0, 44))
        b.spark(trunk + Vec2(360, 340))
        b.data.sparkGuides.append([trunk + Vec2(95, 16), trunk + Vec2(95, 230), trunk + Vec2(240, 322), trunk + Vec2(360, 340)])
        b.flat(720)
        b.enemyOnGround(.windupMouse, x: trunk.x + 460, range: 100)

        // Rings above a teapot's reach hold the third spark.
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
        b.enemyOnGround(.spitterPot, x: b.x - 380, range: 0)
        b.ease(220, 50)
        b.flat(260)
        b.checkpoint(x: b.x - 120)

        // The arena: level ground, nothing to hide behind, and the Thunder Kettle at the far end.
        b.ease(260, -60)
        b.flat(900)
        b.boss("kettle", x: b.x - 110)
        b.burr(Vec2(b.x - 760, b.y + 22))
        return b.finish(parTime: 45)
    }
}
