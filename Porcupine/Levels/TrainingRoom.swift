import Foundation

/// A free room with one of everything, used for practice and for checking how Pico handles.
enum TrainingRoom {
    static let id = "training"

    static func make() -> LevelData {
        var b = LevelBuilder(id: id, world: 0, index: 0)

        // Running and jumping.
        b.flat(520)
        b.chestnutsOnGround(from: 260, to: 480)
        b.box(Vec2(b.x, b.y), width: 96, height: 48, material: .stone)
        b.flat(96 + 220)
        b.chestnutArc(from: Vec2(470, 40), to: Vec2(660, 40), height: 110, count: 7)

        // Rolling down a hill and over bumps.
        b.ease(320, -128)
        b.flat(120)
        b.hill(220, 46)
        b.hill(220, 46)
        b.chestnutsOnGround(from: b.x - 420, to: b.x - 20)
        b.flat(180)
        b.burr(Vec2(b.x - 60, b.y + 22))

        // A long descent into a loop.
        b.ease(260, 150)
        b.flat(200)
        b.checkpoint(x: b.x - 120)
        b.ease(520, -230)
        b.flat(60)
        let loopStart = b.x
        b.loop(radius: 96)
        b.chestnutArc(from: Vec2(loopStart + 60, b.y + 30), to: Vec2(loopStart + 180, b.y + 30), height: 150, count: 6)
        b.flat(260)

        // Ledges and a moving platform.
        b.ledge(Vec2(b.x - 200, b.y + 84), width: 110)
        b.ledge(Vec2(b.x - 60, b.y + 160), width: 110)
        b.chestnuts(from: Vec2(b.x - 40, b.y + 190), count: 3)
        b.movingPlatform(Vec2(b.x + 90, b.y + 150), width: 96, travel: Vec2(170, 0), period: 4)
        b.flat(420)

        // Rings to hook across a gap.
        let floorY = b.y
        b.launch(radius: 150, angle: 32)
        let lip = b.cursor
        b.hook(lip + Vec2(150, 150))
        b.hook(lip + Vec2(400, 160))
        b.chestnutArc(from: lip + Vec2(60, 30), to: lip + Vec2(240, 30), height: -50, count: 6)
        b.chestnutArc(from: lip + Vec2(310, 40), to: lip + Vec2(490, 40), height: -50, count: 6)
        b.gap(560, rise: floorY - lip.y)
        b.flat(360)
        b.checkpoint(x: b.x - 280)

        // A cork shaft to climb with grips and wall jumps.
        let shaftX = b.x
        // Pico walks under the hanging wall, then climbs between the two to the shelf on top.
        b.box(Vec2(shaftX, b.y + 60), width: 40, height: 354, material: .cork)
        b.box(Vec2(shaftX + 150, b.y), width: 40, height: 300, material: .cork)
        b.island(at: Vec2(shaftX + 190, b.y + 300), thickness: 40) { t in t.flat(260) }
        b.chestnuts(from: Vec2(shaftX + 95, b.y + 90), count: 5, step: Vec2(0, 44))
        b.spark(Vec2(shaftX + 380, b.y + 340))
        b.flat(610)

        // A spring and a last stretch to the gate.
        b.spring(at: Vec2(b.x - 200, b.y + 10))
        b.ledge(Vec2(b.x - 250, b.y + 230), width: 120)
        b.spark(Vec2(b.x - 190, b.y + 270))
        b.power(.magnet, at: Vec2(b.x - 60, b.y + 40))
        b.flat(300)
        b.chestnutsOnGround(from: b.x - 280, to: b.x - 20)
        b.spark(Vec2(b.x - 20, b.y + 120))
        return b.finish(parTime: 60)
    }
}
