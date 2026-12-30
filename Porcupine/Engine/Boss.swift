import Foundation

/// What a showdown machine does when it attacks.
enum BossAttack: Hashable {
    /// Arcing shots aimed around the player.
    case lob
    /// Low shots that skim the floor and have to be jumped.
    case wave
    /// The machine leaps to where the player stands.
    case pounce
    /// Shots fall in a row from above, one after another, and have to be run out from under.
    case rain
}

/// The fixed numbers of a showdown. Every machine follows the same rhythm:
/// rest, warn, attack, then tire and open up to a hit.
struct BossSpec: Hashable {
    var health: Int
    var radius: Double
    var arenaWidth: Double
    var restTime: Double
    var warnTime: Double
    var tiredTime: Double
    /// Attacks used at each stage of the fight; the stage advances as health falls.
    var stages: [[BossAttack]]

    static func spec(_ kind: String) -> BossSpec? {
        switch kind {
        case "kettle":
            return BossSpec(health: 6, radius: 46, arenaWidth: 620, restTime: 0.9, warnTime: 0.9, tiredTime: 2.2,
                            stages: [[.lob], [.wave], [.lob, .wave]])
        case "tram":
            // It charges along the rails and has to be jumped; it tires sooner than the kettle but hits harder.
            return BossSpec(health: 7, radius: 50, arenaWidth: 760, restTime: 0.8, warnTime: 0.9, tiredTime: 2.0,
                            stages: [[.pounce], [.wave, .pounce], [.pounce, .lob, .wave]])
        case "crab":
            // Its claws sweep the floor; it pounces more as it loses its temper.
            return BossSpec(health: 7, radius: 48, arenaWidth: 720, restTime: 0.8, warnTime: 0.85, tiredTime: 2.0,
                            stages: [[.wave], [.wave, .pounce], [.pounce, .wave, .lob]])
        case "reaper":
            // It advances in leaps and throws what it cuts into the air.
            return BossSpec(health: 8, radius: 52, arenaWidth: 780, restTime: 0.75, warnTime: 0.8, tiredTime: 1.9,
                            stages: [[.pounce, .wave], [.pounce, .rain], [.rain, .pounce, .wave]])
        case "octopus":
            // Eight arms, so there is always something in the air.
            return BossSpec(health: 8, radius: 54, arenaWidth: 780, restTime: 0.7, warnTime: 0.8, tiredTime: 1.9,
                            stages: [[.lob, .rain], [.rain, .wave], [.lob, .pounce, .rain]])
        case "pega":
            // Dr. Pega in his flying machine: three stages, each with more tricks than the last.
            return BossSpec(health: 9, radius: 50, arenaWidth: 820, restTime: 0.65, warnTime: 0.8, tiredTime: 1.8,
                            stages: [[.lob, .wave], [.rain, .pounce], [.pounce, .rain, .wave, .lob]])
        default:
            return nil
        }
    }

    /// Every showdown, in the order of the Adventure.
    static let kinds = ["kettle", "tram", "crab", "reaper", "octopus", "pega"]
}

/// State of a showdown. Driven by `GameWorld.stepBoss`.
struct BossState: Hashable {
    enum Phase: Int { case rest, warn, attack, tired, stunned }

    var kind: String
    var spec: BossSpec
    var pos: Vec2
    var home: Vec2
    var health: Int
    var phase = Phase.rest
    var timer = 0.0
    /// Which attack of the current stage comes next.
    var attackIndex = 0
    var shotsFired = 0
    var active = false
    var defeated = false
    var jumpFrom = Vec2.zero
    var jumpTo = Vec2.zero

    var maxHealth: Int { spec.health }
    /// The goal stays closed until the showdown is won.
    var blocksGoal: Bool { !defeated }
    var vulnerable: Bool { phase == .tired }
    var stage: Int {
        let lost = maxHealth - health
        return min(spec.stages.count - 1, lost * spec.stages.count / max(1, maxHealth))
    }

    static func make(for level: LevelData) -> BossState? {
        guard let kind = level.boss, let spec = BossSpec.spec(kind) else { return nil }
        return BossState(kind: kind, spec: spec, pos: level.bossHome, home: level.bossHome, health: spec.health)
    }

    mutating func playerRespawned() {
        timer = 0
        phase = .rest
        active = false
        pos = home
        shotsFired = 0
    }
}

extension GameWorld {
    mutating func stepBoss() {
        guard var b = boss, !b.defeated else { return }
        let dt = Tuning.dt
        if !b.active {
            if player.pos.x > b.home.x - b.spec.arenaWidth {
                b.active = true
                b.timer = 0
                emit(.bossPhase(b.stage))
            }
            boss = b
            return
        }
        b.timer += dt
        let attacks = b.spec.stages[b.stage]
        let attack = attacks[b.attackIndex % attacks.count]
        let side = player.pos.x >= b.pos.x ? 1.0 : -1.0
        switch b.phase {
        case .rest:
            if b.timer >= b.spec.restTime {
                b.phase = .warn
                b.timer = 0
                emit(.enemyAlert(-1))
            }
        case .warn:
            if b.timer >= b.spec.warnTime {
                b.phase = .attack
                b.timer = 0
                b.shotsFired = 0
                b.jumpFrom = b.pos
                let limit = b.spec.arenaWidth - b.spec.radius - 40
                b.jumpTo = Vec2(clamp(player.pos.x, b.home.x - limit, b.home.x), b.home.y)
                emit(.enemyAttack(-1))
            }
        case .attack:
            var done = false
            switch attack {
            case .lob:
                // Three shots, a quarter of a second apart, spread around where the player stands.
                while b.shotsFired < 3 && b.timer >= Double(b.shotsFired) * 0.25 {
                    let aim = player.pos.x + Double(b.shotsFired - 1) * 90
                    let dx = clamp(aim - b.pos.x, -520, 520)
                    shots.append(Shot(pos: b.pos + Vec2(side * b.spec.radius * 0.8, b.spec.radius * 0.5),
                                      vel: Vec2(dx * 0.82, 520), life: 4))
                    b.shotsFired += 1
                }
                done = b.timer >= 0.9
            case .wave:
                // Two low puffs that skim the floor.
                while b.shotsFired < 2 && b.timer >= Double(b.shotsFired) * 0.7 {
                    shots.append(Shot(pos: Vec2(b.pos.x + side * b.spec.radius, b.home.y - b.spec.radius + 14),
                                      vel: Vec2(side * 330, 0), life: 2.4, gravity: 0))
                    b.shotsFired += 1
                }
                done = b.timer >= 1.3
            case .rain:
                // Five shots dropped in a row over where the player stood when it took aim.
                while b.shotsFired < 5 && b.timer >= Double(b.shotsFired) * 0.2 {
                    let x = b.jumpTo.x + Double(b.shotsFired - 2) * 120 * -side
                    shots.append(Shot(pos: Vec2(x, b.home.y + 430), vel: Vec2(0, -60), life: 3))
                    b.shotsFired += 1
                }
                done = b.timer >= 1.3
            case .pounce:
                let k = min(1, b.timer / 0.8)
                b.pos = Vec2.lerp(b.jumpFrom, b.jumpTo, k) + Vec2(0, sin(k * Double.pi) * 150)
                done = k >= 1
            }
            if done {
                b.phase = .tired
                b.timer = 0
                b.attackIndex += 1
            }
        case .tired:
            if b.timer >= b.spec.tiredTime {
                b.phase = .rest
                b.timer = 0
            }
        case .stunned:
            if b.timer >= 0.8 {
                b.phase = .rest
                b.timer = 0
            }
        }
        boss = b
    }

    /// Takes one point of health from the machine. Returns true when that was the last one.
    private mutating func damageBoss() {
        guard var b = boss, !b.defeated else { return }
        b.health -= 1
        addFlow(0.5)
        score += 500 * flowLevel
        if b.health <= 0 {
            b.health = 0
            b.defeated = true
            shots.removeAll()
            score += 5000
            emit(.bossDefeated(b.pos))
        } else {
            let before = boss?.stage ?? 0
            b.phase = .stunned
            b.timer = 0
            b.attackIndex = 0
            emit(.bossHit(remaining: b.health))
            if b.stage != before { emit(.bossPhase(b.stage)) }
        }
        boss = b
    }

    mutating func interactBoss() {
        guard let b = boss, !b.defeated, b.active else { return }
        let p = player.pos
        let reach = b.spec.radius + Tuning.bodyRadius - 4
        guard (b.pos - p).lengthSquared < reach * reach else { return }
        let away = p.x >= b.pos.x ? 1.0 : -1.0
        if b.vulnerable && (player.isCurled || player.ember > 0) {
            damageBoss()
            // Pico bounces clear, ready for the next round.
            player.vel = Vec2(away * 300, 440)
            player.grounded = false
            player.jumping = false
            player.curl = .jump
            player.burstUsed = false
            player.invulnerable = max(player.invulnerable, 0.5)
        } else if b.phase != .stunned {
            hurt(from: b.pos)
        }
    }

    mutating func burstBoss(at center: Vec2) {
        guard let b = boss, !b.defeated, b.active, b.vulnerable else { return }
        if (b.pos - center).length < Tuning.burstRadius + b.spec.radius {
            damageBoss()
        }
    }
}
