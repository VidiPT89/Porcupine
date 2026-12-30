import SpriteKit

/// Receives what happens in a run, for the HUD, sound and haptics.
protocol GameSceneDelegate: AnyObject {
    func gameScene(_ scene: GameScene, didEmit event: GameEvent)
    func gameSceneDidUpdate(_ scene: GameScene)
}

/// Draws a run and advances it at a fixed 120 steps per second, whatever the screen's refresh rate.
final class GameScene: SKScene {
    private(set) var world: GameWorld
    let input: InputController
    weak var feedback: GameSceneDelegate?

    /// 1 is full speed; the accessibility setting can slow the whole game down.
    var speedFactor = 1.0
    var running = true {
        didSet {
            // Taps made while stopped must not fire when the run resumes.
            if running { lastTime = nil; input.releaseAll() }
        }
    }
    var reducedMotion = false {
        didSet {
            cameraModel.reducedMotion = reducedMotion
            backdrop?.calm = reducedMotion
        }
    }
    var cosmetics = PicoCosmetics()
    /// Used by the home screen, where Pico naps on a hill until the player taps Play.
    var asleep = false
    /// Moves the view away from Pico, in world points, to leave room for menus.
    var cameraBias = CGPoint.zero
    private(set) var recording = InputRecording()
    /// The best run so far, replayed beside the player in Time Trial.
    var ghost: Ghost?
    /// Time at each checkpoint in this run; -1 where one was not touched.
    private(set) var splits: [Double] = []
    /// Called at a checkpoint with the gap to the ghost: negative when ahead.
    var onSplit: ((Double) -> Void)?
    /// Called when Pico comes up to something worth a word of advice.
    var onHint: ((Hint) -> Void)?
    private var lastHint: Hint?
    private var ghostWorld: GameWorld?
    private var ghostFrames: [InputFrame] = []
    private var ghostPrevious = Vec2.zero
    private var ghostNode: PicoNode?
    private var stormNode: SKNode?

    private var theme: WorldTheme
    private var cameraModel: CameraModel
    private let cam = SKCameraNode()
    private let worldNode = SKNode()
    private let pico = PicoNode()
    private let trail = TrailNode()
    private let particles = ParticleField()
    private let rope = SKShapeNode()
    private var terrainNodes: TerrainNodes?
    private var enemyNodes: EnemyNodes?
    private var decor: DecorNodes?
    private var bossNode: BossNode?
    private var steamVents: [CGRect] = []
    private var drafts: [CGRect] = []
    private var slowMotion = 0.0
    private var bossLean: CGFloat = 0
    private var sleepClock: CGFloat = 0.6
    private let faisca = SKSpriteNode(texture: Art.softDot)
    private let faiscaCore = SKSpriteNode(texture: Art.dot)
    private var faiscaPos = CGPoint.zero
    private var backdrop: Backdrop?
    private let nightTint = SKSpriteNode(color: .clear, size: .zero)
    private var objectRoot = SKNode()
    private var chestnutNodes: [SKSpriteNode] = []
    private var burrNodes: [SKSpriteNode] = []
    private var sparkNodes: [SKSpriteNode] = []
    private var powerNodes: [SKSpriteNode] = []
    private var checkpointNodes: [CheckpointNode] = []
    private var springNodes: [SKSpriteNode] = []

    private var previous: PlayerState
    private var accumulator = 0.0
    private var lastTime: TimeInterval?
    private var hitStop = 0.0
    private var shake: CGFloat = 0
    private var clock: CGFloat = 0
    private var fxRandom = SeededRandom(seed: 99)
    private var stepDust: CGFloat = 0
    private var lastBeat = 0
    private var beatChanged = false

    init(level: LevelData, options: RunOptions, night: Bool, input: InputController) {
        world = GameWorld(level: level, options: options)
        previous = world.player
        self.input = input
        theme = WorldTheme.make(world: level.world, night: night)
        cameraModel = CameraModel(center: world.player.pos)
        splits = Array(repeating: -1, count: level.checkpoints.count)
        super.init(size: CGSize(width: 800, height: 400))
        scaleMode = .resizeFill
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
    }

    required init?(coder: NSCoder) { nil }

    // MARK: Setup

    override func didMove(to view: SKView) {
        view.isMultipleTouchEnabled = true
        view.ignoresSiblingOrder = true
        if children.isEmpty {
            addChild(worldNode)
            addChild(cam)
            camera = cam
            worldNode.addChild(trail)
            pico.zPosition = Layer.pico
            worldNode.addChild(pico)
            worldNode.addChild(particles.root)
            rope.strokeColor = SKColor(hex: 0xF5B041)
            rope.lineWidth = 2
            rope.lineCap = .round
            rope.zPosition = Layer.pico - 1
            worldNode.addChild(rope)
            faisca.size = CGSize(width: 46, height: 46)
            faisca.color = SKColor(hex: 0xFFE9B0)
            faisca.colorBlendFactor = 1
            faisca.blendMode = .add
            faisca.zPosition = Layer.effects + 1
            faiscaCore.size = CGSize(width: 7, height: 7)
            faiscaCore.color = SKColor(hex: 0xFFF6D8)
            faiscaCore.colorBlendFactor = 1
            faisca.addChild(faiscaCore)
            faiscaPos = (world.player.pos + Vec2(-30, 40)).cg
            worldNode.addChild(faisca)
            nightTint.zPosition = Layer.tint
            nightTint.blendMode = .multiply
            cam.addChild(nightTint)
            buildVisuals()
            setUpModeVisuals()
        }
        layout()
        cameraModel.snap(to: world.player, bounds: world.level.bounds, aspect: aspect)
        render(alpha: 1, dt: 0)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        layout()
    }

    private var aspect: Double {
        size.height > 0 ? Double(size.width / size.height) : 2
    }

    private func layout() {
        guard size.width > 0 else { return }
        backdrop?.layout(size: size)
        nightTint.size = CGSize(width: size.width + 8, height: size.height + 8)
        input.viewSize = size
    }

    #if DEBUG
    /// Puts Pico just before the gate, to check the end of a level without playing through it.
    /// With `felled`, the showdown is already won and Pico only has to walk through the gate.
    func debugWarpToGoal(felled: Bool = false) {
        world.player.pos = world.level.goal + Vec2(-90, 40)
        if let b = world.boss, !felled { world.player.pos = b.home + Vec2(-440, 20) }
        if felled {
            world.boss?.health = 0
            world.boss?.defeated = true
        }
        world.player.grounded = false
        world.player.vel = Vec2(300, 0)
        previous = world.player
        cameraModel.snap(to: world.player, bounds: world.level.bounds, aspect: aspect)
    }

    /// Drops Pico at a point along the level, to look at one piece of it without playing up to it.
    func debugPlace(x: Double) {
        world.player.pos = Vec2(x, world.level.bounds.maxY - 340)
        if let floor = world.terrain.raycast(from: world.player.pos, dir: Vec2(0, -1), maxDistance: 4000, view: world.view,
                                             accept: { $0.n.y > 0.5 }) {
            world.player.pos = floor.point + Vec2(0, Tuning.bodyRadius + 2)
        }
        world.player.grounded = false
        world.player.vel = .zero
        previous = world.player
        cameraModel.snap(to: world.player, bounds: world.level.bounds, aspect: aspect)
    }
    #endif

    /// Replays the inputs of an interrupted run, so that it carries on from where it stopped.
    func fastForward(_ frames: [InputFrame]) {
        for frame in frames where !world.finished {
            world.step(frame)
            recording.append(frame)
            for e in world.events {
                if case .checkpoint(let i) = e, i >= 0, i < splits.count, splits[i] < 0 { splits[i] = world.time }
            }
        }
        previous = world.player
        feedback?.gameSceneDidUpdate(self)
    }

    /// A little start, used when Pico is woken on the home screen.
    func wake() {
        pico.impulse(5)
    }

    /// Switches between the day and night versions of the world without restarting the run.
    func setNight(_ night: Bool) {
        guard night != theme.night else { return }
        theme = WorldTheme.make(world: world.level.world, night: night)
        if scene?.view != nil { buildVisuals(); layout() }
    }

    private func buildVisuals() {
        terrainNodes?.root.removeFromParent()
        enemyNodes?.root.removeFromParent()
        bossNode?.removeFromParent()
        bossNode = nil
        decor?.root.removeFromParent()
        backdrop?.root.removeFromParent()
        objectRoot.removeFromParent()

        backgroundColor = theme.skyBottom
        let b = Backdrop(theme: theme, seed: UInt64(world.level.world) &* 31 &+ 7)
        b.calm = reducedMotion
        cam.addChild(b.root)
        backdrop = b

        let t = TerrainNodes(level: world.level, theme: theme)
        worldNode.addChild(t.root)
        terrainNodes = t
        let dn = DecorNodes(level: world.level, theme: theme)
        worldNode.addChild(dn.root)
        decor = dn
        let en = EnemyNodes(world: world)
        worldNode.addChild(en.root)
        enemyNodes = en
        if let b = world.boss {
            let node = BossNode(kind: b.kind)
            worldNode.addChild(node)
            node.update(b, clock: 0)
            bossNode = node
        }

        // Night lays a cool tint over the world; lights and Pico's amber tips still glow through it.
        nightTint.color = theme.night ? SKColor(hex: 0x8C9BD6) : .white
        nightTint.alpha = theme.night ? 1 : 0
        nightTint.isHidden = !theme.night

        buildObjects()
    }

    private func buildObjects() {
        objectRoot = SKNode()
        objectRoot.zPosition = Layer.objects
        worldNode.addChild(objectRoot)
        let d = world.level

        chestnutNodes = d.chestnuts.enumerated().map { i, p in
            let n = SKSpriteNode(texture: Art.chestnut)
            n.position = p.cg
            n.isHidden = world.chestnutTaken[i]
            objectRoot.addChild(n)
            return n
        }
        burrNodes = d.burrs.enumerated().map { i, p in
            let n = SKSpriteNode(texture: Art.burr)
            n.position = p.cg
            n.isHidden = world.burrTaken[i]
            objectRoot.addChild(n)
            return n
        }
        sparkNodes = d.sparks.enumerated().map { i, p in
            let n = SKSpriteNode(texture: Art.spark)
            n.position = p.cg
            n.isHidden = world.sparkTaken[i]
            let halo = SKSpriteNode(texture: Art.softDot)
            halo.size = CGSize(width: 90, height: 90)
            halo.color = SKColor(hex: 0xF5B041)
            halo.colorBlendFactor = 1
            halo.alpha = 0.5
            halo.blendMode = .add
            halo.zPosition = -1
            n.addChild(halo)
            objectRoot.addChild(n)
            return n
        }
        powerNodes = d.powerUps.enumerated().map { i, p in
            let n = SKSpriteNode(texture: Art.power(p.kind))
            n.position = p.position.cg
            n.isHidden = world.powerTaken[i]
            objectRoot.addChild(n)
            return n
        }
        for h in d.hooks {
            let n = SKSpriteNode(texture: Art.ring)
            n.position = CGPoint(x: h.x, y: h.y + 8)
            objectRoot.addChild(n)
        }
        springNodes = d.springs.map { s in
            let n = SKSpriteNode(texture: Art.springPad)
            n.position = s.position.cg
            n.zRotation = CGFloat(atan2(s.direction.y, s.direction.x)) - .pi / 2
            objectRoot.addChild(n)
            return n
        }
        for h in d.hazards where h.kind == .thorns {
            var x = h.rect.minX + 16
            while x < h.rect.maxX + 1 {
                let n = SKSpriteNode(texture: Art.thorns)
                n.position = CGPoint(x: x, y: h.rect.minY + 10)
                objectRoot.addChild(n)
                x += 32
            }
        }
        steamVents = []
        for h in d.hazards where h.kind == .steam {
            // A brass nozzle in the ground; the column of steam is drawn with particles.
            let nozzle = SKShapeNode(rect: CGRect(x: h.rect.minX - 4, y: h.rect.minY - 4, width: h.rect.width + 8, height: 12), cornerRadius: 4)
            nozzle.fillColor = SKColor(hex: 0x7A5A22)
            nozzle.strokeColor = SKColor(hex: 0xF0D58A)
            nozzle.lineWidth = 1.5
            objectRoot.addChild(nozzle)
            steamVents.append(CGRect(x: h.rect.minX, y: h.rect.minY, width: h.rect.width, height: h.rect.height))
        }
        drafts = []
        for z in d.zones {
            let r = CGRect(x: z.rect.minX, y: z.rect.minY, width: z.rect.maxX - z.rect.minX, height: z.rect.maxY - z.rect.minY)
            switch z.kind {
            case .updraft:
                // A faint column of warm light; the rising air itself is drawn with particles.
                let column = SKSpriteNode(texture: Art.gradient("draft-\(theme.night)", top: SKColor(hex: 0xFFE9B0, alpha: 0),
                                                                bottom: SKColor(hex: 0xFFE9B0, alpha: 0.34)))
                column.size = r.size
                column.position = CGPoint(x: r.midX, y: r.midY)
                column.zPosition = Layer.decorBack - Layer.objects
                objectRoot.addChild(column)
                let grate = SKShapeNode(rect: CGRect(x: r.minX - 6, y: r.minY - 5, width: r.width + 12, height: 9), cornerRadius: 3)
                grate.fillColor = SKColor(hex: 0x4A3F3A)
                grate.strokeColor = SKColor(hex: 0xF0D58A)
                grate.lineWidth = 1.5
                objectRoot.addChild(grate)
                drafts.append(r)
            case .bouncy:
                // A line stretched between two posts, sagging a little in the middle.
                let top = r.minY + 16
                let path = CGMutablePath()
                path.move(to: CGPoint(x: r.minX, y: top))
                path.addQuadCurve(to: CGPoint(x: r.maxX, y: top), control: CGPoint(x: r.midX, y: top - 9))
                let line = SKShapeNode(path: path)
                line.strokeColor = theme.accent
                line.lineWidth = 5
                line.lineCap = .round
                objectRoot.addChild(line)
                for x in [r.minX, r.maxX] {
                    let post = SKShapeNode(rect: CGRect(x: x - 4, y: r.minY, width: 8, height: 22), cornerRadius: 3)
                    post.fillColor = SKColor(hex: 0x7A5233)
                    post.strokeColor = .clear
                    objectRoot.addChild(post)
                }
            case .shallows:
                // Water in front of Pico's feet, so he is seen to wade.
                let water = SKSpriteNode(color: SKColor(hex: theme.night ? 0x2A5A78 : 0x7FC6D8), size: CGSize(width: r.width, height: 15))
                water.anchorPoint = CGPoint(x: 0, y: 0)
                water.position = CGPoint(x: r.minX, y: r.minY)
                water.alpha = 0.55
                water.zPosition = Layer.decorFront - Layer.objects
                objectRoot.addChild(water)
                let shine = SKSpriteNode(color: .white, size: CGSize(width: r.width, height: 2))
                shine.anchorPoint = CGPoint(x: 0, y: 0)
                shine.position = CGPoint(x: r.minX, y: r.minY + 13)
                shine.alpha = 0.6
                shine.zPosition = Layer.decorFront - Layer.objects
                objectRoot.addChild(shine)
            }
        }
        checkpointNodes = d.checkpoints.enumerated().map { i, p in
            let n = CheckpointNode(theme: theme)
            n.position = p.cg
            n.setLit(i <= world.checkpoint, animated: false)
            objectRoot.addChild(n)
            return n
        }
        let gate = GoalNode(theme: theme)
        gate.position = d.goal.cg
        objectRoot.addChild(gate)
    }

    // MARK: Loop

    override func update(_ currentTime: TimeInterval) {
        let frameDt = min(0.1, currentTime - (lastTime ?? currentTime))
        lastTime = currentTime
        input.poll()
        guard running else { return }
        // The last blow of a showdown plays in slow motion.
        var pace = speedFactor
        if slowMotion > 0 {
            slowMotion -= frameDt
            pace *= 0.3
        }
        accumulator += frameDt * pace
        var steps = 0
        while accumulator >= Tuning.dt && steps < 16 {
            accumulator -= Tuning.dt
            steps += 1
            if hitStop > 0 {
                hitStop -= Tuning.dt
                continue
            }
            previous = world.player
            // The sleeping Pico of the home screen ignores controllers and keyboards.
            let frame = asleep ? InputFrame.none : input.takeFrame()
            world.step(frame)
            recording.append(frame)
            if var g = ghostWorld, g.tick < ghostFrames.count, !g.finished {
                ghostPrevious = g.player.pos
                g.step(ghostFrames[g.tick])
                ghostWorld = g
            }
            for e in world.events { handle(e) }
        }
        if steps == 16 { accumulator = 0 }
        if steps > 0, world.tick % 30 < steps, onHint != nil {
            let hint = world.hintAhead()
            if let hint, hint != lastHint { onHint?(hint) }
            lastHint = hint
        }
        render(alpha: accumulator / Tuning.dt, dt: CGFloat(frameDt))
        feedback?.gameSceneDidUpdate(self)
    }

    private func setUpModeVisuals() {
        if let ghost, ghostNode == nil {
            ghostWorld = GameWorld(level: world.level, options: ghost.options)
            ghostFrames = ghost.recording.frames
            ghostPrevious = world.player.pos
            let node = PicoNode()
            node.alpha = 0.38
            node.zPosition = Layer.pico - 2
            worldNode.addChild(node)
            ghostNode = node
        }
        let tide = world.level.tide && !world.options.chaser
        if world.options.chaser || tide, stormNode == nil {
            let root = SKNode()
            root.zPosition = Layer.decorFront + 5
            // The storm of the Endless Run is dark cloud; the tide is a wall of sea with foam on its face.
            let wall = SKSpriteNode(color: SKColor(hex: tide ? 0x1F6F8B : 0x2A2733), size: CGSize(width: 2400, height: 3000))
            wall.anchorPoint = CGPoint(x: 1, y: 0.5)
            wall.alpha = 0.9
            root.addChild(wall)
            // A ragged, rolling edge of cloud.
            for i in 0..<34 {
                let puff = SKSpriteNode(texture: Art.softDot)
                let s = CGFloat(150 + (i * 37) % 110)
                puff.size = CGSize(width: s, height: s)
                puff.color = tide ? SKColor(hex: i % 3 == 0 ? 0xF4FBFC : 0x3E9DB8) : SKColor(hex: i % 3 == 0 ? 0x4A4658 : 0x2A2733)
                puff.colorBlendFactor = 1
                puff.position = CGPoint(x: CGFloat((i * 53) % 60) - 20, y: CGFloat(i - 17) * 62)
                puff.name = "puff"
                root.addChild(puff)
            }
            worldNode.addChild(root)
            stormNode = root
        }
    }

    private func renderGhost(alpha: Double, dt: CGFloat) {
        guard let g = ghostWorld, let node = ghostNode else { return }
        let p = g.player
        var pos = p.pos
        if ghostPrevious.distance(to: p.pos) < 60 { pos = Vec2.lerp(ghostPrevious, p.pos, alpha) }
        node.position = (pos - (p.grounded ? p.normal : .up) * Tuning.bodyRadius).cg
        var pose = PicoPose()
        pose.grounded = p.grounded
        pose.groundSpeed = CGFloat(p.gs) * CGFloat(p.facing)
        let v = p.grounded ? p.normal.right * p.gs : p.vel
        pose.velocity = CGVector(dx: v.x, dy: v.y)
        pose.curled = p.isCurled
        pose.crouching = p.crouching
        pose.gripping = p.isGripping
        pose.facing = p.facing
        pose.surfaceAngle = CGFloat(atan2(p.normal.right.y, p.normal.right.x))
        pose.cosmetics = cosmetics
        node.update(pose, dt: dt)
    }

    /// True once every `n` sixtieths of a second, whatever the frame rate of the display.
    private func every(_ n: Int) -> Bool { beatChanged && lastBeat % n == 0 }

    private func renderStorm(dt: CGFloat) {
        guard let storm = stormNode else { return }
        storm.position = CGPoint(x: world.chaserX, y: world.player.pos.y)
        for (i, puff) in storm.children.enumerated() where puff.name == "puff" {
            puff.position.x = CGFloat((i * 53) % 60) - 20 + sin(clock * 2.2 + CGFloat(i) * 1.7) * 26
        }
        if !reducedMotion && every(2) {
            // Leaves torn loose ahead of the front.
            particles.emit(at: CGPoint(x: world.chaserX + 30, y: world.player.pos.y + CGFloat(fxRandom.range(-260, 300))),
                           velocity: CGVector(dx: fxRandom.range(240, 520), dy: fxRandom.range(-60, 120)),
                           color: SKColor(hex: 0x6B6780), size: CGFloat(fxRandom.range(5, 11)), life: 0.5, alpha: 0.8,
                           texture: Art.dot)
        }
    }

    private func handle(_ event: GameEvent) {
        if case .checkpoint(let i) = event, i >= 0, i < splits.count, splits[i] < 0 {
            splits[i] = world.time
            if let ghost, i < ghost.splits.count, ghost.splits[i] > 0 { onSplit?(world.time - ghost.splits[i]) }
        }
        let p = world.player
        let feet = p.feet.cg
        let dust = theme.surface(.grass).topLight.mixed(with: .white, 0.4)
        switch event {
        case .jump, .airJump, .wallJump:
            pico.impulse(3.2)
            particles.dust(at: feet, direction: 0, amount: 5, color: dust, rng: &fxRandom)
        case .land(let impact):
            pico.impulse(-min(5.5, CGFloat(impact) / 150))
            if impact > 250 {
                particles.dust(at: feet, direction: 0, amount: min(10, Int(impact / 80)), color: dust, rng: &fxRandom)
            }
            if impact > 700 { shake = max(shake, 4) }
        case .dashRelease(let level):
            particles.burst(at: feet, color: cosmetics.tip, amount: 6 + level * 4, speed: 80...260, rng: &fxRandom)
            particles.dust(at: feet, direction: CGFloat(-p.facing), amount: 8, color: dust, rng: &fxRandom)
            shake = max(shake, CGFloat(level) * 1.5)
        case .dashCharge:
            particles.burst(at: feet, color: cosmetics.tip, amount: 5, speed: 40...120, rng: &fxRandom)
        case .bump:
            shake = max(shake, 3)
            particles.dust(at: p.pos.cg, direction: CGFloat(-p.facing), amount: 6, color: dust, rng: &fxRandom)
        case .burst(let at):
            particles.burst(at: at.cg, color: cosmetics.tip, amount: 26, speed: 160...420, rng: &fxRandom, gravity: 200)
            shake = max(shake, 5)
            hitStop = 0.04
        case .hurt:
            particles.burst(at: p.pos.cg, color: PicoColors.quill, amount: 8, speed: 120...300, rng: &fxRandom, additive: false)
            shake = max(shake, 6)
            hitStop = 0.05
        case .chestnut(let at, _):
            particles.burst(at: at.cg, color: SKColor(hex: 0xFFE3A1), amount: 4, speed: 40...120, rng: &fxRandom,
                            size: 2...4, life: 0.2...0.35, gravity: 0)
        case .burr(let at):
            particles.burst(at: at.cg, color: SKColor(hex: 0x86A948), amount: 14, speed: 120...320, rng: &fxRandom, additive: false)
            particles.burst(at: at.cg, color: SKColor(hex: 0xF5B041), amount: 10, speed: 80...240, rng: &fxRandom)
        case .spark(_, let at):
            particles.burst(at: at.cg, color: SKColor(hex: 0xFFE9B0), amount: 30, speed: 80...380, rng: &fxRandom,
                            life: 0.5...1.0, gravity: 60)
        case .checkpoint(let i):
            if i < checkpointNodes.count { checkpointNodes[i].setLit(true, animated: true) }
        case .respawn:
            pico.resetTrail()
            trail.reset()
            previous = world.player
            cameraModel.snap(to: world.player, bounds: world.level.bounds, aspect: aspect)
        case .spring(let at):
            pico.impulse(4)
            particles.burst(at: at.cg, color: SKColor(hex: 0xE8702A), amount: 8, speed: 80...220, rng: &fxRandom)
        case .enemyDefeated(_, let at):
            particles.burst(at: at.cg, color: SKColor(hex: 0xD9B45C), amount: 14, speed: 120...360, rng: &fxRandom,
                            size: 3...7, life: 0.5...0.9, additive: false)
            hitStop = 0.04
            shake = max(shake, 3)
        case .bossPhase:
            // The showdown changes pace: the machine shudders and lets off sparks.
            if let b = world.boss {
                particles.burst(at: b.pos.cg, color: SKColor(hex: 0xFFE9B0), amount: 34, speed: 200...560, rng: &fxRandom, life: 0.5...1.0)
            }
            shake = max(shake, 8)
        case .bossHit:
            if let b = world.boss {
                particles.burst(at: b.pos.cg, color: SKColor(hex: 0xF0D58A), amount: 22, speed: 160...460, rng: &fxRandom,
                                size: 3...8, life: 0.5...0.9, additive: false)
            }
            hitStop = 0.06
            shake = max(shake, 6)
        case .bossDefeated(let at):
            particles.burst(at: at.cg, color: SKColor(hex: 0xF0D58A), amount: 60, speed: 120...620, rng: &fxRandom,
                            size: 3...9, life: 0.7...1.5, gravity: 500, additive: false)
            particles.burst(at: at.cg, color: SKColor(hex: 0xFFE9B0), amount: 30, speed: 80...380, rng: &fxRandom, life: 0.6...1.2)
            slowMotion = reducedMotion ? 0 : 0.4
            shake = max(shake, 8)
        case .goal:
            particles.burst(at: world.level.goal.cg + CGPoint(x: 0, y: 120), color: SKColor(hex: 0xFFE9B0), amount: 40,
                            speed: 120...460, rng: &fxRandom, life: 0.6...1.3, gravity: 120)
        default:
            break
        }
        feedback?.gameScene(self, didEmit: event)
    }

    // MARK: Drawing

    private func render(alpha: Double, dt: CGFloat) {
        clock += dt
        let beat = Int(clock * 60)
        beatChanged = beat != lastBeat
        lastBeat = beat
        let p = world.player
        // Draw between the last two steps, unless Pico was moved a long way at once.
        var shown = p
        if previous.pos.distance(to: p.pos) < 60 {
            shown.pos = Vec2.lerp(previous.pos, p.pos, alpha)
        }

        // In the air the last ground normal may be stale (after a hit or a spring), so the feet point down.
        let feet = shown.pos - (p.grounded ? p.normal : .up) * Tuning.bodyRadius
        pico.position = feet.cg
        var pose = PicoPose()
        pose.grounded = p.grounded
        pose.groundSpeed = CGFloat(p.gs) * CGFloat(p.facing)
        let v = p.grounded ? p.normal.right * p.gs : p.vel
        pose.velocity = CGVector(dx: v.x, dy: v.y)
        // Winding up a dash, he spins on the spot as a ball.
        pose.curled = p.isCurled || (p.crouching && p.chargeLevel > 0)
        pose.crouching = p.crouching
        pose.chargeLevel = p.chargeLevel
        pose.gripping = p.isGripping
        pose.hooked = p.hooked
        pose.teetering = p.teetering
        pose.hurt = p.hurtLock > 0
        pose.invulnerable = p.invulnerable > 0 && !world.finished
        pose.victorious = world.finished && !world.caught && p.speed < 20
        pose.quills = p.quills
        pose.facing = p.facing
        pose.surfaceAngle = CGFloat(atan2(p.normal.right.y, p.normal.right.x))
        let braking = p.grounded && !p.isCurled && p.gs * Double(p.facing) < -40
        pose.braking = braking
        pose.cosmetics = cosmetics
        pose.asleep = asleep
        if asleep && !reducedMotion {
            // Little letters drift up while he naps.
            sleepClock += dt
            if sleepClock > 1.2 {
                sleepClock = 0
                let z = SKLabelNode(text: "z")
                z.fontName = "AvenirNext-Heavy"
                z.fontSize = 17
                z.fontColor = theme.night ? SKColor(hex: 0xF7EFE6) : SKColor(hex: 0x38231A)
                z.position = CGPoint(x: feet.x + 22, y: feet.y + 44)
                z.zPosition = Layer.effects
                worldNode.addChild(z)
                z.run(.sequence([.group([.moveBy(x: 26, y: 46, duration: 2.2), .scale(to: 1.7, duration: 2.2),
                                         .sequence([.wait(forDuration: 1.2), .fadeOut(withDuration: 1)])]),
                                 .removeFromParent()]))
            }
        }
        if p.hooked {
            let hp = world.level.hooks[p.hookIndex]
            pose.ropeAngle = CGFloat(atan2(hp.y - shown.pos.y, hp.x - shown.pos.x))
            let line = CGMutablePath()
            line.move(to: shown.pos.cg)
            line.addLine(to: hp.cg)
            rope.path = line
        } else if rope.path != nil {
            rope.path = nil
        }
        pico.update(pose, dt: dt)

        // Skid and running dust.
        if braking && abs(p.gs) > 120 {
            stepDust += dt
            if stepDust > 0.04 {
                stepDust = 0
                particles.dust(at: feet.cg, direction: CGFloat(sign(p.gs)), amount: 1,
                               color: theme.surface(.grass).topLight.mixed(with: .white, 0.4), rng: &fxRandom)
            }
        }
        if !reducedMotion && p.speed > 470 && every(3) {
            // Speed lines streak past at high speed.
            let dir = v.normalized
            let off = CGPoint(x: fxRandom.range(-220, 260), y: fxRandom.range(-120, 160))
            particles.emit(at: CGPoint(x: shown.pos.x + off.x, y: shown.pos.y + off.y),
                           velocity: CGVector(dx: -dir.x * 500, dy: -dir.y * 500),
                           color: .white, size: CGFloat(fxRandom.range(30, 70)), life: 0.22, alpha: 0.35,
                           texture: Art.streak, rotation: CGFloat(atan2(dir.y, dir.x)))
        }
        particles.update(dt: dt)

        let flowStrength = CGFloat(world.flowLevel - 1) / 3
        let speedStrength = max(0, min(1, CGFloat(p.speed - 300) / 320))
        trail.color = cosmetics.trail
        trail.update(head: shown.pos.cg, strength: reducedMotion ? 0 : max(flowStrength, speedStrength * 0.6))

        if world.flowLevel == 4 && !reducedMotion && every(4) {
            // Aurora: ribbons of wind in Pico's colours while the Flow is at its peak.
            let off = CGPoint(x: fxRandom.range(-260, 300), y: fxRandom.range(-140, 170))
            particles.emit(at: CGPoint(x: shown.pos.x + off.x, y: shown.pos.y + off.y),
                           velocity: CGVector(dx: -260, dy: 0), color: cosmetics.tip, size: CGFloat(fxRandom.range(50, 110)),
                           life: 0.5, alpha: 0.5, texture: Art.streak, additive: true)
        }
        if theme.night && !reducedMotion && every(24) {
            // Fireflies drift through the night version of every world.
            particles.emit(at: CGPoint(x: shown.pos.x + fxRandom.range(-380, 380), y: shown.pos.y + fxRandom.range(-120, 200)),
                           velocity: CGVector(dx: fxRandom.range(-14, 14), dy: fxRandom.range(4, 20)),
                           color: SKColor(hex: 0xE9F28A), size: 7, life: 2.2, alpha: 0.85, texture: Art.softDot, additive: true)
        }
        updateFaisca(near: shown.pos, dt: dt)
        enemyNodes?.update(world: world, clock: clock)
        renderGhost(alpha: alpha, dt: dt)
        renderStorm(dt: dt)
        if let b = world.boss { bossNode?.update(b, clock: clock) }
        if every(3) {
            for vent in steamVents where abs(vent.midX - shown.pos.x) < 700 {
                particles.emit(at: CGPoint(x: vent.midX + CGFloat(fxRandom.range(-6, 6)), y: vent.minY + 8),
                               velocity: CGVector(dx: fxRandom.range(-10, 10), dy: Double(vent.height) * 2.6),
                               color: .white, size: 16, life: 0.42, growth: 30, alpha: 0.7, texture: Art.softDot)
            }
        }
        if every(4) && !reducedMotion {
            for draft in drafts where abs(draft.midX - shown.pos.x) < 700 {
                particles.emit(at: CGPoint(x: draft.minX + CGFloat(fxRandom.range(0, Double(draft.width))), y: draft.minY + 6),
                               velocity: CGVector(dx: fxRandom.range(-8, 8), dy: Double(draft.height) * 1.1),
                               color: SKColor(hex: 0xFFE9B0), size: 6, life: 0.85, alpha: 0.6, texture: Art.softDot, additive: true)
            }
        }
        decor?.update(pico: feet.cg, speed: CGFloat(v.x), dt: dt)

        terrainNodes?.updatePlatforms(world.view.platformOffset)
        syncPickups(near: p.pos)
        let pulse = 1 + 0.08 * sin(clock * 4)
        for n in sparkNodes where !n.isHidden { n.setScale(pulse) }

        if dt > 0 {
            cameraModel.update(dt: Double(dt), player: shown, bounds: world.level.bounds, aspect: aspect)
        }
        // In a showdown the view leans towards the machine, so the on-screen buttons never cover it.
        let fighting = world.boss.map { $0.active && !$0.defeated } ?? false
        bossLean += ((fighting ? 150 : 0) - bossLean) * min(1, dt * 2)
        var camPos = cameraModel.center.cg
        camPos.x += cameraBias.x + bossLean
        camPos.y += cameraBias.y
        if shake > 0.05 && !reducedMotion {
            camPos.x += CGFloat(fxRandom.range(-1, 1)) * shake
            camPos.y += CGFloat(fxRandom.range(-1, 1)) * shake
            shake *= pow(0.002, dt)
        } else {
            shake = 0
        }
        cam.position = camPos
        let scale = CGFloat(Tuning.viewHeight * cameraModel.zoom) / max(1, size.height)
        cam.setScale(scale)
        backdrop?.update(cameraX: camPos.x, cameraY: camPos.y - CGFloat(world.level.start.y), dt: dt)
    }

    /// The firefly keeps Pico company and leans towards the nearest spark he has not found.
    private func updateFaisca(near p: Vec2, dt: CGFloat) {
        let px = CGFloat(p.x), py = CGFloat(p.y)
        var rest = CGPoint(x: px - CGFloat(world.player.facing) * 34, y: py + 44 + sin(clock * 2.2) * 6)
        var glow: CGFloat = 0.55
        var best = 520.0
        for (i, s) in world.level.sparks.enumerated() where !world.sparkTaken[i] {
            let d = s.distance(to: p)
            if d < best {
                best = d
                let dir = (s - p).normalized
                rest = CGPoint(x: px + CGFloat(dir.x) * 62, y: py + 20 + CGFloat(dir.y) * 62)
                glow = 0.75 + 0.25 * sin(clock * 9)
            }
        }
        let k = min(1, dt * 5)
        faiscaPos.x += (rest.x - faiscaPos.x) * k
        faiscaPos.y += (rest.y - faiscaPos.y) * k
        faisca.position = faiscaPos
        faisca.alpha = glow
    }

    /// Hides pickups the rules say are gone. Only looks near Pico, where changes can happen.
    private func syncPickups(near p: Vec2) {
        let reach = Tuning.magnetRadius + 40
        var i = world.runtime.firstChestnut(atOrAfter: p.x - reach)
        while i < world.runtime.chestnutXs.count && world.runtime.chestnutXs[i] <= p.x + reach {
            let idx = world.runtime.chestnutOrder[i]
            if world.chestnutTaken[idx] { chestnutNodes[idx].isHidden = true }
            i += 1
        }
        for (i, n) in burrNodes.enumerated() where world.burrTaken[i] { n.isHidden = true }
        for (i, n) in sparkNodes.enumerated() where world.sparkTaken[i] { n.isHidden = true }
        for (i, n) in powerNodes.enumerated() where world.powerTaken[i] { n.isHidden = true }
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let view else { return }
        for t in touches { input.touchBegan(ObjectIdentifier(t), at: t.location(in: view)) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let view else { return }
        for t in touches { input.touchMoved(ObjectIdentifier(t), to: t.location(in: view)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { input.touchEnded(ObjectIdentifier(t)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { input.touchEnded(ObjectIdentifier(t)) }
    }
}

private func + (l: CGPoint, r: CGPoint) -> CGPoint { CGPoint(x: l.x + r.x, y: l.y + r.y) }

/// A lantern post that lights up when Pico passes: the checkpoint.
final class CheckpointNode: SKNode {
    private let flame = SKShapeNode(circleOfRadius: 7)
    private let halo = SKSpriteNode(texture: Art.softDot)

    init(theme: WorldTheme) {
        super.init()
        let post = SKShapeNode(rect: CGRect(x: -2.5, y: 0, width: 5, height: 62), cornerRadius: 2)
        post.fillColor = SKColor(hex: 0x4A3024)
        post.strokeColor = .clear
        addChild(post)
        let cage = SKShapeNode(rect: CGRect(x: -11, y: 58, width: 22, height: 26), cornerRadius: 5)
        cage.fillColor = SKColor(hex: 0x2A2320)
        cage.strokeColor = SKColor(hex: 0xB58A3C)
        cage.lineWidth = 2.5
        addChild(cage)
        flame.position = CGPoint(x: 0, y: 70)
        flame.strokeColor = .clear
        flame.zPosition = 1
        addChild(flame)
        halo.position = flame.position
        halo.size = CGSize(width: 120, height: 120)
        halo.color = SKColor(hex: 0xF5B041)
        halo.colorBlendFactor = 1
        halo.blendMode = .add
        halo.zPosition = 2
        addChild(halo)
    }

    required init?(coder: NSCoder) { nil }

    func setLit(_ lit: Bool, animated: Bool) {
        flame.fillColor = lit ? SKColor(hex: 0xFFD98A) : SKColor(hex: 0x5A4A40)
        halo.alpha = lit ? 0.55 : 0
        if lit && animated {
            halo.setScale(0.3)
            halo.run(.scale(to: 1, duration: 0.35))
        }
    }
}

/// The gate at the end of a level: two posts holding one of the Lumes' lanterns.
final class GoalNode: SKNode {
    init(theme: WorldTheme) {
        super.init()
        for x in [-34.0, 34.0] {
            let post = SKShapeNode(rect: CGRect(x: x - 5, y: 0, width: 10, height: 150), cornerRadius: 4)
            post.fillColor = SKColor(hex: 0x6B4A36)
            post.strokeColor = SKColor(hex: 0x4A3024)
            post.lineWidth = 1.5
            addChild(post)
        }
        let beam = SKShapeNode(rect: CGRect(x: -44, y: 144, width: 88, height: 12), cornerRadius: 5)
        beam.fillColor = SKColor(hex: 0x8A5E40)
        beam.strokeColor = SKColor(hex: 0x4A3024)
        beam.lineWidth = 1.5
        addChild(beam)
        let lamp = SKShapeNode(circleOfRadius: 15)
        lamp.position = CGPoint(x: 0, y: 122)
        lamp.fillColor = SKColor(hex: 0xFFE9B0)
        lamp.strokeColor = SKColor(hex: 0xB58A3C)
        lamp.lineWidth = 3
        lamp.zPosition = 1
        addChild(lamp)
        let halo = SKSpriteNode(texture: Art.softDot)
        halo.position = lamp.position
        halo.size = CGSize(width: 190, height: 190)
        halo.color = SKColor(hex: 0xF5B041)
        halo.colorBlendFactor = 1
        halo.alpha = 0.6
        halo.blendMode = .add
        halo.zPosition = 2
        addChild(halo)
        halo.run(.repeatForever(.sequence([.scale(to: 1.12, duration: 1.1), .scale(to: 0.94, duration: 1.1)])))
    }

    required init?(coder: NSCoder) { nil }
}
