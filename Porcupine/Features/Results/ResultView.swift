import SwiftUI

/// The end of a run: the numbers count up, the Lumes light one by one, and the way on is one tap away.
struct ResultView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let result: RunResult
    let outcome: RunOutcome
    let level: LevelData
    let training: Bool
    let retry: () -> Void
    let next: () -> Void
    let exit: () -> Void

    @State private var progress = 0.0
    @State private var lumesShown = 0

    private var beatTime: Bool { !result.assisted && result.time <= Scoring.lumeTime(level) }
    private var allSparks: Bool { !training && app.save.record(level.id).sparks.allSatisfy { $0 } && !level.sparks.isEmpty }
    private var hasNext: Bool {
        guard let n = LevelCatalog.next(after: level.id) else { return false }
        return LevelCatalog.isUnlocked(n.id, save: app.save)
    }

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            Panel {
                HStack(alignment: .top, spacing: 22) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(verbatim: app.t(.levelComplete))
                            .font(.system(.title2, design: .rounded).weight(.heavy))
                            .foregroundStyle(brand.text)
                            .accessibilityAddTraits(.isHeader)
                        row(app.t(.time), Scoring.timeText(result.time * progress), brand,
                            badge: outcome.newBestTime ? app.t(.newBest) : nil)
                        row(app.t(.chestnuts), "\(Int(Double(result.chestnuts) * progress))", brand)
                        row(app.t(.sparks), "\(result.sparks.filter { $0 }.count) / \(result.sparks.count)", brand)
                        row(app.t(.score), "\(Int(Double(result.score) * progress))", brand)
                        if !training, let medal = outcome.newMedal {
                            HStack(spacing: 6) {
                                Image(systemName: "medal.fill").foregroundStyle(brand.accent)
                                Text(verbatim: Texts.medalName(medal, app.language))
                                    .font(.system(.headline, design: .rounded)).foregroundStyle(brand.text)
                            }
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
                        if !training {
                            lume(0, done: true, app.t(.lumeFinish), brand)
                            lume(1, done: allSparks, app.t(.lumeSparks), brand)
                            lume(2, done: beatTime || app.save.record(level.id).beatTime,
                                 app.t(.lumeTime, Scoring.timeText(Scoring.lumeTime(level))), brand)
                        }
                        Spacer(minLength: 4)
                        BigButton(title: app.t(.retry), icon: "arrow.counterclockwise", kind: .primary, identifier: "result.retry") { retry() }
                        HStack(spacing: 10) {
                            if hasNext && !training {
                                BigButton(title: app.t(.next), icon: "forward.fill", identifier: "result.next") { next() }
                            }
                            BigButton(title: app.t(training ? .exitToHome : .map), icon: training ? "house.fill" : "map.fill",
                                      identifier: "result.exit") { exit() }
                        }
                    }
                    .frame(width: 300, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .onAppear { animate() }
    }

    private func animate() {
        if reduceMotion {
            progress = 1
            lumesShown = 3
            return
        }
        withAnimation(.easeOut(duration: 0.9)) { progress = 1 }
        for i in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 + Double(i) * 0.3) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { lumesShown = i }
                if i == 1 || (i == 2 && allSparks) || (i == 3 && beatTime) { AudioEngine.shared.play(.checkpoint, volume: 0.7) }
            }
        }
    }

    private func row(_ title: String, _ value: String, _ brand: Brand, badge: String? = nil) -> some View {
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
            Text(verbatim: value).font(.system(.title3, design: .rounded).weight(.bold).monospacedDigit()).foregroundStyle(brand.text)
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
