import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

/// Packs inputs as bytes: the input byte followed by a two-byte little-endian run length.
enum RunCodec {
    static func encode(_ frames: [InputFrame]) -> String {
        var bytes: [UInt8] = []
        var i = 0
        while i < frames.count {
            var n = 1
            while i + n < frames.count && frames[i + n] == frames[i] && n < 65535 { n += 1 }
            bytes.append(frames[i].raw)
            bytes.append(UInt8(n & 0xFF))
            bytes.append(UInt8(n >> 8))
            i += n
        }
        return Data(bytes).base64EncodedString()
    }

    static func decode(_ text: String) -> [InputFrame] {
        guard let data = Data(base64Encoded: text) else { return [] }
        let bytes = [UInt8](data)
        var out: [InputFrame] = []
        var i = 0
        while i + 2 < bytes.count {
            let n = Int(bytes[i + 1]) | Int(bytes[i + 2]) << 8
            out.append(contentsOf: [InputFrame](repeating: InputFrame(raw: bytes[i]), count: n))
            i += 3
        }
        return out
    }
}

final class LevelRunTests: XCTestCase {
    /// Every level has a stored run that reaches the gate, and one for each spark.
    func testEveryLevelCanBeFinishedAndEverySparkReached() {
        for info in LevelCatalog.levels {
            guard let level = LevelCatalog.level(info.id) else { XCTFail("missing \(info.id)"); continue }
            XCTAssertEqual(level.sparks.count, 3, "\(info.id) needs three sparks")
            XCTAssertEqual(level.sparkGuides.count, 3, "\(info.id) needs a guide for each spark")
            guard let run = RecordedRuns.table[info.id] else { XCTFail("no stored run for \(info.id)"); continue }
            let w = LevelSolver.replay(RunCodec.decode(run), level: level)
            XCTAssertTrue(w.finished, "\(info.id): the stored run stops at x \(Int(w.player.pos.x)) of \(Int(level.goal.x))")
            for i in 0..<level.sparks.count {
                guard let sparkRun = RecordedRuns.table["\(info.id)#\(i)"] else { XCTFail("no run for spark \(i) of \(info.id)"); continue }
                let s = LevelSolver.replay(RunCodec.decode(sparkRun), level: level)
                XCTAssertTrue(s.sparkTaken[i], "\(info.id): spark \(i) was not reached")
            }
        }
    }

    func testCheckpointsAreCloseEnough() {
        for info in LevelCatalog.levels {
            guard let level = LevelCatalog.level(info.id), let run = RecordedRuns.table[info.id] else { continue }
            var w = GameWorld(level: level)
            var last = 0
            var longest = 0
            var fightBegan: Int?
            for f in RunCodec.decode(run) {
                w.step(f)
                if w.events.contains(where: { if case .checkpoint = $0 { return true } else { return false } }) {
                    longest = max(longest, w.tick - last)
                    last = w.tick
                }
                if fightBegan == nil, w.events.contains(where: { if case .bossPhase = $0 { return true } else { return false } }) {
                    fightBegan = w.tick
                }
                if w.finished { break }
            }
            // A showdown is one piece from the checkpoint at its door to the end, so it is judged
            // on its own: the trail must stay short between checkpoints, the fight may last longer.
            if level.boss == nil { longest = max(longest, w.tick - last) }
            XCTAssertLessThan(Double(longest) * Tuning.dt, 40, "\(info.id) has a stretch without a checkpoint")
            if level.boss != nil {
                let walk = Double((fightBegan ?? w.tick) - last) * Tuning.dt
                XCTAssertLessThan(walk, 3, "the last checkpoint of \(info.id) must stand at the door of its showdown")
                XCTAssertLessThan(Double(w.tick - last) * Tuning.dt, 60, "the showdown of \(info.id) drags on")
            }
        }
    }

    /// Run with PORCUPINE_RECORD=1 (scripts/record.sh) to search for the runs again after the
    /// engine or a level changes. It rewrites RecordedRuns.swift.
    func testRecordRuns() throws {
        guard ProcessInfo.processInfo.environment["PORCUPINE_RECORD"] != nil else { throw XCTSkip("recording is off") }
        // One level id, or several separated by commas.
        let only = ProcessInfo.processInfo.environment["PORCUPINE_ONLY"]?.split(separator: ",").map(String.init)
        var table = RecordedRuns.table
        for info in LevelCatalog.levels where only?.contains(info.id) ?? true {
            guard let level = LevelCatalog.level(info.id) else { continue }
            var found: [InputFrame]?
            for seed in 1...6 where found == nil {
                var solver = LevelSolver()
                solver.seed = UInt64(seed)
                found = solver.solve(level, goal: .gate)
            }
            if let found {
                table[info.id] = RunCodec.encode(found)
                print("RECORDED \(info.id): \(String(format: "%.1f", Double(found.count) / 120)) s")
            } else {
                print("FAILED \(info.id): \(LevelSolver.lastFailure) goal \(Int(level.goal.x))")
            }
            for (i, guide) in level.sparkGuides.enumerated() {
                var run: [InputFrame]?
                for seed in 1...8 where run == nil {
                    var solver = LevelSolver()
                    solver.seed = UInt64(seed)
                    solver.trials = 90
                    run = solver.solve(level, goal: .route(guide, radius: 36))
                }
                if let run, LevelSolver.replay(run, level: level).sparkTaken[i] {
                    table["\(info.id)#\(i)"] = RunCodec.encode(run)
                    print("RECORDED \(info.id) spark \(i)")
                } else {
                    print("FAILED \(info.id) spark \(i): \(LevelSolver.lastFailure) guide \(guide.map { "(\(Int($0.x)),\(Int($0.y)))" })")
                }
            }
        }
        var text = "// Stored runs that prove each level can be finished. Rewritten by scripts/record.sh.\nenum RecordedRuns {\n    static let table: [String: String] = [\n"
        for key in table.keys.sorted() {
            text += "        \"\(key)\": \"\(table[key]!)\",\n"
        }
        text += "    ]\n}\n"
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("RecordedRuns.swift")
        try text.write(to: url, atomically: true, encoding: .utf8)
    }
}
