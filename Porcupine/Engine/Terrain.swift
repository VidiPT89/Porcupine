import Foundation

/// One straight piece of terrain. `n` points away from the solid side.
struct Segment {
    var a: Vec2
    var b: Vec2
    var n: Vec2
    var t: Vec2
    var length: Double
    var material: Material
    var kind: ChainKind
    var loop: Int
    var chain: Int
    var platform: Int

    init(a: Vec2, b: Vec2, material: Material, kind: ChainKind, loop: Int, chain: Int, platform: Int) {
        self.a = a
        self.b = b
        let e = b - a
        length = e.length
        t = e.normalized
        n = t.left
        self.material = material
        self.kind = kind
        self.loop = loop
        self.chain = chain
        self.platform = platform
    }

    /// Thin surfaces only stop bodies that arrive from the front.
    var isThin: Bool { kind != .solid }

    func closestPoint(to p: Vec2) -> Vec2 {
        let u = clamp((p - a).dot(t), 0, length)
        return a + t * u
    }
}

struct RayHit {
    var distance: Double
    var point: Vec2
    var segment: Int
    var normal: Vec2
}

/// Which optional surfaces are currently solid for the body being tested.
struct TerrainView {
    /// Per loop: 0 while the entry half is solid, 1 once the exit half is.
    var loopPhase: [UInt8]
    /// Current displacement of each moving platform.
    var platformOffset: [Vec2]
}

/// Immutable collision geometry of a level, indexed on a uniform grid.
final class Terrain {
    let segments: [Segment]
    let loops: [LoopData]
    let platformCount: Int
    /// Indices of the segments carried by each moving platform.
    let platformSegments: [[Int]]

    private let cell = 64.0
    private let originX: Double
    private let originY: Double
    private let cols: Int
    private let rows: Int
    private let cells: [[Int32]]

    init(chains: [ChainData], loops: [LoopData], platformCount: Int) {
        var segs: [Segment] = []
        for (ci, chain) in chains.enumerated() {
            let pts = chain.points
            guard pts.count >= 2 else { continue }
            let count = chain.closed ? pts.count : pts.count - 1
            for i in 0..<count {
                let a = pts[i]
                let b = pts[(i + 1) % pts.count]
                if a.distance(to: b) < 1e-6 { continue }
                segs.append(Segment(a: a, b: b, material: chain.material, kind: chain.kind,
                                    loop: chain.loop, chain: ci, platform: chain.platform))
            }
        }
        segments = segs
        self.loops = loops
        self.platformCount = platformCount

        var byPlatform = [[Int]](repeating: [], count: platformCount)
        var minX = Double.infinity, minY = Double.infinity
        var maxX = -Double.infinity, maxY = -Double.infinity
        for (i, s) in segs.enumerated() {
            if s.platform >= 0 {
                byPlatform[s.platform].append(i)
                continue
            }
            minX = min(minX, s.a.x, s.b.x); maxX = max(maxX, s.a.x, s.b.x)
            minY = min(minY, s.a.y, s.b.y); maxY = max(maxY, s.a.y, s.b.y)
        }
        platformSegments = byPlatform
        if minX > maxX { minX = 0; maxX = 1; minY = 0; maxY = 1 }
        originX = minX - cell
        originY = minY - cell
        cols = Int(((maxX - minX) / cell).rounded(.up)) + 3
        rows = Int(((maxY - minY) / cell).rounded(.up)) + 3
        var grid = [[Int32]](repeating: [], count: cols * rows)
        for (i, s) in segs.enumerated() where s.platform < 0 {
            let c0 = Int((min(s.a.x, s.b.x) - 1 - originX) / cell)
            let c1 = Int((max(s.a.x, s.b.x) + 1 - originX) / cell)
            let r0 = Int((min(s.a.y, s.b.y) - 1 - originY) / cell)
            let r1 = Int((max(s.a.y, s.b.y) + 1 - originY) / cell)
            for r in max(r0, 0)...min(r1, rows - 1) {
                for c in max(c0, 0)...min(c1, cols - 1) {
                    grid[r * cols + c].append(Int32(i))
                }
            }
        }
        cells = grid
    }

    @inline(__always)
    func isActive(_ s: Segment, _ view: TerrainView) -> Bool {
        switch s.kind {
        case .solid, .oneWay: return true
        case .loopEntry: return view.loopPhase[s.loop] == 0
        case .loopExit: return view.loopPhase[s.loop] == 1
        }
    }

    /// Calls `body` for every segment that may touch the box. Segments can repeat.
    @inline(__always)
    func forEachCandidate(minX: Double, minY: Double, maxX: Double, maxY: Double,
                          view: TerrainView, _ body: (Int, Segment, Vec2) -> Void) {
        let c0 = max(Int((minX - originX) / cell), 0)
        let c1 = min(Int((maxX - originX) / cell), cols - 1)
        let r0 = max(Int((minY - originY) / cell), 0)
        let r1 = min(Int((maxY - originY) / cell), rows - 1)
        if c0 <= c1 && r0 <= r1 {
            for r in r0...r1 {
                for c in c0...c1 {
                    for idx in cells[r * cols + c] {
                        let s = segments[Int(idx)]
                        if isActive(s, view) { body(Int(idx), s, .zero) }
                    }
                }
            }
        }
        for p in 0..<platformCount {
            let off = view.platformOffset[p]
            for idx in platformSegments[p] {
                let s = segments[idx]
                let lx = min(s.a.x, s.b.x) + off.x, hx = max(s.a.x, s.b.x) + off.x
                let ly = min(s.a.y, s.b.y) + off.y, hy = max(s.a.y, s.b.y) + off.y
                if hx < minX || lx > maxX || hy < minY || ly > maxY { continue }
                body(idx, s, off)
            }
        }
    }

    /// Nearest front-facing hit along a ray. `accept` filters by segment.
    func raycast(from origin: Vec2, dir: Vec2, maxDistance: Double, view: TerrainView,
                 accept: (Segment) -> Bool) -> RayHit? {
        let end = origin + dir * maxDistance
        var best: RayHit?
        var bestDist = maxDistance
        forEachCandidate(minX: min(origin.x, end.x) - 1, minY: min(origin.y, end.y) - 1,
                         maxX: max(origin.x, end.x) + 1, maxY: max(origin.y, end.y) + 1,
                         view: view) { idx, s, off in
            let e = s.b - s.a
            let denom = dir.cross(e)
            // Positive means the ray meets the front face.
            if denom <= 1e-9 { return }
            let ao = (s.a + off) - origin
            let dist = ao.cross(e) / denom
            if dist < 0 || dist > bestDist { return }
            let u = ao.cross(dir) / denom
            if u < -1e-6 || u > 1 + 1e-6 { return }
            if !accept(s) { return }
            bestDist = dist
            best = RayHit(distance: dist, point: origin + dir * dist, segment: idx, normal: s.n)
        }
        return best
    }
}
