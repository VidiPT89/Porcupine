import SpriteKit

/// What the drawing needs to know about Pico for one frame.
struct PicoPose {
    var grounded = true
    /// Speed along the facing direction on the ground, in pt/s.
    var groundSpeed: CGFloat = 0
    var velocity = CGVector.zero
    var curled = false
    var crouching = false
    var chargeLevel = 0
    var gripping = false
    var hooked = false
    /// Direction from Pico to the ring while swinging, in scene space.
    var ropeAngle: CGFloat = .pi / 2
    var braking = false
    var teetering = false
    var hurt = false
    var invulnerable = false
    var victorious = false
    var quills = 5
    var facing = 1
    /// Angle of the ground under Pico, 0 when level.
    var surfaceAngle: CGFloat = 0
    var asleep = false
    var cosmetics = PicoCosmetics()
}

/// Purely visual choices from the collection.
struct PicoCosmetics: Equatable {
    var scarf = SKColor(hex: 0xE8702A)
    var scarfDark = SKColor(hex: 0xC2541A)
    var tip = SKColor(hex: 0xF5B041)
    var trail = SKColor(hex: 0xF5B041)
    /// 0 straight, 1 curved, 2 forked, 3 short and thick, 4 long and thin, 5 feathered.
    var quillStyle = 0
}

/// Pico, drawn and animated entirely in code. The origin is the point where he touches the ground.
final class PicoNode: SKNode {
    private let flip = SKNode()
    private let upright = SKNode()
    private let ball = SKNode()
    private let ballSpin = SKNode()

    private let body = SKShapeNode()
    private let belly = SKShapeNode()
    private let head = SKNode()
    private let eyelid = SKShapeNode()
    private let mouth = SKShapeNode()
    private let scarfBand = SKShapeNode()
    private let arm = SKShapeNode()
    private var legs: [SKShapeNode] = []
    private var quillNodes: [SKNode] = []
    private var quillTips: [SKShapeNode] = []
    private var quillIsBig: [Bool] = []
    private var quillRest: [CGFloat] = []
    private var quillSway: [CGFloat] = []
    private var quillSwayVel: [CGFloat] = []
    private var ballTips: [SKShapeNode] = []
    private let ballScarf = SKShapeNode()
    private let glow = SKSpriteNode(texture: PicoNode.glowTexture)
    private var tails: [SKShapeNode] = []
    private var tailPoints: [[CGPoint]] = [[], []]
    private var tailPrev: [[CGPoint]] = [[], []]

    private var runPhase: CGFloat = 0
    private var squash: CGFloat = 0
    private var squashVel: CGFloat = 0
    private var lean: CGFloat = 0
    private var idleTime: CGFloat = 0
    private var blinkClock: CGFloat = 2
    private var clock: CGFloat = 0
    private var shownAngle: CGFloat = 0
    private var cosmetics = PicoCosmetics()
    private var lastVelocity = CGVector.zero
    private var flareShown: CGFloat = 0

    static let glowTexture: SKTexture = {
        let size = 64
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let image = renderer.image { ctx in
            let colors = [UIColor(white: 1, alpha: 1).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            let c = CGPoint(x: size / 2, y: size / 2)
            ctx.cgContext.drawRadialGradient(gradient, startCenter: c, startRadius: 0, endCenter: c,
                                             endRadius: CGFloat(size) / 2, options: [])
        }
        return SKTexture(image: image)
    }()

    override init() {
        super.init()
        build()
    }

    required init?(coder: NSCoder) { nil }

    // MARK: Construction

    private func shape(_ path: CGPath, _ fill: SKColor, z: CGFloat) -> SKShapeNode {
        let n = SKShapeNode(path: path)
        n.fillColor = fill
        n.strokeColor = .clear
        n.lineWidth = 0
        n.zPosition = z
        return n
    }

    private func quillPath(length: CGFloat, width: CGFloat, style: Int) -> CGPath {
        let p = CGMutablePath()
        switch style {
        case 1:
            p.move(to: CGPoint(x: 0, y: -width / 2))
            p.addQuadCurve(to: CGPoint(x: length, y: width), control: CGPoint(x: length * 0.6, y: -width))
            p.addQuadCurve(to: CGPoint(x: 0, y: width / 2), control: CGPoint(x: length * 0.5, y: width * 0.6))
        case 2:
            p.move(to: CGPoint(x: 0, y: -width / 2))
            p.addLine(to: CGPoint(x: length, y: -width * 0.7))
            p.addLine(to: CGPoint(x: length * 0.72, y: 0))
            p.addLine(to: CGPoint(x: length, y: width * 0.7))
            p.addLine(to: CGPoint(x: 0, y: width / 2))
        case 5:
            p.move(to: CGPoint(x: 0, y: -width / 2))
            p.addQuadCurve(to: CGPoint(x: length, y: 0), control: CGPoint(x: length * 0.55, y: -width * 1.5))
            p.addQuadCurve(to: CGPoint(x: 0, y: width / 2), control: CGPoint(x: length * 0.55, y: width * 1.5))
        default:
            p.move(to: CGPoint(x: 0, y: -width / 2))
            p.addLine(to: CGPoint(x: length, y: 0))
            p.addLine(to: CGPoint(x: 0, y: width / 2))
        }
        p.closeSubpath()
        return p
    }

    private func tipPath(length: CGFloat, width: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let from = length * 0.62
        let w = width * 0.38
        p.move(to: CGPoint(x: from, y: -w / 2))
        p.addLine(to: CGPoint(x: length, y: 0))
        p.addLine(to: CGPoint(x: from, y: w / 2))
        p.closeSubpath()
        return p
    }

    private func build() {
        addChild(glow)
        glow.blendMode = .add
        glow.zPosition = -3
        glow.alpha = 0

        for i in 0..<2 {
            let t = SKShapeNode()
            t.strokeColor = i == 0 ? cosmetics.scarf : cosmetics.scarfDark
            t.lineWidth = 4.5
            t.lineCap = .round
            t.lineJoin = .round
            t.fillColor = .clear
            t.zPosition = -1
            addChild(t)
            tails.append(t)
        }

        addChild(flip)
        flip.addChild(upright)
        flip.addChild(ball)
        buildUpright()
        buildBall()
        ball.isHidden = true
    }

    private func buildUpright() {
        // Far legs sit behind the body and are a little darker.
        for i in 0..<4 {
            let far = i < 2
            let leg = shape(CGPath(roundedRect: CGRect(x: -4.5, y: -2.5, width: 9, height: 5.5), cornerWidth: 2.6,
                                   cornerHeight: 2.6, transform: nil),
                            far ? PicoColors.furDark : PicoColors.fur, z: far ? -2 : 3)
            upright.addChild(leg)
            legs.append(leg)
        }

        rebuildQuills()

        body.path = CGPath(ellipseIn: CGRect(x: -15, y: 4.5, width: 30, height: 25), transform: nil)
        body.fillColor = PicoColors.fur
        body.strokeColor = .clear
        body.zPosition = 0
        upright.addChild(body)

        belly.path = CGPath(ellipseIn: CGRect(x: -5, y: 4.5, width: 19, height: 16), transform: nil)
        belly.fillColor = PicoColors.belly
        belly.strokeColor = .clear
        belly.zPosition = 1
        upright.addChild(belly)

        let bandPath = CGMutablePath()
        bandPath.move(to: CGPoint(x: 1, y: 21))
        bandPath.addQuadCurve(to: CGPoint(x: 13, y: 15), control: CGPoint(x: 8, y: 15.5))
        scarfBand.path = bandPath
        scarfBand.strokeColor = cosmetics.scarf
        scarfBand.lineWidth = 5.5
        scarfBand.lineCap = .round
        scarfBand.fillColor = .clear
        scarfBand.zPosition = 4
        upright.addChild(scarfBand)

        arm.path = CGPath(roundedRect: CGRect(x: -2, y: -8, width: 4.5, height: 9), cornerWidth: 2.2, cornerHeight: 2.2, transform: nil)
        arm.fillColor = PicoColors.furDark
        arm.strokeColor = .clear
        arm.position = CGPoint(x: 7, y: 16)
        arm.zPosition = 5
        upright.addChild(arm)

        head.position = CGPoint(x: 10, y: 25)
        head.zPosition = 6
        upright.addChild(head)
        head.addChild(shape(CGPath(ellipseIn: CGRect(x: -7.5, y: 5, width: 7, height: 7), transform: nil), PicoColors.furDark, z: 0))
        head.addChild(shape(CGPath(ellipseIn: CGRect(x: -9.5, y: -9, width: 19, height: 18.5), transform: nil), PicoColors.fur, z: 1))
        let snout = CGMutablePath()
        snout.move(to: CGPoint(x: 1, y: 4))
        snout.addQuadCurve(to: CGPoint(x: 15, y: -3), control: CGPoint(x: 11, y: 4))
        snout.addQuadCurve(to: CGPoint(x: 0, y: -8.5), control: CGPoint(x: 10, y: -9))
        snout.closeSubpath()
        head.addChild(shape(snout, PicoColors.belly, z: 2))
        head.addChild(shape(CGPath(ellipseIn: CGRect(x: 12.6, y: -4.6, width: 4.6, height: 4.2), transform: nil), PicoColors.nose, z: 3))
        head.addChild(shape(CGPath(ellipseIn: CGRect(x: 1.2, y: 0.4, width: 6.4, height: 7), transform: nil), .white, z: 3))
        head.addChild(shape(CGPath(ellipseIn: CGRect(x: 3.8, y: 1.8, width: 3.6, height: 4.2), transform: nil), PicoColors.nose, z: 4))
        head.addChild(shape(CGPath(ellipseIn: CGRect(x: 5.4, y: 4, width: 1.4, height: 1.4), transform: nil), .white, z: 5))

        eyelid.path = CGPath(ellipseIn: CGRect(x: 0.8, y: 0, width: 7.2, height: 7.8), transform: nil)
        eyelid.fillColor = PicoColors.fur
        eyelid.strokeColor = .clear
        eyelid.zPosition = 6
        eyelid.isHidden = true
        head.addChild(eyelid)

        mouth.path = CGPath(ellipseIn: CGRect(x: 6.5, y: -8.2, width: 5, height: 4.6), transform: nil)
        mouth.fillColor = SKColor(hex: 0x5A1F1A)
        mouth.strokeColor = .clear
        mouth.zPosition = 6
        mouth.isHidden = true
        head.addChild(mouth)
    }

    /// The fan on Pico's back: five long quills, which are also his health, between shorter ones.
    private func rebuildQuills() {
        for n in quillNodes { n.removeFromParent() }
        quillNodes.removeAll()
        quillTips.removeAll()
        quillIsBig.removeAll()
        quillRest.removeAll()
        let style = cosmetics.quillStyle
        let bigLength: CGFloat = style == 3 ? 19 : (style == 4 ? 29 : 24)
        let bigWidth: CGFloat = style == 3 ? 8 : (style == 4 ? 4.4 : 6)
        let count = 11
        for i in 0..<count {
            let big = i % 2 == 1
            let k = CGFloat(i) / CGFloat(count - 1)
            let angle = (62 + 150 * k) * .pi / 180
            let holder = SKNode()
            holder.position = CGPoint(x: cos(angle) * 10.5, y: 17 + sin(angle) * 9.5)
            holder.zRotation = angle
            holder.zPosition = -1
            let length = big ? bigLength : 13
            let width = big ? bigWidth : 4.4
            holder.addChild(shape(quillPath(length: length, width: width, style: style), PicoColors.quill, z: 0))
            let tip = shape(tipPath(length: length, width: width), cosmetics.tip, z: 1)
            holder.addChild(tip)
            upright.addChild(holder)
            quillNodes.append(holder)
            quillTips.append(tip)
            quillIsBig.append(big)
            quillRest.append(angle)
        }
        quillSway = [CGFloat](repeating: 0, count: count)
        quillSwayVel = [CGFloat](repeating: 0, count: count)
    }

    private func buildBall() {
        ball.position = CGPoint(x: 0, y: 16)
        ball.addChild(ballSpin)
        let spikes = 12
        for i in 0..<spikes {
            let a = CGFloat(i) / CGFloat(spikes) * 2 * .pi
            let holder = SKNode()
            holder.position = CGPoint(x: cos(a) * 11, y: sin(a) * 11)
            holder.zRotation = a + 0.35
            holder.addChild(shape(quillPath(length: 13, width: 7, style: 0), PicoColors.quill, z: 0))
            let tip = shape(tipPath(length: 13, width: 7), cosmetics.tip, z: 1)
            holder.addChild(tip)
            ballTips.append(tip)
            ballSpin.addChild(holder)
        }
        ballSpin.addChild(shape(CGPath(ellipseIn: CGRect(x: -14, y: -14, width: 28, height: 28), transform: nil), PicoColors.fur, z: 2))
        let crescent = CGMutablePath()
        crescent.addArc(center: .zero, radius: 10.5, startAngle: -0.9, endAngle: 0.9, clockwise: false)
        crescent.addQuadCurve(to: CGPoint(x: cos(-0.9) * 10.5, y: sin(-0.9) * 10.5), control: CGPoint(x: 3, y: 0))
        ballSpin.addChild(shape(crescent, PicoColors.belly, z: 3))
        let band = CGMutablePath()
        band.addArc(center: .zero, radius: 12.5, startAngle: 1.5, endAngle: 2.6, clockwise: false)
        ballScarf.path = band
        ballScarf.strokeColor = cosmetics.scarf
        ballScarf.lineWidth = 4.5
        ballScarf.lineCap = .round
        ballScarf.fillColor = .clear
        ballScarf.zPosition = 4
        ballSpin.addChild(ballScarf)
    }

    private func apply(_ c: PicoCosmetics) {
        guard c != cosmetics else { return }
        let restyle = c.quillStyle != cosmetics.quillStyle
        cosmetics = c
        scarfBand.strokeColor = c.scarf
        ballScarf.strokeColor = c.scarf
        tails[0].strokeColor = c.scarf
        tails[1].strokeColor = c.scarfDark
        if restyle { rebuildQuills() }
        for t in quillTips + ballTips { t.fillColor = c.tip }
    }

    // MARK: Animation

    /// Makes the body squash on landing and stretch on take-off.
    func impulse(_ amount: CGFloat) {
        squashVel += amount
    }

    func update(_ pose: PicoPose, dt: CGFloat) {
        apply(pose.cosmetics)
        clock += dt
        let speed = abs(pose.groundSpeed)
        let airSpeed = hypot(pose.velocity.dx, pose.velocity.dy)
        let anySpeed = pose.grounded ? speed : airSpeed

        flip.xScale = pose.facing >= 0 ? 1 : -1

        // Follow the slope under the feet, easing so corners do not snap.
        var target: CGFloat = pose.grounded && !pose.curled ? pose.surfaceAngle : 0
        if pose.hooked { target = pose.ropeAngle - .pi / 2 }
        var diff = target - shownAngle
        while diff > .pi { diff -= 2 * .pi }
        while diff < -.pi { diff += 2 * .pi }
        shownAngle += diff * min(1, dt * (pose.grounded ? 18 : 9))
        zRotation = shownAngle

        // Squash and stretch on a spring.
        squashVel += (-squash * 260 - squashVel * 18) * dt
        squash += squashVel * dt
        squash = max(-0.4, min(0.4, squash))

        ball.isHidden = !pose.curled
        upright.isHidden = pose.curled

        let glowAmount = max(0, min(1, (anySpeed - 220) / 380))
        let chargeGlow = CGFloat(pose.chargeLevel) / 3
        glow.alpha = max(glowAmount * 0.55, chargeGlow * 0.6)
        glow.color = cosmetics.tip
        glow.colorBlendFactor = 1
        glow.position = CGPoint(x: 0, y: 17)
        let glowSize = 70 + 60 * max(glowAmount, chargeGlow)
        glow.size = CGSize(width: glowSize, height: glowSize)

        if pose.curled {
            updateBall(pose, dt: dt, speed: anySpeed)
        } else {
            updateUpright(pose, dt: dt, speed: speed)
        }
        updateScarf(pose, dt: dt)

        // A slow pulse instead of a flicker while invulnerable.
        alpha = pose.invulnerable ? 0.6 + 0.4 * cos(clock * 2 * .pi * 2.5) : 1
        lastVelocity = pose.velocity
    }

    private func updateBall(_ pose: PicoPose, dt: CGFloat, speed: CGFloat) {
        let along = pose.grounded ? pose.groundSpeed : pose.velocity.dx
        // Rolls like a wheel: forward speed turns it clockwise when moving right.
        let spin = max(abs(along), 240 + CGFloat(pose.chargeLevel) * 260) / 14 * (pose.facing >= 0 ? 1 : -1)
        ballSpin.zRotation -= spin * dt * CGFloat(pose.facing >= 0 ? 1 : -1)
        let stretch = 1 + min(0.16, speed / 4000) + squash * 0.5
        ball.xScale = stretch
        ball.yScale = 2 - stretch
        let lit = 0.55 + 0.45 * max(0, min(1, (speed - 200) / 380))
        for t in ballTips { t.alpha = lit }
        idleTime = 0
    }

    private func updateUpright(_ pose: PicoPose, dt: CGFloat, speed: CGFloat) {
        let moving = pose.grounded && speed > 12
        idleTime = (moving || !pose.grounded || pose.crouching || pose.gripping || pose.hooked) ? 0 : idleTime + dt

        // Legs cycle with the distance covered, so feet do not slide.
        runPhase += speed * dt / 15
        let stride: CGFloat = min(9, 3 + speed / 45)
        let lift: CGFloat = min(6.5, 2 + speed / 70)
        let hips: [CGPoint] = [CGPoint(x: 8, y: 3.5), CGPoint(x: -8, y: 3.5), CGPoint(x: 6, y: 3), CGPoint(x: -9, y: 3)]
        let offsets: [CGFloat] = [.pi, 0, 0, .pi]
        for (i, leg) in legs.enumerated() {
            var p = hips[i]
            var rot: CGFloat = 0
            if pose.gripping {
                p = CGPoint(x: hips[i].x * 0.6 + 5, y: 5 + CGFloat(i % 2) * 5)
                rot = 0.9
            } else if pose.hooked {
                p = CGPoint(x: hips[i].x * 0.7 - 2, y: 1.5 - CGFloat(i % 2))
                rot = -0.5
            } else if !pose.grounded {
                let rising = pose.velocity.dy > 0
                p = CGPoint(x: hips[i].x * (rising ? 0.7 : 1.15), y: rising ? 5.5 : 1.5)
                rot = rising ? 0.5 : -0.35 * (i % 2 == 0 ? 1 : -1)
            } else if pose.crouching {
                p = CGPoint(x: hips[i].x * 1.1, y: 3)
            } else if moving {
                let phase = runPhase + offsets[i]
                p.x += cos(phase) * stride
                p.y += max(0, sin(phase)) * lift
                rot = -sin(phase) * 0.5
            } else if pose.teetering {
                p.x += sin(clock * 14 + CGFloat(i)) * 2
            }
            leg.position = p
            leg.zRotation = rot
        }

        // Lean into the run, back when braking.
        var wantLean: CGFloat = 0
        if pose.braking {
            wantLean = 0.3
        } else if moving {
            wantLean = -min(0.3, speed / 1500)
        } else if pose.teetering {
            wantLean = sin(clock * 9) * 0.22 - 0.12
        } else if !pose.grounded && !pose.hooked && !pose.gripping {
            wantLean = max(-0.35, min(0.35, -pose.velocity.dy / 2200))
        } else if pose.gripping {
            wantLean = 0.2
        }
        lean += (wantLean - lean) * min(1, dt * 12)
        upright.zRotation = lean

        var sy = 1 + squash
        var sx = 1 - squash * 0.6
        var bob: CGFloat = 0
        if pose.crouching {
            sy *= 0.74
            sx *= 1.12
        } else if moving {
            bob = abs(sin(runPhase)) * min(2.4, speed / 160)
        } else if pose.grounded {
            sy *= 1 + sin(clock * 2.2) * 0.018
        }
        if pose.victorious && pose.grounded {
            bob = abs(sin(clock * 7)) * 9
        }
        upright.xScale = sx
        upright.yScale = sy
        upright.position = CGPoint(x: pose.gripping ? -4 : 0, y: bob)

        // Arm swings against the legs, and reaches up in the air or in celebration.
        if pose.victorious || pose.hooked || (!pose.grounded && !pose.gripping) {
            arm.zRotation = pose.hooked ? 2.6 : (pose.victorious ? 2.5 + sin(clock * 14) * 0.3 : 2.0)
        } else if pose.teetering {
            arm.zRotation = 1.6 + sin(clock * 16) * 0.9
        } else if moving {
            arm.zRotation = sin(runPhase) * 0.9
        } else {
            arm.zRotation = 0
        }

        // Yawns when left alone, and blinks now and then.
        blinkClock -= dt
        if blinkClock < -0.12 { blinkClock = 2.2 + CGFloat((Int(clock * 7) % 5)) * 0.5 }
        let yawnCycle = idleTime > 5 ? (idleTime - 5).truncatingRemainder(dividingBy: 8) : -1
        let yawning = yawnCycle >= 0 && yawnCycle < 1.8
        let yawn = yawning ? sin(yawnCycle / 1.8 * .pi) : 0
        mouth.isHidden = !(yawning || pose.hurt || pose.victorious)
        mouth.setScale(pose.hurt || pose.victorious ? 0.9 : max(0.2, yawn * 1.25))
        eyelid.isHidden = !(pose.asleep || yawn > 0.35 || blinkClock < 0)
        head.zRotation = yawn * 0.4 + (pose.crouching ? -0.18 : 0) + (pose.hurt ? 0.3 : 0)
        head.position = CGPoint(x: 10, y: 25 + (moving ? bob * 0.25 : 0))

        // Quills sway on springs, flare while charging and stream back at speed.
        let accelX = (pose.velocity.dx - lastVelocity.dx) / max(dt, 0.001)
        let accelY = (pose.velocity.dy - lastVelocity.dy) / max(dt, 0.001)
        let kick = max(-40, min(40, (accelX * CGFloat(pose.facing) + accelY) / 300))
        let wantFlare = CGFloat(pose.chargeLevel) / 3
        flareShown += (wantFlare - flareShown) * min(1, dt * 16)
        let stream = min(1, speed / 520)
        let lit = 0.5 + 0.5 * max(0, min(1, (speed - 200) / 380))
        var bigIndex = 0
        for i in quillNodes.indices {
            let stiffness: CGFloat = 150 + CGFloat(i) * 9
            quillSwayVel[i] += (-quillSway[i] * stiffness - quillSwayVel[i] * 9) * dt + kick * dt * (0.8 + CGFloat(i % 3) * 0.3)
            quillSway[i] += quillSwayVel[i] * dt
            quillSway[i] = max(-0.5, min(0.5, quillSway[i]))
            let centred = quillRest[i] - 137 * .pi / 180
            let droop = yawn * 0.12 + (pose.asleep ? 0.25 : 0)
            var a = quillRest[i] + centred * (flareShown * 0.28 - stream * 0.16) + quillSway[i] + droop
            if flareShown > 0.05 { a += sin(clock * 55 + CGFloat(i) * 2) * 0.03 * flareShown }
            var scale: CGFloat = 1 + flareShown * 0.2
            if quillIsBig[i] {
                // A lost quill shows as a short stub without its amber tip.
                let present = bigIndex < pose.quills
                bigIndex += 1
                quillTips[i].isHidden = !present
                if !present { scale *= 0.4 }
            }
            quillNodes[i].zRotation = a
            quillNodes[i].xScale = scale
            quillTips[i].alpha = max(lit, flareShown)
        }
    }

    /// Two scarf tails simulated as short chains, so they trail and settle on their own.
    private func updateScarf(_ pose: PicoPose, dt: CGFloat) {
        let segments = 5
        let facing: CGFloat = pose.facing >= 0 ? 1 : -1
        let anchorLocal = pose.curled ? CGPoint(x: -6 * facing, y: 24) : CGPoint(x: 2 * facing, y: 21)
        // The chain lives in the parent's space so it reacts to real movement.
        guard let parent else { return }
        let anchor = convert(anchorLocal, to: parent)
        for t in 0..<2 {
            if tailPoints[t].count != segments {
                tailPoints[t] = (0..<segments).map { CGPoint(x: anchor.x - CGFloat($0) * 4 * facing, y: anchor.y - CGFloat($0)) }
                tailPrev[t] = tailPoints[t]
            }
            let rest: CGFloat = t == 0 ? 5.2 : 4.4
            tailPoints[t][0] = anchor
            for i in 1..<segments {
                let p = tailPoints[t][i]
                let v = CGPoint(x: (p.x - tailPrev[t][i].x) * 0.93, y: (p.y - tailPrev[t][i].y) * 0.93)
                tailPrev[t][i] = p
                let flutter = sin(clock * (9 + CGFloat(t) * 2) + CGFloat(i)) * 26
                tailPoints[t][i] = CGPoint(x: p.x + v.x - facing * 30 * dt * dt * 60,
                                           y: p.y + v.y + (-520 + flutter) * dt * dt)
            }
            for _ in 0..<3 {
                for i in 1..<segments {
                    let a = tailPoints[t][i - 1]
                    var b = tailPoints[t][i]
                    let dx = b.x - a.x, dy = b.y - a.y
                    let d = max(0.001, hypot(dx, dy))
                    let k = rest / d
                    b = CGPoint(x: a.x + dx * k, y: a.y + dy * k)
                    tailPoints[t][i] = b
                }
            }
            let path = CGMutablePath()
            path.move(to: convert(tailPoints[t][0], from: parent))
            for i in 1..<segments { path.addLine(to: convert(tailPoints[t][i], from: parent)) }
            tails[t].path = path
            tails[t].lineWidth = t == 0 ? 4.5 : 3.6
        }
    }

    /// Call after moving Pico a long way at once, so the scarf does not stretch across the screen.
    func resetTrail() {
        tailPoints = [[], []]
        tailPrev = [[], []]
        shownAngle = 0
        squash = 0
        squashVel = 0
    }
}
