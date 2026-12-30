import Foundation

/// Hand-made stretches of ground that can follow one another in any order. Each begins and ends
/// on level ground, and none has a pit: the ground is always there below the faster routes.
enum TrailChunks {
    typealias Chunk = (inout LevelBuilder) -> Void

    static let all: [Chunk] = [hills, kicker, lookoutLoop, logs, rings, thorns, staircase, treetop, stones, trunk, valley, doubleRings]

    static func hills(_ b: inout LevelBuilder) {
        b.flat(140)
        let x0 = b.x
        b.hill(260, 54)
        b.hill(260, -44)
        b.hill(260, 54)
        b.chestnutsOnGround(from: x0 + 20, to: b.x - 20, spacing: 40)
        b.flat(300)
        b.enemyOnGround(.windupMouse, x: b.x - 150, range: 90)
    }

    static func kicker(_ b: inout LevelBuilder) {
        b.flat(120)
        let x0 = b.x
        b.ease(420, -150)
        b.chestnutsOnGround(from: x0 + 30, to: b.x - 20, spacing: 44)
        b.flat(80)
        let base = b.y
        b.launch(radius: 200, angle: 34)
        let lip = b.cursor
        b.chestnutArc(from: lip + Vec2(40, 40), to: lip + Vec2(460, -20), height: 130, count: 11)
        b.step(-(lip.y - base))
        b.flat(620)
        b.ease(300, 150)
        b.flat(160)
    }

    static func lookoutLoop(_ b: inout LevelBuilder) {
        b.flat(120)
        b.ease(340, 170)
        b.flat(240)
        let x0 = b.x
        b.ease(680, -310)
        b.chestnutsOnGround(from: x0 + 40, to: b.x - 20, spacing: 48)
        b.flat(60)
        let loop = b.x
        b.loop(radius: 96)
        b.chestnutArc(from: Vec2(loop + 60, b.y + 30), to: Vec2(loop + 180, b.y + 30), height: 150, count: 6)
        b.flat(200)
        b.ease(300, 140)
        b.flat(160)
    }

    static func logs(_ b: inout LevelBuilder) {
        b.flat(160)
        for k in 0..<2 {
            let log = Vec2(b.x, b.y)
            b.box(log + Vec2(0, 58), width: 300, height: 58, material: .wood)
            b.chestnuts(from: log + Vec2(30, 24), count: 8)
            if k == 0 { b.chestnuts(from: log + Vec2(40, 142), count: 7) }
            b.flat(300 + 170)
        }
        b.burr(Vec2(b.x - 90, b.y + 22))
        b.flat(120)
    }

    static func rings(_ b: inout LevelBuilder) {
        b.flat(160)
        let floor = b.y
        b.launch(radius: 150, angle: 32)
        let lip = b.cursor
        b.hook(lip + Vec2(150, 150))
        b.hook(lip + Vec2(400, 160))
        b.chestnutArc(from: lip + Vec2(60, 30), to: lip + Vec2(240, 30), height: -50, count: 6)
        b.chestnutArc(from: lip + Vec2(310, 40), to: lip + Vec2(490, 40), height: -50, count: 6)
        b.step(-(lip.y - floor) - 60)
        b.flat(640)
        b.enemyOnGround(.windupMouse, x: b.x - 320, range: 110)
        b.ease(240, 60)
        b.flat(200)
    }

    static func doubleRings(_ b: inout LevelBuilder) {
        b.flat(160)
        let floor = b.y
        b.launch(radius: 150, angle: 32)
        let lip = b.cursor
        for k in 0..<3 {
            b.hook(lip + Vec2(150 + Double(k) * 250, 150 + Double(min(k, 1)) * 15))
            b.chestnutArc(from: lip + Vec2(60 + Double(k) * 250, 35), to: lip + Vec2(240 + Double(k) * 250, 35), height: -50, count: 6)
        }
        b.step(-(lip.y - floor) - 60)
        b.flat(900)
        for k in 0..<3 {
            let tx = lip.x + 200 + Double(k) * 230
            b.hazard(.thorns, Rect(minX: tx, minY: b.y, maxX: tx + 64, maxY: b.y + 18))
        }
        b.ease(240, 60)
        b.flat(200)
    }

    static func thorns(_ b: inout LevelBuilder) {
        b.flat(300)
        b.hazard(.thorns, Rect(minX: b.x - 110, minY: b.y, maxX: b.x - 46, maxY: b.y + 18))
        b.chestnutArc(from: Vec2(b.x - 180, b.y + 40), to: Vec2(b.x + 20, b.y + 40), height: 90, count: 6)
        b.flat(340)
        b.enemyOnGround(.windupMouse, x: b.x - 170, range: 100)
        b.flat(280)
        b.hazard(.thorns, Rect(minX: b.x - 110, minY: b.y, maxX: b.x - 46, maxY: b.y + 18))
        b.chestnutArc(from: Vec2(b.x - 180, b.y + 40), to: Vec2(b.x + 20, b.y + 40), height: 90, count: 6)
        b.flat(240)
    }

    static func staircase(_ b: inout LevelBuilder) {
        b.flat(200)
        let s = Vec2(b.x, b.y)
        b.ledge(s + Vec2(40, 84), width: 110)
        b.ledge(s + Vec2(190, 162), width: 110)
        b.island(at: s + Vec2(340, 236)) { $0.flat(360) }
        b.chestnuts(from: s + Vec2(370, 262), count: 10)
        b.power(.magnet, at: s + Vec2(660, 270))
        b.flat(900)
        b.enemy(.umbrella, at: s + Vec2(520, 150), range: 90)
        b.chestnutsOnGround(from: s.x + 300, to: s.x + 800, spacing: 50)
    }

    static func treetop(_ b: inout LevelBuilder) {
        b.flat(260)
        b.spring(at: Vec2(b.x - 60, b.y + 10))
        b.island(at: Vec2(b.x + 40, b.y + 250), material: .wood) { t in
            t.flat(220)
            t.ease(300, -60)
        }
        b.chestnuts(from: Vec2(b.x + 70, b.y + 276), count: 6)
        b.flat(700)
        b.enemyOnGround(.windupMouse, x: b.x - 330, range: 120)
        b.chestnutsOnGround(from: b.x - 600, to: b.x - 60, spacing: 54)
    }

    static func stones(_ b: inout LevelBuilder) {
        b.flat(240)
        let s = b.x
        b.box(Vec2(s, b.y), width: 64, height: 44, material: .stone)
        b.box(Vec2(s + 330, b.y), width: 64, height: 72, material: .stone)
        b.chestnutArc(from: Vec2(s - 50, b.y + 40), to: Vec2(s + 114, b.y + 40), height: 100, count: 6)
        b.chestnutArc(from: Vec2(s + 270, b.y + 50), to: Vec2(s + 454, b.y + 50), height: 120, count: 7)
        b.flat(620)
        b.enemyOnGround(.windupMouse, x: s + 200, range: 80)
        b.flat(360)
        b.enemyOnGround(.spitterPot, x: b.x - 120, range: 0)
        b.flat(200)
    }

    static func trunk(_ b: inout LevelBuilder) {
        b.flat(260)
        let t = Vec2(b.x, b.y)
        // Low enough that even a short hop reaches the wood, high enough to walk under.
        b.box(t + Vec2(0, 60), width: 40, height: 354, material: .wood)
        b.box(t + Vec2(150, 60), width: 40, height: 240, material: .wood)
        b.island(at: t + Vec2(190, 300), thickness: 40, material: .wood) { $0.flat(280) }
        b.chestnuts(from: t + Vec2(95, 100), count: 5, step: Vec2(0, 44))
        b.chestnuts(from: t + Vec2(230, 326), count: 7)
        b.power(.shell, at: t + Vec2(430, 336))
        b.flat(760)
        b.chestnutsOnGround(from: t.x + 220, to: t.x + 700, spacing: 60)
    }

    static func valley(_ b: inout LevelBuilder) {
        b.flat(120)
        let x0 = b.x
        b.ease(520, -200)
        b.flat(160)
        b.hill(300, 60)
        b.flat(120)
        b.ease(520, 200)
        b.chestnutsOnGround(from: x0 + 30, to: b.x - 20, spacing: 46)
        b.burr(Vec2(x0 + 600, b.y - 178))
        b.flat(200)
    }
}

/// A calendar day, used to seed the Trail of the Day and to count the streak.
struct DayKey: Hashable, Comparable {
    var year: Int
    var month: Int
    var day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day where the player is, always counted in the Gregorian calendar so that it is the same on every device.
    static var local: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }

    init(date: Date, calendar: Calendar = DayKey.local) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 2026, month: c.month ?? 1, day: c.day ?? 1)
    }

    init?(_ text: String) {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    var text: String { String(format: "%04d-%02d-%02d", year, month, day) }

    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC") ?? .current
        return c
    }()

    func adding(days: Int) -> DayKey {
        let cal = DayKey.utc
        let date = cal.date(from: DateComponents(year: year, month: month, day: day)) ?? Date(timeIntervalSince1970: 0)
        return DayKey(date: cal.date(byAdding: .day, value: days, to: date) ?? date, calendar: cal)
    }

    static func < (l: DayKey, r: DayKey) -> Bool { (l.year, l.month, l.day) < (r.year, r.month, r.day) }

    /// A seed that is the same on every device and in every version (never Swift's own hashing).
    var seed: UInt64 {
        var h: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in text.utf8 {
            h ^= UInt64(byte)
            h = h &* 0x0000_0100_0000_01B3
        }
        return h
    }
}

/// Levels put together from chunks: the Trail of the Day and the Endless Run.
enum TrailBuilder {
    static let dailyChunks = 6

    static func make(id: String, seed: UInt64, chunks count: Int, world: Int = 1) -> LevelData {
        var rng = SeededRandom(seed: seed)
        var b = LevelBuilder(id: id, world: world, index: 0)
        b.flat(360)
        b.chestnutsOnGround(from: 200, to: 340)
        var last = -1
        for i in 0..<count {
            var pick = rng.int(TrailChunks.all.count)
            if pick == last { pick = (pick + 1 + rng.int(TrailChunks.all.count - 1)) % TrailChunks.all.count }
            last = pick
            TrailChunks.all[pick](&b)
            if i % 2 == 1 && i < count - 1 {
                b.flat(120)
                b.checkpoint(x: b.x - 60)
            }
        }
        b.flat(300)
        b.chestnutsOnGround(from: b.x - 240, to: b.x - 20)
        let length = b.x
        return b.finish(parTime: (length / 330).rounded())
    }

    static func daily(_ day: DayKey) -> LevelData {
        make(id: "daily-\(day.text)", seed: day.seed, chunks: dailyChunks)
    }

    /// A very long run for the Endless mode; a new seed each time it is played.
    static func endless(seed: UInt64) -> LevelData {
        make(id: "endless", seed: seed, chunks: 90)
    }
}
