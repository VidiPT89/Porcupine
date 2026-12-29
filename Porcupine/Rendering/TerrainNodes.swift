import SpriteKit

/// Z order of the scene, back to front.
enum Layer {
    static let sky: CGFloat = -1000
    static let hills: CGFloat = -900
    static let loopBack: CGFloat = -70
    static let shadow: CGFloat = -62
    static let terrain: CGFloat = -60
    static let terrainTop: CGFloat = -58
    static let decorBack: CGFloat = -50
    static let objects: CGFloat = -30
    static let enemies: CGFloat = -20
    static let pico: CGFloat = 0
    static let effects: CGFloat = 30
    static let decorFront: CGFloat = 60
    static let tint: CGFloat = 200
}

/// Builds the drawn version of a level's terrain: cut-paper shapes with a soft shadow behind each.
final class TerrainNodes {
    let root = SKNode()
    private(set) var platformNodes: [SKNode] = []

    init(level: LevelData, theme: WorldTheme) {
        platformNodes = level.platforms.map { _ in SKNode() }
        for n in platformNodes { root.addChild(n) }

        for chain in level.chains {
            let parent: SKNode = chain.platform >= 0 ? platformNodes[chain.platform] : root
            switch chain.kind {
            case .solid:
                addSolid(chain, theme: theme, to: parent)
            case .oneWay:
                addLedge(chain, theme: theme, to: parent)
            case .loopEntry, .loopExit:
                break
            }
        }
        for loop in level.loops { addLoop(loop, theme: theme) }
    }

    func updatePlatforms(_ offsets: [Vec2]) {
        for (i, n) in platformNodes.enumerated() where i < offsets.count {
            n.position = offsets[i].cg
        }
    }

    private static let sliceWidth = 2048.0
    private static let bandPoints = 48

    /// Cuts a polygon into vertical slices no wider than `sliceWidth`.
    private func slices(_ points: [Vec2]) -> [[Vec2]] {
        guard let x0 = points.map(\.x).min(), let x1 = points.map(\.x).max(), x1 - x0 > Self.sliceWidth * 1.5 else { return [points] }
        var out: [[Vec2]] = []
        var left = x0
        while left < x1 {
            let right = min(left + Self.sliceWidth, x1)
            let piece = clip(clip(points, atX: left, keepRight: true), atX: right, keepRight: false)
            if piece.count >= 3 { out.append(piece) }
            left = right
        }
        return out
    }

    /// Keeps the part of a polygon on one side of a vertical line.
    private func clip(_ points: [Vec2], atX x: Double, keepRight: Bool) -> [Vec2] {
        func inside(_ p: Vec2) -> Bool { keepRight ? p.x >= x : p.x <= x }
        var out: [Vec2] = []
        for i in points.indices {
            let a = points[i], b = points[(i + 1) % points.count]
            let ina = inside(a), inb = inside(b)
            if ina { out.append(a) }
            if ina != inb {
                let t = (x - a.x) / (b.x - a.x)
                out.append(Vec2(x, a.y + (b.y - a.y) * t))
            }
        }
        return out
    }

    private func polygon(_ points: [Vec2]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: points.map(\.cg))
        p.closeSubpath()
        return p
    }

    private func addSolid(_ chain: ChainData, theme: WorldTheme, to parent: SKNode) {
        let colors = theme.surface(chain.material)

        // Long ground is drawn in slices, so only the slices on screen cost anything.
        for piece in slices(chain.points) {
            let path = polygon(piece)
            let shadow = SKShapeNode(path: path)
            shadow.fillColor = SKColor(white: 0, alpha: theme.night ? 0.3 : 0.16)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: -5, y: -7)
            shadow.zPosition = Layer.shadow
            parent.addChild(shadow)

            let fill = SKShapeNode(path: path)
            fill.fillColor = colors.fill
            fill.strokeColor = .clear
            fill.lineWidth = 0
            fill.zPosition = Layer.terrain
            parent.addChild(fill)
        }

        // A band of surface colour along every face Pico can stand on.
        let pts = chain.points
        var run: [Vec2] = []
        func strip(_ pts: [Vec2], from top: Double, to bottom: Double) -> CGPath {
            // Offsets each point along the local surface normal.
            func normal(_ i: Int) -> Vec2 {
                let a = pts[max(0, i - 1)], b = pts[min(pts.count - 1, i + 1)]
                return (b - a).normalized.left
            }
            var upper: [CGPoint] = [], lower: [CGPoint] = []
            for i in pts.indices {
                let n = normal(i)
                upper.append((pts[i] + n * top).cg)
                lower.append((pts[i] + n * bottom).cg)
            }
            let p = CGMutablePath()
            p.addLines(between: upper + lower.reversed())
            p.closeSubpath()
            return p
        }
        func flush() {
            guard run.count >= 2 else { run.removeAll(); return }
            let band = SKShapeNode(path: strip(run, from: 1.5, to: -11))
            band.fillColor = colors.top
            band.strokeColor = .clear
            band.lineWidth = 0
            band.zPosition = Layer.terrainTop
            parent.addChild(band)
            let light = SKShapeNode(path: strip(run, from: 1.5, to: -2))
            light.fillColor = colors.topLight
            light.strokeColor = .clear
            light.lineWidth = 0
            light.zPosition = Layer.terrainTop + 1
            parent.addChild(light)
            run.removeAll()
        }
        for i in 0..<pts.count {
            let a = pts[i], b = pts[(i + 1) % pts.count]
            let e = b - a
            let n = e.normalized.left
            if n.y > 0.2 && e.length > 0.5 {
                if run.isEmpty { run.append(a) }
                run.append(b)
                // Long bands are cut too; the next one starts a segment back so no gap shows.
                if run.count >= Self.bandPoints {
                    flush()
                    run = [a, b]
                }
            } else {
                flush()
            }
        }
        flush()

        if chain.material == .cork || chain.material == .wood {
            addGrain(chain, color: colors.shade, to: parent)
        }
    }

    /// Flecks on cork and planks on wood, so grippable walls read at a glance.
    private func addGrain(_ chain: ChainData, color: SKColor, to parent: SKNode) {
        let xs = chain.points.map(\.x), ys = chain.points.map(\.y)
        guard let x0 = xs.min(), let x1 = xs.max(), let y0 = ys.min(), let y1 = ys.max() else { return }
        var rng = SeededRandom(seed: UInt64(abs(x0 * 13 + y0 * 7)) + 5)
        let p = CGMutablePath()
        if chain.material == .cork {
            let count = min(90, Int((x1 - x0) * (y1 - y0) / 260))
            for _ in 0..<count {
                let c = CGPoint(x: rng.range(x0 + 5, x1 - 5), y: rng.range(y0 + 5, y1 - 8))
                let r = CGFloat(rng.range(1.2, 3))
                p.addEllipse(in: CGRect(x: c.x - r, y: c.y - r * 0.7, width: r * 2, height: r * 1.4))
            }
            let dots = SKShapeNode(path: p)
            dots.fillColor = color
            dots.strokeColor = .clear
            dots.zPosition = Layer.terrain + 1
            parent.addChild(dots)
        } else {
            var y = y0 + 18
            while y < y1 - 6 {
                p.move(to: CGPoint(x: x0 + 3, y: y))
                p.addLine(to: CGPoint(x: x1 - 3, y: y))
                y += 22
            }
            let lines = SKShapeNode(path: p)
            lines.strokeColor = color
            lines.lineWidth = 1.5
            lines.zPosition = Layer.terrain + 1
            parent.addChild(lines)
        }
    }

    private func addLedge(_ chain: ChainData, theme: WorldTheme, to parent: SKNode) {
        guard let a = chain.points.first, let b = chain.points.last else { return }
        let colors = theme.surface(chain.material)
        let rect = CGRect(x: a.x - 3, y: a.y - 11, width: b.x - a.x + 6, height: 11)
        let shadow = SKShapeNode(rect: rect.offsetBy(dx: -4, dy: -6), cornerRadius: 4)
        shadow.fillColor = SKColor(white: 0, alpha: theme.night ? 0.3 : 0.16)
        shadow.strokeColor = .clear
        shadow.zPosition = Layer.shadow
        parent.addChild(shadow)
        let plank = SKShapeNode(rect: rect, cornerRadius: 4)
        plank.fillColor = colors.fill
        plank.strokeColor = colors.shade
        plank.lineWidth = 1.5
        plank.zPosition = Layer.terrain
        parent.addChild(plank)
        let top = SKShapeNode(rect: CGRect(x: rect.minX + 3, y: a.y - 4, width: rect.width - 6, height: 2.5), cornerRadius: 1.2)
        top.fillColor = colors.topLight
        top.strokeColor = .clear
        top.zPosition = Layer.terrain + 1
        parent.addChild(top)
    }

    private func addLoop(_ loop: LoopData, theme: WorldTheme) {
        let colors = theme.surface(.grass)
        let c = loop.center.cg
        let r = CGFloat(loop.radius)
        let band: CGFloat = 26
        let ringPath = CGPath(ellipseIn: CGRect(x: c.x - r - band / 2, y: c.y - r - band / 2,
                                                width: 2 * r + band, height: 2 * r + band), transform: nil)
        let shadow = SKShapeNode(path: ringPath)
        shadow.strokeColor = SKColor(white: 0, alpha: theme.night ? 0.3 : 0.16)
        shadow.lineWidth = band
        shadow.fillColor = .clear
        shadow.position = CGPoint(x: -5, y: -7)
        shadow.zPosition = Layer.loopBack - 1
        root.addChild(shadow)
        let ring = SKShapeNode(path: ringPath)
        ring.strokeColor = colors.fill
        ring.lineWidth = band
        ring.fillColor = .clear
        ring.zPosition = Layer.loopBack
        root.addChild(ring)
        let inner = SKShapeNode(path: CGPath(ellipseIn: CGRect(x: c.x - r - 3, y: c.y - r - 3, width: 2 * r + 6, height: 2 * r + 6), transform: nil))
        inner.strokeColor = colors.top
        inner.lineWidth = 7
        inner.fillColor = .clear
        inner.zPosition = Layer.loopBack + 1
        root.addChild(inner)
        let light = SKShapeNode(path: CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r), transform: nil))
        light.strokeColor = colors.topLight
        light.lineWidth = 2.5
        light.fillColor = .clear
        light.zPosition = Layer.loopBack + 2
        root.addChild(light)
    }
}
