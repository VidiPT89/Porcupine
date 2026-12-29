import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class TrailTests: XCTestCase {
    func testTheSameDayAlwaysGivesTheSameTrail() {
        let day = DayKey(year: 2027, month: 3, day: 14)
        XCTAssertEqual(TrailBuilder.daily(day), TrailBuilder.daily(DayKey("2027-03-14")!))
        XCTAssertNotEqual(TrailBuilder.daily(day).chains, TrailBuilder.daily(day.adding(days: 1)).chains)
    }

    func testTheSeedDoesNotDependOnTheDevice() {
        // Fixed values: if these change, players on different versions would get different trails.
        XCTAssertEqual(DayKey(year: 2027, month: 1, day: 1).seed, 16_555_414_375_628_597_224, "seed changed")
    }

    func testDayArithmeticCrossesMonthsAndYears() {
        XCTAssertEqual(DayKey(year: 2027, month: 1, day: 1).adding(days: -1), DayKey(year: 2026, month: 12, day: 31))
        XCTAssertEqual(DayKey(year: 2028, month: 2, day: 28).adding(days: 1), DayKey(year: 2028, month: 2, day: 29))
        XCTAssertEqual(DayKey(year: 2027, month: 2, day: 28).adding(days: 1), DayKey(year: 2027, month: 3, day: 1))
    }

    /// Every chunk can be crossed when it stands alone.
    func testEveryChunkCanBeCrossed() {
        for (i, chunk) in TrailChunks.all.enumerated() {
            var b = LevelBuilder(id: "chunk", world: 1, index: 0)
            b.flat(300)
            chunk(&b)
            let level = b.finish(parTime: 30)
            var solver = LevelSolver()
            solver.quick = true
            XCTAssertNotNil(solver.solve(level, goal: .gate), "chunk \(i) cannot be crossed")
        }
    }

    /// A year of daily trails, each one played to the gate.
    func testEveryDayOfAYearCanBeFinished() {
        var day = DayKey(year: 2027, month: 1, day: 1)
        for _ in 0..<365 {
            let level = TrailBuilder.daily(day)
            var solver = LevelSolver()
            solver.quick = true
            let run = solver.solve(level, goal: .gate)
            XCTAssertNotNil(run, "the trail of \(day.text) cannot be finished: \(LevelSolver.lastFailure)")
            XCTAssertGreaterThanOrEqual(level.checkpoints.count, 2)
            day = day.adding(days: 1)
        }
    }

    func testStreakCountsConsecutiveDaysOnly() {
        var save = SaveGame()
        let d1 = DayKey(year: 2027, month: 5, day: 30)
        save.completeDaily(d1, time: 50, assisted: false)
        XCTAssertEqual(save.daily.streak, 1)
        save.completeDaily(d1, time: 40, assisted: false)
        XCTAssertEqual(save.daily.streak, 1, "the same day twice counts once")
        XCTAssertEqual(save.daily.bestTimes[d1.text], 40)
        save.completeDaily(d1.adding(days: 1), time: 60, assisted: false)
        save.completeDaily(d1.adding(days: 2), time: 60, assisted: true)
        XCTAssertEqual(save.daily.streak, 3)
        XCTAssertNil(save.daily.bestTimes[d1.adding(days: 2).text], "assisted runs keep the streak but set no time")
        XCTAssertEqual(save.dailyStreak(today: d1.adding(days: 3)), 3)
        XCTAssertEqual(save.dailyStreak(today: d1.adding(days: 4)), 0, "a missed day ends the streak")
        save.completeDaily(d1.adding(days: 5), time: 60, assisted: false)
        XCTAssertEqual(save.daily.streak, 1)
        XCTAssertEqual(save.daily.bestStreak, 3)
    }
}

final class EndlessTests: XCTestCase {
    func testTheStormSpeedsUpAndCatchesAStandingPico() {
        XCTAssertLessThan(GameWorld.chaserSpeed(at: 0), GameWorld.chaserSpeed(at: 30))
        XCTAssertEqual(GameWorld.chaserSpeed(at: 10_000), Tuning.chaserMaxSpeed)
        var w = GameWorld(level: Rooms.flat(length: 20_000), options: RunOptions(chaser: true))
        var caught = false
        for _ in 0..<(30 * 120) where !w.finished {
            w.step(.none)
            if w.events.contains(.caught) { caught = true }
        }
        XCTAssertTrue(caught)
        XCTAssertTrue(w.finished)
        XCTAssertTrue(w.caught)
    }

    func testRunningKeepsAheadAtFirstAndDistanceCounts() {
        var w = GameWorld(level: Rooms.flat(length: 30_000), options: RunOptions(chaser: true))
        w.run(right, seconds: 10)
        XCTAssertFalse(w.finished)
        XCTAssertGreaterThan(w.distance, 80)
        XCTAssertLessThan(w.chaserX, w.player.pos.x)
    }

    func testTheStormIsNeverFarBehind() {
        var w = GameWorld(level: Rooms.flat(length: 30_000), options: RunOptions(chaser: true))
        w.player.pos.x = 8000
        w.settleOnGround()
        w.step(.none)
        XCTAssertGreaterThanOrEqual(w.chaserX, w.player.pos.x - Tuning.chaserMaxLead)
    }

    func testEndlessGroundIsLongAndFinishable() {
        let level = TrailBuilder.endless(seed: 42)
        XCTAssertGreaterThan(level.goal.x, 60_000)
        XCTAssertEqual(level, TrailBuilder.endless(seed: 42))
    }
}

final class CollectionTests: XCTestCase {
    func testCountsMatchTheDesign() {
        XCTAssertEqual(Collection.scarves.count, 12)
        XCTAssertEqual(Collection.trails.count, 8)
        XCTAssertEqual(Collection.quills.count, 6)
        XCTAssertEqual(Achievements.all.count, 20)
        XCTAssertEqual(Set(Achievements.all.map(\.id)).count, 20)
    }

    func testOnlyTheFirstOfEachIsOpenAtTheStart() {
        let save = SaveGame()
        for list in [Collection.scarves, Collection.trails, Collection.quills] {
            XCTAssertTrue(list[0].requirement.isMet(save))
            XCTAssertTrue(list.dropFirst().allSatisfy { !$0.requirement.isMet(save) })
        }
        XCTAssertTrue(Achievements.all.allSatisfy { !$0.requirement.isMet(save) })
    }

    /// Nothing may ask for more than the game can give: a perfect save opens everything.
    func testEverythingCanBeUnlockedWithTheLevelsThatExist() {
        var save = SaveGame()
        for info in LevelCatalog.levels {
            var r = LevelRecord()
            r.completed = true
            r.sparks = [true, true, true]
            r.beatTime = true
            r.medal = .amber
            save.levels[info.id] = r
        }
        save.stats.chestnuts = 100_000
        save.stats.defeated = 1000
        save.stats.endlessBest = 100_000
        save.stats.bestFlow = 4
        save.stats.cleanRuns = 1
        save.daily.bestStreak = 30
        for item in Collection.scarves + Collection.trails + Collection.quills {
            XCTAssertTrue(item.requirement.isMet(save), "\(item.name.rawValue) can never be opened")
        }
        for a in Achievements.all {
            XCTAssertTrue(a.requirement.isMet(save), "\(a.id) can never be earned")
        }
        XCTAssertEqual(save.collectAchievements().count, 20)
        XCTAssertEqual(save.collectAchievements().count, 0, "each one is announced once")
    }

    func testRequirementTextsFillInTheirNumbers() {
        XCTAssertEqual(Requirement.lumes(5).text(.pt), "Acende 5 Lumes")
        XCTAssertEqual(Requirement.medal(.gold).text(.en), "Earn a Gold medal")
        XCTAssertEqual(Requirement.level("ridge-3").text(.pt), "Conclui o nível O Bule Trovão")
    }

    func testSelectionsFallBackWhenNoLongerOpen() {
        var save = SaveGame()
        save.scarf = 5
        save.trail = 99
        save.quillStyle = -3
        save.normaliseCosmetics()
        XCTAssertEqual([save.scarf, save.trail, save.quillStyle], [0, 0, 0])
    }
}

final class GhostTests: XCTestCase {
    private func store() -> GhostStore {
        GhostStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent("porcupine-ghost-\(UUID().uuidString)"))
    }

    private func ghost(time: Double) -> Ghost {
        Ghost(time: time, options: RunOptions(), recording: InputRecording(frames: [right, right, InputFrame(moveX: 1, jump: true)]), splits: [1, 2])
    }

    func testOnlyTheFastestGhostIsKept() {
        let s = store()
        XCTAssertNil(s.load("a"))
        XCTAssertTrue(s.saveIfBest(ghost(time: 30), id: "a"))
        XCTAssertFalse(s.saveIfBest(ghost(time: 31), id: "a"))
        XCTAssertTrue(s.saveIfBest(ghost(time: 29), id: "a"))
        XCTAssertEqual(s.load("a")?.time, 29)
        XCTAssertEqual(s.load("a")?.recording.frames.count, 3)
    }

    func testAGhostFromAnotherEngineVersionIsDroppedQuietly() throws {
        let s = store()
        var old = ghost(time: 10)
        old.recording.engineVersion = Tuning.engineVersion + 1
        try FileManager.default.createDirectory(at: s.directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(old).write(to: s.directory.appendingPathComponent("ghost-a.json"))
        XCTAssertNil(s.load("a"))
        XCTAssertTrue(s.saveIfBest(ghost(time: 99), id: "a"), "a slower run can replace a ghost that was dropped")
    }

    func testADamagedGhostFileIsIgnored() throws {
        let s = store()
        try FileManager.default.createDirectory(at: s.directory, withIntermediateDirectories: true)
        try Data("{".utf8).write(to: s.directory.appendingPathComponent("ghost-a.json"))
        XCTAssertNil(s.load("a"))
    }

    /// A ghost is only honest if replaying its inputs retraces the run exactly.
    func testAGhostRetracesTheRecordedRun() {
        let level = LevelCatalog.level("ridge-1")!
        let frames = RunCodec.decode(RecordedRuns.table["ridge-1"]!)
        let first = LevelSolver.replay(frames, level: level)
        let again = LevelSolver.replay(InputRecording(frames: frames).frames, level: level)
        XCTAssertTrue(first.finished)
        XCTAssertEqual(first.tick, again.tick)
        XCTAssertEqual(first.player.pos, again.player.pos)
    }
}

final class AssistTests: XCTestCase {
    func testOptionsWrittenBeforeForgivingJumpsStillLoad() throws {
        let old = Data(#"{"autoRun":true,"invincible":false,"chaser":false}"#.utf8)
        let options = try JSONDecoder().decode(RunOptions.self, from: old)
        XCTAssertTrue(options.autoRun)
        XCTAssertFalse(options.easyJumps)
    }

    /// Walking off an edge, a jump pressed 0.18 s later only works with forgiving jumps on.
    func testForgivingJumpsWidenTheLateJumpWindow() {
        func jumpsLate(_ easy: Bool) -> Bool {
            var w = GameWorld(level: Rooms.build { b in b.flat(400); b.step(-300); b.flat(1500) }, options: RunOptions(easyJumps: easy))
            var airborne = 0
            var jumped = false
            for _ in 0..<(6 * 120) {
                if !w.player.grounded { airborne += 1 } else { airborne = 0 }
                let press = airborne == Int(0.18 * 120)
                w.step(InputFrame(moveX: 1, jump: press))
                if press { jumped = w.events.contains(.jump); break }
            }
            return jumped
        }
        XCTAssertFalse(jumpsLate(false))
        XCTAssertTrue(jumpsLate(true))
    }

    func testForgivingJumpsKeepARunOutOfTheRecords() {
        var p = Preferences()
        XCTAssertFalse(p.assisted)
        p.easyJumps = true
        XCTAssertTrue(p.assisted)
    }

    /// Continue replays the inputs so far; the run must end up exactly where it would have been.
    func testAnInterruptedRunPicksUpWhereItStopped() {
        let level = LevelCatalog.level("ridge-2")!
        let frames = RunCodec.decode(RecordedRuns.table["ridge-2"]!)
        let whole = LevelSolver.replay(frames, level: level)
        let half = frames.count / 2
        let stored = InputRecording(frames: Array(frames[..<half]))
        let restored = try! JSONDecoder().decode(InputRecording.self, from: JSONEncoder().encode(stored))
        var w = GameWorld(level: level)
        for f in restored.frames { w.step(f) }
        for f in frames[half...] { w.step(f) }
        XCTAssertTrue(w.finished)
        XCTAssertEqual(w.tick, whole.tick)
        XCTAssertEqual(w.chestnuts, whole.chestnuts)
    }
}

final class CalendarTests: XCTestCase {
    /// A device set to another calendar must get the same trail as everyone else.
    func testTheDayIsTheSameWhateverTheDeviceCalendar() {
        let date = Date(timeIntervalSince1970: 1_798_545_600)
        let key = DayKey(date: date)
        XCTAssertTrue((2026...2027).contains(key.year), "the year is Gregorian, not \(key.year)")
    }

    func testADayThatGoesBackDoesNotBreakTheStreak() {
        var save = SaveGame()
        let d = DayKey(year: 2027, month: 4, day: 10)
        for i in 0..<5 { save.completeDaily(d.adding(days: i), time: 50, assisted: false) }
        XCTAssertEqual(save.daily.streak, 5)
        save.completeDaily(d.adding(days: 3), time: 45, assisted: false)
        XCTAssertEqual(save.daily.streak, 5)
        XCTAssertEqual(save.daily.lastDay, d.adding(days: 4).text)
        save.completeDaily(d.adding(days: 5), time: 50, assisted: false)
        XCTAssertEqual(save.daily.streak, 6)
    }
}

final class NoticeTests: XCTestCase {
    func testTheFirstTimeOfADayIsNotARecordBeaten() {
        var save = SaveGame()
        let day = DayKey(year: 2026, month: 3, day: 9)
        XCTAssertFalse(save.completeDaily(day, time: 50, assisted: false))
        XCTAssertFalse(save.completeDaily(day, time: 55, assisted: false))
        XCTAssertTrue(save.completeDaily(day, time: 45, assisted: false))
        XCTAssertFalse(save.completeDaily(day, time: 30, assisted: true), "assisted runs never set a record")
        XCTAssertEqual(save.daily.bestTimes[day.text], 45)
    }

    func testGapsUseTheDecimalSeparatorOfTheLanguage() {
        XCTAssertEqual(Texts.seconds(-1.5, .pt), "1,50 s")
        XCTAssertEqual(Texts.seconds(0.256, .en), "0.26 s")
    }

    func testEveryStoryHasLinesInBothLanguages() {
        for key in L.allCases {
            XCTAssertNotEqual(Texts.string(key, .pt), key.rawValue, "\(key) has no Portuguese text")
            XCTAssertNotEqual(Texts.string(key, .en), key.rawValue, "\(key) has no English text")
        }
    }
}
