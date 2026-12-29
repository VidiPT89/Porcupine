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
    case adventure, world1, world2
    case levelRidge1, levelRidge2, levelRidge3, levelTiles1, levelTiles2, levelTiles3
    case bossKettle, bossTram
    case locked, bestTime, noTime, sparksFound, lumes, start, back
    // Game
    case pause, paused, resume, restart, exitToMap, exitToHome
    case quillsCount, chestnutsCount, flowLevel, timeLabel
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
    case about, version, privacy, privacyBody, close
    case on, off
    // Controls
    case skip
    // Modes
    case modes, timeTrial, dailyTrail, endlessRun, collection, records, achievements
    case timeTrialHint, dailyHint, endlessHint, trainingHint, ghost, streakDays, today, distance, metres, bestDistance, caughtTitle
    case scarves, trails, quillStyles, selected, select, lockedItem, earned
    case statChestnuts, statContraptions, statRuns, statPlayTime, statBestFlow, statLumes, statSparks, statStreak
    case continueRun, easyJumps, easyJumpsHint, saveFailed, announceCheckpoint, announceTired, announceSpark
    case storyIntro1a, storyIntro1b, storyIntro1c, storyOutro1a, storyOutro1b
    case storyIntro2a, storyIntro2b, storyIntro2c, storyOutro2a, storyOutro2b
    case showGhost, timeTrialEmpty, newAchievement, aheadOfGhost, behindGhost, runOver, dailyDone, streakNow
    // Requirements
    case reqFree, reqLumes, reqSparks, reqChestnuts, reqContraptions, reqEndless, reqStreak, reqFlow, reqMedal, reqLevel
    case reqAnyLevel, reqAllSparks, reqThreeLumes, reqCleanRun, reqDaily
    // Collection
    case scarf0, scarf1, scarf2, scarf3, scarf4, scarf5, scarf6, scarf7, scarf8, scarf9, scarf10, scarf11
    case trail0, trail1, trail2, trail3, trail4, trail5, trail6, trail7
    case quills0, quills1, quills2, quills3, quills4, quills5
    // Achievements
    case ach1, ach2, ach3, ach4, ach5, ach6, ach7, ach8, ach9, ach10
    case ach11, ach12, ach13, ach14, ach15, ach16, ach17, ach18, ach19, ach20
}

enum Texts {
    static func string(_ key: L, _ language: Language) -> String {
        (language == .pt ? pt[key] : en[key]) ?? key.rawValue
    }

    static func format(_ key: L, _ language: Language, _ args: CVarArg...) -> String {
        String(format: string(key, language), arguments: args)
    }

    /// A gap in seconds, with the decimal separator of the language.
    static func seconds(_ value: Double, _ language: Language) -> String {
        let text = String(format: "%.2f s", abs(value))
        return language == .pt ? text.replacingOccurrences(of: ".", with: ",") : text
    }

    static func worldName(_ world: Int, _ language: Language) -> String {
        let keys: [L] = [.world1, .world2]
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
        "tiles-1": .levelTiles1,
        "tiles-2": .levelTiles2,
        "tiles-3": .levelTiles3,
    ]

    static func bossName(_ kind: String, _ language: Language) -> String {
        switch kind {
        case "kettle": return string(.bossKettle, language)
        case "tram": return string(.bossTram, language)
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
        .levelRidge1: "Primeiros Passos",
        .levelRidge2: "Troncos Ocos",
        .levelRidge3: "O Bule Trovão",
        .bossKettle: "Bule Trovão",
        .levelTiles1: "Ruelas Inclinadas",
        .levelTiles2: "Por Cima dos Telhados",
        .levelTiles3: "O Elétrico Louco",
        .bossTram: "Elétrico Louco",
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
        .quillsCount: "Espinhos: %d",
        .chestnutsCount: "Castanhas: %d",
        .flowLevel: "Fluxo x%d",
        .timeLabel: "Tempo %@",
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
        .privacy: "Política de privacidade",
        .privacyBody: "O Porcupine não recolhe, não transmite nem vende dados. Não tem publicidade, análise de utilização nem rastreio. As definições e o progresso ficam guardados apenas neste dispositivo. Podes apagar o progresso nas Definições, e tudo desaparece ao apagar a app. As ligações para o sítio e para o GitHub abrem serviços externos, com políticas próprias.",
        .close: "Fechar",
        .on: "Ligado",
        .off: "Desligado",
        .skip: "Saltar",
        .modes: "Modos",
        .timeTrial: "Contrarrelógio",
        .dailyTrail: "Trilho do Dia",
        .endlessRun: "Corrida sem Fim",
        .collection: "Coleção",
        .records: "Recordes",
        .achievements: "Conquistas",
        .timeTrialHint: "Corre contra o teu melhor fantasma num nível já concluído.",
        .dailyHint: "Um trilho novo todos os dias, igual em todos os dispositivos.",
        .endlessHint: "A tempestade vem atrás de ti, cada vez mais depressa. Até onde chegas?",
        .trainingHint: "Uma sala livre com um pouco de tudo.",
        .ghost: "Fantasma",
        .streakDays: "Dias seguidos: %d",
        .today: "Hoje",
        .distance: "Distância",
        .metres: "%d m",
        .bestDistance: "Melhor distância",
        .caughtTitle: "A tempestade apanhou-te",
        .scarves: "Lenços",
        .trails: "Rastos",
        .quillStyles: "Espinhos",
        .selected: "Em uso",
        .select: "Usar",
        .lockedItem: "Por abrir",
        .earned: "Conquistada",
        .statChestnuts: "Castanhas apanhadas",
        .statContraptions: "Engenhocas desmontadas",
        .statRuns: "Corridas terminadas",
        .statPlayTime: "Tempo de jogo",
        .statBestFlow: "Maior Fluxo",
        .statLumes: "Lumes acesos",
        .statSparks: "Centelhas encontradas",
        .statStreak: "Melhor sequência de dias",
        .continueRun: "Continuar",
        .easyJumps: "Saltos tolerantes",
        .easyJumpsHint: "Mais tempo para saltar à beira de um desnível e antes de aterrar. Os tempos não contam para os recordes.",
        .saveFailed: "Não foi possível guardar o progresso. Verifica o espaço livre no dispositivo.",
        .announceCheckpoint: "Ponto de controlo",
        .announceTired: "A máquina está cansada. Ataca agora.",
        .announceSpark: "Centelha encontrada",
        .storyIntro1a: "A Serra das Brumas dormia à luz dos Lumes.",
        .storyIntro1b: "Nessa noite, o Dr. Pega levou-os a todos para a sua coleção.",
        .storyIntro1c: "O Pico acordou às escuras. A Faísca sabe o caminho.",
        .storyOutro1a: "O Bule Trovão ficou sem vapor e o farol voltou a acender-se.",
        .storyOutro1b: "O Dr. Pega fugiu para lá da serra, com o resto dos Lumes.",
        .storyIntro2a: "O Bairro dos Azulejos anoiteceu sem um único candeeiro aceso.",
        .storyIntro2b: "O Dr. Pega passou pelos telhados e deixou as Engenhocas a guardar as ruas.",
        .storyIntro2c: "Nos carris, alguma coisa anda à solta.",
        .storyOutro2a: "O Elétrico Louco parou e os candeeiros acenderam-se um a um.",
        .storyOutro2b: "O Dr. Pega voltou a fugir. O Pico e a Faísca vão atrás dele.",
        .showGhost: "Mostrar fantasma",
        .timeTrialEmpty: "Conclui um nível na Aventura para o correres aqui.",
        .newAchievement: "Conquista: %@",
        .aheadOfGhost: "%@ à frente",
        .behindGhost: "%@ atrás",
        .runOver: "Fim da corrida",
        .dailyDone: "Trilho concluído",
        .streakNow: "Sequência",
        .reqFree: "Disponível desde o início",
        .reqLumes: "Acende %d Lumes",
        .reqSparks: "Encontra %d centelhas",
        .reqChestnuts: "Apanha %d castanhas",
        .reqContraptions: "Desmonta %d Engenhocas",
        .reqEndless: "Chega aos %d m na Corrida sem Fim",
        .reqStreak: "Faz o Trilho do Dia %d dias seguidos",
        .reqFlow: "Chega ao Fluxo x%d",
        .reqMedal: "Ganha uma medalha de %@",
        .reqLevel: "Conclui %@",
        .reqAnyLevel: "Conclui um nível",
        .reqAllSparks: "Encontra as 3 centelhas de um nível",
        .reqThreeLumes: "Acende os 3 Lumes de um nível",
        .reqCleanRun: "Conclui um nível sem perder espinhos",
        .reqDaily: "Conclui um Trilho do Dia",
        .scarf0: "Laranja-queimado",
        .scarf1: "Azul-mar",
        .scarf2: "Verde-musgo",
        .scarf3: "Vermelho-papoila",
        .scarf4: "Amarelo-giesta",
        .scarf5: "Branco-sal",
        .scarf6: "Roxo-urze",
        .scarf7: "Azul-azulejo",
        .scarf8: "Rosa-flamingo",
        .scarf9: "Cortiça",
        .scarf10: "Preto-carvão",
        .scarf11: "Dourado-latão",
        .trail0: "Âmbar",
        .trail1: "Brasa",
        .trail2: "Bruma",
        .trail3: "Folha",
        .trail4: "Aurora",
        .trail5: "Maré",
        .trail6: "Castanha",
        .trail7: "Ouro",
        .quills0: "Direitos",
        .quills1: "Curvos",
        .quills2: "Bifurcados",
        .quills3: "Curtos e grossos",
        .quills4: "Longos e finos",
        .quills5: "Emplumados",
        .ach1: "Primeiros passos",
        .ach2: "Chá entornado",
        .ach3: "Olho de pirilampo",
        .ach4: "Colecionador de centelhas",
        .ach5: "Farol aceso",
        .ach6: "A serra inteira",
        .ach7: "Bolsos cheios",
        .ach8: "Outono dourado",
        .ach9: "Aurora",
        .ach10: "Sem um arranhão",
        .ach11: "Mecânico",
        .ach12: "Sucateiro",
        .ach13: "Prata da casa",
        .ach14: "Pés de ouro",
        .ach15: "Âmbar puro",
        .ach16: "Madrugador",
        .ach17: "Três dias a fio",
        .ach18: "Uma semana a fio",
        .ach19: "Mais depressa do que o vento",
        .ach20: "Impossível de apanhar",
    ]

    static let en: [L: String] = [
        .play: "Play",
        .training: "Training",
        .settings: "Settings",
        .tagline: "Run, curl up and never lose your flow.",
        .adventure: "Adventure",
        .world1: "Misty Ridge",
        .world2: "Tilework Quarter",
        .levelRidge1: "First Steps",
        .levelRidge2: "Hollow Logs",
        .levelRidge3: "The Thunder Kettle",
        .bossKettle: "Thunder Kettle",
        .levelTiles1: "Steep Alleys",
        .levelTiles2: "Over the Rooftops",
        .levelTiles3: "The Runaway Tram",
        .bossTram: "Runaway Tram",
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
        .quillsCount: "Quills: %d",
        .chestnutsCount: "Chestnuts: %d",
        .flowLevel: "Flow x%d",
        .timeLabel: "Time %@",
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
        .privacy: "Privacy policy",
        .privacyBody: "Porcupine does not collect, transmit or sell any data. It has no advertising, analytics or tracking. Settings and progress are stored only on this device. You can erase your progress in Settings, and everything goes when you delete the app. The links to the website and to GitHub open external services with their own policies.",
        .close: "Close",
        .on: "On",
        .off: "Off",
        .skip: "Skip",
        .modes: "Modes",
        .timeTrial: "Time Trial",
        .dailyTrail: "Trail of the Day",
        .endlessRun: "Endless Run",
        .collection: "Collection",
        .records: "Records",
        .achievements: "Achievements",
        .timeTrialHint: "Race your best ghost on a level you have finished.",
        .dailyHint: "A new trail every day, the same on every device.",
        .endlessHint: "The storm is behind you, faster and faster. How far can you go?",
        .trainingHint: "A free room with a little of everything.",
        .ghost: "Ghost",
        .streakDays: "Days in a row: %d",
        .today: "Today",
        .distance: "Distance",
        .metres: "%d m",
        .bestDistance: "Best distance",
        .caughtTitle: "The storm caught you",
        .scarves: "Scarves",
        .trails: "Trails",
        .quillStyles: "Quills",
        .selected: "In use",
        .select: "Use",
        .lockedItem: "Locked",
        .earned: "Earned",
        .statChestnuts: "Chestnuts collected",
        .statContraptions: "Contraptions taken apart",
        .statRuns: "Runs finished",
        .statPlayTime: "Time played",
        .statBestFlow: "Highest Flow",
        .statLumes: "Lumes lit",
        .statSparks: "Sparks found",
        .statStreak: "Best streak of days",
        .continueRun: "Continue",
        .easyJumps: "Forgiving jumps",
        .easyJumpsHint: "More time to jump at the edge of a drop and just before landing. Times do not count towards records.",
        .saveFailed: "Your progress could not be saved. Check the free space on this device.",
        .announceCheckpoint: "Checkpoint",
        .announceTired: "The machine is tired. Strike now.",
        .announceSpark: "Spark found",
        .storyIntro1a: "Misty Ridge slept by the light of the Lumes.",
        .storyIntro1b: "That night, Dr. Pega took every one of them for his collection.",
        .storyIntro1c: "Pico woke in the dark. Faísca knows the way.",
        .storyOutro1a: "The Thunder Kettle ran out of steam and the lighthouse shone again.",
        .storyOutro1b: "Dr. Pega fled beyond the ridge with the rest of the Lumes.",
        .storyIntro2a: "Night fell on the Tilework Quarter without a single lamp lit.",
        .storyIntro2b: "Dr. Pega crossed the rooftops and left his Contraptions to guard the streets.",
        .storyIntro2c: "Something is loose on the tram rails.",
        .storyOutro2a: "The Runaway Tram stopped and the lamps came on one by one.",
        .storyOutro2b: "Dr. Pega got away again. Pico and Faísca are right behind him.",
        .showGhost: "Show ghost",
        .timeTrialEmpty: "Finish a level in Adventure to race it here.",
        .newAchievement: "Achievement: %@",
        .aheadOfGhost: "%@ ahead",
        .behindGhost: "%@ behind",
        .runOver: "Run over",
        .dailyDone: "Trail complete",
        .streakNow: "Streak",
        .reqFree: "Available from the start",
        .reqLumes: "Light %d Lumes",
        .reqSparks: "Find %d sparks",
        .reqChestnuts: "Collect %d chestnuts",
        .reqContraptions: "Take apart %d contraptions",
        .reqEndless: "Reach %d m in the Endless Run",
        .reqStreak: "Finish the Trail of the Day %d days in a row",
        .reqFlow: "Reach Flow x%d",
        .reqMedal: "Earn the %@ medal",
        .reqLevel: "Finish %@",
        .reqAnyLevel: "Finish a level",
        .reqAllSparks: "Find all 3 sparks in a level",
        .reqThreeLumes: "Light all 3 Lumes of a level",
        .reqCleanRun: "Finish a level without losing a quill",
        .reqDaily: "Finish a Trail of the Day",
        .scarf0: "Burnt orange",
        .scarf1: "Sea blue",
        .scarf2: "Moss green",
        .scarf3: "Poppy red",
        .scarf4: "Broom yellow",
        .scarf5: "Salt white",
        .scarf6: "Heather purple",
        .scarf7: "Tile blue",
        .scarf8: "Flamingo pink",
        .scarf9: "Cork",
        .scarf10: "Charcoal black",
        .scarf11: "Brass gold",
        .trail0: "Amber",
        .trail1: "Ember",
        .trail2: "Mist",
        .trail3: "Leaf",
        .trail4: "Aurora",
        .trail5: "Tide",
        .trail6: "Chestnut",
        .trail7: "Gold",
        .quills0: "Straight",
        .quills1: "Curved",
        .quills2: "Forked",
        .quills3: "Short and thick",
        .quills4: "Long and thin",
        .quills5: "Feathered",
        .ach1: "First steps",
        .ach2: "Spilt tea",
        .ach3: "Firefly eyes",
        .ach4: "Spark collector",
        .ach5: "Lighthouse lit",
        .ach6: "The whole ridge",
        .ach7: "Full pockets",
        .ach8: "Golden autumn",
        .ach9: "Aurora",
        .ach10: "Not a scratch",
        .ach11: "Mechanic",
        .ach12: "Scrap dealer",
        .ach13: "House silver",
        .ach14: "Golden feet",
        .ach15: "Pure amber",
        .ach16: "Early riser",
        .ach17: "Three days running",
        .ach18: "A week running",
        .ach19: "Faster than the wind",
        .ach20: "Impossible to catch",
    ]
}
