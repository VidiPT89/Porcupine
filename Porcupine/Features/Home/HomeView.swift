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
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: "Porcupine")
                        .font(.system(size: 50, weight: .heavy, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [brand.accent, brand.primary], startPoint: .leading, endPoint: .trailing))
                        .shadow(color: .black.opacity(0.3), radius: 6, y: 3)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: app.t(.tagline))
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(brand.text)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(brand.surface.opacity(0.75), in: Capsule())
                    Spacer()
                }
                .padding(.top, 18)
                Spacer(minLength: 20)
                VStack(spacing: 10) {
                    if app.suspended != nil {
                        BigButton(title: app.t(.continueRun), icon: "arrow.uturn.forward", identifier: "home.continue") { app.continueRun() }
                    }
                    BigButton(title: app.t(.play), icon: "play.fill", kind: .primary, identifier: "home.play") { play() }
                    HStack(spacing: 10) {
                        BigButton(title: app.t(.dailyTrail), icon: "calendar", identifier: "home.daily") { app.go(.game(.daily(app.today))) }
                        BigButton(title: app.t(.modes), icon: "flag.checkered", identifier: "home.modes") { app.go(.modes) }
                    }
                    HStack(spacing: 10) {
                        BigButton(title: app.t(.collection), icon: "tshirt.fill", identifier: "home.collection") { app.go(.collection) }
                        BigButton(title: app.t(.records), icon: "trophy.fill", identifier: "home.records") { app.go(.records) }
                    }
                    BigButton(title: app.t(.settings), icon: "gearshape.fill", identifier: "home.settings") { app.showSettings = true }
                }
                .frame(width: 400)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 12)
        }
        .onAppear {
            if scene == nil { makeScene() }
            AudioEngine.shared.playMusic(.menu)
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

    private func play() {
        guard !leaving else { return }
        leaving = true
        // Pico wakes with a start before the map opens.
        scene?.asleep = false
        scene?.wake()
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.05 : 0.45)) {
            if app.route == .home { app.go(.map) }
            leaving = false
        }
    }
}
