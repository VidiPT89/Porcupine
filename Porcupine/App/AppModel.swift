import SwiftUI
import SpriteKit

/// What kind of run is being played. It decides the level, the rules and what gets recorded.
enum RunMode: Hashable {
    case adventure(String)
    case timeTrial(String)
    case daily(DayKey)
    case endless
    case training
    /// One showdown of the Showdown Rush, counted from zero.
    case rush(Int)
}

/// An Adventure run that was cut short when the app closed, kept as the inputs played so far.
struct SuspendedRun: Codable, Equatable {
    var levelID: String
    var options: RunOptions
    var recording: InputRecording
    var assisted: Bool
}

enum Route: Equatable {
    case splash, home, map, modes, collection, records
    /// A short scene told before or after a world.
    case story(String)
    case game(RunMode)
}

/// The app's shared state: the player's choices, their progress and where they are.
@Observable
final class AppModel {
    var prefs: Preferences {
        didSet {
            guard prefs != oldValue else { return }
            prefs.store(in: defaults)
            applySound()
        }
    }
    var save: SaveGame
    var route: Route
    var showSettings = false
    /// The level highlighted on the map.
    var selectedLevel: String?
    /// The world of the level chosen on the map, which the menus paint behind them.
    var menuWorld: Int { LevelCatalog.levels.first { $0.id == selectedLevel }?.world ?? 1 }
    /// The last attempt to write the progress to disk failed.
    var saveFailed = false
    /// A run waiting to be picked up again from the home screen.
    private(set) var suspended: SuspendedRun?
    /// Set by the Continue button and used up by the game screen.
    @ObservationIgnored var resumeRequested = false
    @ObservationIgnored private var afterStory = Route.map
    @ObservationIgnored private let showStories: Bool

    let uiTesting: Bool
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let store: SaveStore
    @ObservationIgnored let ghosts: GhostStore

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        uiTesting = arguments.contains("-uiTesting")
        showStories = !arguments.contains("-uiTesting") || arguments.contains("-showStory")
        if uiTesting {
            // Interface tests start from nothing: no progress, English, no opening presentation.
            let suite = "dev.ividi.Porcupine.uiTesting"
            let d = UserDefaults(suiteName: suite) ?? .standard
            d.removePersistentDomain(forName: suite)
            defaults = d
            let temp = FileManager.default.temporaryDirectory.appendingPathComponent("porcupine-ui-\(UUID().uuidString)")
            store = SaveStore(directory: temp)
            ghosts = GhostStore(directory: temp)
            var p = Preferences(language: arguments.contains("-pt") ? .pt : .en)
            p.musicVolume = 0
            // The moves are shown before the first level; tests ask for them when they want them.
            p.seenMoves = !arguments.contains("-showMoves")
            p.seenHints = arguments.contains("-showHints") ? [] : Hint.allCases.map(\.rawValue)
            p.effectsVolume = 0
            prefs = p
            route = arguments.contains("-showSplash") ? .splash : .home
        } else {
            defaults = .standard
            store = SaveStore(directory: SaveStore.standardDirectory)
            ghosts = GhostStore(directory: SaveStore.standardDirectory)
            prefs = Preferences.load(from: .standard, deviceLanguages: Locale.preferredLanguages)
            route = .splash
        }
        save = store.load()
        if let data = try? Data(contentsOf: ghosts.directory.appendingPathComponent("run.json")),
           let run = try? JSONDecoder().decode(SuspendedRun.self, from: data),
           run.recording.isCurrent, LevelCatalog.level(run.levelID) != nil {
            suspended = run
        } else {
            // A run from another version of the engine cannot be retraced; it is not kept around.
            try? FileManager.default.removeItem(at: ghosts.directory.appendingPathComponent("run.json"))
        }
        save.normaliseCosmetics()
        #if DEBUG
        // Marks the whole Adventure as finished, for checking what opens at the end of it.
        if arguments.contains("-allDone") {
            for info in LevelCatalog.levels { save.levels[info.id, default: LevelRecord()].completed = true }
        }
        // A save part of the way through the adventure, with every kind of medal, for checking layouts.
        if arguments.contains("-demo") {
            for (i, info) in LevelCatalog.levels.prefix(8).enumerated() {
                var r = LevelRecord()
                r.completed = true
                r.bestTime = 24.31 + Double(i) * 7.77
                r.sparks = [true, i % 2 == 0, i % 3 == 0]
                r.beatTime = i % 2 == 1
                r.medal = Medal(rawValue: 4 - i % 5) ?? .none
                save.levels[info.id] = r
            }
            save.achievements = Achievements.all.prefix(5).map(\.id)
        }
        // Opens straight on a screen, for checking layouts: -route home | map | settings | game:<level id>.
        if let i = arguments.firstIndex(of: "-route"), i + 1 < arguments.count {
            let value = arguments[i + 1]
            if value == "map" { route = .map }
            else if value == "settings" { route = .home; showSettings = true }
            else if value == "modes" { route = .modes }
            else if value == "collection" { route = .collection }
            else if value == "records" { route = .records }
            else if value == "daily" { route = .game(.daily(DayKey(date: Date()))) }
            else if value == "endless" { route = .game(.endless) }
            else if value == "training" { route = .game(.training) }
            else if value.hasPrefix("rush:") { route = .game(.rush(Int(value.dropFirst(5)) ?? 0)) }
            else if value == "continue", let run = suspended { resumeRequested = true; route = .game(.adventure(run.levelID)) }
            else if value.hasPrefix("story:") { route = .story(String(value.dropFirst(6))) }
            else if value.hasPrefix("game:") { route = .game(.adventure(String(value.dropFirst(5)))) }
            else { route = .home }
        }
        #endif
        selectedLevel = LevelCatalog.levels.last { LevelCatalog.isUnlocked($0.id, save: save) }?.id
    }

    // MARK: Text

    var language: Language { prefs.language }

    func t(_ key: L) -> String { Texts.string(key, prefs.language) }

    func t(_ key: L, _ args: CVarArg...) -> String {
        String(format: Texts.string(key, prefs.language), arguments: args)
    }

    var locale: Locale { Locale(identifier: prefs.language == .pt ? "pt-PT" : "en") }

    // MARK: Look

    var colorScheme: ColorScheme? {
        switch prefs.appearance {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }

    // MARK: Navigation and feedback

    func go(_ route: Route) {
        withAnimation(.easeInOut(duration: 0.35)) { self.route = route }
    }

    func click(back: Bool = false) {
        AudioEngine.shared.play(back ? .back : .tap)
        Haptics.shared.play(.tap)
    }

    func startSound() {
        Haptics.shared.enabled = prefs.haptics
        Haptics.shared.prepare()
        AudioEngine.shared.start(musicVolume: prefs.musicVolume, effectsVolume: prefs.effectsVolume)
    }

    private func applySound() {
        Haptics.shared.enabled = prefs.haptics
        AudioEngine.shared.setVolumes(music: prefs.musicVolume, effects: prefs.effectsVolume)
    }

    // MARK: Collection

    /// How Pico looks with what is selected in the collection.
    var cosmetics: PicoCosmetics {
        var c = PicoCosmetics()
        let scarf = Collection.scarves[min(max(0, save.scarf), Collection.scarves.count - 1)]
        c.scarf = SKColor(hex: scarf.colour)
        c.scarfDark = SKColor(hex: scarf.shade)
        c.trail = SKColor(hex: Collection.trails[min(max(0, save.trail), Collection.trails.count - 1)].colour)
        c.quillStyle = min(max(0, save.quillStyle), Collection.quills.count - 1)
        return c
    }

    var today: DayKey { DayKey(date: Date()) }

    enum Cosmetic { case scarf, trail, quills }

    /// Selects an item of the collection, if it has been opened.
    func choose(_ kind: Cosmetic, _ index: Int) {
        switch kind {
        case .scarf: if Collection.scarves[index].requirement.isMet(save) { save.scarf = index }
        case .trail: if Collection.trails[index].requirement.isMet(save) { save.trail = index }
        case .quills: if Collection.quills[index].requirement.isMet(save) { save.quillStyle = index }
        }
        persist()
    }

    // MARK: Progress

    /// Achievements earned by the last thing recorded, to announce on the result screen.
    var freshAchievements: [Achievement] = []

    @discardableResult
    func record(_ result: RunResult, level: LevelData) -> RunOutcome {
        let outcome = save.apply(result, level: level)
        freshAchievements = save.collectAchievements()
        persist()
        if outcome.firstClear, let next = LevelCatalog.next(after: result.levelID) { selectedLevel = next.id }
        return outcome
    }

    /// Records a finished Trail of the Day. Returns true when it beat an earlier time of that day.
    @discardableResult
    func recordDaily(_ result: RunResult, day: DayKey) -> Bool {
        let best = save.completeDaily(day, time: result.time, assisted: result.assisted)
        save.stats.chestnuts += result.chestnuts
        save.stats.defeated += result.defeated
        save.stats.playTime += result.time
        save.stats.bestFlow = max(save.stats.bestFlow, result.bestFlow)
        freshAchievements = save.collectAchievements()
        persist()
        return best
    }

    /// Records an Endless Run. Returns true when the distance is a new best.
    @discardableResult
    func recordEndless(_ result: RunResult, distance: Double) -> Bool {
        let further = !result.assisted && distance > save.stats.endlessBest
        // The first run has no earlier distance to beat.
        let best = further && save.stats.endlessBest > 0
        if further { save.stats.endlessBest = distance }
        save.stats.chestnuts += result.chestnuts
        save.stats.defeated += result.defeated
        save.stats.playTime += result.time
        save.stats.runs += 1
        save.stats.bestFlow = max(save.stats.bestFlow, result.bestFlow)
        freshAchievements = save.collectAchievements()
        persist()
        return best
    }

    // MARK: Showdown Rush

    /// Time and assists added up over the showdowns already won in the rush being played.
    @ObservationIgnored var rushTime = 0.0
    @ObservationIgnored var rushAssisted = false
    @ObservationIgnored var rushChestnuts = 0

    func resetRush() {
        rushTime = 0
        rushAssisted = false
        rushChestnuts = 0
    }

    func startRush() {
        resetRush()
        go(.game(.rush(0)))
    }

    /// Adds a showdown won to the rush. Returns true when it was the last one and beat the best total.
    func recordRushStage(_ result: RunResult, last: Bool) -> Bool {
        rushTime += result.time
        rushChestnuts += result.chestnuts
        rushAssisted = rushAssisted || result.assisted
        save.stats.chestnuts += result.chestnuts
        save.stats.playTime += result.time
        save.stats.bestFlow = max(save.stats.bestFlow, result.bestFlow)
        var best = false
        if last { best = save.completeRush(time: rushTime, assisted: rushAssisted) }
        freshAchievements = last ? save.collectAchievements() : []
        persist()
        return best
    }

    func persist() {
        saveFailed = !store.save(save)
    }

    // MARK: Interrupted runs

    /// Keeps a run for the Continue button, or forgets it when given nothing.
    func suspend(_ run: SuspendedRun?) {
        guard run != suspended else { return }
        suspended = run
        let url = ghosts.directory.appendingPathComponent("run.json")
        if let run, let data = try? JSONEncoder().encode(run) {
            try? FileManager.default.createDirectory(at: ghosts.directory, withIntermediateDirectories: true)
            try? data.write(to: url, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }

    func continueRun() {
        guard let run = suspended else { return }
        resumeRequested = true
        go(.game(.adventure(run.levelID)))
    }

    // MARK: Story

    private func worldEdge(_ id: String) -> (world: Int, first: Bool, last: Bool)? {
        guard let info = LevelCatalog.levels.first(where: { $0.id == id }) else { return nil }
        let levels = LevelCatalog.levels(inWorld: info.world)
        return (info.world, levels.first?.id == id, levels.last?.id == id)
    }

    private func story(_ id: String, then route: Route) -> Bool {
        guard showStories, Story.all[id] != nil, !save.seenScenes.contains(id) else { return false }
        afterStory = route
        go(.story(id))
        return true
    }

    /// Opens a level from the map; the first level of a world is preceded by its scene, once.
    func startAdventure(_ id: String) {
        let game = Route.game(.adventure(id))
        if let edge = worldEdge(id), edge.first, story("intro-\(edge.world)", then: game) { return }
        go(game)
    }

    /// Leaves an Adventure level; clearing the last level of a world shows its closing scene, once.
    func leaveAdventure(_ id: String, to route: Route) {
        if let edge = worldEdge(id), edge.last, save.record(id).completed, story("outro-\(edge.world)", then: route) { return }
        if case .game(.adventure(let next)) = route {
            startAdventure(next)
        } else {
            go(route)
        }
    }

    func finishStory(_ id: String) {
        if !save.seenScenes.contains(id) {
            save.seenScenes.append(id)
            persist()
        }
        if case .game(.adventure(let next)) = afterStory {
            startAdventure(next)
        } else {
            go(afterStory)
        }
    }

    func eraseProgress() {
        store.erase()
        ghosts.eraseAll()
        suspend(nil)
        save = SaveGame()
        selectedLevel = LevelCatalog.levels.first?.id
    }
}
