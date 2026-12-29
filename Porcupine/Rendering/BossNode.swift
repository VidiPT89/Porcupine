import SpriteKit

/// Draws a showdown machine and shows what it is about to do.
final class BossNode: SKNode {
    private let body = SKSpriteNode()
    private let lid = SKSpriteNode()
    private let alert = SKSpriteNode(texture: EnemyArt.alert)
    private let dizzy = SKNode()
    private var gone = false

    private static func kettle() -> SKTexture {
        Art.texture("boss-kettle", size: CGSize(width: 150, height: 120)) { c in
            let brass = UIColor(hex: 0xB58A3C), light = UIColor(hex: 0xF0D58A), dark = UIColor(hex: 0x7A5A22)
            let iron = UIColor(hex: 0x4A3F3A), cream = UIColor(hex: 0xF3E2C4)
            // Handle behind, spout in front (drawn facing left, towards where Pico arrives).
            c.setStrokeColor(dark.cgColor)
            c.setLineWidth(9)
            c.strokeEllipse(in: CGRect(x: 26, y: -22, width: 40, height: 52))
            let spout = CGMutablePath()
            spout.move(to: CGPoint(x: -34, y: -24))
            spout.addLine(to: CGPoint(x: -70, y: 22))
            spout.addLine(to: CGPoint(x: -58, y: 30))
            spout.addLine(to: CGPoint(x: -28, y: 0))
            spout.closeSubpath()
            c.addPath(spout)
            c.setFillColor(brass.cgColor)
            c.fillPath()
            c.fillEllipse(in: CGRect(x: -46, y: -46, width: 92, height: 84))
            c.setFillColor(light.cgColor)
            c.fillEllipse(in: CGRect(x: -30, y: 4, width: 34, height: 16))
            // Riveted band and feet.
            c.setFillColor(dark.cgColor)
            c.fill(CGRect(x: -44, y: -18, width: 88, height: 7))
            c.setFillColor(light.cgColor)
            for x in stride(from: -36, through: 36, by: 12) {
                c.fillEllipse(in: CGRect(x: CGFloat(x) - 2, y: -16.5, width: 4, height: 4))
            }
            c.setFillColor(iron.cgColor)
            c.fill(CGRect(x: -34, y: -52, width: 16, height: 10))
            c.fill(CGRect(x: 18, y: -52, width: 16, height: 10))
            // A stern pair of eyes.
            for x in [-22.0, 4.0] {
                c.setFillColor(cream.cgColor)
                c.fillEllipse(in: CGRect(x: x - 8, y: -6, width: 16, height: 16))
                c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
                c.fillEllipse(in: CGRect(x: x - 6, y: -3, width: 8, height: 8))
            }
            c.setStrokeColor(iron.cgColor)
            c.setLineWidth(3.5)
            c.setLineCap(.round)
            c.move(to: CGPoint(x: -32, y: 16))
            c.addLine(to: CGPoint(x: -14, y: 10))
            c.move(to: CGPoint(x: 14, y: 16))
            c.addLine(to: CGPoint(x: -4, y: 10))
            c.strokePath()
        }
    }

    private static func tram() -> SKTexture {
        Art.texture("boss-tram", size: CGSize(width: 180, height: 130)) { c in
            let yellow = UIColor(hex: 0xF2C94C), dark = UIColor(hex: 0xC99A1E), cream = UIColor(hex: 0xF7F3EA)
            let iron = UIColor(hex: 0x3A3331), glass = UIColor(hex: 0x9CCBD0)
            // Pole to the wire, roof, body and skirt.
            c.setStrokeColor(iron.cgColor)
            c.setLineWidth(4)
            c.move(to: CGPoint(x: 10, y: 44))
            c.addLine(to: CGPoint(x: 40, y: 62))
            c.strokePath()
            c.setFillColor(cream.cgColor)
            c.addPath(CGPath(roundedRect: CGRect(x: -70, y: 36, width: 140, height: 12), cornerWidth: 6, cornerHeight: 6, transform: nil))
            c.fillPath()
            c.setFillColor(yellow.cgColor)
            c.addPath(CGPath(roundedRect: CGRect(x: -66, y: -34, width: 132, height: 74), cornerWidth: 12, cornerHeight: 12, transform: nil))
            c.fillPath()
            c.setFillColor(dark.cgColor)
            c.fill(CGRect(x: -66, y: -34, width: 132, height: 14))
            c.setFillColor(cream.cgColor)
            c.fill(CGRect(x: -66, y: -8, width: 132, height: 5))
            // Side windows, and the front one with a scowl (it faces left).
            c.setFillColor(glass.cgColor)
            for x in [-12.0, 18.0, 44.0] {
                c.addPath(CGPath(roundedRect: CGRect(x: x, y: 4, width: 20, height: 26), cornerWidth: 4, cornerHeight: 4, transform: nil))
            }
            c.fillPath()
            c.setFillColor(cream.cgColor)
            c.addPath(CGPath(roundedRect: CGRect(x: -60, y: 2, width: 40, height: 30), cornerWidth: 6, cornerHeight: 6, transform: nil))
            c.fillPath()
            c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
            c.fillEllipse(in: CGRect(x: -54, y: 8, width: 9, height: 9))
            c.fillEllipse(in: CGRect(x: -38, y: 8, width: 9, height: 9))
            c.setStrokeColor(iron.cgColor)
            c.setLineWidth(3.5)
            c.setLineCap(.round)
            c.move(to: CGPoint(x: -58, y: 26))
            c.addLine(to: CGPoint(x: -44, y: 20))
            c.move(to: CGPoint(x: -24, y: 26))
            c.addLine(to: CGPoint(x: -38, y: 20))
            c.strokePath()
            // Headlamp, bumper and wheels.
            c.setFillColor(UIColor(hex: 0xFFE9B0).cgColor)
            c.fillEllipse(in: CGRect(x: -62, y: -20, width: 12, height: 12))
            c.setFillColor(iron.cgColor)
            c.fill(CGRect(x: -76, y: -32, width: 14, height: 8))
            for x in [-40.0, 40.0] {
                c.fillEllipse(in: CGRect(x: x - 14, y: -52, width: 28, height: 28))
            }
            c.setFillColor(UIColor(hex: 0x8A8F93).cgColor)
            for x in [-40.0, 40.0] {
                c.fillEllipse(in: CGRect(x: x - 6, y: -44, width: 12, height: 12))
            }
        }
    }

    private static func kettleLid() -> SKTexture {
        Art.texture("boss-kettle-lid", size: CGSize(width: 70, height: 34)) { c in
            c.setFillColor(UIColor(hex: 0x7A5A22).cgColor)
            c.addPath(CGPath(roundedRect: CGRect(x: -30, y: -12, width: 60, height: 12), cornerWidth: 5, cornerHeight: 5, transform: nil))
            c.fillPath()
            c.setFillColor(UIColor(hex: 0xC2541A).cgColor)
            c.fillEllipse(in: CGRect(x: -8, y: -2, width: 16, height: 16))
            c.setFillColor(UIColor(hex: 0xF0D58A).cgColor)
            c.fillEllipse(in: CGRect(x: -3, y: 6, width: 5, height: 5))
        }
    }

    init(kind: String) {
        super.init()
        zPosition = Layer.enemies + 1
        body.texture = BossNode.kettle()
        body.size = CGSize(width: 150, height: 120)
        addChild(body)
        lid.texture = BossNode.kettleLid()
        lid.size = CGSize(width: 70, height: 34)
        lid.position = CGPoint(x: 0, y: 44)
        lid.zPosition = 1
        addChild(lid)
        if kind == "tram" {
            body.texture = BossNode.tram()
            body.size = CGSize(width: 180, height: 130)
            lid.isHidden = true
        }
        alert.setScale(2)
        alert.position = CGPoint(x: 0, y: 96)
        alert.isHidden = true
        addChild(alert)
        // Stars circle its head while it is tired: the moment to strike, shown by shape and motion.
        for i in 0..<3 {
            let star = SKSpriteNode(texture: Art.spark)
            star.size = CGSize(width: 18, height: 18)
            star.position = CGPoint(x: cos(CGFloat(i) * 2.1) * 34, y: sin(CGFloat(i) * 2.1) * 8)
            dizzy.addChild(star)
        }
        dizzy.position = CGPoint(x: 0, y: 78)
        dizzy.isHidden = true
        addChild(dizzy)
    }

    required init?(coder: NSCoder) { nil }

    func update(_ b: BossState, clock: CGFloat) {
        if b.defeated {
            if !gone {
                gone = true
                alert.isHidden = true
                dizzy.isHidden = true
                run(.sequence([.group([.rotate(byAngle: 1.4, duration: 0.7), .moveBy(x: 30, y: -60, duration: 0.7), .fadeOut(withDuration: 0.7)]),
                               .hide()]))
            }
            return
        }
        position = b.pos.cg
        alert.isHidden = b.phase != .warn
        dizzy.isHidden = b.phase != .tired
        dizzy.children.enumerated().forEach { i, n in
            let a = clock * 4 + CGFloat(i) * 2.1
            n.position = CGPoint(x: cos(a) * 34, y: sin(a) * 8)
        }
        var squash: CGFloat = 1
        var lidLift: CGFloat = 0
        var shakeX: CGFloat = 0
        switch b.phase {
        case .rest:
            squash = 1 + 0.02 * sin(clock * 3)
        case .warn:
            shakeX = sin(clock * 60) * 2.5
            lidLift = abs(sin(clock * 30)) * 6
        case .attack:
            squash = 1.08
            lidLift = 14
        case .tired:
            squash = 0.9 + 0.02 * sin(clock * 9)
            lidLift = 20
            lid.zRotation = 0.5
        case .stunned:
            shakeX = sin(clock * 80) * 4
            body.alpha = Int(clock * 16) % 2 == 0 ? 0.5 : 1
        }
        if b.phase != .tired { lid.zRotation = 0 }
        if b.phase != .stunned { body.alpha = 1 }
        body.yScale = squash
        body.xScale = 2 - squash
        body.position.x = shakeX
        lid.position = CGPoint(x: shakeX, y: 44 * squash + lidLift)
    }
}
