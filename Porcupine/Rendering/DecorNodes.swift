import SpriteKit

/// Grass, ferns, flowers and trees placed along the ground from a seed. They bend as Pico passes.
final class DecorNodes {
    let root = SKNode()
    private var tufts: [SKSpriteNode] = []
    private var xs: [CGFloat] = []
    private var bend: [CGFloat] = []
    private var bendVel: [CGFloat] = []
    private var active: Set<Int> = []

    private static func tuft(_ variant: Int, theme: WorldTheme) -> SKTexture {
        let name = "tuft-\(variant)-\(theme.night)"
        return Art.texture(name, size: CGSize(width: 44, height: 44)) { c in
            let dark = theme.foliage, mid = theme.top, light = theme.topLight
            c.setLineCap(.round)
            switch variant {
            case 0:
                // Blades of grass.
                for (i, x) in [-12.0, -6, 0, 6, 12].enumerated() {
                    let lean = CGFloat(x) * 0.5
                    let h: CGFloat = [14, 22, 26, 20, 13][i]
                    let blade = CGMutablePath()
                    blade.move(to: CGPoint(x: CGFloat(x) - 3, y: -20))
                    blade.addQuadCurve(to: CGPoint(x: CGFloat(x) + lean, y: -20 + h), control: CGPoint(x: CGFloat(x) - 2, y: -20 + h * 0.6))
                    blade.addQuadCurve(to: CGPoint(x: CGFloat(x) + 3, y: -20), control: CGPoint(x: CGFloat(x) + 3, y: -20 + h * 0.5))
                    blade.closeSubpath()
                    c.addPath(blade)
                    c.setFillColor((i % 2 == 0 ? mid : light).cgColor)
                    c.fillPath()
                }
            case 1:
                // A fern: curved stems with leaflets.
                for dir in [-1.0, 1.0] {
                    for (k, reach) in [18.0, 11.0].enumerated() {
                        let tip = CGPoint(x: CGFloat(dir * reach), y: k == 0 ? 6 : 16)
                        c.setStrokeColor(dark.cgColor)
                        c.setLineWidth(1.6)
                        c.move(to: CGPoint(x: 0, y: -20))
                        c.addQuadCurve(to: tip, control: CGPoint(x: CGFloat(dir * reach * 0.3), y: 8))
                        c.strokePath()
                        for j in 1...5 {
                            let t = CGFloat(j) / 6
                            let p = CGPoint(x: tip.x * t * t + CGFloat(dir * reach * 0.3) * 2 * t * (1 - t),
                                            y: -20 * (1 - t) * (1 - t) + 8 * 2 * t * (1 - t) + tip.y * t * t)
                            c.setFillColor((j % 2 == 0 ? mid : dark).cgColor)
                            c.fillEllipse(in: CGRect(x: p.x - 3.5, y: p.y - 2, width: 7, height: 4.5))
                        }
                    }
                }
            case 2:
                // A small flower.
                c.setStrokeColor(dark.cgColor)
                c.setLineWidth(1.8)
                c.move(to: CGPoint(x: 0, y: -20))
                c.addQuadCurve(to: CGPoint(x: 2, y: 2), control: CGPoint(x: -4, y: -8))
                c.strokePath()
                c.setFillColor(UIColor(hex: 0xFBF5EC).cgColor)
                for i in 0..<5 {
                    let a = CGFloat(i) / 5 * 2 * .pi
                    c.fillEllipse(in: CGRect(x: 2 + cos(a) * 4.5 - 3, y: 4 + sin(a) * 4.5 - 3, width: 6, height: 6))
                }
                c.setFillColor(UIColor(hex: 0xF5B041).cgColor)
                c.fillEllipse(in: CGRect(x: -0.5, y: 1.5, width: 5, height: 5))
            default:
                // A mushroom.
                c.setFillColor(UIColor(hex: 0xF3E2C4).cgColor)
                c.fill(CGRect(x: -3, y: -20, width: 6, height: 12))
                c.setFillColor(UIColor(hex: 0xC2541A).cgColor)
                c.move(to: CGPoint(x: -11, y: -9))
                c.addQuadCurve(to: CGPoint(x: 11, y: -9), control: CGPoint(x: 0, y: 12))
                c.closePath()
                c.fillPath()
                c.setFillColor(UIColor(hex: 0xFBF5EC).cgColor)
                c.fillEllipse(in: CGRect(x: -5, y: -6, width: 4, height: 4))
                c.fillEllipse(in: CGRect(x: 2, y: -3, width: 3.5, height: 3.5))
            }
        }
    }

    private static func tree(_ variant: Int, theme: WorldTheme) -> SKTexture {
        Art.texture("tree-\(variant)-\(theme.night)", size: CGSize(width: 150, height: 260)) { c in
            let trunk = theme.night ? UIColor(hex: 0x2A1F22) : UIColor(hex: 0x5A3E2E)
            c.setFillColor(trunk.cgColor)
            let t = CGMutablePath()
            t.move(to: CGPoint(x: -9, y: -130))
            t.addQuadCurve(to: CGPoint(x: -5, y: 20), control: CGPoint(x: -3, y: -60))
            t.addLine(to: CGPoint(x: 5, y: 20))
            t.addQuadCurve(to: CGPoint(x: 10, y: -130), control: CGPoint(x: 4, y: -60))
            t.closeSubpath()
            c.addPath(t)
            c.fillPath()
            let blobs: [(CGFloat, CGFloat, CGFloat)] = variant == 0
                ? [(-30, 30, 34), (26, 40, 38), (0, 74, 42), (-22, 96, 26), (30, 92, 24)]
                : [(0, 20, 30), (-18, 50, 28), (18, 56, 30), (0, 88, 30), (0, 112, 18)]
            for (i, b) in blobs.enumerated() {
                c.setFillColor((i % 2 == 0 ? theme.foliage : theme.hills.last ?? theme.foliage).cgColor)
                c.fillEllipse(in: CGRect(x: b.0 - b.2, y: b.1 - b.2, width: b.2 * 2, height: b.2 * 2))
            }
            c.setFillColor(theme.top.withAlphaComponent(0.55).cgColor)
            for b in blobs.prefix(3) {
                c.fillEllipse(in: CGRect(x: b.0 - b.2 * 0.5, y: b.1 + b.2 * 0.1, width: b.2 * 0.9, height: b.2 * 0.7))
            }
        }
    }

    init(level: LevelData, theme: WorldTheme) {
        var rng = SeededRandom(seed: UInt64(level.world) &* 977 &+ UInt64(level.chains.count))
        var placed: [(CGFloat, SKSpriteNode)] = []
        for chain in level.chains where chain.closed && chain.kind == .solid && chain.platform < 0 && chain.material == .grass {
            let pts = chain.points
            var nextTuft = rng.range(20, 60)
            var nextTree = rng.range(100, 400)
            var travelled = 0.0
            for i in 0..<(pts.count - 1) {
                let a = pts[i], b = pts[i + 1]
                let d = b - a
                let len = d.length
                // Only the faces Pico can stand on grow anything.
                guard len > 1, d.x > 0, d.x / len > 0.75 else { continue }
                var s = 0.0
                while s < len {
                    let step = min(len - s, max(1, min(nextTuft, nextTree) - travelled))
                    s += step
                    travelled += step
                    let p = a + d * (s / len)
                    if travelled >= nextTuft {
                        let variant = [0, 0, 0, 1, 1, 2, 3][rng.int(7)]
                        let n = SKSpriteNode(texture: DecorNodes.tuft(variant, theme: theme))
                        n.anchorPoint = CGPoint(x: 0.5, y: 0.06)
                        n.position = CGPoint(x: p.x, y: p.y - 2)
                        let scale = CGFloat(rng.range(0.75, 1.25))
                        n.setScale(scale)
                        n.zPosition = rng.unit() < 0.4 ? Layer.decorFront : Layer.decorBack
                        root.addChild(n)
                        placed.append((CGFloat(p.x), n))
                        nextTuft = travelled + rng.range(34, 120)
                    }
                    if travelled >= nextTree {
                        if abs(d.y / len) < 0.3 {
                            let n = SKSpriteNode(texture: DecorNodes.tree(rng.int(2), theme: theme))
                            n.anchorPoint = CGPoint(x: 0.5, y: 0)
                            n.position = CGPoint(x: p.x, y: p.y - 6)
                            n.setScale(CGFloat(rng.range(0.9, 1.5)))
                            n.zPosition = Layer.loopBack - 5
                            n.alpha = 0.92
                            root.addChild(n)
                        }
                        nextTree = travelled + rng.range(260, 720)
                    }
                }
            }
        }
        placed.sort { $0.0 < $1.0 }
        tufts = placed.map(\.1)
        xs = placed.map(\.0)
        bend = [CGFloat](repeating: 0, count: tufts.count)
        bendVel = [CGFloat](repeating: 0, count: tufts.count)
    }

    /// Bends what Pico brushes past and lets it spring back.
    func update(pico: CGPoint, speed: CGFloat, dt: CGFloat) {
        guard !tufts.isEmpty, dt > 0 else { return }
        var lo = 0, hi = xs.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if xs[mid] < pico.x - 26 { lo = mid + 1 } else { hi = mid }
        }
        var i = lo
        while i < xs.count && xs[i] <= pico.x + 26 {
            let n = tufts[i]
            if abs(n.position.y - pico.y) < 40 && abs(speed) > 30 {
                let push = max(-1, min(1, -speed / 260))
                bendVel[i] += push * 30 * dt
                active.insert(i)
            }
            i += 1
        }
        for i in active {
            bendVel[i] += (-bend[i] * 160 - bendVel[i] * 9) * dt
            bend[i] += bendVel[i] * dt
            bend[i] = max(-1.1, min(1.1, bend[i]))
            tufts[i].zRotation = bend[i]
            if abs(bend[i]) < 0.004 && abs(bendVel[i]) < 0.02 {
                bend[i] = 0
                bendVel[i] = 0
                tufts[i].zRotation = 0
                active.remove(i)
            }
        }
    }
}
