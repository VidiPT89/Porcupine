import Foundation

struct LevelInfo {
    let id: String
    let world: Int
    let index: Int
    let make: () -> LevelData
}

/// Every level of the Adventure, in order.
enum LevelCatalog {
    static let worldCount = 6

    static let levels: [LevelInfo] = [
        LevelInfo(id: "ridge-1", world: 1, index: 0, make: MistyRidge.level1),
        LevelInfo(id: "ridge-2", world: 1, index: 1, make: MistyRidge.level2),
        LevelInfo(id: "ridge-3", world: 1, index: 2, make: MistyRidge.level3),
        LevelInfo(id: "tiles-1", world: 2, index: 0, make: TileworkQuarter.level1),
        LevelInfo(id: "tiles-2", world: 2, index: 1, make: TileworkQuarter.level2),
        LevelInfo(id: "tiles-3", world: 2, index: 2, make: TileworkQuarter.level3),
    ]

    private static var cache: [String: LevelData] = [:]
    private static let lock = NSLock()

    static func info(_ id: String) -> LevelInfo? { levels.first { $0.id == id } }

    static func level(_ id: String) -> LevelData? {
        lock.lock()
        defer { lock.unlock() }
        if let hit = cache[id] { return hit }
        guard let made = info(id)?.make() else { return nil }
        cache[id] = made
        return made
    }

    static func levels(inWorld world: Int) -> [LevelInfo] { levels.filter { $0.world == world } }

    static func next(after id: String) -> LevelInfo? {
        guard let i = levels.firstIndex(where: { $0.id == id }), i + 1 < levels.count else { return nil }
        return levels[i + 1]
    }

    /// A level opens once the one before it has been finished.
    static func isUnlocked(_ id: String, save: SaveGame) -> Bool {
        guard let i = levels.firstIndex(where: { $0.id == id }) else { return false }
        return i == 0 || save.record(levels[i - 1].id).completed
    }
}
