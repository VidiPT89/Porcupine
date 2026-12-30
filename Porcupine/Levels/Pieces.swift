import Foundation

/// Set pieces shared by several worlds. Each one hides a spark off the main route and
/// records the waypoints that lead to it.
enum Pieces {
    /// Three ledges like awnings, with a spark above the last one.
    static func awnings(_ b: inout LevelBuilder, material: Material = .wood) {
        let s = Vec2(b.x, b.y)
        b.ledge(s + Vec2(40, 84), width: 110, material: material)
        b.ledge(s + Vec2(200, 160), width: 110, material: material)
        b.ledge(s + Vec2(380, 160), width: 110, material: material)
        b.spark(s + Vec2(435, 210))
        b.data.sparkGuides.append([s + Vec2(95, 110), s + Vec2(255, 186), s + Vec2(435, 200)])
        b.chestnuts(from: s + Vec2(215, 186), count: 3)
        b.flat(620)
    }

    /// Two grippable walls close together: climb between them to the roof and the spark.
    static func climb(_ b: inout LevelBuilder, tall: Bool, material: Material = .wood) {
        let t = Vec2(b.x, b.y)
        let roof = tall ? 400.0 : 300.0
        b.box(t + Vec2(0, 84), width: 40, height: roof + 30, material: material)
        b.box(t + Vec2(150, 84), width: 40, height: roof - 84, material: material)
        b.island(at: t + Vec2(190, roof), thickness: 40, material: material) { $0.flat(tall ? 240 : 220) }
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
    static func underpass(_ b: inout LevelBuilder, bridge: Material = .stone) {
        let dip = Vec2(b.x, b.y)
        b.ease(200, -110)
        b.flat(420)
        b.ease(200, 110)
        b.box(dip + Vec2(120, -44), width: 580, height: 44, material: bridge)
        b.spark(dip + Vec2(410, -88))
        b.chestnuts(from: dip + Vec2(250, -86), count: 5)
        b.chestnuts(from: dip + Vec2(460, -86), count: 5)
        b.data.sparkGuides.append([dip + Vec2(120, -70), dip + Vec2(410, -90)])
        b.chestnuts(from: dip + Vec2(160, 26), count: 16)
        b.flat(300)
    }

    /// A spring up to a row of three roofs; the spark waits on the first. The ground below is the slow way.
    static func roofs(_ b: inout LevelBuilder, material: Material = .stone) {
        b.flat(260)
        b.spring(at: Vec2(b.x - 60, b.y + 10))
        let roof = Vec2(b.x + 40, b.y + 250)
        b.island(at: roof, material: material) { $0.flat(300) }
        b.chestnuts(from: roof + Vec2(30, 26), count: 5)
        b.spark(roof + Vec2(230, 60))
        b.data.sparkGuides.append([Vec2(b.x - 60, b.y + 30), roof + Vec2(80, 26), roof + Vec2(230, 50)])
        b.island(at: roof + Vec2(420, -30), material: material) { $0.flat(300) }
        b.island(at: roof + Vec2(840, -60), material: material) { $0.flat(300) }
        b.chestnuts(from: roof + Vec2(450, -4), count: 8)
        b.chestnuts(from: roof + Vec2(870, -34), count: 8)
        b.flat(1500)
        b.chestnutsOnGround(from: b.x - 1300, to: b.x - 100, spacing: 60)
    }

    /// Two rings over a drop, with a spark past the second one.
    static func ringsWithSpark(_ b: inout LevelBuilder) {
        b.flat(200)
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
        b.ease(220, 50)
        b.flat(260)
    }

    /// A column of rising air lifts whoever jumps into it to a ledge with a spark.
    static func thermal(_ b: inout LevelBuilder, material: Material = .wood) {
        b.flat(300)
        let s = Vec2(b.x, b.y)
        b.zone(.updraft, Rect(minX: s.x + 40, minY: s.y, maxX: s.x + 150, maxY: s.y + 400), vector: Vec2(0, 2700))
        b.chestnuts(from: s + Vec2(95, 70), count: 7, step: Vec2(0, 46))
        b.island(at: s + Vec2(190, 320), material: material) { $0.flat(300) }
        b.chestnuts(from: s + Vec2(220, 346), count: 6)
        b.spark(s + Vec2(420, 370))
        b.data.sparkGuides.append([s + Vec2(95, 40), s + Vec2(95, 200), s + Vec2(110, 360), s + Vec2(260, 346), s + Vec2(420, 364)])
        b.flat(760)
        b.chestnutsOnGround(from: s.x + 220, to: s.x + 700, spacing: 60)
    }

    /// Ankle-deep water that slows a run but not a roll.
    static func shallows(_ b: inout LevelBuilder, width: Double = 520) {
        b.flat(160)
        let x0 = b.x
        b.flat(width)
        b.zone(.shallows, Rect(minX: x0, minY: b.y - 2, maxX: b.x, maxY: b.y + 22))
        b.chestnutsOnGround(from: x0 + 30, to: b.x - 30, spacing: 46)
        b.flat(200)
    }

    /// Something springy stretched over the ground throws Pico up to a high shelf.
    static func bounce(_ b: inout LevelBuilder, material: Material = .wood) {
        b.flat(280)
        b.zone(.bouncy, Rect(minX: b.x - 130, minY: b.y - 2, maxX: b.x - 30, maxY: b.y + 26), vector: Vec2(0, 860))
        b.island(at: Vec2(b.x + 60, b.y + 230), material: material) { t in
            t.flat(240)
            t.ease(280, -60)
        }
        b.chestnuts(from: Vec2(b.x + 90, b.y + 256), count: 7)
        b.flat(720)
        b.chestnutsOnGround(from: b.x - 620, to: b.x - 60, spacing: 54)
    }

    /// One stage of the Showdown Rush: a short run-in and the showdown of that world, nothing else.
    static func rushLevel(_ stage: Int) -> LevelData {
        let materials: [Material] = [.grass, .tile, .salt, .grass, .sand, .brass]
        let index = min(max(0, stage), BossSpec.kinds.count - 1)
        var b = LevelBuilder(id: "rush-\(index)", world: index + 1, index: 0, material: materials[index])
        b.flat(520)
        b.chestnutsOnGround(from: 220, to: 500)
        arena(&b, boss: BossSpec.kinds[index])
        return b.finish(parTime: 40)
    }

    /// The floor of a showdown: long and level, with room to jump whatever charges across it.
    static func arena(_ b: inout LevelBuilder, boss: String) {
        b.ease(260, -60)
        b.flat(1000)
        b.boss(boss, x: b.x - 120)
    }
}
