import SwiftUI

/// Best times, lifetime numbers and achievements.
struct RecordsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        let save = app.save
        ZStack {
            brand.background.ignoresSafeArea()
            VStack(spacing: 10) {
                ScreenHeader(title: app.t(.records), identifier: "records.back") {
                    Text(verbatim: "\(save.achievements.count) / \(Achievements.all.count)")
                        .font(.system(.headline, design: .rounded).monospacedDigit())
                        .foregroundStyle(brand.text)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(brand.surface, in: Capsule())
                        .accessibilityLabel(Text(verbatim: "\(app.t(.achievements)): \(save.achievements.count) / \(Achievements.all.count)"))
                }
                HStack(alignment: .top, spacing: 12) {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            Card(title: app.t(.records), icon: "trophy.fill") {
                                ForEach(LevelCatalog.levels, id: \.id) { info in
                                    let r = save.record(info.id)
                                    line(Texts.levelName(info.id, app.language),
                                         r.bestTime.map { Scoring.timeText($0) } ?? app.t(.noTime),
                                         brand, note: r.medal == .none ? nil : Texts.medalName(r.medal, app.language))
                                }
                                line(app.t(.endlessRun), app.t(.metres, Int(save.stats.endlessBest)), brand)
                                line(app.t(.showdownRush), save.stats.rushBest > 0 ? Scoring.timeText(save.stats.rushBest) : app.t(.noTime), brand)
                                line(app.t(.statStreak), "\(save.daily.bestStreak)", brand)
                            }
                            Card(title: app.t(.statPlayTime), icon: "chart.bar.fill") {
                                line(app.t(.statLumes), "\(save.totalLumes) / \(LevelCatalog.levels.count * 3)", brand)
                                line(app.t(.statSparks), "\(save.totalSparks) / \(LevelCatalog.levels.count * 3)", brand)
                                line(app.t(.statChestnuts), "\(save.stats.chestnuts)", brand)
                                line(app.t(.statContraptions), "\(save.stats.defeated)", brand)
                                line(app.t(.statRuns), "\(save.stats.runs)", brand)
                                line(app.t(.statBestFlow), "x\(save.stats.bestFlow)", brand)
                                line(app.t(.statPlayTime), "\(Int(save.stats.playTime / 60)) min", brand)
                            }
                        }
                        .padding(.bottom, 12)
                    }
                    ScrollView(showsIndicators: false) {
                        Card(title: app.t(.achievements), icon: "rosette") {
                            ForEach(Achievements.all, id: \.id) { a in
                                achievement(a, earned: save.achievements.contains(a.id), brand)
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

    private func line(_ title: String, _ value: String, _ brand: Brand, note: String? = nil) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: title)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(brand.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer()
            if let note {
                Text(verbatim: note)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(brand.accent)
            }
            Text(verbatim: value)
                .font(.system(.headline, design: .rounded).monospacedDigit())
                .foregroundStyle(brand.text)
        }
        .frame(minHeight: 24)
        .accessibilityElement(children: .combine)
    }

    private func achievement(_ a: Achievement, earned: Bool, _ brand: Brand) -> some View {
        HStack(spacing: 10) {
            Image(systemName: earned ? "rosette" : "circle.dashed")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(earned ? brand.accent : brand.secondaryText.opacity(0.6))
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: app.t(a.name))
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(earned ? brand.text : brand.secondaryText)
                Text(verbatim: a.requirement.text(app.language))
                    .font(.system(.caption, design: .rounded))
                    .foregroundStyle(brand.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: 36)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(app.t(a.name)). \(a.requirement.text(app.language)). \(app.t(earned ? .earned : .lockedItem))"))
    }
}
