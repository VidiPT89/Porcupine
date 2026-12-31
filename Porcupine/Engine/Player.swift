import Foundation

extension GameWorld {
    // MARK: Entry point

    mutating func stepPlayer(_ raw: InputFrame) {
        let dt = Tuning.dt
        var input = raw
        if options.autoRun {
            if let b = boss, b.active, !b.defeated {
                // Run back and forth past the machine instead of leaving it behind.
                let dx = b.pos.x - player.pos.x
                if dx > 240 { player.autoDir = 1 } else if dx < -240 { player.autoDir = -1 }
            } else {
                player.autoDir = 1
            }
            input.moveX = player.autoDir > 0 ? 1 : -1
        }
        if finished { input = InputFrame(moveX: 0) }

        player.invulnerable = max(0, player.invulnerable - dt)
        player.controlLock = max(0, player.controlLock - dt)
        tickPower(\.magnet, .magnet)
        tickPower(\.wind, .wind)
        tickPower(\.ember, .ember)
        // Edges are read from the real buttons, so one held through a stun is not a new press afterwards.
        var jumpPressed = input.jump && !player.prevJump
        var quillPressed = input.quill && !player.prevQuill
        player.prevJump = input.jump
        player.prevQuill = input.quill
        player.hookCooldown = max(0, player.hookCooldown - dt)
        if player.hurtLock > 0 {
            player.hurtLock -= dt
            input = .none
            jumpPressed = false
            quillPressed = false
        }
        player.downHeld = input.down
        player.jumpBuffer = jumpPressed ? Tuning.jumpBufferTime * (options.easyJumps ? Tuning.easyJumpFactor : 1) : max(0, player.jumpBuffer - dt)
        player.quillBuffer = quillPressed ? 0.15 : max(0, player.quillBuffer - dt)

        if player.grounded, player.groundSegment >= 0 {
            let plat = terrain.segments[player.groundSegment].platform
            if plat >= 0 { player.pos += platformDelta[plat] }
        }

        if player.isGripping {
            gripStep(input)
        } else if player.hooked {
            hookStep(input, jumpPressed: jumpPressed)
        } else if player.grounded {
            groundStep(input)
        } else {
            airStep(input, quillPressed: quillPressed)
        }
    }

    private mutating func tickPower(_ key: WritableKeyPath<PlayerState, Double>, _ kind: PowerKind) {
        guard player[keyPath: key] > 0 else { return }
        player[keyPath: key] -= Tuning.dt
        if player[keyPath: key] <= 0 {
            player[keyPath: key] = 0
            emit(.powerEnd(kind))
        }
    }

    // MARK: Ground

    private mutating func groundStep(_ input: InputFrame) {
        let dt = Tuning.dt
        let r = Tuning.bodyRadius
        let n = player.normal
        let t = n.right
        let grip = terrain.segments[player.groundSegment].material.grip
        var gs = player.gs

        player.airTime = 0
        player.burstUsed = false
        player.airJumpUsed = false
        player.gripChain = -1
        player.hookSkip = -1
        player.coyote = Tuning.coyoteTime * (options.easyJumps ? Tuning.easyJumpFactor : 1)

        if player.crouching {
            if input.down {
                let before = player.chargeLevel
                player.charge += dt
                if input.moveX != 0 { player.facing = input.moveX }
                gs = approach(gs, 0, Tuning.friction * grip * dt)
                if player.chargeLevel != before { emit(.dashCharge(level: player.chargeLevel)) }
            } else {
                let level = player.chargeLevel
                player.crouching = false
                player.charge = 0
                if level > 0 {
                    gs = Double(player.facing) * Tuning.dashSpeeds[level - 1]
                    player.curl = .roll
                    addFlow(0.1 * Double(level))
                    emit(.dashRelease(level: level))
                }
            }
        } else if input.down && player.controlLock <= 0 {
            if player.curl != .roll && abs(gs) >= Tuning.rollMinSpeed {
                player.curl = .roll
                emit(.rollStart)
            } else if player.curl == .none && abs(gs) < Tuning.rollMinSpeed && n.y > 0.9 {
                player.crouching = true
                player.charge = 0
                player.windWait = Tuning.dashWindGap
            }
        }

        player.windWait = max(0, player.windWait - Tuning.dt)
        if player.jumpBuffer > 0 && player.crouching && input.down {
            // Curled up on the spot, each press of jump winds the dash one step tighter.
            // Presses that come faster than a thumb can tap are swallowed, so the wind-up always takes a moment.
            player.jumpBuffer = 0
            let level = player.chargeLevel
            if level < Tuning.dashChargeTimes.count && player.windWait <= 0 {
                player.windWait = Tuning.dashWindGap
                player.charge = Tuning.dashChargeTimes[level]
                emit(.dashCharge(level: level + 1))
            }
        }
        if player.jumpBuffer > 0 {
            player.jumpBuffer = 0
            player.crouching = false
            player.charge = 0
            player.vel = t * gs + n * Tuning.jumpSpeed
            if n.y > 0.5 { player.vel.y = max(player.vel.y, Tuning.jumpSpeed * Tuning.minJumpShare) }
            player.pos += n * 0.5
            leaveGround()
            player.coyote = 0
            player.jumping = true
            player.curl = .jump
            emit(.jump)
            return
        }

        // Positive when the surface climbs in the +t direction.
        let slope = t.y
        // Inside a loop the climb costs little, so a full run on level ground is enough to go round.
        let inLoop = terrain.segments[player.groundSegment].loop >= 0
        let ease = inLoop ? Tuning.loopClimbEase : 1
        if player.curl == .roll {
            // Rolling friction only bites on near-level ground; on slopes and loops the incline decides.
            if n.y > Tuning.rollFrictionNormalY { gs = approach(gs, 0, Tuning.rollFriction * grip * dt) }
            if input.moveX != 0 && Double(input.moveX) * gs < 0 && player.controlLock <= 0 {
                gs = approach(gs, 0, Tuning.rollBrake * grip * dt)
            }
            let downhill = gs * slope < 0
            gs -= (downhill ? Tuning.slopeRollDown : Tuning.slopeRollUp * ease) * slope * dt
            gs = clamp(gs, -Tuning.maxRoll, Tuning.maxRoll)
            if abs(gs) > 1 { player.facing = gs > 0 ? 1 : -1 }
        } else if !player.crouching {
            let mx = player.controlLock > 0 ? 0 : input.moveX
            if mx != 0 {
                player.facing = mx
                let dir = Double(mx)
                if dir * gs < 0 {
                    gs += dir * Tuning.brake * grip * dt
                } else if abs(gs) < Tuning.maxRunFlat {
                    // Legs alone reach less speed on a climb, so carrying momentum into a hill matters.
                    // Inside a loop his legs carry him all the way round: nobody gets stuck at the bottom of one.
                    let climb = inLoop ? 0 : max(0, slope * dir)
                    let cap = Tuning.maxRunFlat * (1 - Tuning.climbPenalty * climb)
                    if abs(gs) < cap {
                        gs = dir * min(abs(gs) + Tuning.groundAccel * (0.5 + 0.5 * grip) * dt, cap)
                    }
                } else if abs(slope) < 0.08 {
                    gs = approach(gs, dir * Tuning.maxRunFlat, Tuning.overspeedDrag * dt)
                }
                gs -= Tuning.slopeRun * slope * dt * (gs * slope > 0 ? (inLoop && dir * gs > 0 ? 0 : ease) : 1)
            } else {
                // Friction fades on steeper ground so Pico slides instead of creeping.
                let fr = n.y > 0 ? Tuning.friction * grip * max(0, 1 - abs(slope) * 1.6) : 0
                let pull = Tuning.slopeRun * abs(slope)
                if abs(gs) < 8 && pull <= fr {
                    gs = 0
                } else {
                    gs = approach(gs, 0, fr * dt)
                    gs -= Tuning.slopeRun * slope * dt * (gs * slope > 0 ? ease : 1)
                }
            }
            gs = clamp(gs, -Tuning.maxRunDownhill, Tuning.maxRunDownhill)
        }

        if player.curl == .roll && abs(gs) < Tuning.unrollSpeed && abs(slope) < 0.2 {
            player.curl = .none
            if input.down && n.y > 0.9 {
                player.crouching = true
                player.charge = 0
            }
        }

        // Move along the surface, stopping at anything that stands up like a wall.
        let dist = gs * dt
        if dist != 0 {
            let dir = dist > 0 ? t : -t
            let hit = terrain.raycast(from: player.pos, dir: dir, maxDistance: r + abs(dist), view: view) { s in
                s.kind != .oneWay && s.n.dot(dir) < -0.5 && s.n.dot(n) < 0.64
            }
            if let hit {
                player.pos += dir * max(0, hit.distance - r)
                if abs(gs) > 200 { emit(.bump) }
                gs = 0
                if player.curl == .roll { player.curl = .none }
            } else {
                player.pos += dir * abs(dist)
            }
        }
        player.gs = gs

        updateLoopPhase()

        let floor = terrain.raycast(from: player.pos, dir: -n, maxDistance: r + Tuning.groundSnap, view: view) { s in
            s.n.dot(n) > 0.5
        }
        guard let floor else {
            player.vel = t * gs
            leaveGround()
            return
        }
        player.pos = floor.point + floor.normal * r
        player.normal = floor.normal
        player.groundSegment = floor.segment
        let nt = floor.normal.right
        player.vel = nt * gs

        let stick = terrain.segments[floor.segment].loop >= 0 ? Tuning.loopStickSpeed : Tuning.stickMinSpeed
        if abs(gs) < stick {
            if floor.normal.y < Tuning.overhangNormalY {
                player.pos += floor.normal * 1.0
                player.vel = nt * gs + floor.normal * 40
                leaveGround()
                player.coyote = 0
                return
            }
            if floor.normal.y < Tuning.steepNormalY && player.controlLock <= 0 {
                player.controlLock = Tuning.slipLockTime
            }
        }

        // Balancing on an edge: nothing under the leading foot.
        player.teetering = false
        if abs(gs) < 4 && !player.crouching && floor.normal.y > 0.95 {
            for side in [-1.0, 1.0] {
                let probe = player.pos + Vec2(side * 11, 0)
                let under = terrain.raycast(from: probe, dir: Vec2(0, -1), maxDistance: r + 20, view: view) { $0.n.y > 0.5 }
                if under == nil { player.teetering = true }
            }
        }
    }

    private mutating func leaveGround() {
        player.grounded = false
        player.groundSegment = -1
        player.normal = .up
        player.crouching = false
        player.charge = 0
        player.teetering = false
    }

    mutating func updateLoopPhase() {
        let p = player.pos
        for (i, loop) in terrain.loops.enumerated() {
            let dx = p.x - loop.center.x
            if abs(dx) > loop.radius + 600 { continue }
            var phase = view.loopPhase[i]
            if dx < -(loop.radius + 8) {
                phase = 0
            } else if dx > loop.radius + 8 {
                phase = 1
            } else if player.grounded, player.groundSegment >= 0,
                      terrain.segments[player.groundSegment].loop == i, p.y > loop.center.y {
                phase = dx < 0 ? 1 : 0
            }
            if phase != view.loopPhase[i] {
                let crossedTop = abs(dx) <= loop.radius + 8
                view.loopPhase[i] = phase
                if crossedTop {
                    addFlow(0.4)
                    emit(.loop)
                }
            }
        }
    }

    // MARK: Air

    private mutating func airStep(_ input: InputFrame, quillPressed: Bool) {
        let dt = Tuning.dt
        player.airTime += dt
        player.coyote = max(0, player.coyote - dt)
        if autoGrip(input) { return }
        if autoHook(input) { return }

        let mx = player.controlLock > 0 ? 0 : input.moveX
        if mx != 0 {
            player.facing = mx
            let dir = Double(mx)
            let along = player.vel.x * dir
            if along < Tuning.maxRunFlat {
                player.vel.x = dir * min(along + Tuning.airAccel * dt, Tuning.maxRunFlat)
            }
        }

        if player.jumpBuffer > 0 {
            if player.coyote > 0 {
                player.jumpBuffer = 0
                player.coyote = 0
                player.vel.y = Tuning.jumpSpeed
                player.jumping = true
                player.curl = .jump
                emit(.jump)
            } else if player.wind > 0 && !player.airJumpUsed {
                player.jumpBuffer = 0
                player.airJumpUsed = true
                player.vel.y = Tuning.jumpSpeed * 0.92
                player.jumping = true
                player.curl = .jump
                emit(.airJump)
            }
        }

        // Holding the button is enough to catch a wall; rings and bursts need a fresh press.
        if (input.quill || player.quillBuffer > 0) && useQuill(pressed: quillPressed, buffered: player.quillBuffer > 0) {
            player.quillBuffer = 0
            if player.isGripping || player.hooked { return }
        }

        player.vel.y -= Tuning.gravity * dt
        if player.jumping {
            if !input.jump && player.vel.y > Tuning.jumpCutSpeed { player.vel.y = Tuning.jumpCutSpeed }
            if player.vel.y <= 0 { player.jumping = false }
        }
        if player.vel.y < -Tuning.maxFallSpeed { player.vel.y = -Tuning.maxFallSpeed }

        let prev = player.pos
        player.pos += player.vel * dt
        updateLoopPhase()
        resolveAirCollisions(prev: prev)
    }

    /// Pushes the body out of terrain and lands it when it meets ground.
    private mutating func resolveAirCollisions(prev: Vec2) {
        let r = Tuning.bodyRadius
        for _ in 0..<4 {
            var bestDepth = 0.0
            var bestN = Vec2.zero
            var bestSeg = -1
            var bestInterior = false
            var bestCorner = Vec2.zero
            let c = player.pos
            terrain.forEachCandidate(minX: c.x - r, minY: c.y - r, maxX: c.x + r, maxY: c.y + r, view: view) { idx, s, off in
                let a = s.a + off
                let rel = c - a
                let d = rel.dot(s.n)
                if d < 0 || d >= r { return }
                let u = rel.dot(s.t)
                let interior = u >= 0 && u <= s.length
                if s.isThin {
                    // Thin surfaces only count for a body that was clear of them and in front.
                    if !interior { return }
                    if (prev - a).dot(s.n) < r - 1.5 { return }
                }
                let q = a + s.t * clamp(u, 0, s.length)
                let delta = c - q
                let dist = delta.length
                if dist >= r { return }
                let depth = r - dist
                if depth > bestDepth {
                    bestDepth = depth
                    bestN = dist > 1e-9 ? delta / dist : s.n
                    bestSeg = idx
                    bestInterior = interior
                    bestCorner = q
                }
            }
            guard bestSeg >= 0 else { return }

            let vn = player.vel.dot(bestN)
            // Clipping a ceiling corner on the way up: nudge sideways instead of losing the jump.
            if !bestInterior && bestN.y < -0.25 && player.vel.y > 0 {
                let side = c.x >= bestCorner.x ? 1.0 : -1.0
                let shift = r - abs(c.x - bestCorner.x) + 0.01
                if shift <= Tuning.cornerCorrection {
                    player.pos.x += side * shift
                    continue
                }
            }

            player.pos += bestN * bestDepth
            guard vn < 0 else { continue }
            let seg = terrain.segments[bestSeg]
            if bestInterior && seg.n.y >= 0.5 {
                land(on: bestSeg, impact: -vn)
                return
            }
            player.vel -= bestN * vn
            if bestN.y < -0.7 { player.jumping = false }
        }
    }

    private mutating func land(on index: Int, impact: Double) {
        let seg = terrain.segments[index]
        player.grounded = true
        player.normal = seg.n
        player.groundSegment = index
        // The ground never carries more than a full roll, however hard he comes down on it.
        player.gs = clamp(player.vel.dot(seg.n.right), -Tuning.maxRoll, Tuning.maxRoll)
        player.vel = seg.n.right * player.gs
        player.jumping = false
        player.hooked = false
        if player.curl == .jump {
            player.curl = player.downHeld && abs(player.gs) >= Tuning.rollMinSpeed ? .roll : .none
        }
        if player.airTime > 0.45 && abs(player.gs) > 260 { addFlow(0.15) }
        emit(.land(impact: impact))
        player.airTime = 0
    }

    // MARK: Quill moves

    /// Tries the quill moves in order: grip a wall, hook a ring, burst. Returns true when the press was used.
    private mutating func useQuill(pressed: Bool, buffered: Bool) -> Bool {
        if let wall = findGripWall(reach: Tuning.gripReach) {
            grip(wall)
            return true
        }
        guard buffered else { return false }
        if player.hookCooldown <= 0, let h = findHook(range: Tuning.hookRange, skip: -1) {
            hook(h, held: true)
            return true
        }
        // A press just before reaching a wall or ring is kept for it instead of being spent on a burst.
        guard pressed else { return false }
        if findGripWall(reach: 44) != nil || findHook(range: Tuning.hookRange, skip: -1) != nil { return false }
        if player.burstUsed { return false }
        if player.quills < 2 {
            emit(.burstDenied)
            return true
        }
        player.burstUsed = true
        player.quills -= 1
        player.vel.y = max(player.vel.y, Tuning.burstLift)
        player.jumping = false
        player.invulnerable = max(player.invulnerable, 0.3)
        emit(.burst(player.pos))
        burstEnemies(at: player.pos)
        return true
    }

    private mutating func grip(_ wall: RayHit) {
        player.gripTimer = Tuning.gripTime
        player.coyote = 0
        player.gripNormal = wall.normal
        player.gripChain = terrain.segments[wall.segment].chain
        player.pos = wall.point + wall.normal * Tuning.bodyRadius
        player.vel = .zero
        player.curl = .none
        player.jumping = false
        // His back is to the wall, quills dug in, looking where the wall jump will go.
        player.facing = wall.normal.x > 0 ? 1 : -1
        player.burstUsed = false
        player.airJumpUsed = false
        addFlow(0.1)
        emit(.grip)
    }

    /// Flying into a wall that quills can hold is enough to grip it, so a shaft is climbed with the jump button alone.
    private mutating func autoGrip(_ input: InputFrame) -> Bool {
        guard player.airTime > Tuning.autoGripDelay, !input.down else { return false }
        let side: Double
        if abs(player.vel.x) > Tuning.autoGripSpeed { side = sign(player.vel.x) }
        else if input.moveX != 0 { side = Double(input.moveX) }
        else { return false }
        let chain = player.gripChain
        let hit = terrain.raycast(from: player.pos, dir: Vec2(side, 0), maxDistance: Tuning.bodyRadius + Tuning.autoGripReach, view: view) { s in
            s.material.isGrippable && s.platform < 0 && abs(s.n.y) < 0.35 && s.chain != chain
        }
        guard let hit else { return false }
        // Only a wall that goes on above him, and above where this jump would carry him: a step,
        // a low ledge or a wall he is about to clear is hopped over, not clung to.
        let rise = player.vel.y > 0 ? player.vel.y * player.vel.y / (2 * Tuning.gravity) + Tuning.bodyRadius : 0
        let above = terrain.raycast(from: player.pos + Vec2(0, max(Tuning.autoGripHeadroom, rise)), dir: Vec2(side, 0),
                                    maxDistance: Tuning.bodyRadius + Tuning.autoGripReach + 6, view: view) { s in
            s.material.isGrippable && s.platform < 0 && abs(s.n.y) < 0.35 && s.chain != chain
        }
        guard above != nil else { return false }
        grip(hit)
        return true
    }

    private func findGripWall(reach: Double) -> RayHit? {
        let r = Tuning.bodyRadius
        let chain = player.gripChain
        let first = player.vel.x != 0 ? sign(player.vel.x) : Double(player.facing)
        for side in [first, -first] {
            let hit = terrain.raycast(from: player.pos, dir: Vec2(side, 0), maxDistance: r + reach, view: view) { s in
                s.material.isGrippable && s.platform < 0 && abs(s.n.y) < 0.35 && s.chain != chain
            }
            if let hit { return hit }
        }
        return nil
    }

    /// Nearest ring in range, preferring the ones ahead of the movement.
    private mutating func hook(_ h: Int, held: Bool) {
        let hp = level.hooks[h]
        let d = player.pos - hp
        player.hooked = true
        player.hookHeld = held
        player.hookTime = 0
        player.hookIndex = h
        player.rope = clamp(d.length, Tuning.hookMinRope, Tuning.hookRange)
        // Keep the speed and turn it along the swing.
        let radial = d.normalized
        var tangent = radial.left
        let along = player.vel.dot(tangent)
        if along < 0 || (along == 0 && Double(player.facing) * tangent.x < 0) { tangent = -tangent }
        player.vel = tangent * max(player.vel.length, 300)
        player.curl = .none
        player.jumping = false
        emit(.hookAttach(hp))
    }

    /// Jumping up to a ring catches it. Pico then hangs on by himself until jump lets go.
    private mutating func autoHook(_ input: InputFrame) -> Bool {
        guard player.airTime > Tuning.autoGripDelay, !input.down, player.hookCooldown <= 0,
              let h = findHook(range: Tuning.autoHookRange, skip: player.hookSkip) else { return false }
        hook(h, held: input.quill)
        return true
    }

    func findHook(range: Double, skip: Int) -> Int? {
        let p = player.pos
        var dir = player.vel.x
        if abs(dir) < 20 { dir = Double(player.facing) }
        var best: Int?
        var bestScore = Double.infinity
        for (i, h) in level.hooks.enumerated() where i != skip {
            let dx = h.x - p.x
            if abs(dx) > range { continue }
            let d = h - p
            let dist = d.length
            if dist > range || d.y < -16 || dist < 24 { continue }
            let score = dist + (dx * dir < 0 ? 90 : 0)
            if score < bestScore {
                bestScore = score
                best = i
            }
        }
        return best
    }

    /// The velocity that carries Pico from the ring he is letting go of to the next one ahead, if there is one
    /// close enough. Crossing a row of rings then asks for a press at each ring, not for perfect timing.
    private func throwToNextRing(from index: Int, _ input: InputFrame) -> Vec2? {
        let side = input.moveX != 0 ? Double(input.moveX) : sign(player.vel.x)
        guard side != 0 else { return nil }
        var target: Vec2?
        for (i, h) in level.hooks.enumerated() where i != index {
            let ahead = (h.x - player.pos.x) * side
            guard ahead > 60, ahead < Tuning.hookChainReach, abs(h.y - level.hooks[index].y) < 160 else { continue }
            if target == nil || ahead < (target!.x - player.pos.x) * side { target = h }
        }
        guard let target else { return nil }
        let aim = target + Vec2(0, -Tuning.hookChainDrop)
        let time = abs(aim.x - player.pos.x) / Tuning.hookChainSpeed
        return Vec2(side * Tuning.hookChainSpeed, (aim.y - player.pos.y) / time + 0.5 * Tuning.gravity * time)
    }

    private mutating func hookStep(_ input: InputFrame, jumpPressed: Bool) {
        let dt = Tuning.dt
        let hp = level.hooks[player.hookIndex]
        if input.quill { player.hookHeld = true }
        if (player.hookHeld && !input.quill) || jumpPressed {
            player.hooked = false
            player.hookSkip = player.hookIndex
            var v = player.vel * Tuning.hookReleaseBoost
            if jumpPressed { v.y += 150 }
            let s = v.length
            if s > Tuning.maxRoll { v = v * (Tuning.maxRoll / s) }
            let thrown = throwToNextRing(from: player.hookIndex, input)
            if let thrown {
                v = thrown
            } else if input.moveX != 0 {
                // Off the last ring a badly timed press still leaps the way he is pushing.
                let side = Double(input.moveX)
                v.x = side * max(v.x * side, Tuning.hookLeap.x)
                v.y = max(v.y, Tuning.hookLeap.y)
            }
            player.vel = v
            player.curl = .jump
            player.jumpBuffer = 0
            player.coyote = 0
            player.hookCooldown = thrown == nil ? Tuning.hookCooldown : 0.12
            // Only a real swing earns flow and a fresh burst; quick taps on a ring earn nothing.
            if player.hookTime >= Tuning.hookMinSwing {
                player.burstUsed = false
                addFlow(0.3)
            } else if thrown == nil {
                player.vel = v * (1 / Tuning.hookReleaseBoost)
            }
            emit(.hookRelease)
            return
        }
        player.hookTime += dt
        player.airTime += dt
        let radial = (player.pos - hp).normalized
        if input.moveX != 0 {
            var tangent = radial.left
            if tangent.x * Double(input.moveX) < 0 { tangent = -tangent }
            player.vel += tangent * (Tuning.hookSwingAccel * dt)
            player.facing = input.moveX
        }
        player.vel.y -= Tuning.gravity * dt
        let prev = player.pos
        player.pos += player.vel * dt
        let d = player.pos - hp
        let dist = d.length
        if dist > player.rope {
            let rn = d / dist
            player.pos = hp + rn * player.rope
            let vr = player.vel.dot(rn)
            if vr > 0 { player.vel -= rn * vr }
        }
        resolveAirCollisions(prev: prev)
    }

    private mutating func gripStep(_ input: InputFrame) {
        player.gripTimer -= Tuning.dt
        player.vel = .zero
        player.airTime = 0
        if player.jumpBuffer > 0 {
            player.jumpBuffer = 0
            player.gripTimer = 0
            let out = player.gripNormal.x >= 0 ? 1.0 : -1.0
            player.vel = Vec2(out * Tuning.wallJumpOut, Tuning.wallJumpUp)
            player.facing = out > 0 ? 1 : -1
            // Always the full kick: a quick tap must climb as well as a long press.
            player.jumping = false
            player.curl = .jump
            player.controlLock = 0.12
            addFlow(0.2)
            emit(.wallJump)
        } else if player.gripTimer <= 0 || input.down {
            player.gripTimer = 0
            player.vel = player.gripNormal * 40
        }
    }
}
