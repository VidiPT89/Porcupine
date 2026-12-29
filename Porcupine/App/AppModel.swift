import SwiftUI

enum Route: Equatable {
    case splash, home, map
    /// A level id from the catalogue, or the training room.
    case game(String)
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

    let uiTesting: Bool
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let store: SaveStore

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        uiTesting = arguments.contains("-uiTesting")
        if uiTesting {
            // Interface tests start from nothing: no progress, English, no opening presentation.
            let suite = "dev.ividi.Porcupine.uiTesting"
            let d = UserDefaults(suiteName: suite) ?? .standard
            d.removePersistentDomain(forName: suite)
            defaults = d
            store = SaveStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent("porcupine-ui-\(UUID().uuidString)"))
            var p = Preferences(language: .en)
            p.musicVolume = 0
            p.effectsVolume = 0
            prefs = p
            route = arguments.contains("-showSplash") ? .splash : .home
        } else {
            defaults = .standard
            store = SaveStore(directory: SaveStore.standardDirectory)
            prefs = Preferences.load(from: .standard, deviceLanguages: Locale.preferredLanguages)
            route = .splash
        }
        save = store.load()
        #if DEBUG
        // Opens straight on a screen, for checking layouts: -route home | map | settings | game:<level id>.
        if let i = arguments.firstIndex(of: "-route"), i + 1 < arguments.count {
            let value = arguments[i + 1]
            if value == "map" { route = .map }
            else if value == "settings" { route = .home; showSettings = true }
            else if value.hasPrefix("game:") { route = .game(String(value.dropFirst(5))) }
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

    // MARK: Progress

    @discardableResult
    func record(_ result: RunResult, level: LevelData) -> RunOutcome {
        let outcome = save.apply(result, level: level)
        persist()
        if let next = LevelCatalog.next(after: result.levelID) { selectedLevel = next.id }
        return outcome
    }

    func persist() {
        store.save(save)
    }

    func eraseProgress() {
        store.erase()
        save = SaveGame()
        selectedLevel = LevelCatalog.levels.first?.id
    }
}
