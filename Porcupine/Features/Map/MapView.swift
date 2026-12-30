import SwiftUI

/// The Adventure map: one illustrated card per world, whose lighthouse lights up when the world is cleared.
struct MapView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme

    private var worlds: [Int] {
        Array(Set(LevelCatalog.levels.map(\.world))).sorted()
    }

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            MenuBackdrop()
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    IconButton(icon: "chevron.left", label: app.t(.back), identifier: "map.back", back: true) { app.go(.home) }
                    Text(verbatim: app.t(.adventure))
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .foregroundStyle(brand.text)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    HStack(spacing: 6) {
                        LumeIcon(lit: true, size: 18)
                        Text(verbatim: "\(app.save.totalLumes) / \(LevelCatalog.levels.count * 3)")
                            .font(.system(.headline, design: .rounded).monospacedDigit())
                            .foregroundStyle(brand.text)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .glass(radius: 22, lift: 8)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: "\(app.t(.lumes)): \(app.save.totalLumes)"))
                }
                HStack(alignment: .top, spacing: 16) {
                    ScrollViewReader { proxy in
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(worlds, id: \.self) { world in
                                    WorldCard(world: world).id(world)
                                }
                            }
                            // Room for the shadows of the cards, which the scroll view would cut.
                            .padding(.top, 6).padding(.bottom, 28).padding(.leading, 18).padding(.trailing, 40)
                        }
                        // Cards fade out as they slide under the level card instead of being sliced.
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.035), .init(color: .black, location: 0.9),
                                                     .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
                        .onAppear { proxy.scrollTo(app.menuWorld, anchor: .leading) }
                    }
                    if let id = app.selectedLevel, let level = LevelCatalog.level(id) {
                        LevelCard(level: level)
                            .frame(width: 290)
                            .transition(.opacity)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
        }
        .onAppear { AudioEngine.shared.playMusic(.menu) }
    }
}

private struct WorldCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let world: Int

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        let levels = LevelCatalog.levels(inWorld: world)
        let cleared = levels.allSatisfy { app.save.record($0.id).completed }
        VStack(alignment: .leading, spacing: 10) {
            WorldBanner(world: world, lit: cleared, night: scheme == .dark)
                .frame(height: 118)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)
            Text(verbatim: Texts.worldName(world, app.language))
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(brand.text)
            HStack(spacing: 12) {
                ForEach(levels, id: \.id) { info in
                    LevelNode(info: info)
                }
            }
        }
        .padding(14)
        .frame(width: 300, alignment: .leading)
        .glass(radius: 24, lift: 12)
    }
}

private struct LevelNode: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let info: LevelInfo

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        let open = LevelCatalog.isUnlocked(info.id, save: app.save)
        let record = app.save.record(info.id)
        let selected = app.selectedLevel == info.id
        Button {
            app.click()
            withAnimation(.easeInOut(duration: 0.2)) { app.selectedLevel = info.id }
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    Circle().fill(selected ? brand.primary : brand.background)
                    Circle().strokeBorder(selected ? brand.accent : brand.outline, lineWidth: 2)
                    if open {
                        Text(verbatim: "\(info.index + 1)")
                            .font(.system(.title2, design: .rounded).weight(.heavy))
                            .foregroundStyle(selected ? brand.onPrimary : brand.text)
                    } else {
                        Image(systemName: "lock.fill").foregroundStyle(brand.secondaryText)
                    }
                }
                .frame(width: 58, height: 58)
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { i in LumeIcon(lit: i < record.lumes, size: 11) }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .disabled(!open)
        .accessibilityLabel(Text(verbatim: open
            ? "\(Texts.levelName(info.id, app.language)), \(app.t(.lumes)) \(record.lumes)"
            : "\(Texts.levelName(info.id, app.language)), \(app.t(.locked))"))
        .accessibilityIdentifier("map.level.\(info.id)")
    }
}

private struct LevelCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    let level: LevelData

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        let record = app.save.record(level.id)
        let open = LevelCatalog.isUnlocked(level.id, save: app.save)
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: "\(level.world)-\(level.index + 1)  \(Texts.levelName(level.id, app.language))")
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .foregroundStyle(brand.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { i in LumeIcon(lit: i < record.lumes, size: 24) }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(app.t(.lumes)): \(record.lumes)"))
                row(app.t(.bestTime), record.bestTime.map(Scoring.timeText) ?? app.t(.noTime), brand)
                row(app.t(.timeToBeat), Scoring.timeText(Scoring.lumeTime(level)), brand)
                HStack {
                    Text(verbatim: app.t(.sparksFound)).font(.system(.subheadline, design: .rounded)).foregroundStyle(brand.secondaryText)
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach(0..<level.sparks.count, id: \.self) { i in
                            SparkIcon(found: i < record.sparks.count && record.sparks[i])
                        }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(app.t(.sparksFound)): \(record.sparks.filter { $0 }.count)"))
                BigButton(title: open ? app.t(.start) : app.t(.locked), icon: open ? "play.fill" : "lock.fill", kind: .primary,
                          identifier: "map.start") {
                    if open { app.startAdventure(level.id) }
                }
                .disabled(!open)
                .opacity(open ? 1 : 0.5)
            }
        }
    }

    private func row(_ title: String, _ value: String, _ brand: Brand) -> some View {
        HStack {
            Text(verbatim: title).font(.system(.subheadline, design: .rounded)).foregroundStyle(brand.secondaryText)
            Spacer()
            Text(verbatim: value).font(.system(.headline, design: .rounded).monospacedDigit()).foregroundStyle(brand.text)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A small painting of a world: sky, ridges and its lighthouse.
struct WorldBanner: View {
    let world: Int
    let lit: Bool
    let night: Bool

    var body: some View {
        let theme = WorldTheme.make(world: world, night: night)
        TimelineView(.animation(minimumInterval: 1.0 / 20)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                ctx.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [Color(theme.skyTop), Color(theme.skyBottom)]),
                                               startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                ctx.fill(Path(ellipseIn: CGRect(x: size.width * 0.72, y: size.height * 0.12, width: 26, height: 26)), with: .color(Color(theme.orb)))
                for (i, colour) in theme.hills.enumerated() {
                    var p = Path()
                    let base = size.height * (0.5 + 0.12 * CGFloat(i))
                    p.move(to: CGPoint(x: 0, y: size.height))
                    var x: CGFloat = 0
                    while x <= size.width + 8 {
                        let y = base + sin(x * 0.02 + CGFloat(i) * 1.7 + CGFloat(world)) * 12 + sin(x * 0.047 + CGFloat(i)) * 6
                        p.addLine(to: CGPoint(x: x, y: y))
                        x += 8
                    }
                    p.addLine(to: CGPoint(x: size.width, y: size.height))
                    p.closeSubpath()
                    ctx.fill(p, with: .color(Color(colour)))
                }
                // The lighthouse, the Lume of this world.
                let bx = size.width * 0.24, by = size.height * 0.74
                var tower = Path()
                tower.move(to: CGPoint(x: bx - 9, y: by))
                tower.addLine(to: CGPoint(x: bx - 6, y: by - 46))
                tower.addLine(to: CGPoint(x: bx + 6, y: by - 46))
                tower.addLine(to: CGPoint(x: bx + 9, y: by))
                tower.closeSubpath()
                ctx.fill(tower, with: .color(Color(hex: night ? 0xC9BBAD : 0xFBF5EC)))
                ctx.fill(Path(CGRect(x: bx - 8, y: by - 30, width: 16, height: 7)), with: .color(Color(hex: 0xC2541A)))
                ctx.fill(Path(roundedRect: CGRect(x: bx - 8, y: by - 60, width: 16, height: 14), cornerRadius: 3),
                         with: .color(Color(hex: lit ? 0xFFE9B0 : 0x4A3F3A)))
                var roof = Path()
                roof.move(to: CGPoint(x: bx - 10, y: by - 60))
                roof.addLine(to: CGPoint(x: bx, y: by - 70))
                roof.addLine(to: CGPoint(x: bx + 10, y: by - 60))
                roof.closeSubpath()
                ctx.fill(roof, with: .color(Color(hex: 0x4A3024)))
                if lit {
                    let pulse = 0.5 + 0.2 * sin(t * 2)
                    ctx.fill(Path(ellipseIn: CGRect(x: bx - 34, y: by - 87, width: 68, height: 68)),
                             with: .radialGradient(Gradient(colors: [Color(hex: 0xF5B041).opacity(pulse), .clear]),
                                                   center: CGPoint(x: bx, y: by - 53), startRadius: 2, endRadius: 34))
                }
            }
        }
    }
}
