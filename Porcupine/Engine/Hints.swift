/// Something just ahead that a first-time player may not know how to use.
enum Hint: String, CaseIterable {
    case ring, climb
}

extension GameWorld {
    /// The hint for what lies just ahead of Pico, if anything does. Cheap enough to ask a few times a second.
    func hintAhead() -> Hint? {
        let p = player.pos
        let side = Double(player.facing)
        if !player.hooked, level.hooks.contains(where: { ($0.x - p.x) * side > 40 && ($0.x - p.x) * side < 380 && abs($0.y - p.y) < 320 }) {
            return .ring
        }
        if !player.isGripping {
            let wall = terrain.segments.contains { s in
                guard s.material.isGrippable, s.platform < 0, abs(s.n.y) < 0.35 else { return false }
                let ahead = (s.a.x - p.x) * side
                let low = min(s.a.y, s.b.y), high = max(s.a.y, s.b.y)
                return ahead > 30 && ahead < 260 && high - low > 200 && low < p.y + 140 && high > p.y
            }
            if wall { return .climb }
        }
        return nil
    }
}
