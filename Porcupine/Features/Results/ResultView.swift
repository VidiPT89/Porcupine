import SwiftUI

/// The end of a run: the numbers count up, the Lumes light one by one, and the way on is one tap away.
struct ResultView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let result: RunResult
    let outcome: RunOutcome
    let level: LevelData
    let mode: RunMode
    /// Metres covered, for the Endless Run.
    let distance: Double
    let newBest: Bool
    /// The time of the ghost that was raced, in Time Trial.
    let ghostTime: Double?
    let retry: () -> Void
    let next: () -> Void
    let exit: () -> Void

    @State private var progress = 0.0
    @State private var lumesShown = 0

    private var hasLumes: Bool {
        switch mode {
        case .adventure, .timeTrial: return true
        default: return false
        }
    }

    private var isAdventure: Bool {
        if case .adventure = mode { return true }
        return false
    }

    private var beatTime: Bool { !result.assisted && result.time <= Scoring.lumeTime(level) }
    private var allSparks: Bool { hasLumes && app.save.record(level.id).sparks.allSatisfy { $0 } && !level.sparks.isEmpty }
    private var hasNext: Bool {
        guard isAdventure, let n = LevelCatalog.next(after: level.id) else { return false }
        return LevelCatalog.isUnlocked(n.id, save: app.save)
    }

    private var title: String {
        switch mode {
        case .daily: return app.t(.dailyDone)
        case .rush: return app.t(.rushDone)
        case .endless: return app.t(distance < Double(level.goal.x - level.start.x) / Tuning.tile - 10 ? .caughtTitle : .runOver)
        default: return app.t(.levelComplete)
        }
    }

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            Panel {
                HStack(alignment: .top, spacing: 22) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(verbatim: title)
                            .font(.system(.title2, design: .rounded).weight(.heavy))
                            .foregroundStyle(brand.text)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                            .accessibilityAddTraits(.isHeader)
                        if mode == .endless {
                            row(app.t(.distance), brand, badge: newBest ? app.t(.newBest) : nil) { app.t(.metres, Int(distance * $0)) }
                            row(app.t(.bestDistance), app.t(.metres, Int(app.save.stats.endlessBest)), brand)
                        }
                        row(app.t(.time), brand, badge: newBest && mode != .endless ? app.t(.newBest) : nil) {
                            Scoring.timeText(result.time * $0)
                        }
                        if let ghostTime {
                            let gap = result.time - ghostTime
                            row(app.t(.ghost), (gap <= 0 ? "\u{2212}" : "+") + Texts.seconds(gap, app.language), brand)
                        }
                        row(app.t(.chestnuts), brand) { "\(Int((Double(result.chestnuts) * $0).rounded()))" }
                        if !result.sparks.isEmpty {
                            row(app.t(.sparks), "\(result.sparks.filter { $0 }.count) / \(result.sparks.count)", brand)
                        }
                        if case .daily = mode {
                            row(app.t(.streakNow), "\(app.save.dailyStreak(today: app.today))", brand)
                        } else if case .rush = mode {
                            row(app.t(.rushBest), app.save.stats.rushBest > 0 ? Scoring.timeText(app.save.stats.rushBest) : app.t(.noTime), brand)
                        } else if mode != .endless {
                            row(app.t(.score), brand) { "\(Int((Double(result.score) * $0).rounded()))" }
                        }
                        if hasLumes, let medal = outcome.newMedal {
                            HStack(spacing: 6) {
                                Image(systemName: "medal.fill").foregroundStyle(brand.accent)
                                Text(verbatim: Texts.medalName(medal, app.language))
                                    .font(.system(.headline, design: .rounded)).foregroundStyle(brand.text)
                            }
                        }
                        // The left column has the room; more than two would push the buttons off a small screen.
                        ForEach(app.freshAchievements.prefix(2), id: \.id) { a in
                            HStack(spacing: 6) {
                                Image(systemName: "rosette").foregroundStyle(brand.accent)
                                Text(verbatim: app.t(.newAchievement, app.t(a.name)))
                                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                                    .foregroundStyle(brand.text)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        if result.assisted {
                            Text(verbatim: app.t(.assistedNote))
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(brand.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(width: 250, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10) {
                        if hasLumes {
                            lume(0, done: true, app.t(.lumeFinish), brand)
                            lume(1, done: allSparks, app.t(.lumeSparks), brand)
                            lume(2, done: beatTime || app.save.record(level.id).beatTime,
                                 app.t(.lumeTime, Scoring.timeText(Scoring.lumeTime(level))), brand)
                        }
                        Spacer(minLength: 4)
                        // The way on is the big button; where there is none, trying again is.
                        if hasNext {
                            BigButton(title: app.t(.next), icon: "forward.fill", kind: .primary, identifier: "result.next") { next() }
                        } else {
                            BigButton(title: app.t(.retry), icon: "arrow.counterclockwise", kind: .primary, identifier: "result.retry") { retry() }
                        }
                        HStack(spacing: 10) {
                            if hasNext {
                                BigButton(title: app.t(.retry), icon: "arrow.counterclockwise", identifier: "result.retry") { retry() }
                            }
                            BigButton(title: app.t(isAdventure ? .map : .exitToHome), icon: isAdventure ? "map.fill" : "xmark",
                                      identifier: "result.exit") { exit() }
                        }
                    }
                    .frame(width: 300, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .largeScreen()
            if celebrates && !reduceMotion {
                Celebration(colours: [brand.accent, brand.primary, Color(hex: 0xFFE9B0), .white])
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .task { await animate() }
    }

    /// A finished level, a medal or a record deserves sparks; being caught by the storm does not.
    private var celebrates: Bool {
        if case .endless = mode { return newBest }
        return true
    }

    /// Runs as a task so the chimes stop if the card is left before they have all played.
    private func animate() async {
        if reduceMotion {
            progress = 1
            lumesShown = 3
            return
        }
        withAnimation(.easeOut(duration: 0.9)) { progress = 1 }
        guard hasLumes else { return }
        do { try await Task.sleep(for: .seconds(0.5)) } catch { return }
        for i in 1...3 {
            do { try await Task.sleep(for: .seconds(0.3)) } catch { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { lumesShown = i }
            if i == 1 || (i == 2 && allSparks) || (i == 3 && beatTime) { AudioEngine.shared.play(.checkpoint, volume: 0.7) }
        }
    }

    private func row(_ title: String, _ value: String, _ brand: Brand) -> some View {
        row(title, brand) { _ in value }
    }

    /// A row whose number counts up as the card appears.
    private func row(_ title: String, _ brand: Brand, badge: String? = nil, value: @escaping (Double) -> String) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: title).font(.system(.subheadline, design: .rounded)).foregroundStyle(brand.secondaryText)
            Spacer()
            if let badge {
                Text(verbatim: badge)
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundStyle(brand.onPrimary)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(brand.primary, in: Capsule())
            }
            CountingText(progress: progress, text: value)
                .font(.system(.title3, design: .rounded).weight(.bold).monospacedDigit()).foregroundStyle(brand.text)
        }
        .accessibilityElement(children: .combine)
    }

    private func lume(_ index: Int, done: Bool, _ text: String, _ brand: Brand) -> some View {
        HStack(spacing: 8) {
            LumeIcon(lit: done && lumesShown > index, size: 22)
                .scaleEffect(done && lumesShown > index ? 1 : 0.8)
            Text(verbatim: text)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(done ? brand.text : brand.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(text): \(app.t(done ? .on : .off))"))
    }
}

/// A burst of sparks from the top of the card, which fall and fade in under two seconds.
private struct Celebration: View {
    let colours: [Color]
    @State private var start = Date()
    @State private var over = false

    var body: some View {
        // Paused once the last spark has faded, so an open card costs nothing.
        TimelineView(.animation(paused: over)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSince(start)
                guard t < 2.2 else { return }
                let origin = CGPoint(x: size.width / 2, y: size.height * 0.16)
                for i in 0..<70 {
                    let seed = Double(i) * 12.9898
                    let angle = (sin(seed) * 0.5 + 0.5) * Double.pi * 2
                    let speed = 150 + (sin(seed * 2.7) * 0.5 + 0.5) * 330
                    let life = 1.2 + (sin(seed * 5.1) * 0.5 + 0.5) * 0.9
                    guard t < life else { continue }
                    let x = origin.x + cos(angle) * speed * t
                    let y = origin.y + sin(angle) * speed * t * 0.7 + 260 * t * t
                    let r = 2.5 + CGFloat(i % 4)
                    let fade = 1 - t / life
                    ctx.opacity = fade
                    if i % 3 == 0 {
                        // Every third spark is a four-pointed glint.
                        var star = Path()
                        star.move(to: CGPoint(x: x, y: y - r * 2))
                        star.addQuadCurve(to: CGPoint(x: x + r * 2, y: y), control: CGPoint(x: x, y: y))
                        star.addQuadCurve(to: CGPoint(x: x, y: y + r * 2), control: CGPoint(x: x, y: y))
                        star.addQuadCurve(to: CGPoint(x: x - r * 2, y: y), control: CGPoint(x: x, y: y))
                        star.addQuadCurve(to: CGPoint(x: x, y: y - r * 2), control: CGPoint(x: x, y: y))
                        ctx.fill(star, with: .color(colours[i % colours.count]))
                    } else {
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(colours[i % colours.count]))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .task {
            try? await Task.sleep(for: .seconds(2.3))
            over = true
        }
    }
}

/// Text that follows an animated value, so a number counts up instead of fading from zero to its total.
private struct CountingText: View, Animatable {
    var progress: Double
    let text: (Double) -> String

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Text(verbatim: text(progress))
    }
}
