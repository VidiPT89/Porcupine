import Foundation

enum Curl: UInt8, Codable {
    case none, roll, jump
}

struct PlayerState: Hashable {
    /// Centre of the body circle.
    var pos: Vec2
    var vel = Vec2.zero
    /// Which way one-touch mode is running: it turns around in a showdown so the fight can go on.
    var autoDir = 1
    var grounded = false
    /// Speed along the surface while grounded; positive follows the surface to the right.
    var gs = 0.0
    var normal = Vec2.up
    var groundSegment = -1
    var facing = 1
    var curl = Curl.none
    /// True while rising from a button jump, which is when releasing the button cuts the jump.
    var jumping = false
    var coyote = 0.0
    var jumpBuffer = 0.0
    var quillBuffer = 0.0
    var controlLock = 0.0
    var crouching = false
    var charge = 0.0
    /// Time before the next press of jump can wind the dash again.
    var windWait = 0.0
    var gripTimer = 0.0
    var gripNormal = Vec2.zero
    /// Chain last gripped. It cannot be gripped again before landing or gripping another one.
    var gripChain = -1
    /// The quill button is holding the ring: letting go of it lets go of the ring.
    var hookHeld = false
    /// The ring Pico last let go of, which does not catch him again until he lands.
    var hookSkip = -1
    var hooked = false
    var hookIndex = -1
    var rope = 0.0
    var hookTime = 0.0
    var hookCooldown = 0.0
    var burstUsed = false
    var airJumpUsed = false
    var quills = Tuning.maxQuills
    var chestnutBank = 0
    var invulnerable = 0.0
    var hurtLock = 0.0
    var prevJump = false
    var prevQuill = false
    var downHeld = false
    var airTime = 0.0
    var teetering = false
    var magnet = 0.0
    var shell = false
    var wind = 0.0
    var ember = 0.0

    var isCurled: Bool { curl != .none }
    var isGripping: Bool { gripTimer > 0 }
    var feet: Vec2 { pos - normal * Tuning.bodyRadius }
    var speed: Double { grounded ? abs(gs) : vel.length }
    /// 0 when not charging, otherwise 1 to 3.
    var chargeLevel: Int { GameWorld.chargeLevel(charge) }
}

/// Accessibility and mode switches that change how a run is simulated.
struct RunOptions: Hashable, Codable {
    var autoRun = false
    var invincible = false
    /// Endless Run: a storm follows Pico, faster and faster, and the run ends when it catches him.
    var chaser = false
    /// Wider windows for jumping late off an edge and early before landing.
    var easyJumps = false
}

extension RunOptions {
    /// Options written by an earlier version may lack the newer ones.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        autoRun = try c.decodeIfPresent(Bool.self, forKey: .autoRun) ?? false
        invincible = try c.decodeIfPresent(Bool.self, forKey: .invincible) ?? false
        chaser = try c.decodeIfPresent(Bool.self, forKey: .chaser) ?? false
        easyJumps = try c.decodeIfPresent(Bool.self, forKey: .easyJumps) ?? false
    }
}

/// Level data plus everything derived from it that never changes during a run.
final class LevelRuntime {
    let data: LevelData
    let terrain: Terrain
    /// Chestnut indices sorted by x, for quick range scans.
    let chestnutOrder: [Int]
    let chestnutXs: [Double]

    init(_ data: LevelData) {
        self.data = data
        terrain = Terrain(chains: data.chains, loops: data.loops, platformCount: data.platforms.count)
        let order = data.chestnuts.indices.sorted { data.chestnuts[$0].x < data.chestnuts[$1].x }
        chestnutOrder = order
        chestnutXs = order.map { data.chestnuts[$0].x }
    }

    /// Index into `chestnutOrder` of the first chestnut at or right of `x`.
    func firstChestnut(atOrAfter x: Double) -> Int {
        var lo = 0, hi = chestnutXs.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if chestnutXs[mid] < x { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }
}

/// The whole state of a run. A value type, so it can be copied to rewind or search.
struct GameWorld {
    let runtime: LevelRuntime
    var options: RunOptions
    var tick = 0
    var player: PlayerState
    var view: TerrainView
    var platformDelta: [Vec2]

    var chestnutTaken: [Bool]
    var burrTaken: [Bool]
    var sparkTaken: [Bool]
    var powerTaken: [Bool]
    var enemies: [EnemyState] = []
    var shots: [Shot] = []
    var boss: BossState?

    var chestnuts = 0
    var score = 0
    var defeated = 0
    var hits = 0
    var chestnutStreak = 0
    var lastChestnutTick = -1000
    var flow = 0.0
    var bestFlowLevel = 1
    var lastFlowTick = 0
    var checkpoint = -1
    var finished = false
    var finishTick = 0
    /// Where the storm of the Endless Run has reached.
    var chaserX = -1500.0
    var caught = false
    var farthestX = 0.0
    var rng: SeededRandom

    var events: [GameEvent] = []

    var level: LevelData { runtime.data }
    var terrain: Terrain { runtime.terrain }
    var time: Double { Double(finished ? finishTick : tick) * Tuning.dt }
    var flowLevel: Int { min(4, Int(flow) + 1) }
    /// Progress inside the current flow level, 0..<1.
    var flowFraction: Double { flowLevel == 4 ? min(1, flow - 3) : flow - flow.rounded(.down) }

    init(runtime: LevelRuntime, options: RunOptions = RunOptions(), seed: UInt64 = 1) {
        self.runtime = runtime
        self.options = options
        let d = runtime.data
        player = PlayerState(pos: d.start + Vec2(0, Tuning.bodyRadius))
        view = TerrainView(loopPhase: [UInt8](repeating: 0, count: d.loops.count),
                           platformOffset: [Vec2](repeating: .zero, count: d.platforms.count))
        platformDelta = [Vec2](repeating: .zero, count: d.platforms.count)
        chestnutTaken = [Bool](repeating: false, count: d.chestnuts.count)
        burrTaken = [Bool](repeating: false, count: d.burrs.count)
        sparkTaken = [Bool](repeating: false, count: d.sparks.count)
        powerTaken = [Bool](repeating: false, count: d.powerUps.count)
        rng = SeededRandom(seed: seed)
        enemies = d.enemies.enumerated().map { EnemyState(index: $0.offset, data: $0.element) }
        boss = BossState.make(for: d)
        updatePlatforms()
        settleOnGround()
    }

    init(level: LevelData, options: RunOptions = RunOptions(), seed: UInt64 = 1) {
        self.init(runtime: LevelRuntime(level), options: options, seed: seed)
    }

    mutating func emit(_ e: GameEvent) { events.append(e) }

    static func chargeLevel(_ charge: Double) -> Int {
        var level = 0
        for t in Tuning.dashChargeTimes where charge >= t { level += 1 }
        return level
    }

    // MARK: Step

    mutating func step(_ input: InputFrame) {
        events.removeAll(keepingCapacity: true)
        tick += 1
        updatePlatforms()
        stepPlayer(input)
        stepEnemies()
        stepBoss()
        stepShots()
        interact()
        updateFlow()
        stepChaser()
    }

    mutating func updatePlatforms() {
        let t = Double(tick) * Tuning.dt
        for (i, p) in level.platforms.enumerated() {
            let k = 0.5 - 0.5 * cos(2 * Double.pi * (t / p.period + p.phase))
            let off = p.travel * k
            platformDelta[i] = off - view.platformOffset[i]
            view.platformOffset[i] = off
        }
    }

    /// Drops the player straight down onto whatever is below, used at the start and after a respawn.
    mutating func settleOnGround() {
        let r = Tuning.bodyRadius
        if let hit = terrain.raycast(from: player.pos + Vec2(0, 4), dir: Vec2(0, -1), maxDistance: 400, view: view,
                                     accept: { $0.n.y > 0.5 }) {
            player.pos = hit.point + hit.normal * r
            player.normal = hit.normal
            player.groundSegment = hit.segment
            player.grounded = true
            player.gs = 0
            player.vel = .zero
        }
    }

    // MARK: Endless Run

    static func chaserSpeed(at seconds: Double) -> Double {
        min(Tuning.chaserMaxSpeed, Tuning.chaserStartSpeed + Tuning.chaserAccel * seconds)
    }

    mutating func stepChaser() {
        farthestX = max(farthestX, player.pos.x)
        if level.tide && !options.chaser {
            stepTide()
            return
        }
        guard options.chaser, !finished else { return }
        // The storm gathers for a moment first, so there is time to read the screen and set off.
        let since = Double(tick) * Tuning.dt - Tuning.chaserHeadStart
        if since > 0 { chaserX += GameWorld.chaserSpeed(at: since) * Tuning.dt }
        // It never falls hopelessly behind, so slowing down always matters.
        chaserX = max(chaserX, player.pos.x - Tuning.chaserMaxLead)
        if player.pos.x <= chaserX {
            caught = true
            finished = true
            finishTick = tick
            emit(.caught)
        }
    }

    /// The wave of a tide level. It never ends the run: it washes Pico back to the last checkpoint.
    private mutating func stepTide() {
        guard !finished else { return }
        // The wave waits until Pico has set off, so nobody is caught reading the screen.
        if farthestX < level.start.x + 200 {
            chaserX = player.pos.x - Tuning.tideLead
            return
        }
        chaserX = max(chaserX + Tuning.tideSpeed * Tuning.dt, player.pos.x - Tuning.tideLead)
        if player.pos.x <= chaserX {
            hits += 1
            dropFlow()
            emit(.hurt)
            respawn()
        }
    }

    /// Distance covered, in metres (32 points to a metre).
    var distance: Double { max(0, farthestX - level.start.x) / Tuning.tile }

    // MARK: Flow

    mutating func addFlow(_ amount: Double) {
        let before = flowLevel
        flow = min(3.999, flow + amount)
        lastFlowTick = tick
        if flowLevel != before {
            bestFlowLevel = max(bestFlowLevel, flowLevel)
            emit(.flowLevel(flowLevel))
        }
    }

    mutating func dropFlow() {
        let before = flowLevel
        flow = max(0, flow.rounded(.down) - 1)
        if flowLevel != before { emit(.flowLevel(flowLevel)) }
    }

    mutating func updateFlow() {
        guard flow > 0, !finished else { return }
        let before = flowLevel
        let quiet = Double(tick - lastFlowTick) * Tuning.dt
        if player.speed < Tuning.flowIdleSpeed && !player.hooked && !player.isGripping {
            flow -= Tuning.flowIdleDecay * Tuning.dt
        } else if quiet > Tuning.flowQuietTime {
            flow -= Tuning.flowQuietDecay * Tuning.dt
        }
        if flow < 0 { flow = 0 }
        if flowLevel != before { emit(.flowLevel(flowLevel)) }
    }

    // MARK: Health

    /// Applies one point of damage coming from `source`. Returns false when it was ignored.
    @discardableResult
    mutating func hurt(from source: Vec2) -> Bool {
        if player.invulnerable > 0 || finished { return false }
        if options.invincible {
            player.invulnerable = 0.6
            return false
        }
        if player.shell {
            player.shell = false
            player.invulnerable = 1
            emit(.shellBroken)
            return false
        }
        hits += 1
        dropFlow()
        if player.quills == 0 {
            respawn()
            return true
        }
        player.quills -= 1
        let away = player.pos.x >= source.x ? 1.0 : -1.0
        player.vel = Vec2(away * Tuning.hurtKnockback.x, Tuning.hurtKnockback.y)
        player.pos += player.normal * 1.5
        player.grounded = false
        player.curl = .none
        player.jumping = false
        player.hooked = false
        player.gripTimer = 0
        player.crouching = false
        player.charge = 0
        player.coyote = 0
        player.hurtLock = Tuning.hurtLockTime
        player.invulnerable = Tuning.invulnerableTime
        emit(.hurt)
        return true
    }

    var respawnPoint: Vec2 {
        checkpoint >= 0 ? level.checkpoints[checkpoint] : level.start
    }

    mutating func respawn() {
        let quills = max(player.quills, Tuning.respawnQuills)
        let bank = player.chestnutBank
        let heldJump = player.prevJump, heldQuill = player.prevQuill
        player = PlayerState(pos: respawnPoint + Vec2(0, Tuning.bodyRadius))
        // Whatever sent Pico back, the wave gives him room again.
        if level.tide && !options.chaser { chaserX = player.pos.x - Tuning.tideLead }
        player.prevJump = heldJump
        player.prevQuill = heldQuill
        player.quills = quills
        player.chestnutBank = bank
        player.invulnerable = Tuning.invulnerableTime
        for i in view.loopPhase.indices { view.loopPhase[i] = 0 }
        flow = 0
        settleOnGround()
        boss?.playerRespawned()
        emit(.respawn)
    }

    mutating func addChestnuts(_ n: Int) {
        chestnuts += n
        score += 10 * n * flowLevel
        guard player.quills < Tuning.maxQuills else { return }
        player.chestnutBank += n
        while player.chestnutBank >= Tuning.chestnutsPerQuill && player.quills < Tuning.maxQuills {
            player.chestnutBank -= Tuning.chestnutsPerQuill
            player.quills += 1
            emit(.quillGrown)
        }
        if player.quills == Tuning.maxQuills { player.chestnutBank = 0 }
    }

    // MARK: Interactions

    mutating func interact() {
        var p = player.pos
        let d = level

        // Chestnuts, with the magnet pulling in a wider circle.
        let reach = player.magnet > 0 ? Tuning.magnetRadius : Tuning.pickupRadius
        var i = runtime.firstChestnut(atOrAfter: p.x - reach)
        while i < runtime.chestnutXs.count && runtime.chestnutXs[i] <= p.x + reach {
            let idx = runtime.chestnutOrder[i]
            i += 1
            if chestnutTaken[idx] { continue }
            let c = d.chestnuts[idx]
            if (c - p).lengthSquared <= reach * reach {
                chestnutTaken[idx] = true
                if tick - lastChestnutTick > Int(Tuning.stepRate) { chestnutStreak = 0 }
                chestnutStreak += 1
                lastChestnutTick = tick
                addChestnuts(1)
                addFlow(0.04)
                emit(.chestnut(c, streak: chestnutStreak))
            }
        }

        // Chestnut burrs only open for a curled Pico.
        for (idx, b) in d.burrs.enumerated() where !burrTaken[idx] {
            if abs(b.x - p.x) < 40, (b - p).lengthSquared < 34 * 34, player.isCurled {
                burrTaken[idx] = true
                addChestnuts(Tuning.burrChestnuts)
                addFlow(0.2)
                emit(.burr(b))
            }
        }

        for (idx, s) in d.sparks.enumerated() where !sparkTaken[idx] {
            if (s - p).lengthSquared < 30 * 30 {
                sparkTaken[idx] = true
                score += 1000
                addFlow(0.3)
                emit(.spark(idx, s))
            }
        }

        for (idx, pu) in d.powerUps.enumerated() where !powerTaken[idx] {
            if (pu.position - p).lengthSquared < 30 * 30 {
                powerTaken[idx] = true
                switch pu.kind {
                case .magnet: player.magnet = Tuning.powerTime
                case .shell: player.shell = true
                case .wind: player.wind = Tuning.powerTime
                case .ember: player.ember = Tuning.powerTime
                }
                emit(.power(pu.kind))
            }
        }

        for s in d.springs where (s.position - p).lengthSquared < 26 * 26 {
            // Only fire when moving into the spring, so it does not retrigger while leaving.
            if player.vel.dot(s.direction) < s.speed * 0.5 {
                player.vel = s.direction * s.speed
                if abs(s.direction.x) < 0.3 { player.vel.x = player.grounded ? player.normal.right.x * player.gs : player.vel.x }
                player.pos += s.direction * 2
                player.grounded = false
                player.jumping = false
                player.hooked = false
                player.gripTimer = 0
                player.crouching = false
                player.coyote = 0
                if player.curl == .none { player.curl = .jump }
                addFlow(0.15)
                emit(.spring(s.position))
            }
        }

        for h in d.hazards where h.rect.distance(to: p) < Tuning.bodyRadius - 3 {
            hurt(from: Vec2(h.rect.center.x, p.y))
        }
        // A hazard may have sent Pico back to a checkpoint; the rest looks at where he is now.
        p = player.pos

        for z in d.zones where z.rect.contains(p) {
            switch z.kind {
            case .updraft:
                if !player.grounded {
                    // The draft lifts up to a limit but never slows a faster jump or spring launch.
                    if player.vel.y < 520 { player.vel.y = min(520, player.vel.y + z.vector.y * Tuning.dt) }
                    player.vel.x = clamp(player.vel.x + z.vector.x * Tuning.dt, -Tuning.maxRoll, Tuning.maxRoll)
                    player.jumping = false
                }
            case .bouncy:
                if player.vel.y < -60 || player.grounded {
                    let bounce = max(z.vector.y, min(900, abs(player.vel.y) * 0.9 + 260))
                    player.vel = Vec2(player.grounded ? player.gs : player.vel.x, bounce)
                    player.grounded = false
                    player.jumping = false
                    player.coyote = 0
                    if player.curl == .none { player.curl = .jump }
                    addFlow(0.15)
                    emit(.spring(p))
                }
            case .shallows:
                if player.grounded && player.curl != .roll && abs(player.gs) > 240 {
                    player.gs = approach(player.gs, sign(player.gs) * 240, 900 * Tuning.dt)
                }
            }
        }

        for (idx, c) in d.checkpoints.enumerated() where idx > checkpoint {
            if abs(c.x - p.x) < 24 && p.y > c.y - 20 && p.y < c.y + 140 {
                checkpoint = idx
                emit(.checkpoint(idx))
            }
        }

        if !finished && boss?.blocksGoal != true && p.x >= d.goal.x && p.y > d.goal.y - 60 && p.y < d.goal.y + 260 {
            finished = true
            finishTick = tick
            emit(.goal)
        }

        if p.y < d.killY {
            if player.quills > 0 && !options.invincible { player.quills -= 1 }
            hits += 1
            respawn()
        }

        interactEnemies()
    }
}
