import Foundation

/// What has to be done to open an item of the collection or to earn an achievement.
enum Requirement: Hashable {
    case free
    case lumes(Int)
    case sparks(Int)
    case chestnuts(Int)
    case contraptions(Int)
    case endless(Int)
    case streak(Int)
    case flow(Int)
    case medal(Medal)
    case level(String)
    case anyLevel
    case allSparksInALevel
    case threeLumesInALevel
    case cleanRun
    case dailyDone

    func isMet(_ save: SaveGame) -> Bool {
        switch self {
        case .free: return true
        case .lumes(let n): return save.totalLumes >= n
        case .sparks(let n): return save.totalSparks >= n
        case .chestnuts(let n): return save.stats.chestnuts >= n
        case .contraptions(let n): return save.stats.defeated >= n
        case .endless(let n): return save.stats.endlessBest >= Double(n)
        case .streak(let n): return save.daily.bestStreak >= n
        case .flow(let n): return save.stats.bestFlow >= n
        case .medal(let m): return save.levels.values.contains { $0.medal >= m }
        case .level(let id): return save.record(id).completed
        case .anyLevel: return save.levels.values.contains { $0.completed }
        case .allSparksInALevel: return save.levels.values.contains { !$0.sparks.isEmpty && $0.sparks.allSatisfy { $0 } }
        case .threeLumesInALevel: return save.levels.values.contains { $0.lumes >= 3 }
        case .cleanRun: return save.stats.cleanRuns > 0
        case .dailyDone: return save.daily.bestStreak > 0
        }
    }

    /// The text that explains it, with the number filled in.
    func text(_ language: Language) -> String {
        switch self {
        case .free: return Texts.string(.reqFree, language)
        case .lumes(let n): return Texts.format(.reqLumes, language, n)
        case .sparks(let n): return Texts.format(.reqSparks, language, n)
        case .chestnuts(let n): return Texts.format(.reqChestnuts, language, n)
        case .contraptions(let n): return Texts.format(.reqContraptions, language, n)
        case .endless(let n): return Texts.format(.reqEndless, language, n)
        case .streak(let n): return Texts.format(.reqStreak, language, n)
        case .flow(let n): return Texts.format(.reqFlow, language, n)
        case .medal(let m): return Texts.format(.reqMedal, language, Texts.medalName(m, language))
        case .level(let id): return Texts.format(.reqLevel, language, Texts.levelName(id, language))
        case .anyLevel: return Texts.string(.reqAnyLevel, language)
        case .allSparksInALevel: return Texts.string(.reqAllSparks, language)
        case .threeLumesInALevel: return Texts.string(.reqThreeLumes, language)
        case .cleanRun: return Texts.string(.reqCleanRun, language)
        case .dailyDone: return Texts.string(.reqDaily, language)
        }
    }
}

struct CollectionItem: Hashable {
    var name: L
    var requirement: Requirement
    /// Main and darker colour, as RGB hex. Quill styles have no colour.
    var colour: UInt32 = 0
    var shade: UInt32 = 0
}

/// Scarves, trails and quill styles. They only change how Pico looks, never how he moves.
enum Collection {
    static let scarves: [CollectionItem] = [
        CollectionItem(name: .scarf0, requirement: .free, colour: 0xE8702A, shade: 0xC2541A),
        CollectionItem(name: .scarf1, requirement: .anyLevel, colour: 0x2E86C1, shade: 0x1F618D),
        CollectionItem(name: .scarf2, requirement: .lumes(6), colour: 0x5FA05A, shade: 0x3E7461),
        CollectionItem(name: .scarf3, requirement: .lumes(12), colour: 0xD64545, shade: 0xA93232),
        CollectionItem(name: .scarf4, requirement: .lumes(20), colour: 0xF2C94C, shade: 0xC99A1E),
        CollectionItem(name: .scarf5, requirement: .lumes(30), colour: 0xF7F3EA, shade: 0xCFC7B5),
        CollectionItem(name: .scarf6, requirement: .sparks(6), colour: 0x8E5BB5, shade: 0x6B3F90),
        CollectionItem(name: .scarf7, requirement: .sparks(15), colour: 0x3F74B5, shade: 0x2A5289),
        CollectionItem(name: .scarf8, requirement: .sparks(27), colour: 0xF28BA8, shade: 0xC9637F),
        CollectionItem(name: .scarf9, requirement: .chestnuts(1000), colour: 0xB98A5E, shade: 0x96693F),
        CollectionItem(name: .scarf10, requirement: .streak(3), colour: 0x3A3331, shade: 0x1F1A19),
        CollectionItem(name: .scarf11, requirement: .level("lantern-3"), colour: 0xD9B45C, shade: 0xB58A3C),
    ]

    static let trails: [CollectionItem] = [
        CollectionItem(name: .trail0, requirement: .free, colour: 0xF5B041),
        CollectionItem(name: .trail1, requirement: .lumes(4), colour: 0xFF6B3D),
        CollectionItem(name: .trail2, requirement: .lumes(10), colour: 0xCFE8F0),
        CollectionItem(name: .trail3, requirement: .lumes(18), colour: 0x9CCB6B),
        CollectionItem(name: .trail4, requirement: .flow(4), colour: 0xB48CFF),
        CollectionItem(name: .trail5, requirement: .endless(300), colour: 0x59C3D9),
        CollectionItem(name: .trail6, requirement: .chestnuts(2500), colour: 0xC98B4A),
        CollectionItem(name: .trail7, requirement: .medal(.gold), colour: 0xFFE27A),
    ]

    static let quills: [CollectionItem] = [
        CollectionItem(name: .quills0, requirement: .free),
        CollectionItem(name: .quills1, requirement: .lumes(8)),
        CollectionItem(name: .quills2, requirement: .contraptions(40)),
        CollectionItem(name: .quills3, requirement: .lumes(24)),
        CollectionItem(name: .quills4, requirement: .endless(1000)),
        CollectionItem(name: .quills5, requirement: .medal(.amber)),
    ]
}

struct Achievement: Hashable {
    var id: String
    var name: L
    var requirement: Requirement
}

enum Achievements {
    static let all: [Achievement] = [
        Achievement(id: "first-level", name: .ach1, requirement: .anyLevel),
        Achievement(id: "kettle", name: .ach2, requirement: .level("ridge-3")),
        Achievement(id: "all-sparks", name: .ach3, requirement: .allSparksInALevel),
        Achievement(id: "sparks-27", name: .ach4, requirement: .sparks(27)),
        Achievement(id: "three-lumes", name: .ach5, requirement: .threeLumesInALevel),
        Achievement(id: "lumes-9", name: .ach6, requirement: .lumes(9)),
        Achievement(id: "chestnuts-500", name: .ach7, requirement: .chestnuts(500)),
        Achievement(id: "chestnuts-2500", name: .ach8, requirement: .chestnuts(2500)),
        Achievement(id: "aurora", name: .ach9, requirement: .flow(4)),
        Achievement(id: "clean-run", name: .ach10, requirement: .cleanRun),
        Achievement(id: "contraptions-25", name: .ach11, requirement: .contraptions(25)),
        Achievement(id: "contraptions-100", name: .ach12, requirement: .contraptions(100)),
        Achievement(id: "medal-silver", name: .ach13, requirement: .medal(.silver)),
        Achievement(id: "medal-gold", name: .ach14, requirement: .medal(.gold)),
        Achievement(id: "medal-amber", name: .ach15, requirement: .medal(.amber)),
        Achievement(id: "daily-1", name: .ach16, requirement: .dailyDone),
        Achievement(id: "streak-3", name: .ach17, requirement: .streak(3)),
        Achievement(id: "streak-7", name: .ach18, requirement: .streak(7)),
        Achievement(id: "endless-500", name: .ach19, requirement: .endless(500)),
        Achievement(id: "endless-1500", name: .ach20, requirement: .endless(1500)),
    ]
}

extension SaveGame {
    /// Records achievements that have just been earned and returns them, for a notice on screen.
    @discardableResult
    mutating func collectAchievements() -> [Achievement] {
        var fresh: [Achievement] = []
        for a in Achievements.all where !achievements.contains(a.id) && a.requirement.isMet(self) {
            achievements.append(a.id)
            fresh.append(a)
        }
        return fresh
    }

    /// Selections that are no longer open (after erasing progress, say) go back to the first item.
    mutating func normaliseCosmetics() {
        // Achievements renamed since a save was written keep their place; unknown ones are dropped.
        if achievements.contains("sparks-9"), !achievements.contains("sparks-27") { achievements.append("sparks-27") }
        let known = Set(Achievements.all.map(\.id))
        achievements = achievements.filter { known.contains($0) }
        if scarf < 0 || scarf >= Collection.scarves.count || !Collection.scarves[scarf].requirement.isMet(self) { scarf = 0 }
        if trail < 0 || trail >= Collection.trails.count || !Collection.trails[trail].requirement.isMet(self) { trail = 0 }
        if quillStyle < 0 || quillStyle >= Collection.quills.count || !Collection.quills[quillStyle].requirement.isMet(self) { quillStyle = 0 }
    }

    /// Counts a finished Showdown Rush. Returns true when an earlier total was beaten.
    @discardableResult
    mutating func completeRush(time: Double, assisted: Bool) -> Bool {
        stats.runs += 1
        guard !assisted, time > 0 else { return false }
        let beaten = stats.rushBest > 0 && time < stats.rushBest
        if stats.rushBest == 0 || time < stats.rushBest { stats.rushBest = time }
        return beaten
    }

    /// The Showdown Rush opens when every level of the Adventure has been finished.
    var rushUnlocked: Bool { LevelCatalog.levels.allSatisfy { record($0.id).completed } }

    /// Counts a finished Trail of the Day. The streak grows when the day before was also done.
    /// Returns true when an earlier time of the same day was beaten.
    @discardableResult
    mutating func completeDaily(_ day: DayKey, time: Double, assisted: Bool) -> Bool {
        // A day before the last one played (a clock set back, a flight west) leaves the streak alone.
        let wentBack = DayKey(daily.lastDay).map { day < $0 } ?? false
        if daily.lastDay != day.text, !wentBack {
            daily.streak = daily.lastDay == day.adding(days: -1).text ? daily.streak + 1 : 1
            daily.lastDay = day.text
            daily.bestStreak = max(daily.bestStreak, daily.streak)
        }
        var newBest = false
        if !assisted, daily.bestTimes[day.text].map({ time < $0 }) ?? true {
            // The first time of the day is not a record beaten.
            newBest = daily.bestTimes[day.text] != nil
            daily.bestTimes[day.text] = time
        }
        // Only the last two months of daily times are kept.
        if daily.bestTimes.count > 60 {
            for key in daily.bestTimes.keys.sorted().dropLast(60) { daily.bestTimes[key] = nil }
        }
        stats.runs += 1
        return newBest
    }

    /// The streak as it stands today: it lapses when a day is missed.
    func dailyStreak(today: DayKey) -> Int {
        daily.lastDay == today.text || daily.lastDay == today.adding(days: -1).text ? daily.streak : 0
    }
}

/// The inputs of a best run, replayed as a ghost in Time Trial.
struct Ghost: Codable, Hashable {
    var time: Double
    var options: RunOptions
    var recording: InputRecording
    /// Time at each checkpoint, for the splits.
    var splits: [Double]
}

struct GhostStore {
    let directory: URL

    private func url(_ id: String) -> URL {
        directory.appendingPathComponent("ghost-\(id).json")
    }

    /// A ghost made by another version of the engine would not retrace the same path, so it is dropped.
    func load(_ id: String) -> Ghost? {
        guard let data = try? Data(contentsOf: url(id)) else { return nil }
        guard let ghost = try? JSONDecoder().decode(Ghost.self, from: data), ghost.recording.isCurrent else {
            try? FileManager.default.removeItem(at: url(id))
            return nil
        }
        return ghost
    }

    /// Keeps the ghost when it is the fastest so far. Returns true when it was stored.
    @discardableResult
    func saveIfBest(_ ghost: Ghost, id: String) -> Bool {
        if let old = load(id), old.time <= ghost.time { return false }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(ghost).write(to: url(id), options: .atomic)
            return true
        } catch {
            return false
        }
    }

    func eraseAll() {
        let fm = FileManager.default
        for file in (try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        where file.lastPathComponent.hasPrefix("ghost-") {
            try? fm.removeItem(at: file)
        }
    }
}
