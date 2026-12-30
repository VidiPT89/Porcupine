import SwiftUI

/// The landscape behind every menu: the sky and hills of a world, drifting slowly, with motes of light.
struct MenuBackdrop: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The world to paint; by default the one of the level chosen on the map.
    var world: Int?

    var body: some View {
        let night = scheme == .dark
        let theme = WorldTheme.make(world: world ?? app.menuWorld, night: night)
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            Canvas { ctx, size in
                let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                draw(&ctx, size: size, theme: theme, time: t)
            }
        }
        // A veil of the brand colour keeps text and cards easy to read over any world.
        .overlay(Brand(dark: night).background.opacity(night ? 0.42 : 0.3))
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ ctx: inout GraphicsContext, size: CGSize, theme: WorldTheme, time: Double) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)),
                 with: .linearGradient(Gradient(colors: [Color(theme.skyTop), Color(theme.skyBottom)]),
                                       startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
        let orb = CGPoint(x: w * 0.78, y: h * 0.24)
        ctx.fill(Path(ellipseIn: CGRect(x: orb.x - 130, y: orb.y - 130, width: 260, height: 260)),
                 with: .radialGradient(Gradient(colors: [Color(theme.orbGlow).opacity(0.55), .clear]), center: orb, startRadius: 10, endRadius: 130))
        ctx.fill(Path(ellipseIn: CGRect(x: orb.x - 34, y: orb.y - 34, width: 68, height: 68)), with: .color(Color(theme.orb)))

        // Far hills drift slowly, near ones faster.
        let count = max(1, theme.hills.count)
        for (i, colour) in theme.hills.enumerated() {
            let depth = CGFloat(i + 1) / CGFloat(count)
            let base = h * (0.5 + 0.38 * depth)
            let drift = CGFloat(time) * (4 + 14 * depth)
            var p = Path()
            p.move(to: CGPoint(x: 0, y: h))
            var x: CGFloat = 0
            while x <= w + 16 {
                let u = (x + drift) / w
                let y = base - sin(u * (3.2 + CGFloat(i) * 1.3) + CGFloat(i) * 2.1) * h * 0.07
                    - sin(u * (7.5 + CGFloat(i)) + CGFloat(i)) * h * 0.025
                p.addLine(to: CGPoint(x: x, y: y))
                x += 16
            }
            p.addLine(to: CGPoint(x: w, y: h))
            p.closeSubpath()
            ctx.fill(p, with: .color(Color(colour)))
        }

        // Motes of light rise and fade, each on its own slow path.
        for i in 0..<22 {
            let seed = Double(i) * 12.9898
            let life = 9.0 + Double(i % 5) * 2.3
            let phase = (time / life + seed).truncatingRemainder(dividingBy: 1)
            let x = (sin(seed * 3.7) * 0.5 + 0.5) * w + CGFloat(sin(time * 0.3 + seed)) * 18
            let y = h * (1.02 - CGFloat(phase) * 0.9)
            let alpha = sin(phase * .pi) * 0.55
            let r = 1.6 + CGFloat(i % 3)
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                     with: .color(Color(theme.orbGlow).opacity(alpha)))
        }
    }
}
