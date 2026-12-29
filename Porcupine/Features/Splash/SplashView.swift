import SwiftUI
import SpriteKit

/// The ball rolls in, opens into Pico and rolls away again, drawn with the same node the game uses.
final class SplashScene: SKScene {
    private let pico = PicoNode()
    private let trail = TrailNode()
    private var elapsed: CGFloat = 0
    private var last: TimeInterval?
    var cosmetics = PicoCosmetics()

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        view.allowsTransparency = true
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        if children.isEmpty {
            addChild(trail)
            pico.setScale(2.1)
            addChild(pico)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = CGFloat(min(0.05, currentTime - (last ?? currentTime)))
        last = currentTime
        elapsed += dt
        let w = size.width
        let groundY = size.height * 0.08
        var pose = PicoPose()
        pose.cosmetics = cosmetics
        var x: CGFloat = 0
        if elapsed < 0.9 {
            // Rolling in from the left, slowing as it reaches the middle.
            let k = elapsed / 0.9
            let eased = 1 - pow(1 - k, 2.4)
            x = -w * 0.62 + w * 0.62 * eased
            pose.curled = true
            pose.groundSpeed = 620 * (1 - k) + 60
            pose.velocity = CGVector(dx: pose.groundSpeed, dy: 0)
        } else if elapsed < 3.05 {
            x = 0
            pose.curled = false
            pose.groundSpeed = 0
        } else {
            let k = min(1, (elapsed - 3.05) / 0.45)
            x = w * 0.7 * k * k
            pose.curled = true
            pose.groundSpeed = 200 + 700 * k
            pose.velocity = CGVector(dx: pose.groundSpeed, dy: 0)
        }
        pico.position = CGPoint(x: x, y: groundY)
        pico.update(pose, dt: dt)
        trail.color = cosmetics.tip
        let rolling = elapsed < 0.9 || elapsed > 3.05
        trail.update(head: CGPoint(x: x, y: groundY + 34), strength: rolling ? 1 : 0)
    }
}

struct SplashView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scene = SplashScene(size: CGSize(width: 800, height: 400))
    @State private var stage = 0
    @State private var finished = false

    var body: some View {
        let brand = Brand(dark: scheme == .dark)
        ZStack {
            brand.background.ignoresSafeArea()
            // A tap anywhere but on the links skips to the home screen.
            Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                .onTapGesture { finish() }
                .accessibilityLabel(Text(verbatim: app.t(.skip)))
                .accessibilityAddTraits(.isButton)

            if !reduceMotion {
                SpriteView(scene: scene, options: [.allowsTransparency])
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            VStack(spacing: 6) {
                Spacer(minLength: 0)
                Text(verbatim: "Porcupine")
                    .font(.system(size: 58, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [brand.accent, brand.primary], startPoint: .leading, endPoint: .trailing))
                    .mask(alignment: .leading) {
                        // The amber trail draws the name from left to right.
                        GeometryReader { geo in
                            Rectangle().frame(width: stage >= 1 ? geo.size.width : 0)
                        }
                    }
                    .accessibilityAddTraits(.isHeader)
                    .allowsHitTesting(false)
                VStack(spacing: 4) {
                    Text(verbatim: "Developed by David Arsénio Martins")
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(brand.text)
                        .opacity(stage >= 2 ? 1 : 0)
                        .allowsHitTesting(false)
                    Link(destination: URL(string: "https://ividi.dev/")!) {
                        Text(verbatim: "https://ividi.dev/")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(brand.primary)
                            .padding(.horizontal, 12).padding(.vertical, 5)
                            .contentShape(Rectangle())
                    }
                    .opacity(stage >= 3 ? 1 : 0)
                    .accessibilityIdentifier("splash.site")
                    Link(destination: URL(string: "https://github.com/VidiPT89/")!) {
                        Text(verbatim: "https://github.com/VidiPT89/")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(brand.primary)
                            .padding(.horizontal, 12).padding(.vertical, 5)
                            .contentShape(Rectangle())
                    }
                    .opacity(stage >= 4 ? 1 : 0)
                    .accessibilityIdentifier("splash.github")
                }
                .padding(.bottom, 22)
            }
        }
        .onAppear { scene.cosmetics = app.cosmetics }
        .task { await run() }
    }

    private func run() async {
        func wait(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }
        if reduceMotion {
            withAnimation(.easeIn(duration: 0.5)) { stage = 4 }
            await wait(2.6)
        } else {
            await wait(1.0)
            withAnimation(.easeOut(duration: 0.55)) { stage = 1 }
            Haptics.shared.play(.tap)
            await wait(0.4)
            withAnimation(.easeOut(duration: 0.25)) { stage = 2 }
            await wait(0.22)
            withAnimation(.easeOut(duration: 0.25)) { stage = 3 }
            await wait(0.22)
            withAnimation(.easeOut(duration: 0.25)) { stage = 4 }
            // The credits stay readable for a second and a half before the scene moves on.
            // Interface tests need longer to read the screen than a person does.
            await wait(app.uiTesting ? 7 : 1.66)
        }
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        app.go(.home)
    }
}
