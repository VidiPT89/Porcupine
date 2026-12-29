import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class SaveTests: XCTestCase {
    private func tempStore() -> SaveStore {
        SaveStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent("porcupine-\(UUID().uuidString)"))
    }

    private func result(time: Double, sparks: [Bool] = [false, false, false], assisted: Bool = false) -> RunResult {
        var w = GameWorld(level: LevelCatalog.level("ridge-1")!)
        w.sparkTaken = sparks
        w.finished = true
        w.finishTick = Int(time * Tuning.stepRate)
        w.chestnuts = 40
        return RunResult(world: w, assisted: assisted)
    }

    func testSaveRoundTrip() {
        let store = tempStore()
        var game = SaveGame()
        game.apply(result(time: 50), level: LevelCatalog.level("ridge-1")!)
        XCTAssertTrue(store.save(game))
        XCTAssertEqual(store.load(), game)
    }

    func testMissingFileGivesAFreshSave() {
        XCTAssertEqual(tempStore().load(), SaveGame())
    }

    func testOldSaveWithMissingFieldsLoads() throws {
        let store = tempStore()
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        let old = #"{"levels":{"ridge-1":{"completed":true}},"unknownField":3}"#
        try Data(old.utf8).write(to: store.fileURL)
        let game = store.load()
        XCTAssertTrue(game.record("ridge-1").completed)
        XCTAssertEqual(game.record("ridge-1").lumes, 1)
        XCTAssertEqual(game.stats.runs, 0)
    }

    func testDamagedFileFallsBackToTheBackupAndIsKept() throws {
        let store = tempStore()
        var game = SaveGame()
        game.apply(result(time: 50), level: LevelCatalog.level("ridge-1")!)
        store.save(game)
        store.save(game)
        try Data("not json {".utf8).write(to: store.fileURL)
        let loaded = store.load()
        XCTAssertTrue(loaded.record("ridge-1").completed, "the backup should have been used")
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.directory.appendingPathComponent("save.damaged.json").path))
    }

    func testDamagedFileWithoutBackupStartsFresh() throws {
        let store = tempStore()
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        try Data([0xFF, 0x00, 0x12]).write(to: store.fileURL)
        XCTAssertEqual(store.load(), SaveGame())
    }

    func testLumesMedalsAndUnlocks() {
        let level = LevelCatalog.level("ridge-1")!
        var game = SaveGame()
        XCTAssertTrue(LevelCatalog.isUnlocked("ridge-1", save: game))
        let slow = game.apply(result(time: level.medalTimes[0] + 30), level: level)
        XCTAssertTrue(slow.firstClear)
        XCTAssertEqual(game.record("ridge-1").lumes, 1)
        XCTAssertEqual(game.record("ridge-1").medal, .none)

        game.apply(result(time: level.medalTimes[0] - 1, sparks: [true, false, false]), level: level)
        XCTAssertEqual(game.record("ridge-1").medal, .bronze)
        game.apply(result(time: 200, sparks: [false, true, true]), level: level)
        XCTAssertEqual(game.record("ridge-1").lumes, 2, "sparks add up across runs")

        let fast = game.apply(result(time: level.parTime - 1), level: level)
        XCTAssertEqual(fast.newMedal, .amber)
        XCTAssertEqual(game.record("ridge-1").lumes, 3)
        XCTAssertEqual(game.record("ridge-1").bestTime ?? 0, level.parTime - 1, accuracy: 0.02)
    }

    func testAssistedRunsStayOutOfTheRecords() {
        let level = LevelCatalog.level("ridge-1")!
        var game = SaveGame()
        game.apply(result(time: 10, assisted: true), level: level)
        XCTAssertTrue(game.record("ridge-1").completed)
        XCTAssertNil(game.record("ridge-1").bestTime)
        XCTAssertEqual(game.record("ridge-1").medal, .none)
        XCTAssertEqual(game.record("ridge-1").lumes, 1)
    }

    func testMedalTimesAreOrdered() {
        for info in LevelCatalog.levels {
            let t = LevelCatalog.level(info.id)!.medalTimes
            XCTAssertEqual(t.count, 4)
            XCTAssertEqual(t, t.sorted(by: >))
        }
    }
}

final class PreferencesTests: XCTestCase {
    private func defaults() -> UserDefaults {
        let name = "porcupine-tests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    func testFirstLaunchFollowsTheDeviceLanguage() {
        XCTAssertEqual(Preferences.load(from: defaults(), deviceLanguages: ["pt-PT"]).language, .pt)
        XCTAssertEqual(Preferences.load(from: defaults(), deviceLanguages: ["de-DE"]).language, .en)
    }

    func testChoicesSurviveAndIgnoreTheDeviceAfterwards() {
        let d = defaults()
        var p = Preferences.load(from: d, deviceLanguages: ["pt-PT"])
        p.language = .en
        p.appearance = .dark
        p.controls.leftHanded = true
        p.gameSpeed = 0.7
        p.store(in: d)
        let again = Preferences.load(from: d, deviceLanguages: ["pt-PT"])
        XCTAssertEqual(again, p)
        XCTAssertTrue(again.assisted)
    }

    func testOutOfRangeValuesAreBroughtBack() throws {
        let d = defaults()
        d.set(Data(#"{"musicVolume":7,"gameSpeed":0.5,"controls":{"scale":9}}"#.utf8), forKey: Preferences.key)
        let p = Preferences.load(from: d, deviceLanguages: [])
        XCTAssertEqual(p.musicVolume, 1)
        XCTAssertEqual(p.gameSpeed, 0.7)
        XCTAssertEqual(p.controls.scale, 1.4)
        XCTAssertEqual(p.appearance, .system)
    }
}

final class SaveShapeTests: XCTestCase {
    private func store() -> SaveStore {
        SaveStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent("porcupine-shape-\(UUID().uuidString)"))
    }

    /// A readable file whose progress has another shape is set aside, never taken for an empty one.
    func testAFileFromANewerVersionIsSetAsideAndTheBackupSurvives() throws {
        let s = store()
        var good = SaveGame()
        good.levels["ridge-1"] = LevelRecord()
        good.levels["ridge-1"]?.completed = true
        XCTAssertTrue(s.save(good))
        XCTAssertTrue(s.save(good))
        try Data(#"{"version":2,"levels":[1,2,3]}"#.utf8).write(to: s.fileURL)
        let loaded = s.load()
        XCTAssertTrue(loaded.record("ridge-1").completed, "progress comes back from the backup")
        XCTAssertTrue(FileManager.default.fileExists(atPath: s.directory.appendingPathComponent("save.damaged.json").path))
        XCTAssertTrue(s.save(loaded))
        XCTAssertTrue(s.load().record("ridge-1").completed)
    }

    func testOneUnreadableLevelRecordDoesNotWipeTheOthers() throws {
        let s = store()
        try FileManager.default.createDirectory(at: s.directory, withIntermediateDirectories: true)
        try Data(#"{"version":1,"levels":{"ridge-1":null}}"#.utf8).write(to: s.fileURL)
        _ = s.load()
        XCTAssertTrue(FileManager.default.fileExists(atPath: s.directory.appendingPathComponent("save.damaged.json").path))
    }
}
