import SwiftUI

/// A short scene: a few lines over a drawn picture, never longer than eight seconds.
struct Story {
    var lines: [L]
    /// Dawn scenes close a world; night scenes open one.
    var dawn: Bool
    /// The world whose landscape is drawn behind the lines.
    var world = 1

    static let all: [String: Story] = [
        "intro-1": Story(lines: [.storyIntro1a, .storyIntro1b, .storyIntro1c], dawn: false),
        "outro-1": Story(lines: [.storyOutro1a, .storyOutro1b], dawn: true),
        "intro-2": Story(lines: [.storyIntro2a, .storyIntro2b, .storyIntro2c], dawn: false, world: 2),
        "outro-2": Story(lines: [.storyOutro2a, .storyOutro2b], dawn: true, world: 2),
        "intro-3": Story(lines: [.storyIntro3a, .storyIntro3b, .storyIntro3c], dawn: false, world: 3),
        "outro-3": Story(lines: [.storyOutro3a, .storyOutro3b], dawn: true, world: 3),
        "intro-4": Story(lines: [.storyIntro4a, .storyIntro4b, .storyIntro4c], dawn: false, world: 4),
        "outro-4": Story(lines: [.storyOutro4a, .storyOutro4b], dawn: true, world: 4),
        "intro-5": Story(lines: [.storyIntro5a, .storyIntro5b, .storyIntro5c], dawn: false, world: 5),
        "outro-5": Story(lines: [.storyOutro5a, .storyOutro5b], dawn: true, world: 5),
        "intro-6": Story(lines: [.storyIntro6a, .storyIntro6b, .storyIntro6c], dawn: false, world: 6),
        "outro-6": Story(lines: [.storyOutro6a, .storyOutro6b], dawn: true, world: 6),
    ]

    static let duration = 8.0
}

struct StoryView: View {
    let id: String
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date()
    @State private var shown = 0
    @State private var done = false

    private var story: Story { Story.all[id] ?? Story(lines: [], dawn: false) }

    var body: some View {
        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { context in
                let t = reduceMotion ? 3 : context.date.timeIntervalSince(began)
                Canvas { g, size in draw(&g, size: size, time: t) }
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)

            // Keeps the lines readable over the pale dawn scenes.
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Spacer()
                ForEach(Array(story.lines.enumerated()), id: \.offset) { i, line in
                    Text(verbatim: app.t(line))
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 4, y: 1)
                        .fixedSize(horizontal: false, vertical: true)
                        .opacity(i < shown ? 1 : 0)
                }
            }
            .frame(maxWidth: 470, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 34)
            .padding(.bottom, 26)

            VStack {
                HStack {
                    Spacer()
                    Button {
                        app.click()
                        finish()
                    } label: {
                        Label { Text(verbatim: app.t(.skip)) } icon: { Image(systemName: "forward.fill") }
                            .font(.system(.headline, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(.black.opacity(0.35), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("story.skip")
                }
                Spacer()
            }
            .padding(16)
        }
        .task {
            let step = Story.duration / Double(story.lines.count + 1)
            for i in 1...max(1, story.lines.count) {
                try? await Task.sleep(for: .seconds(reduceMotion && i == 1 ? 0.1 : step * 0.8))
                withAnimation(.easeOut(duration: 0.6)) { shown = i }
            }
            try? await Task.sleep(for: .seconds(step * 1.4))
            finish()
        }
        .statusBarHidden()
    }

    private func finish() {
        guard !done else { return }
        done = true
        app.finishStory(id)
    }

    // MARK: Picture

    private func draw(_ g: inout GraphicsContext, size: CGSize, time: Double) {
        let w = size.width, h = size.height
        let dawn = story.dawn
        let sky = dawn ? [Color(hex: 0xF7C98B), Color(hex: 0xE98A5B), Color(hex: 0x5B6E8C)] : [Color(hex: 0x0D1B2A), Color(hex: 0x1B3A4B), Color(hex: 0x2F5D62)]
        g.fill(Path(CGRect(origin: .zero, size: size)),
               with: .linearGradient(Gradient(colors: dawn ? sky.reversed() : sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))

        if !dawn {
            // Stars, fixed by a simple pattern.
            for i in 0..<46 {
                let x = CGFloat((i * 197) % 1000) / 1000 * w
                let y = CGFloat((i * 89) % 500) / 1000 * h
                let twinkle = 0.5 + 0.5 * sin(time * 2 + Double(i))
                g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2.2, height: 2.2)), with: .color(.white.opacity(0.35 + 0.4 * twinkle)))
            }
        }

        let lx = w * 0.74, ly = h * 0.74
        if story.world == 2 {
            town(&g, size: size, time: time)
        } else if story.world > 2 {
            landscape(&g, size: size, time: time)
        } else {
            // Three ranges of hills.
            let tones = dawn ? [Color(hex: 0x8FA7A1), Color(hex: 0x5F8C7A), Color(hex: 0x3E7461)] : [Color(hex: 0x23424A), Color(hex: 0x1A3338), Color(hex: 0x10242A)]
            for (i, tone) in tones.enumerated() {
                var p = Path()
                let base = h * (0.55 + 0.13 * CGFloat(i))
                p.move(to: CGPoint(x: 0, y: h))
                var x: CGFloat = 0
                while x <= w + 20 {
                    let y = base - sin(x / w * (5 + CGFloat(i) * 2) + CGFloat(i) * 1.7) * h * (0.07 - 0.015 * CGFloat(i))
                    p.addLine(to: CGPoint(x: x, y: y))
                    x += 20
                }
                p.addLine(to: CGPoint(x: w, y: h))
                p.closeSubpath()
                g.fill(p, with: .color(tone))
            }

            // The lighthouse of the Lumes on its rock.
            var tower = Path()
            tower.move(to: CGPoint(x: lx - 20, y: ly))
            tower.addLine(to: CGPoint(x: lx - 12, y: ly - 120))
            tower.addLine(to: CGPoint(x: lx + 12, y: ly - 120))
            tower.addLine(to: CGPoint(x: lx + 20, y: ly))
            tower.closeSubpath()
            g.fill(tower, with: .color(Color(hex: dawn ? 0xF7F3EA : 0x6C7A80)))
            g.fill(Path(CGRect(x: lx - 16, y: ly - 80, width: 32, height: 14)), with: .color(Color(hex: dawn ? 0xC2541A : 0x4A3A34)))
            g.fill(Path(CGRect(x: lx - 15, y: ly - 142, width: 30, height: 22)), with: .color(Color(hex: 0x2A2733)))
            var roof = Path()
            roof.move(to: CGPoint(x: lx - 19, y: ly - 142))
            roof.addLine(to: CGPoint(x: lx, y: ly - 162))
            roof.addLine(to: CGPoint(x: lx + 19, y: ly - 142))
            roof.closeSubpath()
            g.fill(roof, with: .color(Color(hex: dawn ? 0xC2541A : 0x4A3A34)))
            let lit = dawn ? 1.0 : max(0, 1 - time / 2.4)
            if lit > 0 {
                let lamp = CGPoint(x: lx, y: ly - 131)
                g.fill(Path(ellipseIn: CGRect(x: lamp.x - 60, y: lamp.y - 60, width: 120, height: 120)),
                       with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE9B0).opacity(0.85 * lit), .clear]), center: lamp, startRadius: 2, endRadius: 60))
                g.fill(Path(ellipseIn: CGRect(x: lamp.x - 8, y: lamp.y - 8, width: 16, height: 16)), with: .color(Color(hex: 0xFFF6D8).opacity(lit)))
                if dawn {
                    var beam = Path()
                    let swing = sin(time * 0.8) * 0.12
                    beam.move(to: lamp)
                    beam.addLine(to: CGPoint(x: lamp.x - w * 0.7, y: lamp.y - h * (0.16 + swing)))
                    beam.addLine(to: CGPoint(x: lamp.x - w * 0.7, y: lamp.y + h * (0.1 - swing)))
                    beam.closeSubpath()
                    g.fill(beam, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE9B0).opacity(0.5), .clear]),
                                                       startPoint: lamp, endPoint: CGPoint(x: lamp.x - w * 0.7, y: lamp.y)))
                }
            }
        }

        // Dr. Pega, the magpie: flying off with the lights, or already small in the distance.
        let progress = min(1, max(0, (time - (dawn ? 0.5 : 1.6)) / 5.5))
        let scale: CGFloat = dawn ? 0.55 - 0.3 * progress : 1.25
        let start = dawn ? CGPoint(x: w * 0.5, y: h * 0.3) : CGPoint(x: lx - 10, y: ly - 150)
        let end = dawn ? CGPoint(x: w * 0.06, y: h * 0.12) : CGPoint(x: w * 0.12, y: h * 0.16)
        let bob = sin(time * 7) * 5
        let at = CGPoint(x: start.x + (end.x - start.x) * progress, y: start.y + (end.y - start.y) * progress + bob)
        if time > (dawn ? 0 : 1.2) { magpie(&g, at: at, scale: scale, flap: sin(time * 11), carrying: !(dawn && story.world == 6)) }
    }

    /// The Tilework Quarter: rows of houses whose street lamps go dark at night and come back at dawn.
    private func town(_ g: inout GraphicsContext, size: CGSize, time: Double) {
        let w = size.width, h = size.height
        let dawn = story.dawn
        let rows: [(base: CGFloat, height: CGFloat, wall: UInt32, roof: UInt32)] = dawn
            ? [(0.62, 0.20, 0xE6D3B8, 0xB8643C), (0.78, 0.24, 0xF2E6D0, 0xC2541A)]
            : [(0.62, 0.20, 0x24333F, 0x1B2630), (0.78, 0.24, 0x1A2630, 0x121B23)]
        for (r, row) in rows.enumerated() {
            let count = 7 + r
            let width = w / CGFloat(count)
            for i in 0...count {
                let x = CGFloat(i) * width - (r == 0 ? width * 0.4 : 0)
                let tall = h * row.height * (0.75 + 0.25 * CGFloat((i * 7 + r * 3) % 4) / 3)
                let top = h * row.base - tall
                g.fill(Path(CGRect(x: x, y: top, width: width + 1, height: h - top)), with: .color(Color(hex: row.wall)))
                var roof = Path()
                roof.move(to: CGPoint(x: x - 4, y: top))
                roof.addLine(to: CGPoint(x: x + width / 2, y: top - width * 0.3))
                roof.addLine(to: CGPoint(x: x + width + 4, y: top))
                roof.closeSubpath()
                g.fill(roof, with: .color(Color(hex: row.roof)))
                // A band of blue tiles under each roof of the front row.
                if r == 1 {
                    g.fill(Path(CGRect(x: x + 6, y: top + 8, width: width - 12, height: 9)),
                           with: .color(Color(hex: 0x2E86C1).opacity(dawn ? 0.9 : 0.35)))
                }
            }
        }
        // Street lamps: they go out one after another at night and light up one after another at dawn.
        let lamps = 5
        for i in 0..<lamps {
            let x = w * (0.14 + 0.18 * CGFloat(i))
            let foot = h * 0.9
            g.fill(Path(CGRect(x: x - 2, y: foot - 78, width: 4, height: 78)), with: .color(Color(hex: 0x15151C)))
            g.fill(Path(CGRect(x: x - 9, y: foot - 94, width: 18, height: 18)), with: .color(Color(hex: 0x2A2733)))
            let moment = 0.6 + Double(i) * 0.45
            let lit = dawn ? min(1, max(0, (time - moment) / 0.5)) : min(1, max(0, 1 - (time - moment) / 0.5))
            if lit > 0 {
                let lamp = CGPoint(x: x, y: foot - 85)
                g.fill(Path(ellipseIn: CGRect(x: lamp.x - 44, y: lamp.y - 44, width: 88, height: 88)),
                       with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE9B0).opacity(0.8 * lit), .clear]), center: lamp, startRadius: 2, endRadius: 44))
                g.fill(Path(ellipseIn: CGRect(x: lamp.x - 6, y: lamp.y - 6, width: 12, height: 12)), with: .color(Color(hex: 0xFFF6D8).opacity(lit)))
            }
        }
    }

    /// Worlds three to six: layers of ground in the colours of the world, and the landmark that holds its Lume.
    private func landscape(_ g: inout GraphicsContext, size: CGSize, time: Double) {
        let w = size.width, h = size.height
        let dawn = story.dawn
        let palettes: [Int: (day: [UInt32], night: [UInt32])] = [
            3: ([0xF7E6E2, 0xEBCFD2, 0xFFFFFF], [0x2C5566, 0x234656, 0x8D9BA6]),
            4: ([0xE4C278, 0xC99A4E, 0xA5762F], [0x4A3A4A, 0x3C2E3C, 0x2E222E]),
            5: ([0x8FC0D4, 0x5E97B5, 0x3E6E8E], [0x24456A, 0x1C3856, 0x152B43]),
            6: ([0xFBE3D6, 0xF2C8C2, 0xD9A6BC], [0x3A3268, 0x2E2854, 0x231E42]),
        ]
        let tones = (dawn ? palettes[story.world]?.day : palettes[story.world]?.night) ?? [0x8FA7A1, 0x5F8C7A, 0x3E7461]
        // The saltpans are flat; everywhere else the ground rolls.
        let swell: CGFloat = story.world == 3 ? 0.012 : 0.06
        for (i, tone) in tones.enumerated() {
            var p = Path()
            let base = h * (0.58 + 0.13 * CGFloat(i))
            p.move(to: CGPoint(x: 0, y: h))
            var x: CGFloat = 0
            while x <= w + 20 {
                let drift = story.world == 6 ? CGFloat(time) * 0.05 * CGFloat(i + 1) : 0
                let y = base - sin(x / w * (5 + CGFloat(i) * 2) + CGFloat(i) * 1.7 + drift) * h * (swell - swell * 0.2 * CGFloat(i))
                p.addLine(to: CGPoint(x: x, y: y))
                x += 20
            }
            p.addLine(to: CGPoint(x: w, y: h))
            p.closeSubpath()
            g.fill(p, with: .color(Color(hex: tone)))
        }
        let lx = w * 0.74, ly = h * 0.74
        // The light goes out as the opening scene begins and is back for the closing one.
        let lit = dawn ? 1.0 : max(0, 1 - time / 2.4)
        func glow(_ at: CGPoint, _ radius: CGFloat) {
            guard lit > 0 else { return }
            g.fill(Path(ellipseIn: CGRect(x: at.x - radius, y: at.y - radius, width: radius * 2, height: radius * 2)),
                   with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE9B0).opacity(0.85 * lit), .clear]), center: at, startRadius: 2, endRadius: radius))
            g.fill(Path(ellipseIn: CGRect(x: at.x - 7, y: at.y - 7, width: 14, height: 14)), with: .color(Color(hex: 0xFFF6D8).opacity(lit)))
        }
        func tower(width: CGFloat, height: CGFloat, colour: UInt32) {
            var t = Path()
            t.move(to: CGPoint(x: lx - width, y: ly))
            t.addLine(to: CGPoint(x: lx - width * 0.6, y: ly - height))
            t.addLine(to: CGPoint(x: lx + width * 0.6, y: ly - height))
            t.addLine(to: CGPoint(x: lx + width, y: ly))
            t.closeSubpath()
            g.fill(t, with: .color(Color(hex: colour)))
        }
        switch story.world {
        case 3:
            // The salt mill: a white tower with four sails, still at night and turning at dawn.
            tower(width: 24, height: 110, colour: dawn ? 0xFFFFFF : 0x7C8A94)
            let hub = CGPoint(x: lx, y: ly - 104)
            let turn = dawn ? time * 0.9 : 0.4
            for k in 0..<4 {
                let a = turn + Double(k) * Double.pi / 2
                var sail = Path()
                sail.move(to: hub)
                sail.addLine(to: CGPoint(x: hub.x + cos(a) * 70, y: hub.y + sin(a) * 70))
                sail.addLine(to: CGPoint(x: hub.x + cos(a + 0.32) * 62, y: hub.y + sin(a + 0.32) * 62))
                sail.closeSubpath()
                g.fill(sail, with: .color(Color(hex: dawn ? 0xF28BA8 : 0x4A5A66)))
            }
            glow(hub, 46)
            // A band of still water mirrors the sky.
            g.fill(Path(CGRect(x: 0, y: h * 0.8, width: w, height: h * 0.05)), with: .color(Color(hex: dawn ? 0xBFE3E6 : 0x1F4A5C).opacity(0.8)))
        case 4:
            // Cork oaks on the plain, and a lamp hung in the biggest one.
            for (i, x) in [0.16, 0.38, 0.9].enumerated() {
                let bx = w * CGFloat(x), by = h * (0.7 + 0.04 * CGFloat(i % 2))
                g.fill(Path(CGRect(x: bx - 5, y: by - 46, width: 10, height: 46)), with: .color(Color(hex: dawn ? 0x8A4B1F : 0x2A1C16)))
                g.fill(Path(ellipseIn: CGRect(x: bx - 38, y: by - 92, width: 76, height: 56)), with: .color(Color(hex: dawn ? 0x4A6B3A : 0x1C2A20)))
            }
            g.fill(Path(CGRect(x: lx - 8, y: ly - 80, width: 16, height: 80)), with: .color(Color(hex: dawn ? 0x8A4B1F : 0x2A1C16)))
            g.fill(Path(ellipseIn: CGRect(x: lx - 70, y: ly - 160, width: 140, height: 96)), with: .color(Color(hex: dawn ? 0x4A6B3A : 0x1C2A20)))
            glow(CGPoint(x: lx + 20, y: ly - 84), 50)
        case 5:
            // A lighthouse on its cliff, and a wave rearing up in front of it.
            var cliff = Path()
            cliff.move(to: CGPoint(x: lx - 110, y: h))
            cliff.addLine(to: CGPoint(x: lx - 70, y: ly - 10))
            cliff.addLine(to: CGPoint(x: lx + 90, y: ly - 20))
            cliff.addLine(to: CGPoint(x: lx + 130, y: h))
            cliff.closeSubpath()
            g.fill(cliff, with: .color(Color(hex: dawn ? 0x8A8F93 : 0x2A3440)))
            tower(width: 18, height: 130, colour: dawn ? 0xF7F3EA : 0x6C7A80)
            g.fill(Path(CGRect(x: lx - 14, y: ly - 90, width: 28, height: 14)), with: .color(Color(hex: dawn ? 0xC2541A : 0x4A3A34)))
            glow(CGPoint(x: lx, y: ly - 138), 60)
            var wave = Path()
            let rise = sin(time * 0.9) * 10
            wave.move(to: CGPoint(x: 0, y: h))
            wave.addLine(to: CGPoint(x: 0, y: h * 0.62 + rise))
            wave.addQuadCurve(to: CGPoint(x: w * 0.3, y: h * 0.4 + rise), control: CGPoint(x: w * 0.16, y: h * 0.36 + rise))
            wave.addQuadCurve(to: CGPoint(x: w * 0.24, y: h * 0.58 + rise), control: CGPoint(x: w * 0.34, y: h * 0.52 + rise))
            wave.addQuadCurve(to: CGPoint(x: w * 0.5, y: h), control: CGPoint(x: w * 0.36, y: h * 0.8))
            wave.closeSubpath()
            g.fill(wave, with: .color(Color(hex: dawn ? 0x3E9DB8 : 0x1B4B66)))
        default:
            // The Great Lantern: a brass tower with a lamp room of glass, standing on the clouds.
            tower(width: 34, height: 170, colour: dawn ? 0xB58A3C : 0x5A4622)
            for k in 0..<4 {
                g.fill(Path(CGRect(x: lx - 30 + CGFloat(k) * 3, y: ly - 36 - CGFloat(k) * 34, width: 60 - CGFloat(k) * 6, height: 6)),
                       with: .color(Color(hex: dawn ? 0xF0D58A : 0x8E7434)))
            }
            g.fill(Path(roundedRect: CGRect(x: lx - 26, y: ly - 214, width: 52, height: 46), cornerRadius: 8),
                   with: .color(Color(hex: dawn ? 0xE4F6F7 : 0x2A2733)))
            var cap = Path()
            cap.move(to: CGPoint(x: lx - 32, y: ly - 214))
            cap.addLine(to: CGPoint(x: lx, y: ly - 244))
            cap.addLine(to: CGPoint(x: lx + 32, y: ly - 214))
            cap.closeSubpath()
            g.fill(cap, with: .color(Color(hex: dawn ? 0x8E6A2A : 0x3A2E16)))
            glow(CGPoint(x: lx, y: ly - 191), 80)
        }
    }

    private func magpie(_ g: inout GraphicsContext, at p: CGPoint, scale s: CGFloat, flap: Double, carrying: Bool) {
        func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: p.x + x * s, y: p.y + y * s, width: w * s, height: h * s)
        }
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: p.x + x * s, y: p.y + y * s) }
        let black = Color(hex: 0x15151C), blue = Color(hex: 0x1F4E79), white = Color(hex: 0xF7F3EA)

        if carrying {
            // A sack of stolen lights hangs from his feet.
            for (i, dx) in [-6.0, 4.0, 13.0].enumerated() {
                let c = point(CGFloat(dx), 34 + CGFloat(i % 2) * 5)
                g.fill(Path(ellipseIn: CGRect(x: c.x - 14 * s, y: c.y - 14 * s, width: 28 * s, height: 28 * s)),
                       with: .radialGradient(Gradient(colors: [Color(hex: 0xFFE9B0).opacity(0.9), .clear]), center: c, startRadius: 1, endRadius: 14 * s))
                g.fill(Path(ellipseIn: CGRect(x: c.x - 3.5 * s, y: c.y - 3.5 * s, width: 7 * s, height: 7 * s)), with: .color(Color(hex: 0xFFF6D8)))
            }
        }
        // Long tail, trailing behind (he flies to the left).
        var tail = Path()
        tail.move(to: point(18, -2))
        tail.addLine(to: point(64, -10))
        tail.addLine(to: point(60, 2))
        tail.addLine(to: point(18, 8))
        tail.closeSubpath()
        g.fill(tail, with: .color(blue))
        g.fill(Path(ellipseIn: rect(-18, -12, 44, 26)), with: .color(black))
        g.fill(Path(ellipseIn: rect(-10, 0, 26, 14)), with: .color(white))
        // Wing, beating.
        var wing = Path()
        let lift = CGFloat(flap) * 22
        wing.move(to: point(-6, -6))
        wing.addQuadCurve(to: point(26, -8 - lift), control: point(8, -30 - lift))
        wing.addLine(to: point(16, 0))
        wing.closeSubpath()
        g.fill(wing, with: .color(blue))
        g.fill(Path(ellipseIn: rect(-30, -20, 20, 20)), with: .color(black))
        var beak = Path()
        beak.move(to: point(-29, -13))
        beak.addLine(to: point(-44, -8))
        beak.addLine(to: point(-28, -6))
        beak.closeSubpath()
        g.fill(beak, with: .color(Color(hex: 0x3A3331)))
        // His monocle catches the light.
        g.fill(Path(ellipseIn: rect(-25, -15, 6, 6)), with: .color(white))
        g.stroke(Path(ellipseIn: rect(-27, -17, 10, 10)), with: .color(Color(hex: 0xF2C94C)), lineWidth: 1.6 * s)
    }
}
