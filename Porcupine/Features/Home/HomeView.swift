import SwiftUI
import SpriteKit

/// The home screen: a living hillside where Pico naps until the player taps Play.
struct HomeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scene: GameScene?
    @State private var input = InputController()
    @State private var leaving = false
    @State private var arrived = false
    @State private var breathing = false

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            brand.background.ignoresSafeArea()
            if let scene {
                SpriteView(scene: scene, preferredFramesPerSecond: 60, options: [.ignoresSiblingOrder])
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            HStack(alignment: .center, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: "Porcupine")
                        .font(.system(size: 58, weight: .black, design: .rounded))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(LinearGradient(colors: [Color(hex: 0xFFD27A), brand.accent, brand.primary], startPoint: .top, endPoint: .bottom))
                        // Stacked hard shadows give the letters thickness, like the buttons.
                        .shadow(color: brand.primaryEdge, radius: 0, y: 2)
                        .shadow(color: brand.primaryEdge, radius: 0, y: 2)
                        .shadow(color: .black.opacity(0.35), radius: 8, y: 6)
                        .rotationEffect(.degrees(-3), anchor: .leading)
                        .scaleEffect(arrived ? 1 : 0.7, anchor: .leading)
                        .opacity(arrived ? 1 : 0)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: app.t(.tagline))
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(brand.text)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .glass(radius: 16, lift: 6)
                        .opacity(arrived ? 1 : 0)
                    Spacer()
                    HStack(spacing: 6) {
                        LumeIcon(lit: true, size: 16)
                        Text(verbatim: "\(app.save.totalLumes) / \(LevelCatalog.levels.count * 3)")
                            .font(.system(.headline, design: .rounded).monospacedDigit())
                            .foregroundStyle(brand.text)
                        ProgressBar(fraction: Double(app.save.totalLumes) / Double(LevelCatalog.levels.count * 3))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .glass(radius: 18, lift: 6)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: "\(app.t(.lumes)): \(app.save.totalLumes)"))
                }
                .padding(.top, 14)
                Spacer(minLength: 20)
                VStack(spacing: 12) {
                    if app.suspended != nil {
                        BigButton(title: app.t(.continueRun), icon: "arrow.uturn.forward", identifier: "home.continue") { app.continueRun() }
                    }
                    BigButton(title: app.t(.play), subtitle: nextLevel.map { "\($0.world)-\($0.index + 1)  \(Texts.levelName($0.id, app.language))" },
                              icon: "play.fill", kind: .primary, identifier: "home.play") { play() }
                        .scaleEffect(breathing ? 1.03 : 1)
                    HStack(spacing: 10) {
                        TileButton(title: app.t(.dailyTrail), icon: "calendar", identifier: "home.daily") { app.go(.game(.daily(app.today))) }
                        TileButton(title: app.t(.modes), icon: "flag.checkered", identifier: "home.modes") { app.go(.modes) }
                        TileButton(title: app.t(.collection), icon: "tshirt.fill", identifier: "home.collection") { app.go(.collection) }
                        TileButton(title: app.t(.records), icon: "trophy.fill", identifier: "home.records") { app.go(.records) }
                    }
                }
                .frame(width: 400)
                .offset(x: arrived ? 0 : 60)
                .opacity(arrived ? 1 : 0)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 12)
            VStack {
                HStack {
                    Spacer()
                    IconButton(icon: "gearshape.fill", label: app.t(.settings), identifier: "home.settings") { app.showSettings = true }
                }
                Spacer()
            }
            .padding(.horizontal, 28)
            .padding(.top, 12)
        }
        .onAppear {
            if scene == nil { makeScene() }
            AudioEngine.shared.playMusic(.menu)
            withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.72).delay(0.1)) { arrived = true }
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { breathing = true }
            }
        }
        .onChange(of: scheme) { _, new in scene?.setNight(new == .dark) }
        .onChange(of: reduceMotion) { _, new in scene?.reducedMotion = new }
    }

    private func makeScene() {
        let s = GameScene(level: MenuRoom.make(), options: RunOptions(invincible: true), night: scheme == .dark, input: input)
        s.asleep = true
        s.reducedMotion = reduceMotion
        s.cameraBias = CGPoint(x: 190, y: 20)
        s.cosmetics = app.cosmetics
        scene = s
    }

    /// The first level of the adventure still to be finished.
    private var nextLevel: LevelInfo? {
        LevelCatalog.levels.first { !app.save.record($0.id).completed }
    }

    private func play() {
        guard !leaving else { return }
        leaving = true
        if let nextLevel { app.selectedLevel = nextLevel.id }
        // Pico wakes with a start before the map opens.
        scene?.asleep = false
        scene?.wake()
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.05 : 0.45)) {
            if app.route == .home { app.go(.map) }
            leaving = false
        }
    }
}
