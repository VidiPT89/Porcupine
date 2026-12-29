import SpriteKit

/// The contraptions: wind-up machines of brass, teapots, umbrellas and clocks, all drawn in code.
enum EnemyArt {
    private static let brass = UIColor(hex: 0xB58A3C)
    private static let brassLight = UIColor(hex: 0xF0D58A)
    private static let brassDark = UIColor(hex: 0x7A5A22)
    private static let iron = UIColor(hex: 0x4A3F3A)
    private static let cream = UIColor(hex: 0xF3E2C4)
    private static let rust = UIColor(hex: 0xC2541A)

    private static func eye(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 3.6) {
        c.setFillColor(cream.cgColor)
        c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
        c.fillEllipse(in: CGRect(x: x - r * 0.25, y: y - r * 0.55, width: r * 1.1, height: r * 1.1))
    }

    private static func key(_ c: CGContext, at p: CGPoint) {
        c.setStrokeColor(rust.cgColor)
        c.setLineWidth(2.6)
        c.setLineCap(.round)
        c.move(to: p)
        c.addLine(to: CGPoint(x: p.x, y: p.y + 7))
        c.strokePath()
        c.strokeEllipse(in: CGRect(x: p.x - 7, y: p.y + 6, width: 6.5, height: 7))
        c.strokeEllipse(in: CGRect(x: p.x + 0.5, y: p.y + 6, width: 6.5, height: 7))
    }

    private static func wheel(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 4.5) {
        c.setFillColor(iron.cgColor)
        c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        c.setFillColor(brassLight.cgColor)
        c.fillEllipse(in: CGRect(x: x - 1.4, y: y - 1.4, width: 2.8, height: 2.8))
    }

    /// Every contraption is drawn facing right.
    static func texture(_ kind: EnemyKind) -> SKTexture {
        Art.texture("enemy-\(kind.rawValue)", size: CGSize(width: 56, height: 56)) { c in
            c.setLineJoin(.round)
            switch kind {
            case .windupMouse:
                c.setStrokeColor(brassDark.cgColor)
                c.setLineWidth(2)
                c.move(to: CGPoint(x: -15, y: -6))
                c.addQuadCurve(to: CGPoint(x: -24, y: 2), control: CGPoint(x: -24, y: -10))
                c.strokePath()
                c.setFillColor(brass.cgColor)
                c.fillEllipse(in: CGRect(x: -16, y: -12, width: 34, height: 22))
                c.setFillColor(brassLight.cgColor)
                c.fillEllipse(in: CGRect(x: -9, y: 0, width: 18, height: 7))
                c.setFillColor(brassDark.cgColor)
                c.fillEllipse(in: CGRect(x: 4, y: 5, width: 10, height: 10))
                c.setFillColor(rust.cgColor)
                c.fillEllipse(in: CGRect(x: 6.5, y: 7.5, width: 5, height: 5))
                c.setFillColor(iron.cgColor)
                c.fillEllipse(in: CGRect(x: 16, y: -5, width: 4.5, height: 4.5))
                eye(c, 11, 1)
                key(c, at: CGPoint(x: -6, y: 9))
                wheel(c, -8, -12)
                wheel(c, 9, -12)
            case .umbrella:
                c.setStrokeColor(iron.cgColor)
                c.setLineWidth(2.4)
                c.setLineCap(.round)
                c.move(to: CGPoint(x: 0, y: 4))
                c.addLine(to: CGPoint(x: 0, y: -15))
                c.addArc(center: CGPoint(x: 4, y: -15), radius: 4, startAngle: .pi, endAngle: 0, clockwise: false)
                c.strokePath()
                for (i, colour) in [rust, cream, rust, cream].enumerated() {
                    let a0 = CGFloat.pi * CGFloat(i) / 4, a1 = CGFloat.pi * CGFloat(i + 1) / 4
                    c.move(to: CGPoint(x: 0, y: 4))
                    c.addArc(center: CGPoint(x: 0, y: 4), radius: 21, startAngle: a0, endAngle: a1, clockwise: false)
                    c.closePath()
                    c.setFillColor(colour.cgColor)
                    c.fillPath()
                }
                c.setFillColor(brass.cgColor)
                c.fillEllipse(in: CGRect(x: -2.5, y: 23, width: 5, height: 5))
                eye(c, -6, -3, 3.2)
                eye(c, 6, -3, 3.2)
            case .spitterPot:
                c.setStrokeColor(brassDark.cgColor)
                c.setLineWidth(3.4)
                c.strokeEllipse(in: CGRect(x: -22, y: -8, width: 14, height: 16))
                c.setFillColor(brass.cgColor)
                c.fillEllipse(in: CGRect(x: -15, y: -16, width: 30, height: 28))
                let spout = CGMutablePath()
                spout.move(to: CGPoint(x: 10, y: -8))
                spout.addLine(to: CGPoint(x: 24, y: 8))
                spout.addLine(to: CGPoint(x: 19, y: 11))
                spout.addLine(to: CGPoint(x: 9, y: 0))
                spout.closeSubpath()
                c.addPath(spout)
                c.fillPath()
                c.setFillColor(brassLight.cgColor)
                c.fillEllipse(in: CGRect(x: -8, y: 2, width: 12, height: 6))
                c.setFillColor(brassDark.cgColor)
                c.fill(CGRect(x: -9, y: 10, width: 18, height: 4))
                c.fillEllipse(in: CGRect(x: -3, y: 13, width: 6, height: 6))
                eye(c, 3, -3)
                c.setFillColor(iron.cgColor)
                c.fill(CGRect(x: -10, y: -19, width: 20, height: 4))
            case .sawTop:
                let teeth = CGMutablePath()
                for i in 0..<24 {
                    let a = CGFloat(i) / 24 * 2 * .pi
                    let r: CGFloat = i % 2 == 0 ? 20 : 13
                    let p = CGPoint(x: cos(a) * r, y: sin(a) * r)
                    if i == 0 { teeth.move(to: p) } else { teeth.addLine(to: p) }
                }
                teeth.closeSubpath()
                c.addPath(teeth)
                c.setFillColor(UIColor(hex: 0xC9CDCF).cgColor)
                c.fillPath()
                c.setFillColor(brass.cgColor)
                c.fillEllipse(in: CGRect(x: -11, y: -11, width: 22, height: 22))
                c.setFillColor(rust.cgColor)
                c.fillEllipse(in: CGRect(x: -5, y: -5, width: 10, height: 10))
                c.setFillColor(brassLight.cgColor)
                c.fillEllipse(in: CGRect(x: -2, y: -2, width: 4, height: 4))
            case .hopClock:
                c.setFillColor(brassDark.cgColor)
                c.fillEllipse(in: CGRect(x: -15, y: 9, width: 11, height: 9))
                c.fillEllipse(in: CGRect(x: 4, y: 9, width: 11, height: 9))
                c.fill(CGRect(x: -11, y: -19, width: 5, height: 6))
                c.fill(CGRect(x: 6, y: -19, width: 5, height: 6))
                c.setFillColor(brass.cgColor)
                c.fillEllipse(in: CGRect(x: -16, y: -16, width: 32, height: 32))
                c.setFillColor(cream.cgColor)
                c.fillEllipse(in: CGRect(x: -12, y: -12, width: 24, height: 24))
                c.setStrokeColor(iron.cgColor)
                c.setLineWidth(2.2)
                c.setLineCap(.round)
                c.move(to: .zero)
                c.addLine(to: CGPoint(x: 0, y: 8))
                c.move(to: .zero)
                c.addLine(to: CGPoint(x: 6, y: -2))
                c.strokePath()
                eye(c, -5, -5, 2.4)
                eye(c, 5, -5, 2.4)
            case .shieldCan:
                c.setFillColor(iron.cgColor)
                c.fill(CGRect(x: -9, y: -19, width: 5, height: 6))
                c.fill(CGRect(x: 1, y: -19, width: 5, height: 6))
                c.setFillColor(UIColor(hex: 0x9AA4A8).cgColor)
                c.addPath(CGPath(roundedRect: CGRect(x: -14, y: -14, width: 24, height: 30), cornerWidth: 5, cornerHeight: 5, transform: nil))
                c.fillPath()
                c.setFillColor(UIColor(hex: 0xC9CDCF).cgColor)
                c.fill(CGRect(x: -14, y: 6, width: 24, height: 3))
                c.fill(CGRect(x: -14, y: -6, width: 24, height: 3))
                eye(c, -2, 0, 3)
                c.setFillColor(brass.cgColor)
                c.addPath(CGPath(roundedRect: CGRect(x: 8, y: -17, width: 9, height: 36), cornerWidth: 4, cornerHeight: 4, transform: nil))
                c.fillPath()
                c.setFillColor(brassLight.cgColor)
                c.fill(CGRect(x: 10, y: -12, width: 2.5, height: 26))
            case .spyLamp:
                c.setFillColor(iron.cgColor)
                c.fill(CGRect(x: -2.5, y: -20, width: 5, height: 18))
                c.fill(CGRect(x: -9, y: -21, width: 18, height: 4))
                c.setFillColor(brassDark.cgColor)
                let hood = CGMutablePath()
                hood.move(to: CGPoint(x: -13, y: 10))
                hood.addLine(to: CGPoint(x: 0, y: 21))
                hood.addLine(to: CGPoint(x: 13, y: 10))
                hood.closeSubpath()
                c.addPath(hood)
                c.fillPath()
                c.setFillColor(brass.cgColor)
                c.addPath(CGPath(roundedRect: CGRect(x: -11, y: -6, width: 22, height: 17), cornerWidth: 4, cornerHeight: 4, transform: nil))
                c.fillPath()
                c.setFillColor(cream.cgColor)
                c.fillEllipse(in: CGRect(x: -7, y: -3, width: 14, height: 11))
                c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
                c.fillEllipse(in: CGRect(x: 0, y: 0, width: 5.5, height: 5.5))
            case .trickSpring:
                c.setStrokeColor(UIColor(hex: 0x9AA4A8).cgColor)
                c.setLineWidth(3)
                c.setLineCap(.round)
                c.move(to: CGPoint(x: -10, y: -16))
                for i in 0..<6 {
                    c.addLine(to: CGPoint(x: i % 2 == 0 ? 10 : -10, y: -16 + CGFloat(i + 1) * 3.6))
                }
                c.strokePath()
                c.setFillColor(iron.cgColor)
                c.fill(CGRect(x: -13, y: -20, width: 26, height: 5))
                c.setFillColor(rust.cgColor)
                c.addPath(CGPath(roundedRect: CGRect(x: -15, y: 5, width: 30, height: 12), cornerWidth: 5, cornerHeight: 5, transform: nil))
                c.fillPath()
                eye(c, -6, 11, 2.8)
                eye(c, 6, 11, 2.8)
            }
        }
    }

    /// A warning sign shown before an attack: a shape, so it never depends on colour alone.
    static var alert: SKTexture {
        Art.texture("enemy-alert", size: CGSize(width: 22, height: 22)) { c in
            let tri = CGMutablePath()
            tri.move(to: CGPoint(x: 0, y: 10))
            tri.addLine(to: CGPoint(x: 10, y: -8))
            tri.addLine(to: CGPoint(x: -10, y: -8))
            tri.closeSubpath()
            c.addPath(tri)
            c.setFillColor(UIColor(hex: 0xF5B041).cgColor)
            c.fillPath()
            c.addPath(tri)
            c.setStrokeColor(UIColor(hex: 0x1A1210).cgColor)
            c.setLineWidth(1.6)
            c.strokePath()
            c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
            c.fill(CGRect(x: -1.3, y: -2, width: 2.6, height: 8))
            c.fillEllipse(in: CGRect(x: -1.5, y: -6.5, width: 3, height: 3))
        }
    }

    static var shot: SKTexture {
        Art.texture("enemy-shot", size: CGSize(width: 18, height: 18)) { c in
            c.setFillColor(UIColor(hex: 0xF3E2C4).cgColor)
            c.fillEllipse(in: CGRect(x: -7, y: -7, width: 14, height: 14))
            c.setFillColor(UIColor(white: 1, alpha: 0.9).cgColor)
            c.fillEllipse(in: CGRect(x: -4, y: 0, width: 5, height: 5))
            c.setStrokeColor(UIColor(hex: 0x7A5A22).cgColor)
            c.setLineWidth(1.5)
            c.strokeEllipse(in: CGRect(x: -7, y: -7, width: 14, height: 14))
        }
    }
}

/// Keeps one sprite per contraption and per projectile in step with the rules.
final class EnemyNodes {
    let root = SKNode()
    private var nodes: [SKSpriteNode] = []
    private var alerts: [SKSpriteNode] = []
    private var shots: [SKSpriteNode] = []

    init(world: GameWorld) {
        root.zPosition = Layer.enemies
        for e in world.enemies {
            let n = SKSpriteNode(texture: EnemyArt.texture(e.kind))
            n.position = e.pos.cg
            root.addChild(n)
            nodes.append(n)
            let a = SKSpriteNode(texture: EnemyArt.alert)
            a.isHidden = true
            a.zPosition = 1
            root.addChild(a)
            alerts.append(a)
        }
    }

    func update(world: GameWorld, clock: CGFloat) {
        for (i, e) in world.enemies.enumerated() where i < nodes.count {
            let n = nodes[i]
            if !e.alive {
                if !n.isHidden { n.isHidden = true; alerts[i].isHidden = true }
                continue
            }
            if abs(e.pos.x - world.player.pos.x) > 1000 { continue }
            n.isHidden = false
            n.position = e.pos.cg
            n.xScale = e.facing >= 0 ? 1 : -1
            var squash: CGFloat = 1
            switch e.kind {
            case .windupMouse, .shieldCan:
                n.position.y += abs(sin(clock * 14 + CGFloat(i))) * 1.5
            case .sawTop:
                n.zRotation = -clock * 14 * CGFloat(e.facing)
            case .hopClock:
                if e.phase == 1 { squash = 0.82 + 0.06 * sin(clock * 40) }
            case .trickSpring:
                if e.isTrampoline { squash = 0.55 } else if e.phase == 1 { squash = 0.7 + 0.05 * sin(clock * 40) }
            case .spitterPot:
                if e.phase == 1 { squash = 1 + 0.08 * sin(clock * 34) }
            case .umbrella:
                n.zRotation = sin(clock * 2 + CGFloat(i)) * 0.12
            case .spyLamp:
                n.alpha = e.phase == 0 ? 0.85 : 1
            }
            n.yScale = squash
            let warn = e.phase == 1 && !e.isTrampoline
            alerts[i].isHidden = !warn
            if warn {
                alerts[i].position = CGPoint(x: e.pos.x, y: e.pos.y + 34 + sin(clock * 12) * 2)
            }
        }
        while shots.count < world.shots.count {
            let s = SKSpriteNode(texture: EnemyArt.shot)
            root.addChild(s)
            shots.append(s)
        }
        for (i, s) in shots.enumerated() {
            if i < world.shots.count {
                s.isHidden = false
                s.position = world.shots[i].pos.cg
            } else if !s.isHidden {
                s.isHidden = true
            }
        }
    }
}
