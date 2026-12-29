import Foundation

/// A 2D vector in world points. The y axis points up.
struct Vec2: Hashable, Codable {
    var x: Double
    var y: Double

    init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    static let zero = Vec2(0, 0)
    static let up = Vec2(0, 1)

    var length: Double { (x * x + y * y).squareRoot() }
    var lengthSquared: Double { x * x + y * y }

    var normalized: Vec2 {
        let l = length
        return l > 1e-12 ? Vec2(x / l, y / l) : .zero
    }

    /// The vector turned a quarter turn counter-clockwise.
    var left: Vec2 { Vec2(-y, x) }
    /// The vector turned a quarter turn clockwise.
    var right: Vec2 { Vec2(y, -x) }

    func dot(_ o: Vec2) -> Double { x * o.x + y * o.y }
    func cross(_ o: Vec2) -> Double { x * o.y - y * o.x }
    func distance(to o: Vec2) -> Double { (self - o).length }

    static func + (l: Vec2, r: Vec2) -> Vec2 { Vec2(l.x + r.x, l.y + r.y) }
    static func - (l: Vec2, r: Vec2) -> Vec2 { Vec2(l.x - r.x, l.y - r.y) }
    static func * (l: Vec2, r: Double) -> Vec2 { Vec2(l.x * r, l.y * r) }
    static func / (l: Vec2, r: Double) -> Vec2 { Vec2(l.x / r, l.y / r) }
    static prefix func - (v: Vec2) -> Vec2 { Vec2(-v.x, -v.y) }
    static func += (l: inout Vec2, r: Vec2) { l = l + r }
    static func -= (l: inout Vec2, r: Vec2) { l = l - r }

    static func lerp(_ a: Vec2, _ b: Vec2, _ t: Double) -> Vec2 {
        Vec2(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
    }
}

struct Rect: Hashable, Codable {
    var minX: Double
    var minY: Double
    var maxX: Double
    var maxY: Double

    var width: Double { maxX - minX }
    var height: Double { maxY - minY }
    var center: Vec2 { Vec2((minX + maxX) / 2, (minY + maxY) / 2) }

    func contains(_ p: Vec2) -> Bool {
        p.x >= minX && p.x <= maxX && p.y >= minY && p.y <= maxY
    }

    func expanded(by m: Double) -> Rect {
        Rect(minX: minX - m, minY: minY - m, maxX: maxX + m, maxY: maxY + m)
    }

    /// Closest distance from a point to the rectangle; zero inside.
    func distance(to p: Vec2) -> Double {
        let dx = max(minX - p.x, 0, p.x - maxX)
        let dy = max(minY - p.y, 0, p.y - maxY)
        return (dx * dx + dy * dy).squareRoot()
    }
}

/// Small deterministic generator (SplitMix64) so runs and daily trails repeat exactly.
struct SeededRandom: Codable, Hashable {
    var state: UInt64

    init(seed: UInt64) {
        state = seed &+ 0x9E37_79B9_7F4A_7C15
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Uniform value in 0..<1.
    mutating func unit() -> Double {
        Double(next() >> 11) / Double(1 << 53)
    }

    mutating func int(_ upper: Int) -> Int {
        upper <= 1 ? 0 : Int(next() % UInt64(upper))
    }

    mutating func range(_ lo: Double, _ hi: Double) -> Double {
        lo + (hi - lo) * unit()
    }
}

@inline(__always) func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
    v < lo ? lo : (v > hi ? hi : v)
}

@inline(__always) func approach(_ v: Double, _ target: Double, _ step: Double) -> Double {
    v < target ? min(v + step, target) : max(v - step, target)
}

@inline(__always) func sign(_ v: Double) -> Double {
    v > 0 ? 1 : (v < 0 ? -1 : 0)
}
