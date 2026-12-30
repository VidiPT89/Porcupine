import Foundation

struct LevelRecord: Codable, Hashable {
    var completed = false
    var bestTime: Double?
    var bestScore = 0
    var sparks: [Bool] = []
    var beatTime = false
    var medal = Medal.none

    var lumes: Int { Scoring.lumes(completed: completed, sparks: sparks, beatTime: beatTime) }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        completed = (try? c.decode(Bool.self, forKey: .completed)) ?? false
        bestTime = try? c.decode(Double.self, forKey: .bestTime)
        bestScore = (try? c.decode(Int.self, forKey: .bestScore)) ?? 0
        sparks = (try? c.decode([Bool].self, forKey: .sparks)) ?? []
        beatTime = (try? c.decode(Bool.self, forKey: .beatTime)) ?? false
        medal = (try? c.decode(Medal.self, forKey: .medal)) ?? .none
    }
}

struct PlayStats: Codable, Hashable {
    var chestnuts = 0
    var defeated = 0
    var runs = 0
    var playTime = 0.0
    var bestFlow = 1
    var endlessBest = 0.0
    /// Best total time of the Showdown Rush; zero until it has been finished.
    var rushBest = 0.0
    var hooks = 0
    var loops = 0
    /// Levels finished without losing a quill.
    var cleanRuns = 0

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        chestnuts = (try? c.decode(Int.self, forKey: .chestnuts)) ?? 0
        defeated = (try? c.decode(Int.self, forKey: .defeated)) ?? 0
        runs = (try? c.decode(Int.self, forKey: .runs)) ?? 0
        playTime = (try? c.decode(Double.self, forKey: .playTime)) ?? 0
        bestFlow = (try? c.decode(Int.self, forKey: .bestFlow)) ?? 1
        endlessBest = (try? c.decode(Double.self, forKey: .endlessBest)) ?? 0
        rushBest = (try? c.decode(Double.self, forKey: .rushBest)) ?? 0
        hooks = (try? c.decode(Int.self, forKey: .hooks)) ?? 0
        loops = (try? c.decode(Int.self, forKey: .loops)) ?? 0
        cleanRuns = (try? c.decode(Int.self, forKey: .cleanRuns)) ?? 0
    }
}

struct DailyRecord: Codable, Hashable {
    /// Local calendar day, as yyyy-mm-dd.
    var lastDay = ""
    var streak = 0
    var bestStreak = 0
    var bestTimes: [String: Double] = [:]

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lastDay = (try? c.decode(String.self, forKey: .lastDay)) ?? ""
        streak = (try? c.decode(Int.self, forKey: .streak)) ?? 0
        bestStreak = (try? c.decode(Int.self, forKey: .bestStreak)) ?? 0
        bestTimes = (try? c.decode([String: Double].self, forKey: .bestTimes)) ?? [:]
    }
}

/// Everything the player has earned. Missing or unreadable fields fall back to their defaults,
/// so a save written by an older version always loads.
struct SaveGame: Codable, Hashable {
    static let currentVersion = 1

    var version = SaveGame.currentVersion
    var levels: [String: LevelRecord] = [:]
    var stats = PlayStats()
    var daily = DailyRecord()
    var achievements: [String] = []
    var scarf = 0
    var trail = 0
    var quillStyle = 0
    /// World intro scenes already shown.
    var seenScenes: [String] = []

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = (try? c.decode(Int.self, forKey: .version)) ?? 1
        // A file from a newer version, or one whose progress cannot be read, must not pass for an empty one:
        // failing here sets it aside untouched instead of letting it be overwritten.
        if version > SaveGame.currentVersion {
            throw DecodingError.dataCorruptedError(forKey: .version, in: c, debugDescription: "written by a newer version")
        }
        levels = c.contains(.levels) ? try c.decode([String: LevelRecord].self, forKey: .levels) : [:]
        stats = (try? c.decode(PlayStats.self, forKey: .stats)) ?? PlayStats()
        daily = (try? c.decode(DailyRecord.self, forKey: .daily)) ?? DailyRecord()
        achievements = (try? c.decode([String].self, forKey: .achievements)) ?? []
        scarf = (try? c.decode(Int.self, forKey: .scarf)) ?? 0
        trail = (try? c.decode(Int.self, forKey: .trail)) ?? 0
        quillStyle = (try? c.decode(Int.self, forKey: .quillStyle)) ?? 0
        seenScenes = (try? c.decode([String].self, forKey: .seenScenes)) ?? []
        version = SaveGame.currentVersion
    }

    var totalLumes: Int { levels.values.reduce(0) { $0 + $1.lumes } }
    var totalSparks: Int { levels.values.reduce(0) { $0 + $1.sparks.filter { $0 }.count } }

    func record(_ id: String) -> LevelRecord { levels[id] ?? LevelRecord() }

    /// Folds a finished run into the save. Returns what was new, for the result screen.
    @discardableResult
    mutating func apply(_ result: RunResult, level: LevelData) -> RunOutcome {
        var rec = record(result.levelID)
        var outcome = RunOutcome()
        outcome.lumesBefore = rec.lumes
        outcome.firstClear = !rec.completed
        rec.completed = true
        if rec.sparks.count != level.sparks.count { rec.sparks = [Bool](repeating: false, count: level.sparks.count) }
        for (i, found) in result.sparks.enumerated() where found && i < rec.sparks.count {
            if !rec.sparks[i] { outcome.newSparks += 1 }
            rec.sparks[i] = true
        }
        if !result.assisted {
            if rec.bestTime == nil || result.time < rec.bestTime! {
                outcome.newBestTime = rec.bestTime != nil
                rec.bestTime = result.time
            }
            if result.score > rec.bestScore { rec.bestScore = result.score }
            if result.time <= Scoring.lumeTime(level) { rec.beatTime = true }
            let medal = Scoring.medal(time: result.time, level: level)
            if medal > rec.medal {
                rec.medal = medal
                outcome.newMedal = medal
            }
        }
        outcome.lumesAfter = rec.lumes
        levels[result.levelID] = rec

        stats.chestnuts += result.chestnuts
        stats.defeated += result.defeated
        stats.runs += 1
        stats.playTime += result.time
        stats.bestFlow = max(stats.bestFlow, result.bestFlow)
        if result.hits == 0 && !result.assisted { stats.cleanRuns += 1 }
        return outcome
    }
}

struct RunOutcome: Hashable {
    var firstClear = false
    var newBestTime = false
    var newSparks = 0
    var newMedal: Medal?
    var lumesBefore = 0
    var lumesAfter = 0
}

/// Reads and writes the save file. Writes go to a temporary file first and the previous save is
/// kept as a backup, so a crash or a full disk never leaves the player without progress.
struct SaveStore {
    let directory: URL
    var fileURL: URL { directory.appendingPathComponent("save.json") }
    var backupURL: URL { directory.appendingPathComponent("save.backup.json") }

    init(directory: URL) {
        self.directory = directory
    }

    static var standardDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Porcupine", isDirectory: true)
    }

    private func read(_ url: URL) -> SaveGame? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SaveGame.self, from: data)
    }

    /// Loads the save, falling back to the backup. A file that cannot be read is set aside, never deleted.
    func load() -> SaveGame {
        let fm = FileManager.default
        if let save = read(fileURL) { return save }
        let damaged = fm.fileExists(atPath: fileURL.path)
        if damaged {
            let aside = directory.appendingPathComponent("save.damaged.json")
            try? fm.removeItem(at: aside)
            try? fm.moveItem(at: fileURL, to: aside)
        }
        if let save = read(backupURL) { return save }
        return SaveGame()
    }

    @discardableResult
    func save(_ game: SaveGame) -> Bool {
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let data = try encoder.encode(game)
            if read(fileURL) != nil {
                try? fm.removeItem(at: backupURL)
                try? fm.copyItem(at: fileURL, to: backupURL)
            }
            try data.write(to: fileURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    func erase() {
        let fm = FileManager.default
        try? fm.removeItem(at: fileURL)
        try? fm.removeItem(at: backupURL)
    }
}
