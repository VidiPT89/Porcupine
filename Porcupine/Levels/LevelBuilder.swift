import Foundation

/// Draws a surface profile like a pen: each call extends the line from where the last one ended.
struct PathTurtle {
    private(set) var points: [Vec2]
    /// Longest straight piece used when sampling curves.
    var step = 14.0

    init(at start: Vec2) {
        points = [start]
    }

    var cursor: Vec2 { points[points.count - 1] }

    mutating func line(to p: Vec2) {
        if p.distance(to: cursor) > 1e-6 { points.append(p) }
    }

    mutating func flat(_ width: Double) {
        line(to: cursor + Vec2(width, 0))
    }

    /// Straight incline.
    mutating func slope(_ run: Double, _ rise: Double) {
        line(to: cursor + Vec2(run, rise))
    }

    /// Smooth S-shaped change of height that starts and ends level.
    mutating func ease(_ run: Double, _ rise: Double) {
        let start = cursor
        let count = max(4, Int((run / step).rounded(.up)))
        for i in 1...count {
            let k = Double(i) / Double(count)
            let s = 0.5 - 0.5 * cos(k * Double.pi)
            line(to: start + Vec2(run * k, rise * s))
        }
    }

    /// A rounded bump (positive height) or dip (negative) that returns to the starting height.
    mutating func hill(_ run: Double, _ height: Double) {
        let start = cursor
        let count = max(6, Int((run / step).rounded(.up)))
        for i in 1...count {
            let k = Double(i) / Double(count)
            let s = 0.5 - 0.5 * cos(k * 2 * Double.pi)
            line(to: start + Vec2(run * k, height * s))
        }
    }

    /// A ramp that curves upward from level ground and ends at `angle` degrees, for launching.
    mutating func launch(radius: Double, angle: Double) {
        arc(radius: radius, from: -90, to: -90 + angle, center: cursor + Vec2(0, radius))
    }

    /// The mirror of `launch`: comes down a curve and ends level. Starts at `angle` degrees of descent.
    mutating func landing(radius: Double, angle: Double) {
        let a0 = -90 - angle
        let rad = a0 * Double.pi / 180
        let center = cursor - Vec2(cos(rad), sin(rad)) * radius
        arc(radius: radius, from: a0, to: -90, center: center)
    }

    /// Ground that curves up into a vertical wall.
    mutating func quarterPipeUp(radius: Double) {
        launch(radius: radius, angle: 90)
    }

    /// Samples an arc of a circle; angles in degrees, counter-clockwise from the +x axis.
    mutating func arc(radius: Double, from a0: Double, to a1: Double, center: Vec2) {
        let sweep = abs(a1 - a0) * Double.pi / 180
        let count = max(3, Int((sweep * radius / step).rounded(.up)))
        for i in 1...count {
            let a = (a0 + (a1 - a0) * Double(i) / Double(count)) * Double.pi / 180
            line(to: center + Vec2(cos(a), sin(a)) * radius)
        }
    }

    /// Vertical wall up (positive) or cliff down (negative).
    mutating func step(_ rise: Double) {
        line(to: cursor + Vec2(0, rise))
    }
}

/// Assembles a `LevelData` from ground pieces and placed objects.
struct LevelBuilder {
    var data: LevelData
    var material: Material
    /// Bottom of every piece of ground until `finish` lowers it below the deepest point.
    private let baseY = -100_000.0
    private var groundChains: [Int] = []
    private var ground: PathTurtle
    /// Every ground profile drawn so far, for looking up the floor height.
    private var traces: [[Vec2]] = []

    init(id: String, world: Int, index: Int, start: Vec2 = .zero, material: Material = .grass) {
        data = LevelData(id: id, world: world, index: index)
        data.start = start + Vec2(96, 0)
        self.material = material
        // A tall block behind the start keeps Pico from running off the left edge.
        ground = PathTurtle(at: start + Vec2(-64, 400))
        ground.flat(64)
        ground.step(-400)
    }

    var cursor: Vec2 { ground.cursor }
    var x: Double { ground.cursor.x }
    var y: Double { ground.cursor.y }

    // MARK: Ground

    mutating func flat(_ width: Double) { ground.flat(width) }
    mutating func slope(_ run: Double, _ rise: Double) { ground.slope(run, rise) }
    mutating func ease(_ run: Double, _ rise: Double) { ground.ease(run, rise) }
    mutating func hill(_ run: Double, _ height: Double) { ground.hill(run, height) }
    mutating func launch(radius: Double, angle: Double) { ground.launch(radius: radius, angle: angle) }
    mutating func landing(radius: Double, angle: Double) { ground.landing(radius: radius, angle: angle) }
    mutating func quarterPipeUp(radius: Double) { ground.quarterPipeUp(radius: radius) }
    mutating func step(_ rise: Double) { ground.step(rise) }

    /// Ends the current piece of ground and starts a new one further right.
    mutating func gap(_ width: Double, rise: Double = 0) {
        let next = cursor + Vec2(width, rise)
        closeGround()
        ground = PathTurtle(at: next)
    }

    private mutating func closeGround() {
        let pts = ground.points
        guard pts.count >= 2 else { return }
        traces.append(pts)
        var poly = pts
        poly.append(Vec2(pts[pts.count - 1].x, baseY))
        poly.append(Vec2(pts[0].x, baseY))
        groundChains.append(data.chains.count)
        data.chains.append(ChainData(points: poly, closed: true, material: material))
    }

    /// A full loop standing on level ground. Adds the run-in and run-out it needs.
    mutating func loop(radius: Double = 96) {
        flat(radius + 24)
        let bottom = cursor
        let center = bottom + Vec2(0, radius)
        let index = data.loops.count
        data.loops.append(LoopData(center: center, radius: radius))
        var entry = PathTurtle(at: bottom)
        entry.step = 11
        entry.arc(radius: radius, from: -90, to: 90, center: center)
        var exit = PathTurtle(at: center + Vec2(0, radius))
        exit.step = 11
        exit.arc(radius: radius, from: 90, to: 270, center: center)
        data.chains.append(ChainData(points: entry.points, closed: false, material: material, kind: .loopEntry, loop: index))
        data.chains.append(ChainData(points: exit.points, closed: false, material: material, kind: .loopExit, loop: index))
        flat(radius + 24)
    }

    /// Height of the ground drawn so far at `x`, or nil over a gap.
    func groundY(at x: Double) -> Double? {
        var best: Double?
        for trace in traces + [ground.points] {
            for i in 0..<(trace.count - 1) {
                let a = trace[i], b = trace[i + 1]
                if b.x - a.x < 1e-9 { continue }
                if x >= a.x && x <= b.x {
                    let yy = a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x)
                    best = max(best ?? -Double.infinity, yy)
                }
            }
        }
        return best
    }

    // MARK: Structures

    /// A solid rectangle with its bottom-left corner at `origin`.
    mutating func box(_ origin: Vec2, width: Double, height: Double, material: Material? = nil, platform: Int = -1) {
        let x0 = origin.x, y0 = origin.y
        let pts = [Vec2(x0, y0 + height), Vec2(x0 + width, y0 + height), Vec2(x0 + width, y0), Vec2(x0, y0)]
        data.chains.append(ChainData(points: pts, closed: true, material: material ?? self.material, platform: platform))
    }

    /// A free-standing piece of ground. The profile is drawn by `build` and given `thickness` below it.
    mutating func island(at origin: Vec2, thickness: Double = 36, material: Material? = nil,
                         _ build: (inout PathTurtle) -> Void) {
        var turtle = PathTurtle(at: origin)
        build(&turtle)
        let top = turtle.points
        guard top.count >= 2 else { return }
        traces.append(top)
        var poly = top
        for p in top.reversed() { poly.append(Vec2(p.x, p.y - thickness)) }
        data.chains.append(ChainData(points: poly, closed: true, material: material ?? self.material))
    }

    /// A thin ledge that can be jumped through from below.
    mutating func ledge(_ origin: Vec2, width: Double, material: Material = .wood) {
        data.chains.append(ChainData(points: [origin, origin + Vec2(width, 0)], closed: false, material: material, kind: .oneWay))
    }

    /// A platform that glides back and forth by `travel`.
    mutating func movingPlatform(_ origin: Vec2, width: Double, travel: Vec2, period: Double, phase: Double = 0) {
        let index = data.platforms.count
        data.platforms.append(PlatformData(origin: origin, travel: travel, period: period, phase: phase))
        box(origin, width: width, height: 16, material: .wood, platform: index)
    }

    // MARK: Objects

    mutating func chestnuts(from start: Vec2, count: Int, step: Vec2 = Vec2(30, 0)) {
        for i in 0..<count { data.chestnuts.append(start + step * Double(i)) }
    }

    /// Chestnuts along a jump arc from `a` to `b` that peaks `height` above the straight line.
    mutating func chestnutArc(from a: Vec2, to b: Vec2, height: Double, count: Int) {
        guard count > 1 else { return }
        for i in 0..<count {
            let k = Double(i) / Double(count - 1)
            data.chestnuts.append(Vec2.lerp(a, b, k) + Vec2(0, height * 4 * k * (1 - k)))
        }
    }

    /// Chestnuts hovering over the ground between two x positions.
    mutating func chestnutsOnGround(from x0: Double, to x1: Double, spacing: Double = 32, lift: Double = 26) {
        var xx = x0
        while xx <= x1 {
            if let gy = groundY(at: xx) { data.chestnuts.append(Vec2(xx, gy + lift)) }
            xx += spacing
        }
    }

    mutating func enemy(_ kind: EnemyKind, at position: Vec2, range: Double = 96, facing: Int = -1) {
        data.enemies.append(EnemyData(kind: kind, position: position, range: range, facing: facing))
    }

    /// Places a walking contraption on the ground at `x`.
    mutating func enemyOnGround(_ kind: EnemyKind, x: Double, range: Double = 96) {
        guard let gy = groundY(at: x) else { return }
        enemy(kind, at: Vec2(x, gy + 16), range: range)
    }

    mutating func checkpoint(x: Double? = nil) {
        let xx = x ?? cursor.x
        data.checkpoints.append(Vec2(xx, groundY(at: xx) ?? cursor.y))
    }

    mutating func spring(at position: Vec2, angle: Double = 90, speed: Double = Tuning.springSpeed) {
        let rad = angle * Double.pi / 180
        data.springs.append(SpringData(position: position, direction: Vec2(cos(rad), sin(rad)), speed: speed))
    }

    mutating func hook(_ position: Vec2) { data.hooks.append(position) }
    mutating func spark(_ position: Vec2) { data.sparks.append(position) }
    mutating func burr(_ position: Vec2) { data.burrs.append(position) }
    mutating func power(_ kind: PowerKind, at position: Vec2) {
        data.powerUps.append(PowerUpData(kind: kind, position: position))
    }
    mutating func hazard(_ kind: HazardKind, _ rect: Rect) { data.hazards.append(HazardData(kind: kind, rect: rect)) }
    mutating func zone(_ kind: ZoneKind, _ rect: Rect, vector: Vec2 = .zero) {
        data.zones.append(ZoneData(kind: kind, rect: rect, vector: vector))
    }
    mutating func decor(_ kind: String, at position: Vec2, scale: Double = 1) {
        data.decor.append(DecorData(kind: kind, position: position, scale: scale))
    }

    /// Places a showdown machine standing on the ground at `x`. The gate stays shut until it is beaten.
    mutating func boss(_ kind: String, x: Double) {
        guard let spec = BossSpec.spec(kind) else { return }
        data.boss = kind
        data.bossHome = Vec2(x, (groundY(at: x) ?? cursor.y) + spec.radius)
    }

    // MARK: Finish

    /// Closes the level: the goal stands at the current cursor and a run-out is added after it.
    mutating func finish(parTime: Double) -> LevelData {
        data.goal = cursor
        flat(520)
        step(400)
        flat(64)
        closeGround()

        var minX = Double.infinity, maxX = -Double.infinity, maxY = -Double.infinity, minY = Double.infinity
        for chain in data.chains {
            for p in chain.points where p.y > baseY + 1 {
                minX = min(minX, p.x); maxX = max(maxX, p.x)
                minY = min(minY, p.y); maxY = max(maxY, p.y)
            }
        }
        for h in data.hooks { maxY = max(maxY, h.y) }
        // Ground reaches well below the deepest floor, so there is always earth under Pico.
        let floor = minY - 700
        for ci in groundChains {
            for pi in data.chains[ci].points.indices where data.chains[ci].points[pi].y <= baseY + 1 {
                data.chains[ci].points[pi].y = floor
            }
        }
        // The view stops at the face of the block behind the start, so the block itself is never seen.
        data.bounds = Rect(minX: max(minX, data.start.x - 96), minY: minY - 160, maxX: maxX, maxY: maxY + 320)
        data.killY = minY - 300
        data.parTime = parTime
        data.medalTimes = [parTime * 1.7, parTime * 1.35, parTime * 1.12, parTime]
        if data.guide.isEmpty {
            data.guide = traces.flatMap { $0 }.sorted { $0.x < $1.x }
        }
        return data
    }
}
