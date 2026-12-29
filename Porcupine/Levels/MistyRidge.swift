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
        b.box(shaft + Vec2(0, 84), width: 40, height: 330, material: .wood)
        b.box(shaft + Vec2(150, 84), width: 40, height: 216, material: .wood)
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
        return b.finish(parTime: 36)
    }
}
