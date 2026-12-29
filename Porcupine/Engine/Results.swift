import Foundation

enum Medal: Int, Codable, Comparable, CaseIterable {
    case none, bronze, silver, gold, amber

    static func < (l: Medal, r: Medal) -> Bool { l.rawValue < r.rawValue }
}

/// What a finished run achieved. Built from the world when Pico crosses the gate.
struct RunResult: Codable, Hashable {
    var levelID: String
    var time: Double
    var chestnuts: Int
    var sparks: [Bool]
    var score: Int
    var bestFlow: Int
    var hits: Int
    var defeated: Int
    /// Runs with reduced speed or invincibility are kept out of the records.
    var assisted: Bool

    init(world: GameWorld, assisted: Bool) {
        levelID = world.level.id
        time = world.time
        chestnuts = world.chestnuts
        sparks = world.sparkTaken
        score = world.score
        bestFlow = world.bestFlowLevel
        hits = world.hits
        defeated = world.defeated
        self.assisted = assisted
    }
}

enum Scoring {
    /// The time that earns the third Lume: the silver medal time.
    static func lumeTime(_ level: LevelData) -> Double { level.medalTimes[1] }

    static func medal(time: Double, level: LevelData) -> Medal {
        var medal = Medal.none
        for (i, t) in level.medalTimes.enumerated() where time <= t {
            medal = Medal(rawValue: i + 1) ?? medal
        }
        return medal
    }

    /// One Lume for finishing, one for having found every spark, one for beating the time.
    static func lumes(completed: Bool, sparks: [Bool], beatTime: Bool) -> Int {
        guard completed else { return 0 }
        return 1 + (!sparks.isEmpty && sparks.allSatisfy { $0 } ? 1 : 0) + (beatTime ? 1 : 0)
    }

    static func timeText(_ seconds: Double) -> String {
        let hundredths = Int((seconds * 100).rounded(.down))
        return String(format: "%d:%02d.%02d", hundredths / 6000, (hundredths / 100) % 60, hundredths % 100)
    }
}
