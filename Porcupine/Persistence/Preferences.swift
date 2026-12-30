import Foundation

/// How the on-screen controls are laid out. Chosen in Settings.
struct ControlSettings: Codable, Equatable {
    /// 0.8 to 1.4 times the standard size.
    var scale = 1.0
    var opacity = 0.6
    /// Extra distance from the screen edges, in points.
    var insetX = 0.0
    var insetY = 0.0
    var leftHanded = false
    var oneTouch = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        scale = clamp((try? c.decode(Double.self, forKey: .scale)) ?? 1, 0.8, 1.4)
        opacity = clamp((try? c.decode(Double.self, forKey: .opacity)) ?? 0.6, 0.2, 1)
        insetX = clamp((try? c.decode(Double.self, forKey: .insetX)) ?? 0, 0, 80)
        insetY = clamp((try? c.decode(Double.self, forKey: .insetY)) ?? 0, 0, 80)
        leftHanded = (try? c.decode(Bool.self, forKey: .leftHanded)) ?? false
        oneTouch = (try? c.decode(Bool.self, forKey: .oneTouch)) ?? false
    }
}

enum Appearance: String, Codable, CaseIterable {
    case light, dark, system
}

/// Choices made in Settings. Kept apart from progress, so erasing one never touches the other.
struct Preferences: Codable, Equatable {
    static let speeds = [1.0, 0.85, 0.7]

    var language = Language.en
    var appearance = Appearance.system
    var musicVolume = 0.7
    var effectsVolume = 0.9
    var haptics = true
    var controls = ControlSettings()
    var gameSpeed = 1.0
    var invincible = false
    var easyJumps = false
    var showTimer = true
    var showGhost = true
    /// The moves have been shown once, before the first level.
    var seenMoves = false
    /// The hints already given inside a level; each is given once.
    var seenHints: [String] = []

    /// True when the run should stay out of the records.
    var assisted: Bool { gameSpeed < 0.999 || invincible || easyJumps }

    init(language: Language = .en) {
        self.language = language
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        language = (try? c.decode(Language.self, forKey: .language)) ?? .en
        appearance = (try? c.decode(Appearance.self, forKey: .appearance)) ?? .system
        musicVolume = clamp((try? c.decode(Double.self, forKey: .musicVolume)) ?? 0.7, 0, 1)
        effectsVolume = clamp((try? c.decode(Double.self, forKey: .effectsVolume)) ?? 0.9, 0, 1)
        haptics = (try? c.decode(Bool.self, forKey: .haptics)) ?? true
        controls = (try? c.decode(ControlSettings.self, forKey: .controls)) ?? ControlSettings()
        let speed = (try? c.decode(Double.self, forKey: .gameSpeed)) ?? 1
        gameSpeed = Preferences.speeds.min { abs($0 - speed) < abs($1 - speed) } ?? 1
        invincible = (try? c.decode(Bool.self, forKey: .invincible)) ?? false
        showTimer = (try? c.decode(Bool.self, forKey: .showTimer)) ?? true
        showGhost = (try? c.decode(Bool.self, forKey: .showGhost)) ?? true
        easyJumps = (try? c.decode(Bool.self, forKey: .easyJumps)) ?? false
        seenMoves = (try? c.decode(Bool.self, forKey: .seenMoves)) ?? false
        seenHints = (try? c.decode([String].self, forKey: .seenHints)) ?? []
    }

    static let key = "preferences"

    /// Reads the stored choices; on the very first launch the language follows the device.
    static func load(from defaults: UserDefaults, deviceLanguages: [String]) -> Preferences {
        if let data = defaults.data(forKey: key), let p = try? JSONDecoder().decode(Preferences.self, from: data) {
            return p
        }
        return Preferences(language: Language.preferred(from: deviceLanguages))
    }

    func store(in defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Preferences.key) }
    }
}
