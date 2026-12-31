import SwiftUI

/// Everything that is not the Adventure: Time Trial, Trail of the Day, Endless Run, Showdown Rush and Training.
struct ModesView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme

    private var finished: [LevelInfo] {
        LevelCatalog.levels.filter { app.save.record($0.id).completed }
    }

    var body: some View {
        @Bindable var app = app
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            MenuBackdrop()
            VStack(spacing: 10) {
                ScreenHeader(title: app.t(.modes), identifier: "modes.back") { EmptyView() }
                HStack(alignment: .top, spacing: 12) {
                    Card(title: app.t(.timeTrial), icon: "stopwatch.fill") {
                        hint(app.t(.timeTrialHint), brand)
                        if finished.isEmpty {
                            hint(app.t(.timeTrialEmpty), brand)
                        } else {
                            Toggle(isOn: $app.prefs.showGhost) {
                                Text(verbatim: app.t(.showGhost))
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(brand.text)
                            }
                            .tint(brand.primary)
                            .accessibilityIdentifier("modes.ghost")
                            ScrollView(showsIndicators: false) {
                                VStack(spacing: 8) {
                                    ForEach(finished, id: \.id) { info in
                                        levelRow(info, brand)
                                    }
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    ScrollView(showsIndicators: false) {
                      VStack(spacing: 10) {
                        Card(title: app.t(.dailyTrail), icon: "calendar") {
                            hint(app.t(.dailyHint), brand)
                            HStack {
                                stat(app.t(.streakDays, app.save.dailyStreak(today: app.today)), brand)
                                if let best = app.save.daily.bestTimes[app.today.text] {
                                    stat("\(app.t(.today)): \(Scoring.timeText(best))", brand)
                                }
                                Spacer()
                                play("modes.daily") { app.go(.game(.daily(app.today))) }
                            }
                        }
                        Card(title: app.t(.endlessRun), icon: "wind") {
                            hint(app.t(.endlessHint), brand)
                            HStack {
                                stat("\(app.t(.bestDistance)): \(app.t(.metres, Int(app.save.stats.endlessBest)))", brand)
                                Spacer()
                                play("modes.endless") { app.go(.game(.endless)) }
                            }
                        }
                        Card(title: app.t(.showdownRush), icon: "bolt.fill") {
                            hint(app.t(app.save.rushUnlocked ? .rushHint : .rushLocked), brand)
                            if app.save.rushUnlocked {
                                HStack {
                                    stat("\(app.t(.rushBest)): \(app.save.stats.rushBest > 0 ? Scoring.timeText(app.save.stats.rushBest) : app.t(.noTime))", brand)
                                    Spacer()
                                    play("modes.rush") { app.startRush() }
                                }
                            }
                        }
                        Card(title: app.t(.training), icon: "figure.run") {
                            HStack {
                                hint(app.t(.trainingHint), brand)
                                Spacer()
                                play("modes.training") { app.go(.game(.training)) }
                            }
                        }
                      }
                      .padding(.bottom, 12)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
        }
        .onAppear { AudioEngine.shared.playMusic(.menu) }
    }

    private func hint(_ text: String, _ brand: Brand) -> some View {
        Text(verbatim: text)
            .font(.system(.footnote, design: .rounded))
            .foregroundStyle(brand.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func stat(_ text: String, _ brand: Brand) -> some View {
        Text(verbatim: text)
            .font(.system(.subheadline, design: .rounded).weight(.semibold).monospacedDigit())
            .foregroundStyle(brand.text)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private func play(_ identifier: String, action: @escaping () -> Void) -> some View {
        let brand = Brand(dark: scheme == .dark)
        return Button {
            app.click()
            action()
        } label: {
            Label { Text(verbatim: app.t(.play)) } icon: { Image(systemName: "play.fill") }
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(brand.onPrimary)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .contentShape(Capsule())
        }
        .buttonStyle(RaisedStyle(shape: Capsule(), face: brand.primaryFace, edge: brand.primaryEdge, border: brand.accent.opacity(0.8), depth: 4))
        .accessibilityIdentifier(identifier)
    }

    private func levelRow(_ info: LevelInfo, _ brand: Brand) -> some View {
        let record = app.save.record(info.id)
        return Button {
            app.click()
            app.go(.game(.timeTrial(info.id)))
        } label: {
            HStack(spacing: 10) {
                Text(verbatim: "\(info.world)-\(info.index + 1)")
                    .font(.system(.caption, design: .rounded).weight(.heavy).monospacedDigit())
                    .foregroundStyle(brand.onPrimary)
                    .frame(width: 36, height: 22)
                    .background(brand.primary, in: Capsule())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Texts.levelName(info.id, app.language))
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(brand.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(verbatim: record.bestTime.map { Scoring.timeText($0) } ?? app.t(.noTime))
                        .font(.system(.subheadline, design: .rounded).monospacedDigit())
                        .foregroundStyle(brand.secondaryText)
                }
                Spacer()
                if record.medal != .none {
                    Label { Text(verbatim: Texts.medalName(record.medal, app.language)) } icon: { MedalIcon(medal: record.medal, size: 15) }
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(brand.secondaryText)
                }
                Image(systemName: "play.fill").foregroundStyle(brand.primary)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 52)
            .background(brand.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("modes.trial.\(info.id)")
    }
}
