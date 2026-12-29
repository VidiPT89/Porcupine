import Foundation

/// A projectile thrown by a contraption.
struct Shot: Hashable {
    var pos: Vec2
    var vel: Vec2
    var life: Double
    var gravity: Double = Tuning.gravity * 0.6
}

struct EnemyState: Hashable {
    var index: Int
    var kind: EnemyKind
    var home: Vec2
    var pos: Vec2
    var vel = Vec2.zero
    var facing: Int
    var range: Double
    var alive = true
    /// Seconds spent in the current behaviour phase.
    var timer = 0.0
    /// Kind-specific phase: 0 idle, 1 warning, 2 attacking.
    var phase = 0
    /// A defeated trick spring stays behind as a trampoline.
    var isTrampoline = false

    init(index: Int, data: EnemyData) {
        self.index = index
        kind = data.kind
        home = data.position
        pos = data.position
        facing = data.facing
        range = data.range
    }

    var radius: Double {
        switch kind {
        case .windupMouse: return 15
        case .umbrella: return 18
        case .spitterPot: return 18
        case .sawTop: return 17
        case .hopClock: return 17
        case .shieldCan: return 18
        case .spyLamp: return 15
        case .trickSpring: return 16
        }
    }
}

extension GameWorld {
    mutating func stepEnemies() {
        let dt = Tuning.dt
        let p = player.pos
        for i in enemies.indices where enemies[i].alive {
            var e = enemies[i]
            // Contraptions far from the action stand still, which also keeps runs cheap to simulate.
            if e.isTrampoline || abs(e.pos.x - p.x) > 900 { continue }
            e.timer += dt
            switch e.kind {
            case .windupMouse:
                e.pos.x += Double(e.facing) * 70 * dt
                if abs(e.pos.x - e.home.x) > e.range { e.facing = e.pos.x > e.home.x ? -1 : 1 }
            case .umbrella:
                // Glides side to side while bobbing, and sinks towards Pico when he passes below.
                let cycle = e.timer * 0.9
                e.pos.x = e.home.x + sin(cycle) * e.range
                let below = abs(p.x - e.pos.x) < 70 && p.y < e.pos.y
                let targetY = below ? e.home.y - 70 : e.home.y
                e.phase = below ? 1 : 0
                e.pos.y = approach(e.pos.y, targetY + sin(cycle * 2.3) * 8, 90 * dt)
                e.facing = cos(cycle) >= 0 ? 1 : -1
            case .spitterPot:
                e.facing = p.x >= e.pos.x ? 1 : -1
                if e.phase == 0 && e.timer > 1.6 && abs(p.x - e.pos.x) < 420 {
                    e.phase = 1
                    e.timer = 0
                    emit(.enemyAlert(e.index))
                } else if e.phase == 1 && e.timer > 0.8 {
                    e.phase = 0
                    e.timer = 0
                    let dx = clamp(p.x - e.pos.x, -380, 380)
                    shots.append(Shot(pos: e.pos + Vec2(Double(e.facing) * 14, 16),
                                      vel: Vec2(dx * 0.9, 430), life: 4))
                    emit(.enemyAttack(e.index))
                }
            case .sawTop:
                e.pos.x += Double(e.facing) * 120 * dt
                if abs(e.pos.x - e.home.x) > e.range { e.facing = e.pos.x > e.home.x ? -1 : 1 }
            case .hopClock:
                // Hops on a steady beat: crouch, warn, leap.
                let beat = 1.2
                let phaseTime = e.timer.truncatingRemainder(dividingBy: beat)
                let wasWarning = e.phase == 1
                e.phase = phaseTime > beat - 0.35 ? 1 : (phaseTime < 0.55 ? 2 : 0)
                if e.phase == 1 && !wasWarning { emit(.enemyAlert(e.index)) }
                if e.phase == 2 {
                    let k = phaseTime / 0.55
                    e.pos.y = e.home.y + sin(k * Double.pi) * 92
                    e.pos.x += Double(e.facing) * 60 * dt
                } else {
                    e.pos.y = e.home.y
                }
                if abs(e.pos.x - e.home.x) > e.range { e.facing = e.pos.x > e.home.x ? -1 : 1 }
            case .shieldCan:
                e.pos.x += Double(e.facing) * 46 * dt
                if abs(e.pos.x - e.home.x) > e.range { e.facing = e.pos.x > e.home.x ? -1 : 1 }
            case .spyLamp:
                // Lights up when Pico is near, then wakes the contraptions around it.
                let near = (p - e.pos).length < 190
                if e.phase == 0 && near {
                    e.phase = 1
                    e.timer = 0
                    emit(.enemyAlert(e.index))
                } else if e.phase == 1 && e.timer > 0.9 {
                    e.phase = 2
                    e.timer = 0
                    emit(.enemyAttack(e.index))
                } else if e.phase == 2 && !near && e.timer > 2 {
                    e.phase = 0
                }
            case .trickSpring:
                // Sits still, coils when Pico approaches, then snaps upward.
                if e.phase == 0 && abs(p.x - e.pos.x) < 150 && e.timer > 0.6 {
                    e.phase = 1
                    e.timer = 0
                    emit(.enemyAlert(e.index))
                } else if e.phase == 1 && e.timer > 0.8 {
                    e.phase = 2
                    e.timer = 0
                    emit(.enemyAttack(e.index))
                } else if e.phase == 2 {
                    let k = min(1, e.timer / 0.7)
                    e.pos.y = e.home.y + sin(k * Double.pi) * 110
                    if k >= 1 {
                        e.phase = 0
                        e.timer = 0
                        e.pos.y = e.home.y
                    }
                }
            }
            enemies[i] = e
        }

        // Lamps that finished warning hurry the contraptions near them.
        for lamp in enemies where lamp.alive && lamp.kind == .spyLamp && lamp.phase == 2 {
            for i in enemies.indices where enemies[i].alive && enemies[i].kind != .spyLamp {
                if abs(enemies[i].pos.x - lamp.pos.x) < 260 && enemies[i].kind == .windupMouse {
                    enemies[i].pos.x += Double(enemies[i].facing) * 70 * dt
                }
            }
        }
    }

    mutating func stepShots() {
        guard !shots.isEmpty else { return }
        let dt = Tuning.dt
        var keep: [Shot] = []
        keep.reserveCapacity(shots.count)
        for var s in shots {
            s.life -= dt
            s.vel.y -= s.gravity * dt
            s.pos += s.vel * dt
            if s.life <= 0 || s.pos.y < level.killY { continue }
            if (s.pos - player.pos).length < Tuning.bodyRadius + 7 {
                if player.ember > 0 { continue }
                if hurt(from: s.pos) { continue }
            }
            // Shots break on the ground.
            let hit = terrain.raycast(from: s.pos - s.vel * dt, dir: s.vel.normalized,
                                      maxDistance: s.vel.length * dt + 1, view: view) { $0.kind == .solid }
            if hit != nil { continue }
            keep.append(s)
        }
        shots = keep
    }

    /// True when touching this enemy right now would defeat it instead of hurting Pico.
    private func playerBeats(_ e: EnemyState) -> Bool {
        if player.ember > 0 { return true }
        guard player.isCurled else { return false }
        switch e.kind {
        case .sawTop:
            // Its spinning edge wins on the ground; it only opens from above.
            return !player.grounded && player.pos.y > e.pos.y + 6
        case .shieldCan:
            // The shield faces where it walks; hit it from behind or from above.
            let behind = Double(e.facing) * (player.pos.x - e.pos.x) < 0
            return behind || player.pos.y > e.pos.y + 12
        case .trickSpring:
            return e.phase != 2
        default:
            return true
        }
    }

    mutating func defeat(_ i: Int) {
        guard enemies[i].alive else { return }
        let e = enemies[i]
        defeated += 1
        score += 100 * flowLevel
        addFlow(0.25)
        emit(.enemyDefeated(e.kind, e.pos))
        if e.kind == .trickSpring {
            enemies[i].isTrampoline = true
            enemies[i].phase = 0
            enemies[i].pos.y = e.home.y
        } else {
            enemies[i].alive = false
        }
    }

    mutating func interactEnemies() {
        let p = player.pos
        for i in enemies.indices where enemies[i].alive {
            let e = enemies[i]
            if abs(e.pos.x - p.x) > 60 { continue }
            let reach = e.radius + Tuning.bodyRadius - 3
            guard (e.pos - p).lengthSquared < reach * reach else { continue }
            if e.isTrampoline {
                if player.vel.y < 0 || player.grounded {
                    player.vel = Vec2(player.grounded ? player.gs : player.vel.x, Tuning.springSpeed * 0.85)
                    player.grounded = false
                    player.jumping = false
                    player.coyote = 0
                    if player.curl == .none { player.curl = .jump }
                    emit(.spring(e.pos))
                }
                continue
            }
            if playerBeats(e) {
                defeat(i)
                // Bounce off when coming down on it, so chains of enemies become stepping stones.
                if !player.grounded && player.vel.y < 0 && p.y > e.pos.y {
                    player.vel.y = player.prevJump ? Tuning.jumpSpeed * 0.9 : Tuning.jumpSpeed * 0.6
                    player.jumping = player.prevJump
                    player.burstUsed = false
                }
            } else {
                hurt(from: e.pos)
            }
        }
        interactBoss()
    }

    mutating func burstEnemies(at center: Vec2) {
        for i in enemies.indices where enemies[i].alive && !enemies[i].isTrampoline {
            if (enemies[i].pos - center).length < Tuning.burstRadius + enemies[i].radius {
                defeat(i)
            }
        }
        shots.removeAll { ($0.pos - center).length < Tuning.burstRadius }
        burstBoss(at: center)
    }
}
