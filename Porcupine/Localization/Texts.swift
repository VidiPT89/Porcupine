import Foundation

enum Language: String, Codable, CaseIterable {
    case pt, en

    /// Portuguese when the device prefers it, English otherwise.
    static func preferred(from identifiers: [String]) -> Language {
        (identifiers.first ?? "en").lowercased().hasPrefix("pt") ? .pt : .en
    }
}

/// Every piece of text the player can read. Both languages live in `Texts`, so a test can prove none is missing.
enum L: String, CaseIterable {
    // Home
    case play, training, settings, tagline
    // Map
    case adventure, world1, world2, world3, world4, world5, world6
    case levelRidge1, levelRidge2, levelRidge3
    case bossKettle
    case locked, bestTime, noTime, sparksFound, lumes, start, back
    // Game
    case pause, paused, resume, restart, exitToMap, exitToHome
    case quillsCount, chestnutsCount, flowLevel, timeLabel, aurora
    // Result
    case levelComplete, time, chestnuts, sparks, score, newBest, next, retry, map
    case lumeFinish, lumeSparks, lumeTime, assistedNote, timeToBeat
    case medalBronze, medalSilver, medalGold, medalAmber, medalNone
    // Settings
    case language, appearance, light, dark, system
    case sound, music, effects, haptics
    case controls, controlSize, controlOpacity, controlInsetX, controlInsetY, leftHanded, oneTouch, oneTouchHint, preview
    case game, speed, speedHint, invincible, invincibleHint, showTimer
    case data, eraseProgress, eraseTitle, eraseMessage, erase, cancel, erased
    case about, version, website, github, privacy, privacyBody, close, done
    case on, off
    // Controls
    case jump, quill
    case skip
}

enum Texts {
    static func string(_ key: L, _ language: Language) -> String {
        (language == .pt ? pt[key] : en[key]) ?? key.rawValue
    }

    static func format(_ key: L, _ language: Language, _ args: CVarArg...) -> String {
        String(format: string(key, language), arguments: args)
    }

    static func worldName(_ world: Int, _ language: Language) -> String {
        let keys: [L] = [.world1, .world2, .world3, .world4, .world5, .world6]
        return world >= 1 && world <= keys.count ? string(keys[world - 1], language) : ""
    }

    static func levelName(_ id: String, _ language: Language) -> String {
        guard let key = levelKeys[id] else { return id }
        return string(key, language)
    }

    static let levelKeys: [String: L] = [
        "ridge-1": .levelRidge1,
        "ridge-2": .levelRidge2,
        "ridge-3": .levelRidge3,
    ]

    static func bossName(_ kind: String, _ language: Language) -> String {
        switch kind {
        case "kettle": return string(.bossKettle, language)
        default: return ""
        }
    }

    static func medalName(_ medal: Medal, _ language: Language) -> String {
        let keys: [L] = [.medalNone, .medalBronze, .medalSilver, .medalGold, .medalAmber]
        return string(keys[medal.rawValue], language)
    }

    static let pt: [L: String] = [
        .play: "Jogar",
        .training: "Treino",
        .settings: "Definições",
        .tagline: "Corre, enrola-te e não percas o embalo.",
        .adventure: "Aventura",
        .world1: "Serra das Brumas",
        .world2: "Bairro dos Azulejos",
        .world3: "Salinas de Vidro",
        .world4: "Montado de Cortiça",
        .world5: "Costa dos Gigantes",
        .world6: "A Grande Lanterna",
        .levelRidge1: "Primeiros Passos",
        .levelRidge2: "Troncos Ocos",
        .levelRidge3: "O Bule Trovão",
        .bossKettle: "Bule Trovão",
        .locked: "Fechado",
        .bestTime: "Melhor tempo",
        .noTime: "Sem tempo",
        .sparksFound: "Centelhas",
        .lumes: "Lumes",
        .start: "Começar",
        .back: "Voltar",
        .pause: "Pausa",
        .paused: "Em pausa",
        .resume: "Continuar",
        .restart: "Recomeçar",
        .exitToMap: "Sair para o mapa",
        .exitToHome: "Sair",
        .quillsCount: "%d espinhos",
        .chestnutsCount: "%d castanhas",
        .flowLevel: "Fluxo x%d",
        .timeLabel: "Tempo %@",
        .aurora: "Aurora",
        .levelComplete: "Nível concluído",
        .time: "Tempo",
        .chestnuts: "Castanhas",
        .sparks: "Centelhas",
        .score: "Pontos",
        .newBest: "Novo recorde",
        .next: "Seguinte",
        .retry: "Repetir",
        .map: "Mapa",
        .lumeFinish: "Chegar ao fim",
        .lumeSparks: "Encontrar as 3 centelhas",
        .lumeTime: "Acabar em %@",
        .assistedNote: "Com ajudas ligadas, o tempo não conta para os recordes.",
        .timeToBeat: "Tempo a bater",
        .medalBronze: "Bronze",
        .medalSilver: "Prata",
        .medalGold: "Ouro",
        .medalAmber: "Âmbar",
        .medalNone: "Sem medalha",
        .language: "Idioma",
        .appearance: "Aparência",
        .light: "Claro",
        .dark: "Escuro",
        .system: "Sistema",
        .sound: "Som",
        .music: "Música",
        .effects: "Efeitos",
        .haptics: "Vibração",
        .controls: "Controlos",
        .controlSize: "Tamanho",
        .controlOpacity: "Opacidade",
        .controlInsetX: "Distância às margens",
        .controlInsetY: "Altura",
        .leftHanded: "Modo canhoto",
        .oneTouch: "Modo de um toque",
        .oneTouchHint: "O Pico corre sozinho; tu só saltas e usas os espinhos.",
        .preview: "Pré-visualização",
        .game: "Jogo",
        .speed: "Velocidade do jogo",
        .speedHint: "Abaixo de 100%, os tempos não contam para os recordes.",
        .invincible: "Invencibilidade",
        .invincibleHint: "O Pico não perde espinhos. Os tempos não contam para os recordes.",
        .showTimer: "Mostrar cronómetro",
        .data: "Dados",
        .eraseProgress: "Apagar progresso",
        .eraseTitle: "Apagar todo o progresso?",
        .eraseMessage: "Perdes os níveis concluídos, os tempos e as centelhas. As definições ficam como estão.",
        .erase: "Apagar",
        .cancel: "Cancelar",
        .erased: "Progresso apagado",
        .about: "Acerca",
        .version: "Versão",
        .website: "Sítio na Internet",
        .github: "GitHub",
        .privacy: "Política de privacidade",
        .privacyBody: "O Porcupine não recolhe, não transmite nem vende dados. Não tem publicidade, análise de utilização nem rastreio. As definições e o progresso ficam guardados apenas neste dispositivo e podes apagá-los nas Definições. As ligações para o sítio e para o GitHub abrem serviços externos, com políticas próprias.",
        .close: "Fechar",
        .done: "Concluído",
        .on: "Ligado",
        .off: "Desligado",
        .jump: "Salto",
        .quill: "Espinho",
        .skip: "Saltar",
    ]

    static let en: [L: String] = [
        .play: "Play",
        .training: "Training",
        .settings: "Settings",
        .tagline: "Run, curl up and never lose your flow.",
        .adventure: "Adventure",
        .world1: "Misty Ridge",
        .world2: "Tilework Quarter",
        .world3: "Glass Saltpans",
        .world4: "Cork Plains",
        .world5: "Giant's Coast",
        .world6: "The Great Lantern",
        .levelRidge1: "First Steps",
        .levelRidge2: "Hollow Logs",
        .levelRidge3: "The Thunder Kettle",
        .bossKettle: "Thunder Kettle",
        .locked: "Locked",
        .bestTime: "Best time",
        .noTime: "No time yet",
        .sparksFound: "Sparks",
        .lumes: "Lumes",
        .start: "Start",
        .back: "Back",
        .pause: "Pause",
        .paused: "Paused",
        .resume: "Resume",
        .restart: "Restart",
        .exitToMap: "Exit to map",
        .exitToHome: "Exit",
        .quillsCount: "%d quills",
        .chestnutsCount: "%d chestnuts",
        .flowLevel: "Flow x%d",
        .timeLabel: "Time %@",
        .aurora: "Aurora",
        .levelComplete: "Level complete",
        .time: "Time",
        .chestnuts: "Chestnuts",
        .sparks: "Sparks",
        .score: "Score",
        .newBest: "New record",
        .next: "Next",
        .retry: "Retry",
        .map: "Map",
        .lumeFinish: "Reach the end",
        .lumeSparks: "Find all 3 sparks",
        .lumeTime: "Finish in %@",
        .assistedNote: "With assists on, the time does not count towards records.",
        .timeToBeat: "Time to beat",
        .medalBronze: "Bronze",
        .medalSilver: "Silver",
        .medalGold: "Gold",
        .medalAmber: "Amber",
        .medalNone: "No medal",
        .language: "Language",
        .appearance: "Appearance",
        .light: "Light",
        .dark: "Dark",
        .system: "System",
        .sound: "Sound",
        .music: "Music",
        .effects: "Effects",
        .haptics: "Haptics",
        .controls: "Controls",
        .controlSize: "Size",
        .controlOpacity: "Opacity",
        .controlInsetX: "Distance from the edges",
        .controlInsetY: "Height",
        .leftHanded: "Left-handed mode",
        .oneTouch: "One-touch mode",
        .oneTouchHint: "Pico runs by himself; you only jump and use the quills.",
        .preview: "Preview",
        .game: "Game",
        .speed: "Game speed",
        .speedHint: "Below 100%, times do not count towards records.",
        .invincible: "Invincibility",
        .invincibleHint: "Pico loses no quills. Times do not count towards records.",
        .showTimer: "Show timer",
        .data: "Data",
        .eraseProgress: "Erase progress",
        .eraseTitle: "Erase all progress?",
        .eraseMessage: "You lose finished levels, times and sparks. Settings stay as they are.",
        .erase: "Erase",
        .cancel: "Cancel",
        .erased: "Progress erased",
        .about: "About",
        .version: "Version",
        .website: "Website",
        .github: "GitHub",
        .privacy: "Privacy policy",
        .privacyBody: "Porcupine does not collect, transmit or sell any data. It has no advertising, analytics or tracking. Settings and progress are stored only on this device and can be erased in Settings. The links to the website and to GitHub open external services with their own policies.",
        .close: "Close",
        .done: "Done",
        .on: "On",
        .off: "Off",
        .jump: "Jump",
        .quill: "Quill",
        .skip: "Skip",
    ]
}
