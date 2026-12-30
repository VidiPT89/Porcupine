import SpriteKit
import SwiftUI

extension SKColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }

    func mixed(with other: SKColor, _ t: CGFloat) -> SKColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return SKColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t,
                       blue: b1 + (b2 - b1) * t, alpha: a1 + (a2 - a1) * t)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// The app's colour identity, in its dark and light forms.
struct Brand {
    let dark: Bool

    var background: Color { Color(hex: dark ? 0x0E0B09 : 0xFBF5EC) }
    var surface: Color { Color(hex: dark ? 0x1B1512 : 0xFFFFFF) }
    var primary: Color { Color(hex: dark ? 0xE8702A : 0xC2541A) }
    var accent: Color { Color(hex: dark ? 0xF5B041 : 0xD98E12) }
    var text: Color { Color(hex: dark ? 0xF7EFE6 : 0x241A14) }
    var secondaryText: Color { Color(hex: dark ? 0xC9BBAD : 0x5E4C40) }
    /// Text drawn on top of the primary colour.
    var onPrimary: Color { Color(hex: dark ? 0x1A0F08 : 0xFFFFFF) }
    var outline: Color { Color(hex: dark ? 0x3A2E26 : 0xE4D6C3) }
}

/// Colours of Pico, the same in every world.
enum PicoColors {
    static let fur = SKColor(hex: 0x4A3024)
    static let furDark = SKColor(hex: 0x38231A)
    static let belly = SKColor(hex: 0xF3E2C4)
    static let quill = SKColor(hex: 0x1C1512)
    static let scarf = SKColor(hex: 0xE8702A)
    static let scarfDark = SKColor(hex: 0xC2541A)
    static let nose = SKColor(hex: 0x1A1210)
}

/// The palette of a world at a time of day. Light appearance plays by day, dark by night.
struct WorldTheme {
    var skyTop: SKColor
    var skyBottom: SKColor
    /// Colour of the sun or the moon.
    var orb: SKColor
    var orbGlow: SKColor
    /// Far to near silhouettes.
    var hills: [SKColor]
    var mist: SKColor
    var earth: SKColor
    var earthShade: SKColor
    var top: SKColor
    var topLight: SKColor
    var foliage: SKColor
    var accent: SKColor
    /// Tint laid over everything in the foreground at night.
    var ambient: SKColor
    var night: Bool
    /// Little conifers along the far ridges. Off where no tree would grow.
    var ridgeTrees = true

    static func make(world: Int, night: Bool) -> WorldTheme {
        switch world {
        case 2:
            return night ? tileworkNight : tileworkDay
        case 3:
            return night ? saltpansNight : saltpansDay
        case 4:
            return night ? corkPlainsNight : corkPlainsDay
        case 5:
            return night ? coastNight : coastDay
        case 6:
            return night ? lanternNight : lanternDay
        default:
            return night ? mistyRidgeNight : mistyRidgeDay
        }
    }

    static let mistyRidgeDay = WorldTheme(
        skyTop: SKColor(hex: 0x9CCFD8), skyBottom: SKColor(hex: 0xFBEBCB),
        orb: SKColor(hex: 0xFFF3C4), orbGlow: SKColor(hex: 0xFFD98A),
        hills: [SKColor(hex: 0xBFD9CF), SKColor(hex: 0x8FBBA8), SKColor(hex: 0x5E957E), SKColor(hex: 0x3E7461)],
        mist: SKColor(hex: 0xFFFFFF, alpha: 0.42),
        earth: SKColor(hex: 0x6B4A36), earthShade: SKColor(hex: 0x53382A),
        top: SKColor(hex: 0x5FA05A), topLight: SKColor(hex: 0x9CCB6B),
        foliage: SKColor(hex: 0x2F6B4F), accent: SKColor(hex: 0xE8702A),
        ambient: SKColor(hex: 0xFFFFFF, alpha: 0), night: false)

    /// Warm walls and blue tiles under a late-afternoon sky.
    static let tileworkDay = WorldTheme(
        skyTop: SKColor(hex: 0x7FB6E6), skyBottom: SKColor(hex: 0xFDE3BC),
        orb: SKColor(hex: 0xFFF1B8), orbGlow: SKColor(hex: 0xFFC27A),
        hills: [SKColor(hex: 0xF6DCC0), SKColor(hex: 0xEDB896), SKColor(hex: 0xD98C6A), SKColor(hex: 0xB8644A)],
        mist: SKColor(hex: 0xFFF6E6, alpha: 0.3),
        earth: SKColor(hex: 0xE9E4D8), earthShade: SKColor(hex: 0xC9C1AE),
        top: SKColor(hex: 0x3F74B5), topLight: SKColor(hex: 0x7FA8DA),
        foliage: SKColor(hex: 0x4E7D5B), accent: SKColor(hex: 0xE8702A),
        ambient: SKColor(hex: 0xFFFFFF, alpha: 0), night: false)

    static let tileworkNight = WorldTheme(
        skyTop: SKColor(hex: 0x0E1230), skyBottom: SKColor(hex: 0x40305E),
        orb: SKColor(hex: 0xF4F1DE), orbGlow: SKColor(hex: 0xB89AD8),
        hills: [SKColor(hex: 0x3D3560), SKColor(hex: 0x312B50), SKColor(hex: 0x26223F), SKColor(hex: 0x1B182E)],
        mist: SKColor(hex: 0xC4A8E0, alpha: 0.16),
        earth: SKColor(hex: 0x7C7A86), earthShade: SKColor(hex: 0x5D5B68),
        top: SKColor(hex: 0x2A4E80), topLight: SKColor(hex: 0x4F7AB5),
        foliage: SKColor(hex: 0x27463A), accent: SKColor(hex: 0xF5B041),
        ambient: SKColor(hex: 0x1A1238, alpha: 0.22), night: true)

    /// Pink light on white salt and still water.
    static let saltpansDay = WorldTheme(
        skyTop: SKColor(hex: 0x8FC9E8), skyBottom: SKColor(hex: 0xFCD9D2),
        orb: SKColor(hex: 0xFFF6DC), orbGlow: SKColor(hex: 0xFFB8A8),
        hills: [SKColor(hex: 0xF7E6E2), SKColor(hex: 0xEBCFD2), SKColor(hex: 0xD6B4C2), SKColor(hex: 0xB893AE)],
        mist: SKColor(hex: 0xFFFFFF, alpha: 0.38),
        earth: SKColor(hex: 0xF2F0EA), earthShade: SKColor(hex: 0xD8D5CC),
        top: SKColor(hex: 0xFFFFFF), topLight: SKColor(hex: 0xFFFFFF),
        foliage: SKColor(hex: 0x6E9C8A), accent: SKColor(hex: 0xF28BA8),
        ambient: SKColor(hex: 0xFFFFFF, alpha: 0), night: false, ridgeTrees: false)

    static let saltpansNight = WorldTheme(
        skyTop: SKColor(hex: 0x081A2B), skyBottom: SKColor(hex: 0x1F4A5C),
        orb: SKColor(hex: 0xF4F1DE), orbGlow: SKColor(hex: 0x7FC6D8),
        hills: [SKColor(hex: 0x2C5566), SKColor(hex: 0x234656), SKColor(hex: 0x1A3745), SKColor(hex: 0x122834)],
        mist: SKColor(hex: 0x9FD4E0, alpha: 0.18),
        earth: SKColor(hex: 0x8D9BA6), earthShade: SKColor(hex: 0x6C7985),
        top: SKColor(hex: 0xB9C7D2), topLight: SKColor(hex: 0xD6E2EA),
        foliage: SKColor(hex: 0x2A5248), accent: SKColor(hex: 0xF5B041),
        ambient: SKColor(hex: 0x0B2238, alpha: 0.22), night: true, ridgeTrees: false)

    /// Dry gold under a hot sky, with the dark green of the cork oaks.
    static let corkPlainsDay = WorldTheme(
        skyTop: SKColor(hex: 0x6FB1E0), skyBottom: SKColor(hex: 0xFBE7B0),
        orb: SKColor(hex: 0xFFF7D0), orbGlow: SKColor(hex: 0xFFC860),
        hills: [SKColor(hex: 0xF3DFA6), SKColor(hex: 0xE4C278), SKColor(hex: 0xC99A4E), SKColor(hex: 0xA5762F)],
        mist: SKColor(hex: 0xFFF3CF, alpha: 0.3),
        earth: SKColor(hex: 0x8A5A32), earthShade: SKColor(hex: 0x6C4424),
        top: SKColor(hex: 0xD9B45C), topLight: SKColor(hex: 0xF0D58A),
        foliage: SKColor(hex: 0x4A6B3A), accent: SKColor(hex: 0xE8702A),
        ambient: SKColor(hex: 0xFFFFFF, alpha: 0), night: false)

    static let corkPlainsNight = WorldTheme(
        skyTop: SKColor(hex: 0x120F2B), skyBottom: SKColor(hex: 0x4A3550),
        orb: SKColor(hex: 0xF4F1DE), orbGlow: SKColor(hex: 0xD8A878),
        hills: [SKColor(hex: 0x4A3A4A), SKColor(hex: 0x3C2E3C), SKColor(hex: 0x2E222E), SKColor(hex: 0x201820)],
        mist: SKColor(hex: 0xE0B890, alpha: 0.14),
        earth: SKColor(hex: 0x3E2C24), earthShade: SKColor(hex: 0x2C1E18),
        top: SKColor(hex: 0x6E5A34), topLight: SKColor(hex: 0x94793F),
        foliage: SKColor(hex: 0x24382A), accent: SKColor(hex: 0xF5B041),
        ambient: SKColor(hex: 0x1C1230, alpha: 0.22), night: true)

    /// Sea blue and the grey of wet rock.
    static let coastDay = WorldTheme(
        skyTop: SKColor(hex: 0x4E9FD6), skyBottom: SKColor(hex: 0xD8F0F2),
        orb: SKColor(hex: 0xFFFBE6), orbGlow: SKColor(hex: 0xFFE7A0),
        hills: [SKColor(hex: 0xBFE0EA), SKColor(hex: 0x8FC0D4), SKColor(hex: 0x5E97B5), SKColor(hex: 0x3E6E8E)],
        mist: SKColor(hex: 0xFFFFFF, alpha: 0.4),
        earth: SKColor(hex: 0xE3C690), earthShade: SKColor(hex: 0xC9A96F),
        top: SKColor(hex: 0xF0D9A8), topLight: SKColor(hex: 0xFBEBC8),
        foliage: SKColor(hex: 0x3E7461), accent: SKColor(hex: 0xE8702A),
        ambient: SKColor(hex: 0xFFFFFF, alpha: 0), night: false, ridgeTrees: false)

    static let coastNight = WorldTheme(
        skyTop: SKColor(hex: 0x060D24), skyBottom: SKColor(hex: 0x1B3558),
        orb: SKColor(hex: 0xF4F1DE), orbGlow: SKColor(hex: 0x86B0E0),
        hills: [SKColor(hex: 0x24456A), SKColor(hex: 0x1C3856), SKColor(hex: 0x152B43), SKColor(hex: 0x0E1E30)],
        mist: SKColor(hex: 0x9FC0E6, alpha: 0.2),
        earth: SKColor(hex: 0x6E6657), earthShade: SKColor(hex: 0x534D42),
        top: SKColor(hex: 0x8C8470), topLight: SKColor(hex: 0xA89F88),
        foliage: SKColor(hex: 0x1B3F3A), accent: SKColor(hex: 0xF5B041),
        ambient: SKColor(hex: 0x0C1638, alpha: 0.22), night: true, ridgeTrees: false)

    /// Above the clouds at the end of the day: violet sky, banks of cloud and warm brass.
    static let lanternDay = WorldTheme(
        skyTop: SKColor(hex: 0x5A4E9C), skyBottom: SKColor(hex: 0xFFC9A0),
        orb: SKColor(hex: 0xFFF1C8), orbGlow: SKColor(hex: 0xFF9E6A),
        hills: [SKColor(hex: 0xFBE3D6), SKColor(hex: 0xF2C8C2), SKColor(hex: 0xD9A6BC), SKColor(hex: 0xB286B0)],
        mist: SKColor(hex: 0xFFF0E6, alpha: 0.42),
        earth: SKColor(hex: 0xB58A3C), earthShade: SKColor(hex: 0x8E6A2A),
        top: SKColor(hex: 0xD9B45C), topLight: SKColor(hex: 0xF0D58A),
        foliage: SKColor(hex: 0x6A5A8C), accent: SKColor(hex: 0xF5B041),
        ambient: SKColor(hex: 0xFFFFFF, alpha: 0), night: false, ridgeTrees: false)

    static let lanternNight = WorldTheme(
        skyTop: SKColor(hex: 0x07061C), skyBottom: SKColor(hex: 0x33265C),
        orb: SKColor(hex: 0xF4F1DE), orbGlow: SKColor(hex: 0xC8A0F0),
        hills: [SKColor(hex: 0x3A3268), SKColor(hex: 0x2E2854), SKColor(hex: 0x231E42), SKColor(hex: 0x181430)],
        mist: SKColor(hex: 0xC0B0F0, alpha: 0.18),
        earth: SKColor(hex: 0x6A5424), earthShade: SKColor(hex: 0x4E3D1A),
        top: SKColor(hex: 0x8E7434), topLight: SKColor(hex: 0xB89848),
        foliage: SKColor(hex: 0x2E2850), accent: SKColor(hex: 0xF5B041),
        ambient: SKColor(hex: 0x140C34, alpha: 0.22), night: true, ridgeTrees: false)

    static let mistyRidgeNight = WorldTheme(
        skyTop: SKColor(hex: 0x0B1026), skyBottom: SKColor(hex: 0x2B3A5C),
        orb: SKColor(hex: 0xF4F1DE), orbGlow: SKColor(hex: 0x8FA8D8),
        hills: [SKColor(hex: 0x2A3A5A), SKColor(hex: 0x22314D), SKColor(hex: 0x1A2740), SKColor(hex: 0x131D31)],
        mist: SKColor(hex: 0x9FB4E0, alpha: 0.2),
        earth: SKColor(hex: 0x3A2C2E), earthShade: SKColor(hex: 0x2A1F22),
        top: SKColor(hex: 0x2F5F54), topLight: SKColor(hex: 0x4E8A74),
        foliage: SKColor(hex: 0x1B3F3A), accent: SKColor(hex: 0xF5B041),
        ambient: SKColor(hex: 0x10183A, alpha: 0.22), night: true)

    func surface(_ material: Material) -> (fill: SKColor, shade: SKColor, top: SKColor, topLight: SKColor) {
        let dim: CGFloat = night ? 0.45 : 0
        func n(_ hex: UInt32) -> SKColor { SKColor(hex: hex).mixed(with: SKColor(hex: 0x0B1026), dim) }
        switch material {
        case .grass: return (earth, earthShade, top, topLight)
        case .stone: return (n(0x8A8F93), n(0x6C7176), n(0xA9AEB1), n(0xC9CDCF))
        case .wood: return (n(0x9A6B43), n(0x7A5233), n(0xB98455), n(0xD3A374))
        case .cork: return (n(0xB98A5E), n(0x96693F), n(0xCFA47A), n(0xE2C09C))
        case .tile: return (n(0xE9E4D8), n(0xC9C1AE), n(0x3F74B5), n(0x7FA8DA))
        case .salt: return (n(0xF2F0EA), n(0xD8D5CC), n(0xFFFFFF), n(0xFFFFFF))
        case .glass: return (n(0xBFE3E6), n(0x9CCBD0), n(0xE4F6F7), n(0xFFFFFF))
        case .brass: return (n(0xB58A3C), n(0x8E6A2A), n(0xD9B45C), n(0xF0D58A))
        case .sand: return (n(0xE3C690), n(0xC9A96F), n(0xF0D9A8), n(0xFBEBC8))
        }
    }
}
