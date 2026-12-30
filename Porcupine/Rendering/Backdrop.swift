import SpriteKit

/// Sky, sun or moon, and layers of hills that slide at different speeds. Lives on the camera,
/// so it is laid out in screen points.
final class Backdrop {
    let root = SKNode()
    private let sky = SKSpriteNode()
    private let orb = SKNode()
    private var layers: [(node: SKNode, factor: CGFloat, period: CGFloat, lift: CGFloat)] = []
    private var mists: [SKSpriteNode] = []
    private var stars = SKNode()
    private var size = CGSize.zero
    private var clock: CGFloat = 0
    /// With reduced motion the far layers barely move.
    var calm = false

    init(theme: WorldTheme, seed: UInt64) {
        root.zPosition = Layer.sky
        sky.texture = Art.gradient("sky-\(theme.night)-\(seed)", top: theme.skyTop, bottom: theme.skyBottom)
        sky.zPosition = 0
        root.addChild(sky)

        if theme.night {
            var rng = SeededRandom(seed: seed &+ 77)
            for _ in 0..<70 {
                let s = SKSpriteNode(texture: Art.dot)
                let d = CGFloat(rng.range(1.2, 3))
                s.size = CGSize(width: d, height: d)
                s.position = CGPoint(x: rng.range(-0.5, 0.5), y: rng.range(0.0, 0.5))
                s.alpha = CGFloat(rng.range(0.35, 0.95))
                s.color = SKColor(hex: 0xF4F1DE)
                s.colorBlendFactor = 1
                stars.addChild(s)
            }
            stars.zPosition = 1
            root.addChild(stars)
        }

        let glow = SKSpriteNode(texture: Art.softDot)
        glow.size = CGSize(width: 170, height: 170)
        glow.color = theme.orbGlow
        glow.colorBlendFactor = 1
        glow.alpha = theme.night ? 0.35 : 0.5
        glow.blendMode = .alpha
        orb.addChild(glow)
        let disc = SKShapeNode(circleOfRadius: theme.night ? 24 : 34)
        disc.fillColor = theme.orb
        disc.strokeColor = .clear
        orb.addChild(disc)
        if theme.night {
            // A bite out of the disc makes a crescent moon.
            let bite = SKShapeNode(circleOfRadius: 21)
            bite.fillColor = theme.skyTop.mixed(with: theme.skyBottom, 0.3)
            bite.strokeColor = .clear
            bite.position = CGPoint(x: 11, y: 6)
            orb.addChild(bite)
        }
        orb.zPosition = 2
        root.addChild(orb)

        var rng = SeededRandom(seed: seed)
        let factors: [CGFloat] = [0.04, 0.09, 0.17, 0.3]
        let heights: [CGFloat] = [150, 120, 95, 70]
        for (i, color) in theme.hills.enumerated() {
            let period: CGFloat = 900 + CGFloat(i) * 260
            let holder = SKNode()
            holder.zPosition = 3 + CGFloat(i) * 2
            let path = Backdrop.ridge(period: period, height: heights[min(i, 3)], roughness: 4 + i * 2, rng: &rng,
                                      trees: i >= 2 && theme.ridgeTrees)
            for copy in 0..<3 {
                let shape = SKShapeNode(path: path)
                shape.fillColor = color
                shape.strokeColor = .clear
                shape.position = CGPoint(x: CGFloat(copy - 1) * period, y: 0)
                holder.addChild(shape)
            }
            root.addChild(holder)
            layers.append((holder, factors[min(i, 3)], period, CGFloat(i) * -34))

            if i < theme.hills.count - 1 {
                let mist = SKSpriteNode(texture: Art.gradient("mist-\(theme.night)-\(seed)", top: theme.mist.withAlphaComponent(0),
                                                              bottom: theme.mist))
                mist.zPosition = 4 + CGFloat(i) * 2
                mist.alpha = 0.9
                root.addChild(mist)
                mists.append(mist)
            }
        }
    }

    /// A closed silhouette of rolling ridges that repeats every `period` points.
    private static func ridge(period: CGFloat, height: CGFloat, roughness: Int, rng: inout SeededRandom, trees: Bool) -> CGPath {
        let waves = (0..<3).map { _ in (CGFloat(rng.range(0, 6.28)), CGFloat(rng.range(0.5, 1))) }
        func h(_ x: CGFloat) -> CGFloat {
            var y: CGFloat = 0
            for (k, w) in waves.enumerated() {
                y += sin(x / period * 2 * .pi * CGFloat(k + 1) + w.0) * w.1 / CGFloat(k + 1)
            }
            return height * (0.62 + 0.3 * y)
        }
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: -900))
        let step: CGFloat = 18
        var x: CGFloat = 0
        while x <= period + 0.5 {
            p.addLine(to: CGPoint(x: x, y: h(x)))
            if trees && Int(x / step) % (9 - min(roughness, 6)) == 0 {
                // Little conifers along the ridge.
                let th = CGFloat(rng.range(14, 30))
                let base = h(x)
                p.addLine(to: CGPoint(x: x + 5, y: base + th))
                p.addLine(to: CGPoint(x: x + 10, y: h(x + 10)))
            }
            x += step
        }
        // End exactly where the next copy begins, or a sliver of sky shows between them.
        p.addLine(to: CGPoint(x: period, y: h(period)))
        p.addLine(to: CGPoint(x: period, y: -900))
        p.closeSubpath()
        return p
    }

    func layout(size: CGSize) {
        self.size = size
        sky.size = CGSize(width: size.width + 4, height: size.height + 4)
        orb.position = CGPoint(x: size.width * 0.26, y: size.height * 0.27)
        for s in stars.children {
            // Star positions were stored as fractions of the screen.
            if let unit = s.userData?["unit"] as? CGPoint {
                s.position = CGPoint(x: unit.x * size.width, y: unit.y * size.height)
            } else {
                let unit = s.position
                s.userData = ["unit": unit]
                s.position = CGPoint(x: unit.x * size.width, y: unit.y * size.height)
            }
        }
        for (i, m) in mists.enumerated() {
            m.size = CGSize(width: size.width + 4, height: 120)
            m.position = CGPoint(x: 0, y: -size.height * 0.5 + 96 + CGFloat(layers.count - i) * 30)
        }
    }

    /// Slides the layers for the current camera position and height above the level's floor.
    func update(cameraX: CGFloat, cameraY: CGFloat, dt: CGFloat) {
        clock += dt
        let damp: CGFloat = calm ? 0.25 : 1
        for layer in layers {
            let shift = (cameraX * layer.factor * damp).truncatingRemainder(dividingBy: layer.period)
            let y = -size.height * 0.5 + 40 + layer.lift + 150 - cameraY * layer.factor * 0.35 * damp
            layer.node.position = CGPoint(x: -shift - layer.period * 0.5, y: max(-size.height * 0.5 - 60, y))
        }
        for (i, s) in stars.children.enumerated() where i % 5 == 0 {
            s.alpha = 0.5 + 0.4 * sin(clock * 1.4 + CGFloat(i))
        }
    }
}
