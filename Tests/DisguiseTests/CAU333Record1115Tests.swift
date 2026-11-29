import Foundation
import Testing
@testable import Disguise

/// CAU-333 and CAU-334: records 1.1.15's own output (clean 4213652) for the probes of the fixes. Kept so the record can
/// be made again from that commit; run once on the Mac and once on the Causabee Tests iPhone simulator with RECORD set to
/// the output path (on the simulator: TEST_RUNNER_RECORD). RECORD_ALL writes every probe of every record since 1.1.12 and
/// of these fixes, where 1.1.15 hid a word: the measure of CAU-334, how the two devices differ; it is not kept.
@Suite("Record 1.1.15 for CAU-333 and CAU-334", .serialized)
@MainActor
struct CAU333Record1115Tests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool) -> Probe { CAU264Record1111Tests().run(text, typed: typed) }

    static func readTexts(_ records: [String]) throws -> [String] {
        var texts: [String] = []
        for record in records {
            let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
            for line in text.split(separator: "\n") {
                texts.append(try JSONDecoder().decode(Probe.self, from: Data(line.utf8)).text)
            }
        }
        return texts
    }

    static func clean(_ texts: [String]) -> [String] {
        var seen = Set<String>()
        return texts.filter { text in
            !F024NamesTests.words(text).contains { F024NamesTests.old.contains(F024NamesTests.hash($0)) } && seen.insert(text).inserted
        }
    }

    /// The probes of these fixes that no record since 1.1.12 holds already.
    static func probes() throws -> [String] {
        let earlier = Set(try readTexts(["surnames-small-1.1.12.jsonl", "surnames-small-1.1.12-simulator.jsonl",
                                         "cau-318-306-1.1.14.jsonl", "cau-318-306-1.1.14-simulator.jsonl"]))
        return clean(CAU333Words.probes().filter { !earlier.contains($0) })
    }

    /// Every probe: 1.1.14's (1.1.12's and those of CAU-318), and these.
    static func allProbes() throws -> [String] {
        clean(try SurnamesSmallRecord1112Tests.probes() + CAU318Words.probes() + CAU333Words.probes())
    }

    func write(_ texts: [String], to path: String, keepAll: Bool) throws {
        var lines: [String] = [], all = 0
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        for text in texts {
            for typed in [true, false] {
                all += 1
                let probe = run(text, typed: typed)
                // Every probe of these fixes is kept, what went out as written too: the before of the leak.
                guard keepAll || probe.sent != text || !probe.second.isEmpty else { continue }
                lines.append(String(decoding: try encoder.encode(probe), as: UTF8.self))
            }
        }
        try (lines.joined(separator: "\n") + "\n").write(toFile: path, atomically: true, encoding: .utf8)
        print("RECORD \(all) probes, kept \(lines.count) → \(path)")
    }

    @Test func record() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["RECORD"] ?? environment["TEST_RUNNER_RECORD"] else { return }
        try write(try Self.probes(), to: path, keepAll: true)
    }

    @Test func recordAll() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["RECORD_ALL"] ?? environment["TEST_RUNNER_RECORD_ALL"] else { return }
        try write(try Self.allProbes(), to: path, keepAll: false)
    }
}
