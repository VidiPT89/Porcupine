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
    var paused = false
    /// Remaining and full health of the showdown machine while its fight is on.
    var bossHealth: Int?
    var bossMax = 1
    var bossKind = ""
    var result: RunResult?
    var outcome: RunOutcome?
    /// Set as soon as a run ends, so that it is recorded once only.
    var ending = false
    /// A showdown of the Showdown Rush has been won and the next one is about to open.
    var advancing = false
    /// The run was left or restarted; anything still pending for it is dropped.
    var abandoned = false
    /// Sticky: once a help was on at any point of the run, it stays out of the records.
    var assisted = false
    var newBest = false
    var finalDistance = 0.0
    var metres = 0
    /// Gap to the ghost at the last checkpoint, shown for a moment.
    var split: Double?
    /// A word of advice about what Pico is coming up to.
    var hint: Hint?

    @ObservationIgnored var onFinish: ((GameScene) -> Void)?
    @ObservationIgnored private var stepClock = 0.0
    @ObservationIgnored private var lastStepTime = 0.0
    @ObservationIgnored var language = Language.en
    @ObservationIgnored private var showdownMusic = false
    @ObservationIgnored private var wasTired = false

    /// Spoken by VoiceOver, for what is otherwise only seen or heard as a sound.
    private func announce(_ text: String) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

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
        case .spark: audio.play(.spark); haptics.play(.spark); announce(Texts.string(.announceSpark, language))
        case .power: audio.play(.power)
        case .powerEnd: audio.play(.hookRelease, volume: 0.6)
        case .shellBroken: audio.play(.bump); haptics.play(.hit)
        case .quillGrown: audio.play(.quillGrown)
        case .hurt:
            audio.play(.hurt)
            haptics.play(.hit)
            announce(Texts.format(.quillsCount, language, scene.world.player.quills))
        case .respawn: audio.play(.respawn)
        case .checkpoint:
            audio.play(.checkpoint)
            haptics.play(.checkpoint)
            announce(Texts.string(.announceCheckpoint, language))
        case .goal:
            audio.play(.goal)
            haptics.play(.victory)
            announce(Texts.string(.levelComplete, language))
            onFinish?(scene)
        case .caught:
            audio.play(.hurt)
            haptics.play(.hit)
            announce(Texts.string(.caughtTitle, language))
            onFinish?(scene)
        case .spring: audio.play(.spring); haptics.play(.land(600))
        case .flowLevel(let level):
            audio.setFlow(level)
            if level > flowLevel { audio.play(.flowUp(level)) }
        case .enemyAlert: audio.play(.enemyAlert, volume: 0.7)
        case .enemyDefeated: audio.play(.enemyDefeated); haptics.play(.hit)
        case .bossHit, .bossDefeated: audio.play(.enemyDefeated); haptics.play(.hit)
        case .bossPhase: audio.play(.enemyAlert); haptics.play(.hit)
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
        if w.options.chaser { let m = Int(w.distance); if metres != m { metres = m } }

        if let b = w.boss, b.active, !b.defeated {
            if bossHealth != b.health { bossHealth = b.health; bossMax = b.maxHealth; bossKind = b.kind }
        } else if bossHealth != nil {
            bossHealth = nil
        }

        let fighting = w.boss.map { $0.active && !$0.defeated } ?? false
        if fighting != showdownMusic {
            showdownMusic = fighting
            AudioEngine.shared.playMusic(fighting ? .showdown : .world(w.level.world))
        }
        let tired = fighting && w.boss?.phase == .tired
        if tired && !wasTired { announce(Texts.string(.announceTired, language)) }
        wasTired = tired

        // Footsteps keep time with Pico's legs.
        let p = w.player
        if p.grounded && !p.isCurled && abs(p.gs) > 80 && !w.finished {
            // Measured in game time, so the pace is the same at any frame rate.
            stepClock += abs(p.gs) * min(0.1, max(0, w.time - lastStepTime)) / 46
            if stepClock >= 1 {
                stepClock = 0
                AudioEngine.shared.play(.step, volume: 0.35)
            }
        }
        lastStepTime = w.time
    }
}

struct GameView: View {
    let mode: RunMode
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var titleToken = 0
    @Environment(\.scenePhase) private var scenePhase
    @State private var session = GameSession()
    @State private var input = InputController()
    @State private var scene: GameScene?
    @State private var level: LevelData?
    @State private var ghost: Ghost?
    @State private var generation = 0
    @State private var showMoves = false
    /// The card of moves opened by itself before the first run, so closing it starts the run.
    @State private var movesOpenedRun = false
    #if DEBUG
    @State private var showTuning = false
    #endif

    private var isEndless: Bool { mode == .endless }

    private func makeLevel() -> LevelData? {
        switch mode {
        case .adventure(let id), .timeTrial(let id): return LevelCatalog.level(id)
        case .daily(let day): return TrailBuilder.daily(day)
        case .endless: return TrailBuilder.endless(seed: UInt64.random(in: 1...UInt64.max))
        case .training: return TrainingRoom.make()
        case .rush(let stage): return Pieces.rushLevel(stage)
        }
    }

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
                    .largeScreen()
                    .zIndex(1)
            }
            HUDView(session: session, brand: brand, showTimer: app.prefs.showTimer) { pause() }
                .largeScreen()
            titleBanner(brand)
                .zIndex(2)
                .opacity(session.result == nil ? 1 : 0)
                .accessibilityHidden(session.result != nil)
                .allowsHitTesting(session.result == nil)
            movesCard.zIndex(6)
            if session.result == nil, let note = runNote {
                VStack {
                    Text(verbatim: note)
                        .font(.system(.headline, design: .rounded).monospacedDigit())
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(maxWidth: 420)
                        .fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(brand.text)
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .background(brand.surface.opacity(0.6), in: Capsule())
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))
                        // In the Showdown Rush the health bar of the showdown sits where the note would go.
                        .padding(.top, isRush ? 112 : 60)
                    Spacer()
                }
                .largeScreen()
                .allowsHitTesting(false)
                .zIndex(2)
                .transition(.opacity)
            }
            if session.paused && session.result == nil && !showMoves {
                pauseMenu(brand)
                    .zIndex(3)
                    .transition(.opacity)
            }
            if let result = session.result, let level {
                ResultView(result: result, outcome: session.outcome ?? RunOutcome(), level: level, mode: mode,
                           distance: session.finalDistance, newBest: session.newBest, ghostTime: ghost?.time,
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
            wire()
            // A run resumed inside a showdown has already started the showdown music.
            let fighting = scene?.world.boss.map { $0.active && !$0.defeated } ?? false
            if !fighting { AudioEngine.shared.playMusic(.world(level?.world ?? 1)) }
            AudioEngine.shared.setFlow(scene?.world.flowLevel ?? 1)
        }
        .onDisappear {
            // These closures hold the view's state; dropping them lets the scene and its world go.
            input.onPause = nil
            session.onFinish = nil
            scene?.onSplit = nil
            scene?.onHint = nil
            session.abandoned = true
            AudioEngine.shared.setDucked(false)
        }
        .onChange(of: colorScheme) { _, new in scene?.setNight(new == .dark) }
        .onChange(of: reduceMotion) { _, new in scene?.reducedMotion = new }
        .onChange(of: scenePhase) { _, phase in
            // Losing focus always pauses; coming back never resumes by itself.
            if phase != .active {
                pause()
                keepForLater()
            }
        }
        .onChange(of: app.prefs.controls) { _, new in
            // One-touch mode is fixed for the run, so the buttons always match how Pico moves.
            var controls = new
            if let scene { controls.oneTouch = scene.world.options.autoRun }
            input.settings = controls
        }
        .onChange(of: app.showSettings) { _, shown in
            // Speed and invincibility may have changed in Settings; they apply from the next run.
            if !shown {
                scene?.speedFactor = app.prefs.gameSpeed
                if app.prefs.assisted { session.assisted = true }
            }
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    /// Distance in the Endless Run, or the gap to the ghost for a moment after a checkpoint.
    private var isRush: Bool {
        if case .rush = mode { return true }
        return false
    }

    /// Closing the card of moves goes back to the pause menu, or to the run if it opened by itself.
    private func closeMoves() {
        app.prefs.seenMoves = true
        withAnimation(.easeOut(duration: 0.2)) { showMoves = false }
        if movesOpenedRun {
            movesOpenedRun = false
            resume()
        }
    }

    @ViewBuilder
    private var movesCard: some View {
        if showMoves {
            MovesView { closeMoves() }.transition(.opacity)
        }
    }

    @ViewBuilder
    private func titleBanner(_ brand: Brand) -> some View {
        if session.result == nil, !session.paused, let title = titleCard {
            LevelTitleCard(kicker: title.kicker, title: title.title, brand: brand).id(titleToken)
        }
    }

    /// What the banner at the start of a run says: where Pico is and what the place is called.
    private var titleCard: (kicker: String, title: String)? {
        guard titleToken > 0 else { return nil }
        switch mode {
        case .adventure(let id), .timeTrial(let id):
            let world = LevelCatalog.levels.first { $0.id == id }?.world ?? 1
            return (Texts.worldName(world, app.language), Texts.levelName(id, app.language))
        case .daily: return (app.t(.modes), app.t(.dailyTrail))
        case .endless: return (app.t(.modes), app.t(.endlessRun))
        case .training: return (app.t(.modes), app.t(.training))
        case .rush(let stage):
            return (app.t(.showdownRush), Texts.bossName(BossSpec.kinds[min(stage, BossSpec.kinds.count - 1)], app.language))
        }
    }

    /// Hints belong to the Adventure and the Training room, not to runs against the clock.
    private var isLearning: Bool {
        switch mode {
        case .adventure, .training: return true
        default: return false
        }
    }

    private var runNote: String? {
        if let hint = session.hint { return app.t(hint == .ring ? .hintRing : .hintClimb) }
        if isEndless { return app.t(.metres, session.metres) }
        if case .rush(let stage) = mode { return app.t(.rushStage, stage + 1, BossSpec.kinds.count) }
        if let gap = session.split {
            return app.t(gap <= 0 ? .aheadOfGhost : .behindGhost, Texts.seconds(gap, app.language))
        }
        return nil
    }

    // MARK: Flow of a run

    private func start() {
        // An endless run gets new ground every time; everything else keeps its level.
        if level == nil || isEndless { level = makeLevel() }
        guard let level else { return }
        input.settings = app.prefs.controls
        input.releaseAll()
        session.assisted = app.prefs.assisted
        var options = RunOptions(autoRun: app.prefs.controls.oneTouch, invincible: app.prefs.invincible, chaser: isEndless,
                                 easyJumps: app.prefs.easyJumps)
        // A run picked up with Continue keeps the rules it began with, or its inputs would not retrace it.
        var resumed: SuspendedRun?
        if app.resumeRequested, let run = app.suspended, mode == .adventure(run.levelID) {
            resumed = run
            options = run.options
        }
        app.resumeRequested = false
        // A run being picked up stays on file until it ends; a fresh Adventure run replaces whatever was waiting.
        if resumed == nil, case .adventure = mode { app.suspend(nil) }
        // The buttons follow the rules of the run, not what Settings say now.
        input.settings.oneTouch = options.autoRun
        session.language = app.language
        let s = GameScene(level: level, options: options, night: colorScheme == .dark, input: input)
        s.feedback = session
        s.reducedMotion = reduceMotion
        s.speedFactor = app.prefs.gameSpeed
        s.cosmetics = app.cosmetics
        if let resumed {
            s.fastForward(resumed.recording.frames)
            session.assisted = session.assisted || resumed.assisted
            // It waits on the pause menu, so the player is ready when it carries on.
            s.running = false
            session.paused = true
            AudioEngine.shared.setDucked(true)
        }
        if case .timeTrial(let id) = mode {
            ghost = app.ghosts.load(id)
            if app.prefs.showGhost { s.ghost = ghost }
        }
        scene = s
        wire()
        generation += 1
        titleToken += 1
        // The very first run opens on the card of moves, with the game waiting behind it.
        if !app.prefs.seenMoves, case .adventure = mode {
            pause()
            movesOpenedRun = true
            showMoves = true
        }
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let i = arguments.firstIndex(of: "-at"), i + 1 < arguments.count, let x = Double(arguments[i + 1]) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { s.debugPlace(x: x) }
        }
        if ProcessInfo.processInfo.arguments.contains("-warp") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { s.debugWarpToGoal(felled: ProcessInfo.processInfo.arguments.contains("-felled")) }
        }
        #endif
    }

    /// Connects the scene and the controller to this screen. Undone when the screen goes away.
    private func wire() {
        input.onPause = {
            // The pause key does nothing while Settings covers the game, and closes the card of moves.
            guard !app.showSettings else { return }
            if showMoves { closeMoves(); return }
            session.paused ? resume() : pause()
        }
        session.onFinish = { scene in finish(scene) }
        let current = session
        scene?.onSplit = { [weak current] gap in
            guard let current else { return }
            withAnimation { current.split = gap }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak current] in
                if current?.split == gap { withAnimation { current?.split = nil } }
            }
        }
        scene?.onHint = { [weak current] hint in
            // Each hint is given once, the first time Pico meets the thing it is about.
            guard let current, isLearning, !app.prefs.seenHints.contains(hint.rawValue) else { return }
            app.prefs.seenHints.append(hint.rawValue)
            withAnimation { current.hint = hint }
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak current] in
                if current?.hint == hint { withAnimation { current?.hint = nil } }
            }
        }
    }

    /// Stores an Adventure run in progress, in case the app is closed before it is finished.
    private func keepForLater() {
        guard case .adventure(let id) = mode, let scene, !session.ending, session.result == nil,
              !scene.world.finished, scene.recording.count > 240 else { return }
        app.suspend(SuspendedRun(levelID: id, options: scene.world.options, recording: scene.recording,
                                 assisted: session.assisted || app.prefs.assisted))
    }

    private func restart() {
        app.click()
        session.abandoned = true
        // Restarting the Showdown Rush starts the whole challenge again, or its clock would mean nothing.
        if case .rush(let stage) = mode {
            if stage > 0 {
                AudioEngine.shared.setDucked(false)
                app.startRush()
                return
            }
            app.resetRush()
        }
        session = GameSession()
        AudioEngine.shared.setDucked(false)
        AudioEngine.shared.setFlow(1)
        // A restart in the middle of a showdown goes back to the world's own music.
        AudioEngine.shared.playMusic(.world(level?.world ?? 1))
        start()
    }

    /// Opens the next showdown of the rush, but never while the app is out of sight.
    private func advance(from current: GameSession, to stage: Int, after delay: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard !current.abandoned else { return }
            guard UIApplication.shared.applicationState == .active else {
                advance(from: current, to: stage, after: 0.4)
                return
            }
            current.abandoned = true
            app.go(.game(.rush(stage)))
        }
    }

    private func pause() {
        // Between two showdowns of the rush there is nothing to pause, and a menu would be left behind.
        guard session.result == nil, !session.paused, !session.advancing else { return }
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
        guard let level, session.result == nil, !session.ending else { return }
        session.ending = true
        if case .adventure = mode { app.suspend(nil) }
        var result = RunResult(world: scene.world, assisted: session.assisted || app.prefs.assisted || scene.world.options.invincible)
        let current = session
        var outcome = RunOutcome()
        var newBest = false
        switch mode {
        case .adventure(let id), .timeTrial(let id):
            outcome = app.record(result, level: level)
            newBest = outcome.newBestTime
            if !result.assisted {
                app.ghosts.saveIfBest(Ghost(time: result.time, options: scene.world.options, recording: scene.recording,
                                            splits: scene.splits), id: id)
            }
        case .daily(let day):
            newBest = app.recordDaily(result, day: day)
        case .endless:
            newBest = app.recordEndless(result, distance: scene.world.distance)
        case .training:
            app.freshAchievements = []
        case .rush(let stage):
            let last = stage + 1 >= BossSpec.kinds.count
            newBest = app.recordRushStage(result, last: last)
            guard last else {
                // Straight on to the next showdown, with no card in between.
                current.advancing = true
                advance(from: current, to: stage + 1, after: 1.4)
                return
            }
            // The card of the last showdown shows the whole challenge.
            result.time = app.rushTime
            result.assisted = app.rushAssisted
            result.chestnuts = app.rushChestnuts
        }
        let distance = scene.world.distance
        // Let Pico cross the gate and the fanfare play before the numbers come up.
        DispatchQueue.main.asyncAfter(deadline: .now() + (scene.world.caught ? 0.9 : 1.3)) {
            guard !current.abandoned else { return }
            withAnimation(.easeInOut(duration: 0.35)) {
                current.outcome = outcome
                current.newBest = newBest
                current.finalDistance = distance
                current.result = result
            }
            AudioEngine.shared.setDucked(true)
        }
    }

    private func goNext() {
        if case .adventure(let id) = mode, let next = LevelCatalog.next(after: id), LevelCatalog.isUnlocked(next.id, save: app.save) {
            session.abandoned = true
            app.leaveAdventure(id, to: .game(.adventure(next.id)))
        } else {
            leave()
        }
    }

    private func leave() {
        session.abandoned = true
        // Only an Adventure run owns the one kept for the Continue button.
        if case .adventure = mode { app.suspend(nil) }
        AudioEngine.shared.setDucked(false)
        switch mode {
        case .adventure(let id): app.leaveAdventure(id, to: .map)
        case .daily: app.go(.home)
        case .timeTrial, .endless, .training, .rush: app.go(.modes)
        }
    }

    private var exitTitle: String {
        if case .adventure = mode { return app.t(.exitToMap) }
        return app.t(.exitToHome)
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
                    HStack(spacing: 10) {
                        TileButton(title: app.t(.restart), icon: "arrow.counterclockwise", identifier: "pause.restart") { restart() }
                        TileButton(title: app.t(.howToPlay), icon: "questionmark", identifier: "pause.moves") { showMoves = true }
                        TileButton(title: app.t(.settings), icon: "gearshape.fill", identifier: "pause.settings") { app.showSettings = true }
                    }
                    BigButton(title: exitTitle, icon: "xmark", identifier: "pause.exit") { leave() }
                    #if DEBUG
                    Button("Tuning") { showTuning = true }
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(brand.secondaryText)
                    #endif
                }
                .frame(width: 300)
            }
            .largeScreen()
        }
        #if DEBUG
        .sheet(isPresented: $showTuning) { TuningPanel() }
        #endif
    }
}

/// Quills, chestnuts, time, Flow and pause, kept small and clear of the notch and the Dynamic Island.
/// The banner that sweeps across the screen as a run begins, then gets out of the way.
struct LevelTitleCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let kicker: String
    let title: String
    let brand: Brand
    /// 0 before it arrives, 1 while it is read, 2 once it has left.
    @State private var stage = 0

    var body: some View {
        GeometryReader { geo in
            let away = reduceMotion ? 0 : geo.size.width
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: kicker.uppercased())
                    .font(.system(.footnote, design: .rounded).weight(.heavy))
                    .tracking(2.5)
                    .foregroundStyle(brand.onPrimary.opacity(0.85))
                Text(verbatim: title)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(brand.onPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(.leading, 40).padding(.trailing, 56).padding(.vertical, 12)
            .background {
                // A ribbon with a slanted end, and a thin second one trailing behind it.
                Ribbon().fill(brand.accent).offset(x: 14, y: 6)
                Ribbon().fill(LinearGradient(colors: [Color(hex: brand.dark ? 0xF5923A : 0xE2742A), brand.primary], startPoint: .top, endPoint: .bottom))
            }
            .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
            .frame(maxWidth: geo.size.width * 0.72, alignment: .leading)
            .offset(x: stage == 0 ? -away : (stage == 2 ? away : 0))
            .opacity(stage == 1 ? 1 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .offset(y: -geo.size.height * 0.12)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.78)) { stage = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.1) {
                withAnimation(.easeIn(duration: 0.35)) { stage = 2 }
            }
        }
    }

    private struct Ribbon: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX - rect.height * 0.45, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.closeSubpath()
            return p
        }
    }
}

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
                .background(brand.surface.opacity(0.6), in: Capsule())
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))
                .allowsHitTesting(false)

                Spacer()

                if showTimer {
                    Text(verbatim: timeText)
                        .font(.system(.headline, design: .rounded).monospacedDigit())
                        .foregroundStyle(brand.text)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(brand.surface.opacity(0.6), in: Capsule())
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))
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
