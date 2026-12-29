import Foundation

/// State of a showdown. Each kind is driven by `GameWorld.stepBoss`.
struct BossState: Hashable {
    var kind: String
    var pos: Vec2
    var home: Vec2
    var health: Int
    var maxHealth: Int
    var phase = 0
    var timer = 0.0
    var stun = 0.0
    var defeated = false

    /// The goal stays closed until the showdown is won.
    var blocksGoal: Bool { !defeated }

    static func make(for level: LevelData) -> BossState? {
        nil
    }

    mutating func playerRespawned() {
        timer = 0
        phase = 0
    }
}

extension GameWorld {
    mutating func stepBoss() {}
    mutating func interactBoss() {}
    mutating func burstBoss(at center: Vec2) {}
}
