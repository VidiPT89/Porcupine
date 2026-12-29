import SwiftUI
import SpriteKit

/// What the HUD shows, and the bridge from what happens in a run to sound and vibration.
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
    /// Remaining and full health of the showdown machine while its fight is on.
    var bossHealth: Int?
    var bossMax = 1
    var bossKind = ""
    var result: RunResult?
    var outcome: RunOutcome?

    @ObservationIgnored var onFinish: ((GameScene) -> Void)?
    @ObservationIgnored private var stepClock = 0.0

    func gameScene(_ scene: GameScene, didEmit event: GameEvent) {
        let audio = AudioEngine.shared
        let haptics = Haptics.shared
        switch event {
        case .jump, .airJump: audio.play(.jump)
        case .wallJump: audio.play(.wallJump)
        case .land(let impact):
            if impact > 200 { audio.play(.land, volume: Float(min(1, impact / 700))) }
            if impact > 320 { haptics.play(.land(impact)) }
        case .rollStart: audio.play(.roll)
        case .bump: audio.play(.bump); haptics.play(.land(500))
        case .dashCharge(let level): audio.play(.dashCharge(level)); haptics.play(.dash(level))
        case .dashRelease(let level): audio.play(.dashRelease); haptics.play(.dash(level + 1))
        case .hookAttach: audio.play(.hook); haptics.play(.hook)
        case .hookRelease: audio.play(.hookRelease)
        case .grip: audio.play(.grip); haptics.play(.hook)
        case .burst: audio.play(.burst); haptics.play(.burst)
        case .burstDenied: audio.play(.burstDenied)
        case .chestnut(_, let streak): audio.play(.chestnut((streak - 1) % SoundEffect.scale.count), volume: 0.8)
        case .burr: audio.play(.burr); haptics.play(.pickup)
        case .spark: audio.play(.spark); haptics.play(.spark)
        case .power: audio.play(.power)
        case .shellBroken: audio.play(.bump); haptics.play(.hit)
        case .quillGrown: audio.play(.quillGrown)
        case .hurt: audio.play(.hurt); haptics.play(.hit)
        case .respawn: audio.play(.respawn)
        case .checkpoint: audio.play(.checkpoint); haptics.play(.checkpoint)
        case .goal:
            audio.play(.goal)
            haptics.play(.victory)
            onFinish?(scene)
        case .spring: audio.play(.spring); haptics.play(.land(600))
        case .flowLevel(let level):
            audio.setFlow(level)
            if level > flowLevel { audio.play(.flowUp(level)) }
        case .enemyAlert: audio.play(.enemyAlert, volume: 0.7)
        case .enemyDefeated: audio.play(.enemyDefeated); haptics.play(.hit)
        case .bossHit, .bossDefeated: audio.play(.enemyDefeated); haptics.play(.hit)
        default: break
        }
    }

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

        if let b = w.boss, b.active, !b.defeated {
            if bossHealth != b.health { bossHealth = b.health; bossMax = b.maxHealth; bossKind = b.kind }
        } else if bossHealth != nil {
            bossHealth = nil
        }

        // Footsteps keep time with Pico's legs.
        let p = w.player
        if p.grounded && !p.isCurled && abs(p.gs) > 80 && !w.finished {
            stepClock += abs(p.gs) / 60 / 46
            if stepClock >= 1 {
                stepClock = 0
                AudioEngine.shared.play(.step, volume: 0.35)
            }
        }
    }
}

struct GameView: View {
    let levelID: String
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var session = GameSession()
    @State private var input = InputController()
    @State private var scene: GameScene?
    @State private var generation = 0
    #if DEBUG
    @State private var showTuning = false
    #endif

    private var level: LevelData? {
        levelID == TrainingRoom.id ? TrainingRoom.make() : LevelCatalog.level(levelID)
    }

    private var isTraining: Bool { levelID == TrainingRoom.id }

    var body: some View {
        let brand = Brand(dark: colorScheme == .dark)
        ZStack {
            brand.background.ignoresSafeArea()
            if let scene {
                SpriteView(scene: scene, preferredFramesPerSecond: 120, options: [.ignoresSiblingOrder])
                    .id(generation)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            if !input.controllerConnected && session.result == nil {
                TouchControlsView(input: input, brand: brand)
                    .zIndex(1)
            }
            HUDView(session: session, brand: brand, showTimer: app.prefs.showTimer) { pause() }
                .zIndex(2)
                .opacity(session.result == nil ? 1 : 0)
            if session.paused && session.result == nil {
                pauseMenu(brand)
                    .zIndex(3)
                    .transition(.opacity)
            }
            if let result = session.result, let level {
                ResultView(result: result, outcome: session.outcome ?? RunOutcome(), level: level, training: isTraining,
                           retry: { restart() },
                           next: { goNext() },
                           exit: { leave() })
                    .zIndex(4)
                    .transition(.opacity)
            }
        }
        .background(GeometryReader { geo in
            Color.clear.onAppear { input.safeArea = geo.safeAreaInsets }
                .onChange(of: geo.safeAreaInsets) { _, new in input.safeArea = new }
        })
        .onAppear {
            if scene == nil { start() }
            AudioEngine.shared.playMusic(.world(level?.world ?? 1))
            AudioEngine.shared.setFlow(1)
        }
        .onDisappear { AudioEngine.shared.setDucked(false) }
        .onChange(of: colorScheme) { _, new in scene?.setNight(new == .dark) }
        .onChange(of: reduceMotion) { _, new in scene?.reducedMotion = new }
        .onChange(of: scenePhase) { _, phase in
            // Losing focus always pauses; coming back never resumes by itself.
            if phase != .active { pause() }
        }
        .onChange(of: app.prefs.controls) { _, new in input.settings = new }
        .onChange(of: app.showSettings) { _, shown in
            // Speed and invincibility may have changed in Settings; they apply from the next run.
            if !shown { scene?.speedFactor = app.prefs.gameSpeed }
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    // MARK: Flow of a run

    private func start() {
        guard let level else { return }
        input.settings = app.prefs.controls
        input.releaseAll()
        input.onPause = { pause() }
        let options = RunOptions(autoRun: app.prefs.controls.oneTouch, invincible: app.prefs.invincible)
        let s = GameScene(level: level, options: options, night: colorScheme == .dark, input: input)
        s.feedback = session
        s.reducedMotion = reduceMotion
        s.speedFactor = app.prefs.gameSpeed
        session.onFinish = { scene in finish(scene) }
        scene = s
        generation += 1
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-warp") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { s.debugWarpToGoal() }
        }
        #endif
    }

    private func restart() {
        app.click()
        session = GameSession()
        AudioEngine.shared.setDucked(false)
        AudioEngine.shared.setFlow(1)
        start()
    }

    private func pause() {
        guard session.result == nil, !session.paused else { return }
        session.paused = true
        scene?.running = false
        AudioEngine.shared.setDucked(true)
    }

    private func resume() {
        session.paused = false
        scene?.running = true
        AudioEngine.shared.setDucked(false)
    }

    private func finish(_ scene: GameScene) {
        guard let level, session.result == nil else { return }
        let result = RunResult(world: scene.world, assisted: app.prefs.assisted || scene.world.options.autoRun && false)
        let outcome = isTraining ? RunOutcome() : app.record(result, level: level)
        // Let Pico cross the gate and the fanfare play before the numbers come up.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            withAnimation(.easeInOut(duration: 0.35)) {
                session.outcome = outcome
                session.result = result
            }
            AudioEngine.shared.setDucked(true)
        }
    }

    private func goNext() {
        if let next = LevelCatalog.next(after: levelID), LevelCatalog.isUnlocked(next.id, save: app.save) {
            app.go(.game(next.id))
        } else {
            leave()
        }
    }

    private func leave() {
        AudioEngine.shared.setDucked(false)
        app.go(isTraining ? .home : .map)
    }

    // MARK: Pause

    private func pauseMenu(_ brand: Brand) -> some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            Panel {
                VStack(spacing: 10) {
                    Text(verbatim: app.t(.paused))
                        .font(.system(.title2, design: .rounded).weight(.heavy))
                        .foregroundStyle(brand.text)
                        .accessibilityAddTraits(.isHeader)
                    BigButton(title: app.t(.resume), icon: "play.fill", kind: .primary, identifier: "pause.resume") { resume() }
                    BigButton(title: app.t(.restart), icon: "arrow.counterclockwise", identifier: "pause.restart") { restart() }
                    BigButton(title: app.t(.settings), icon: "gearshape.fill", identifier: "pause.settings") { app.showSettings = true }
                    BigButton(title: app.t(isTraining ? .exitToHome : .exitToMap), icon: "xmark", identifier: "pause.exit") { leave() }
                    #if DEBUG
                    Button("Tuning") { showTuning = true }
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(brand.secondaryText)
                    #endif
                }
                .frame(width: 300)
            }
        }
        #if DEBUG
        .sheet(isPresented: $showTuning) { TuningPanel() }
        #endif
    }
}

/// Quills, chestnuts, time, Flow and pause, kept small and clear of the notch and the Dynamic Island.
struct HUDView: View {
    @Environment(AppModel.self) private var app
    let session: GameSession
    let brand: Brand
    let showTimer: Bool
    let onPause: () -> Void

    var body: some View {
        VStack {
            HStack(alignment: .top, spacing: 10) {
                HStack(spacing: 12) {
                    HStack(spacing: 5) {
                        ForEach(0..<Tuning.maxQuills, id: \.self) { i in
                            QuillShape()
                                .fill(i < session.quills ? brand.accent : brand.text.opacity(0.22))
                                .frame(width: 9, height: 24)
                        }
                    }
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: app.t(.quillsCount, session.quills)))

                    HStack(spacing: 5) {
                        ChestnutShape().fill(brand.accent).frame(width: 16, height: 16)
                        Text(verbatim: "\(session.chestnuts)")
                            .font(.system(.headline, design: .rounded).monospacedDigit())
                            .foregroundStyle(brand.text)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: app.t(.chestnutsCount, session.chestnuts)))

                    FlowMeter(level: session.flowLevel, fraction: session.flowFraction, brand: brand)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: app.t(.flowLevel, session.flowLevel)))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(brand.surface.opacity(0.78), in: Capsule())
                .allowsHitTesting(false)

                Spacer()

                if showTimer {
                    Text(verbatim: timeText)
                        .font(.system(.headline, design: .rounded).monospacedDigit())
                        .foregroundStyle(brand.text)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(brand.surface.opacity(0.78), in: Capsule())
                        .allowsHitTesting(false)
                        .accessibilityLabel(Text(verbatim: app.t(.timeLabel, timeText)))
                }
                Button {
                    app.click()
                    onPause()
                } label: {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(brand.text)
                        .frame(width: 44, height: 44)
                        .background(brand.surface.opacity(0.85), in: Circle())
                        .overlay(Circle().strokeBorder(brand.outline, lineWidth: 1.5))
                        .contentShape(Circle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(Text(verbatim: app.t(.pause)))
                .accessibilityIdentifier("game.pause")
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            if let health = session.bossHealth {
                VStack(spacing: 3) {
                    Text(verbatim: Texts.bossName(session.bossKind, app.language))
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(brand.text)
                    HStack(spacing: 4) {
                        ForEach(0..<session.bossMax, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 3)
                                .fill(i < health ? brand.primary : brand.text.opacity(0.2))
                                .frame(width: 26, height: 9)
                        }
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(brand.surface.opacity(0.78), in: RoundedRectangle(cornerRadius: 12))
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(Texts.bossName(session.bossKind, app.language)): \(health)"))
            }
            Spacer()
        }
    }

    private var timeText: String {
        let t = session.tenths
        return String(format: "%d:%02d.%d", t / 600, (t / 10) % 60, t % 10)
    }
}

/// The Flow multiplier with a bar that fills towards the next level.
struct FlowMeter: View {
    let level: Int
    let fraction: Double
    let brand: Brand

    var body: some View {
        HStack(spacing: 6) {
            Text(verbatim: "x\(level)")
                .font(.system(.headline, design: .rounded).weight(.heavy).monospacedDigit())
                .foregroundStyle(level > 1 ? brand.primary : brand.secondaryText)
                .scaleEffect(level == 4 ? 1.15 : 1)
                .animation(.spring(response: 0.25, dampingFraction: 0.5), value: level)
            ZStack(alignment: .leading) {
                Capsule().fill(brand.text.opacity(0.18))
                Capsule().fill(LinearGradient(colors: [brand.accent, brand.primary], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 54 * CGFloat(max(0.04, min(1, fraction))))
            }
            .frame(width: 54, height: 7)
        }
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

struct ChestnutShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY + rect.height * 0.1), control: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.1))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.1), control: CGPoint(x: rect.minX, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.1))
        return p
    }
}

#if DEBUG
/// Sliders for the numbers that shape how Pico feels. Only in debug builds; nothing here is saved.
struct TuningPanel: View {
    @State private var tick = 0

    private struct Knob {
        let name: String
        let range: ClosedRange<Double>
        let get: () -> Double
        let set: (Double) -> Void
    }

    private let knobs: [Knob] = [
        Knob(name: "maxRunFlat", range: 200...600, get: { Tuning.maxRunFlat }, set: { Tuning.maxRunFlat = $0 }),
        Knob(name: "maxRunDownhill", range: 300...800, get: { Tuning.maxRunDownhill }, set: { Tuning.maxRunDownhill = $0 }),
        Knob(name: "maxRoll", range: 400...900, get: { Tuning.maxRoll }, set: { Tuning.maxRoll = $0 }),
        Knob(name: "groundAccel", range: 200...1400, get: { Tuning.groundAccel }, set: { Tuning.groundAccel = $0 }),
        Knob(name: "airAccel", range: 200...1400, get: { Tuning.airAccel }, set: { Tuning.airAccel = $0 }),
        Knob(name: "brake", range: 600...3000, get: { Tuning.brake }, set: { Tuning.brake = $0 }),
        Knob(name: "friction", range: 100...1200, get: { Tuning.friction }, set: { Tuning.friction = $0 }),
        Knob(name: "gravity", range: 800...2600, get: { Tuning.gravity }, set: { Tuning.gravity = $0 }),
        Knob(name: "jumpSpeed", range: 400...900, get: { Tuning.jumpSpeed }, set: { Tuning.jumpSpeed = $0 }),
        Knob(name: "jumpCutSpeed", range: 100...500, get: { Tuning.jumpCutSpeed }, set: { Tuning.jumpCutSpeed = $0 }),
        Knob(name: "coyoteTime", range: 0...0.3, get: { Tuning.coyoteTime }, set: { Tuning.coyoteTime = $0 }),
        Knob(name: "jumpBufferTime", range: 0...0.3, get: { Tuning.jumpBufferTime }, set: { Tuning.jumpBufferTime = $0 }),
    ]

    var body: some View {
        NavigationStack {
            List {
                ForEach(knobs.indices, id: \.self) { i in
                    let knob = knobs[i]
                    VStack(alignment: .leading) {
                        Text(verbatim: "\(knob.name): \(String(format: knob.range.upperBound < 1 ? "%.2f" : "%.0f", knob.get()))")
                            .font(.system(.footnote, design: .monospaced))
                        Slider(value: Binding(get: { knob.get() }, set: { knob.set($0); tick += 1 }), in: knob.range)
                    }
                }
            }
            .id(tick / 1_000_000)
            .navigationTitle("Tuning")
        }
    }
}
#endif
