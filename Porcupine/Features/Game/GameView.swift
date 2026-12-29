import SwiftUI
import SpriteKit

/// What the HUD shows. Updated by the scene only when a value changes.
@Observable
final class GameSession: GameSceneDelegate {
    var quills = Tuning.maxQuills
    var chestnuts = 0
    var tenths = 0
    var flowLevel = 1
    var flowFraction = 0.0
    var sparks: [Bool] = []
    var finished = false
    var paused = false

    func gameScene(_ scene: GameScene, didEmit event: GameEvent) {}

    func gameSceneDidUpdate(_ scene: GameScene) {
        let w = scene.world
        if quills != w.player.quills { quills = w.player.quills }
        if chestnuts != w.chestnuts { chestnuts = w.chestnuts }
        let t = Int(w.time * 10)
        if tenths != t { tenths = t }
        if flowLevel != w.flowLevel { flowLevel = w.flowLevel }
        let f = (w.flowFraction * 20).rounded() / 20
        if flowFraction != f { flowFraction = f }
        if sparks != w.sparkTaken { sparks = w.sparkTaken }
        if finished != w.finished { finished = w.finished }
    }
}

struct GameView: View {
    let level: LevelData
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var session = GameSession()
    @State private var input = InputController()
    @State private var scene: GameScene?
    @State private var generation = 0

    var body: some View {
        let brand = Brand(dark: colorScheme == .dark)
        ZStack {
            brand.background.ignoresSafeArea()
            if let scene {
                SpriteView(scene: scene, preferredFramesPerSecond: 120, options: [.ignoresSiblingOrder])
                    .id(generation)
                    .ignoresSafeArea()
            }
            if !input.controllerConnected {
                TouchControlsView(input: input, brand: brand)
                    .zIndex(1)
            }
            HUDView(session: session, brand: brand)
                .zIndex(2)
        }
        .background(GeometryReader { geo in
            Color.clear.onAppear { input.safeArea = geo.safeAreaInsets }
                .onChange(of: geo.safeAreaInsets) { _, new in input.safeArea = new }
        })
        .onAppear { if scene == nil { start() } }
        .onChange(of: colorScheme) { _, new in scene?.setNight(new == .dark) }
        .onChange(of: reduceMotion) { _, new in scene?.reducedMotion = new }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func start() {
        let s = GameScene(level: level, options: RunOptions(), night: colorScheme == .dark, input: input)
        s.feedback = session
        s.reducedMotion = reduceMotion
        scene = s
        generation += 1
    }
}

/// Quills, chestnuts, time and flow, kept small and clear of the notch and Dynamic Island.
struct HUDView: View {
    let session: GameSession
    let brand: Brand

    var body: some View {
        VStack {
            HStack(alignment: .top, spacing: 14) {
                HStack(spacing: 5) {
                    ForEach(0..<Tuning.maxQuills, id: \.self) { i in
                        QuillShape()
                            .fill(i < session.quills ? brand.accent : brand.text.opacity(0.22))
                            .frame(width: 9, height: 24)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: "\(session.quills)"))

                HStack(spacing: 5) {
                    Image(systemName: "leaf.fill").foregroundStyle(brand.accent)
                    Text(verbatim: "\(session.chestnuts)")
                        .font(.system(.headline, design: .rounded).monospacedDigit())
                        .foregroundStyle(brand.text)
                }
                Spacer()
                Text(verbatim: timeText)
                    .font(.system(.headline, design: .rounded).monospacedDigit())
                    .foregroundStyle(brand.text)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(brand.surface.opacity(0.72), in: Capsule())
            .padding(.horizontal, 18)
            .padding(.top, 8)
            Spacer()
        }
        .allowsHitTesting(false)
    }

    private var timeText: String {
        let t = session.tenths
        return String(format: "%d:%02d.%d", t / 600, (t / 10) % 60, t % 10)
    }
}

struct QuillShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
