import AVFoundation

/// Plays the synthesised music and effects. Every call returns at once; the work happens on its own queue,
/// so sound can never stall the game.
final class AudioEngine {
    static let shared = AudioEngine()

    private let queue = DispatchQueue(label: "dev.ividi.Porcupine.audio", qos: .userInitiated)
    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: Synth.rate, channels: 1)!
    private let effectsMixer = AVAudioMixerNode()
    private let musicMixer = AVAudioMixerNode()
    private var effectPlayers: [AVAudioPlayerNode] = []
    private var nextPlayer = 0
    private var musicPlayers: [AVAudioPlayerNode] = []
    private var effects: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var themes: [MusicTheme: [AVAudioPCMBuffer]] = [:]

    private var built = false
    private var theme: MusicTheme?
    private var flowLevel = 1
    private var musicVolume: Float = 0.7
    private var effectsVolume: Float = 0.9
    private var ducked = false
    private var lastPlayed: [SoundEffect: TimeInterval] = [:]
    private var observers: [NSObjectProtocol] = []

    private init() {}

    // MARK: Public

    func start(musicVolume: Double, effectsVolume: Double) {
        queue.async {
            self.musicVolume = Float(musicVolume)
            self.effectsVolume = Float(effectsVolume)
            self.build()
        }
    }

    func setVolumes(music: Double, effects: Double) {
        queue.async {
            self.musicVolume = Float(music)
            self.effectsVolume = Float(effects)
            self.applyVolumes()
        }
    }

    func play(_ effect: SoundEffect, volume: Float = 1) {
        queue.async {
            guard self.built, self.effectsVolume > 0.001, let buffer = self.effects[effect] else { return }
            // The same sound twice within a few milliseconds only adds harshness.
            let now = ProcessInfo.processInfo.systemUptime
            if let last = self.lastPlayed[effect], now - last < 0.03 { return }
            self.lastPlayed[effect] = now
            guard self.ensureRunning() else { return }
            let player = self.effectPlayers[self.nextPlayer]
            self.nextPlayer = (self.nextPlayer + 1) % self.effectPlayers.count
            player.stop()
            player.volume = volume
            player.scheduleBuffer(buffer, at: nil, options: [])
            player.play()
        }
    }

    /// Starts a theme, or keeps it going if it is already the one playing.
    func playMusic(_ theme: MusicTheme) {
        queue.async {
            guard self.theme != theme else { return }
            self.theme = theme
            self.flowLevel = 1
            self.startMusic()
        }
    }

    func stopMusic() {
        queue.async {
            self.theme = nil
            self.musicPlayers.forEach { $0.stop() }
        }
    }

    /// Layers two to four fade in as the Flow rises.
    func setFlow(_ level: Int) {
        queue.async {
            self.flowLevel = max(1, min(4, level))
            self.applyVolumes()
        }
    }

    /// Lowers the music while the game is paused.
    func setDucked(_ ducked: Bool) {
        queue.async {
            self.ducked = ducked
            self.applyVolumes()
        }
    }

    /// Called when the app returns to the foreground.
    func resume() {
        queue.async {
            guard self.built else { return }
            // Coming back from Control Centre leaves the music playing; only restart what was stopped.
            let wasRunning = self.engine.isRunning
            if self.ensureRunning() && !(wasRunning && self.musicPlayers.contains { $0.isPlaying }) { self.startMusic() }
        }
    }

    func suspend() {
        queue.async {
            guard self.built else { return }
            self.musicPlayers.forEach { $0.stop() }
            self.engine.pause()
        }
    }

    // MARK: Graph

    private func buffer(_ samples: [Float]) -> AVAudioPCMBuffer? {
        guard let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(max(1, samples.count))) else { return nil }
        b.frameLength = AVAudioFrameCount(samples.count)
        if let channel = b.floatChannelData?[0] {
            samples.withUnsafeBufferPointer { src in
                if let base = src.baseAddress { channel.update(from: base, count: samples.count) }
            }
        }
        return b
    }

    private func build() {
        guard !built else { return }
        // Ambient: follows the silent switch and lets the player's own music keep going.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        engine.attach(effectsMixer)
        engine.attach(musicMixer)
        engine.connect(effectsMixer, to: engine.mainMixerNode, format: format)
        engine.connect(musicMixer, to: engine.mainMixerNode, format: format)
        for _ in 0..<10 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: effectsMixer, format: format)
            effectPlayers.append(p)
        }
        for _ in 0..<4 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: musicMixer, format: format)
            p.volume = 0
            musicPlayers.append(p)
        }
        for effect in SoundEffect.all {
            effects[effect] = buffer(effect.samples())
        }
        built = true
        applyVolumes()
        observe()
        if ensureRunning() { startMusic() }
    }

    private func observe() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .ended else { return }
            self?.resume()
        })
        // Plugging in or removing headphones rebuilds the hardware route and stops the engine.
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            self?.resume()
        })
        // After the system's audio services restart, the session and the engine have to be set up again.
        observers.append(center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { [weak self] _ in
            guard let self else { return }
            self.queue.async {
                guard self.built else { return }
                try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
                self.musicPlayers.forEach { $0.stop() }
                self.effectPlayers.forEach { $0.stop() }
                self.engine.stop()
                self.engine.reset()
                if self.ensureRunning() { self.startMusic() }
            }
        })
    }

    private func ensureRunning() -> Bool {
        if engine.isRunning { return true }
        try? AVAudioSession.sharedInstance().setActive(true)
        engine.prepare()
        do {
            try engine.start()
            return true
        } catch {
            return false
        }
    }

    private func startMusic() {
        guard built, let theme, engine.isRunning else { return }
        if themes[theme] == nil {
            themes[theme] = theme.layers().compactMap { buffer($0) }
        }
        guard let layers = themes[theme], layers.count == musicPlayers.count, self.theme == theme else { return }
        musicPlayers.forEach { $0.stop() }
        // All four layers start on the same sample so they stay in step for as long as they loop.
        let start = AVAudioTime(hostTime: mach_absolute_time() + AVAudioTime.hostTime(forSeconds: 0.12))
        for (player, layer) in zip(musicPlayers, layers) {
            player.scheduleBuffer(layer, at: nil, options: [.loops])
            player.play(at: start)
        }
        applyVolumes()
    }

    private func applyVolumes() {
        guard built else { return }
        effectsMixer.outputVolume = effectsVolume
        musicMixer.outputVolume = musicVolume * (ducked ? 0.3 : 1) * 0.75
        for (i, player) in musicPlayers.enumerated() {
            player.volume = i < flowLevel ? 1 : 0
        }
    }
}
