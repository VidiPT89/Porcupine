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

    private static func crab() -> SKTexture {
        Art.texture("boss-crab", size: CGSize(width: 190, height: 130)) { c in
            let shell = UIColor(hex: 0xC2541A), light = UIColor(hex: 0xF0A070), dark = UIColor(hex: 0x7A3414)
            let brass = UIColor(hex: 0xB58A3C), cream = UIColor(hex: 0xF3E2C4), iron = UIColor(hex: 0x4A3F3A)
            // Jointed legs under the shell.
            c.setStrokeColor(dark.cgColor)
            c.setLineWidth(6)
            c.setLineCap(.round)
            for side in [-1.0, 1.0] {
                for k in 0..<3 {
                    let x = CGFloat(side) * (18 + CGFloat(k) * 14)
                    c.move(to: CGPoint(x: x, y: -18))
                    c.addLine(to: CGPoint(x: x + CGFloat(side) * 12, y: -32))
                    c.addLine(to: CGPoint(x: x + CGFloat(side) * 8, y: -48))
                }
            }
            c.strokePath()
            // Claws shaped like the sails of a windmill.
            for side in [-1.0, 1.0] {
                let hub = CGPoint(x: CGFloat(side) * 66, y: 10)
                c.setStrokeColor(dark.cgColor)
                c.setLineWidth(8)
                c.move(to: CGPoint(x: CGFloat(side) * 36, y: -4))
                c.addLine(to: hub)
                c.strokePath()
                for k in 0..<4 {
                    let a = CGFloat(k) * .pi / 2 + 0.5
                    let sail = CGMutablePath()
                    sail.move(to: hub)
                    sail.addLine(to: CGPoint(x: hub.x + cos(a) * 30, y: hub.y + sin(a) * 30))
                    sail.addLine(to: CGPoint(x: hub.x + cos(a + 0.6) * 26, y: hub.y + sin(a + 0.6) * 26))
                    sail.closeSubpath()
                    c.addPath(sail)
                    c.setFillColor((k % 2 == 0 ? cream : light).cgColor)
                    c.fillPath()
                }
                c.setFillColor(brass.cgColor)
                c.fillEllipse(in: CGRect(x: hub.x - 7, y: hub.y - 7, width: 14, height: 14))
            }
            c.setFillColor(shell.cgColor)
            c.fillEllipse(in: CGRect(x: -48, y: -30, width: 96, height: 62))
            c.setFillColor(light.cgColor)
            c.fillEllipse(in: CGRect(x: -30, y: 8, width: 36, height: 14))
            c.setFillColor(dark.cgColor)
            c.fill(CGRect(x: -44, y: -12, width: 88, height: 6))
            // Eyes on stalks.
            for x in [-16.0, 14.0] {
                c.setFillColor(iron.cgColor)
                c.fill(CGRect(x: x - 2.5, y: 26, width: 5, height: 16))
                c.setFillColor(cream.cgColor)
                c.fillEllipse(in: CGRect(x: x - 9, y: 36, width: 18, height: 18))
                c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
                c.fillEllipse(in: CGRect(x: x - 7, y: 40, width: 9, height: 9))
            }
        }
    }

    private static func reaper() -> SKTexture {
        Art.texture("boss-reaper", size: CGSize(width: 200, height: 140)) { c in
            let body = UIColor(hex: 0x4E7D5B), dark = UIColor(hex: 0x2F4E3A), brass = UIColor(hex: 0xB58A3C)
            let light = UIColor(hex: 0xF0D58A), iron = UIColor(hex: 0x4A3F3A), cream = UIColor(hex: 0xF3E2C4)
            // Chimney and cab.
            c.setFillColor(iron.cgColor)
            c.fill(CGRect(x: 24, y: 30, width: 14, height: 30))
            c.setFillColor(body.cgColor)
            c.addPath(CGPath(roundedRect: CGRect(x: -40, y: -30, width: 96, height: 66), cornerWidth: 10, cornerHeight: 10, transform: nil))
            c.fillPath()
            c.setFillColor(dark.cgColor)
            c.fill(CGRect(x: -40, y: -8, width: 96, height: 7))
            c.setFillColor(light.cgColor)
            for x in stride(from: -32, through: 48, by: 16) {
                c.fillEllipse(in: CGRect(x: CGFloat(x) - 2, y: -6.5, width: 4, height: 4))
            }
            // The big wheel behind and the small one in front.
            for (cx, r) in [(40.0, 26.0), (-22.0, 16.0)] {
                c.setFillColor(iron.cgColor)
                c.fillEllipse(in: CGRect(x: cx - r, y: -56, width: r * 2, height: r * 2))
                c.setFillColor(brass.cgColor)
                c.fillEllipse(in: CGRect(x: cx - r * 0.45, y: -56 + r * 0.55, width: r * 0.9, height: r * 0.9))
            }
            // The cutting reel out in front: a drum with curved blades.
            let hub = CGPoint(x: -70, y: -18)
            c.setStrokeColor(dark.cgColor)
            c.setLineWidth(7)
            c.move(to: CGPoint(x: -40, y: -4))
            c.addLine(to: hub)
            c.strokePath()
            c.setStrokeColor(light.cgColor)
            c.setLineWidth(5)
            c.setLineCap(.round)
            for k in 0..<6 {
                let a = CGFloat(k) * .pi / 3
                c.move(to: hub)
                c.addQuadCurve(to: CGPoint(x: hub.x + cos(a) * 30, y: hub.y + sin(a) * 30),
                               control: CGPoint(x: hub.x + cos(a + 0.9) * 20, y: hub.y + sin(a + 0.9) * 20))
            }
            c.strokePath()
            c.setFillColor(brass.cgColor)
            c.fillEllipse(in: CGRect(x: hub.x - 8, y: hub.y - 8, width: 16, height: 16))
            // Two lamps for eyes, under a heavy brow.
            for x in [-22.0, 6.0] {
                c.setFillColor(cream.cgColor)
                c.fillEllipse(in: CGRect(x: x - 9, y: 6, width: 18, height: 18))
                c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
                c.fillEllipse(in: CGRect(x: x - 7, y: 9, width: 9, height: 9))
            }
            c.setStrokeColor(iron.cgColor)
            c.setLineWidth(4)
            c.move(to: CGPoint(x: -34, y: 30))
            c.addLine(to: CGPoint(x: -12, y: 23))
            c.move(to: CGPoint(x: 18, y: 30))
            c.addLine(to: CGPoint(x: -4, y: 23))
            c.strokePath()
        }
    }

    private static func octopus() -> SKTexture {
        Art.texture("boss-octopus", size: CGSize(width: 200, height: 150)) { c in
            let brass = UIColor(hex: 0xB58A3C), light = UIColor(hex: 0xF0D58A), dark = UIColor(hex: 0x7A5A22)
            let cream = UIColor(hex: 0xF3E2C4), iron = UIColor(hex: 0x4A3F3A)
            // Arms first, so the head sits over where they join.
            c.setLineCap(.round)
            for k in 0..<6 {
                let side: CGFloat = k < 3 ? -1 : 1
                let reach = 34 + CGFloat(k % 3) * 22
                let arm = CGMutablePath()
                arm.move(to: CGPoint(x: side * 14, y: -14))
                arm.addCurve(to: CGPoint(x: side * (reach + 26), y: -46 + CGFloat(k % 3) * 6),
                             control1: CGPoint(x: side * reach, y: -8),
                             control2: CGPoint(x: side * reach, y: -62))
                c.addPath(arm)
                c.setStrokeColor((k % 2 == 0 ? brass : dark).cgColor)
                c.setLineWidth(11 - CGFloat(k % 3) * 2)
                c.strokePath()
            }
            // The head: a riveted diving helmet.
            c.setFillColor(brass.cgColor)
            c.fillEllipse(in: CGRect(x: -44, y: -26, width: 88, height: 92))
            c.setFillColor(light.cgColor)
            c.fillEllipse(in: CGRect(x: -26, y: 36, width: 30, height: 16))
            c.setFillColor(dark.cgColor)
            c.fill(CGRect(x: -42, y: -14, width: 84, height: 7))
            c.setFillColor(light.cgColor)
            for x in stride(from: -34, through: 34, by: 11) {
                c.fillEllipse(in: CGRect(x: CGFloat(x) - 2, y: -12.5, width: 4, height: 4))
            }
            // Two portholes for eyes.
            for x in [-18.0, 16.0] {
                c.setFillColor(iron.cgColor)
                c.fillEllipse(in: CGRect(x: x - 14, y: 2, width: 28, height: 28))
                c.setFillColor(cream.cgColor)
                c.fillEllipse(in: CGRect(x: x - 10, y: 6, width: 20, height: 20))
                c.setFillColor(UIColor(hex: 0x1A1210).cgColor)
                c.fillEllipse(in: CGRect(x: x - 8, y: 10, width: 10, height: 10))
            }
        }
    }

    private static func pega() -> SKTexture {
        Art.texture("boss-pega", size: CGSize(width: 190, height: 150)) { c in
            let brass = UIColor(hex: 0xB58A3C), light = UIColor(hex: 0xF0D58A), dark = UIColor(hex: 0x7A5A22)
            let black = UIColor(hex: 0x15151C), white = UIColor(hex: 0xF7F3EA), blue = UIColor(hex: 0x1F4E79)
            // A parasol of patched cloth keeps the machine in the air.
            for (i, colour) in [blue, white, blue].enumerated() {
                let wedge = CGMutablePath()
                let a0 = CGFloat.pi * (0.1 + 0.2666 * CGFloat(i)), a1 = a0 + CGFloat.pi * 0.2666
                wedge.move(to: CGPoint(x: 0, y: 30))
                wedge.addArc(center: CGPoint(x: 0, y: 30), radius: 52, startAngle: a0, endAngle: a1, clockwise: false)
                wedge.closeSubpath()
                c.addPath(wedge)
                c.setFillColor(colour.cgColor)
                c.fillPath()
            }
            c.setStrokeColor(dark.cgColor)
            c.setLineWidth(3)
            for x in [-34.0, 0.0, 34.0] {
                c.move(to: CGPoint(x: x, y: 40))
                c.addLine(to: CGPoint(x: x * 0.5, y: -6))
            }
            c.strokePath()
            // Dr. Pega himself, looking over the side: black head, white breast, a brass monocle.
            c.setFillColor(blue.cgColor)
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 10, y: 6))
            tail.addLine(to: CGPoint(x: 58, y: 26))
            tail.addLine(to: CGPoint(x: 52, y: 8))
            tail.closeSubpath()
            c.addPath(tail)
            c.fillPath()
            c.setFillColor(black.cgColor)
            c.fillEllipse(in: CGRect(x: -22, y: -6, width: 40, height: 34))
            c.fillEllipse(in: CGRect(x: -34, y: 10, width: 26, height: 26))
            c.setFillColor(white.cgColor)
            c.fillEllipse(in: CGRect(x: -14, y: -6, width: 24, height: 18))
            let beak = CGMutablePath()
            beak.move(to: CGPoint(x: -32, y: 26))
            beak.addLine(to: CGPoint(x: -52, y: 20))
            beak.addLine(to: CGPoint(x: -32, y: 16))
            beak.closeSubpath()
            c.addPath(beak)
            c.setFillColor(UIColor(hex: 0x3A3331).cgColor)
            c.fillPath()
            c.setFillColor(white.cgColor)
            c.fillEllipse(in: CGRect(x: -29, y: 21, width: 8, height: 8))
            c.setStrokeColor(light.cgColor)
            c.setLineWidth(2.5)
            c.strokeEllipse(in: CGRect(x: -31, y: 19, width: 12, height: 12))
            // The gondola: a brass tub with a propeller at the front and a row of stolen spoons.
            let tub = CGMutablePath()
            tub.move(to: CGPoint(x: -50, y: -4))
            tub.addLine(to: CGPoint(x: 50, y: -4))
            tub.addQuadCurve(to: CGPoint(x: -50, y: -4), control: CGPoint(x: 0, y: -84))
            c.addPath(tub)
            c.setFillColor(brass.cgColor)
            c.fillPath()
            c.setFillColor(dark.cgColor)
            c.fill(CGRect(x: -52, y: -10, width: 104, height: 8))
            c.setFillColor(light.cgColor)
            for x in stride(from: -40, through: 40, by: 16) {
                c.fillEllipse(in: CGRect(x: CGFloat(x) - 3, y: -24, width: 6, height: 9))
                c.fill(CGRect(x: CGFloat(x) - 1, y: -34, width: 2, height: 11))
            }
            c.setFillColor(dark.cgColor)
            c.fillEllipse(in: CGRect(x: -66, y: -22, width: 12, height: 12))
            c.setFillColor(light.cgColor)
            c.fillEllipse(in: CGRect(x: -64, y: -46, width: 8, height: 60))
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
        let art: [String: (SKTexture, CGSize)] = [
            "tram": (BossNode.tram(), CGSize(width: 180, height: 130)),
            "crab": (BossNode.crab(), CGSize(width: 190, height: 130)),
            "reaper": (BossNode.reaper(), CGSize(width: 200, height: 140)),
            "octopus": (BossNode.octopus(), CGSize(width: 200, height: 150)),
            "pega": (BossNode.pega(), CGSize(width: 190, height: 150)),
        ]
        if let (texture, size) = art[kind] {
            body.texture = texture
            body.size = size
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
