import Foundation

/// Surface materials. They change friction, footsteps, looks and whether quills can grip.
enum Material: String, Codable, CaseIterable {
    case grass, stone, wood, cork, tile, salt, glass, brass, sand

    var isGrippable: Bool { self == .wood || self == .cork }

    /// Multiplier on friction and braking; low values are slippery.
    var grip: Double {
        switch self {
        case .glass: return 0.22
        case .salt: return 0.55
        default: return 1
        }
    }
}

enum ChainKind: String, Codable {
    /// Closed, filled ground.
    case solid
    /// Thin platform that only stops things coming from its front side.
    case oneWay
    /// The half of a loop that is solid while Pico is entering it.
    case loopEntry
    /// The half of a loop that is solid once Pico has crossed the top.
    case loopExit
}

/// A polyline of terrain. The solid side is on the right of the direction of travel,
/// so ground runs left to right and closed shapes are clockwise.
struct ChainData: Codable, Hashable {
    var points: [Vec2]
    var closed: Bool
    var material: Material
    var kind: ChainKind = .solid
    var loop: Int = -1
    /// Index of the moving platform that carries this chain, or -1.
    var platform: Int = -1
}

struct LoopData: Codable, Hashable {
    var center: Vec2
    var radius: Double
}

enum PowerKind: String, Codable, CaseIterable {
    case magnet, shell, wind, ember
}

struct PowerUpData: Codable, Hashable {
    var kind: PowerKind
    var position: Vec2
}

struct SpringData: Codable, Hashable {
    var position: Vec2
    /// Launch direction, unit length.
    var direction: Vec2
    var speed: Double
}

enum EnemyKind: String, Codable, CaseIterable {
    case windupMouse, umbrella, spitterPot, sawTop, hopClock, shieldCan, spyLamp, trickSpring
}

struct EnemyData: Codable, Hashable {
    var kind: EnemyKind
    var position: Vec2
    /// Patrol half-width, hover height or similar, depending on the kind.
    var range: Double = 96
    var facing: Int = -1
}

/// A platform that moves back and forth along a straight line.
struct PlatformData: Codable, Hashable {
    var origin: Vec2
    var travel: Vec2
    var period: Double
    var phase: Double = 0
}

enum HazardKind: String, Codable {
    case thorns, steam, saw
}

struct HazardData: Codable, Hashable {
    var kind: HazardKind
    var rect: Rect
}

enum ZoneKind: String, Codable {
    /// Rising hot air: pushes Pico along `vector`.
    case updraft
    /// A stretched clothesline: bounces whatever lands on it.
    case bouncy
    /// Layer of water that slows running.
    case shallows
}

struct ZoneData: Codable, Hashable {
    var kind: ZoneKind
    var rect: Rect
    var vector: Vec2 = .zero
}

/// Purely decorative prop. Never affects the simulation.
struct DecorData: Codable, Hashable {
    var kind: String
    var position: Vec2
    var scale: Double = 1
}

struct LevelData: Codable, Hashable {
    var id: String
    var world: Int
    var index: Int
    var chains: [ChainData] = []
    var loops: [LoopData] = []
    var start: Vec2 = .zero
    var goal: Vec2 = .zero
    var checkpoints: [Vec2] = []
    var chestnuts: [Vec2] = []
    var burrs: [Vec2] = []
    var sparks: [Vec2] = []
    var powerUps: [PowerUpData] = []
    var hooks: [Vec2] = []
    var springs: [SpringData] = []
    var enemies: [EnemyData] = []
    var platforms: [PlatformData] = []
    var hazards: [HazardData] = []
    var zones: [ZoneData] = []
    var decor: [DecorData] = []
    var bounds = Rect(minX: 0, minY: -400, maxX: 1000, maxY: 600)
    /// Falling below this height sends Pico back to the last checkpoint.
    var killY: Double = -400
    /// Target time in seconds for the third Lume, and the four medal times.
    var parTime: Double = 90
    var medalTimes: [Double] = [150, 120, 100, 85]
    /// Waypoints along the main route and towards each spark, used by the validator.
    var guide: [Vec2] = []
    var sparkGuides: [[Vec2]] = []
    var boss: String?
    /// A wave rolls in behind Pico for the whole level; being caught sends him back to the checkpoint.
    var tide = false
    /// Centre of the showdown machine when it rests.
    var bossHome = Vec2.zero
}
