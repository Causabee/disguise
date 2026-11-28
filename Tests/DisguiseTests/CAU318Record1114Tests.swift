import Foundation
import Testing
@testable import Disguise

/// CAU-318 and CAU-306: records 1.1.14's own output (clean 84a6be1) for the probes of the fixes. Kept so the record can
/// be made again from that commit; run once on the Mac and once on the Causabee Tests iPhone simulator with RECORD set to
/// the output path (on the simulator: TEST_RUNNER_RECORD).
@Suite("Record 1.1.14 for CAU-318 and CAU-306", .serialized)
@MainActor
struct CAU318Record1114Tests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool) -> Probe { CAU264Record1111Tests().run(text, typed: typed) }

    /// The probes of these fixes that 1.1.12's record does not hold already (the review: the pair kept small; the earlier
    /// probes are read against 1.1.12's record, `CommonSurnamesSmallRulesTests`).
    static func probes() throws -> [String] {
        var earlier = Set<String>()
        for record in ["surnames-small-1.1.12.jsonl", "surnames-small-1.1.12-simulator.jsonl"] {
            let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
            for line in text.split(separator: "\n") {
                earlier.insert(try JSONDecoder().decode(Probe.self, from: Data(line.utf8)).text)
            }
        }
        var seen = Set<String>()
        return CAU318Words.probes().filter { text in
            !earlier.contains(text) && !F024NamesTests.words(text).contains { F024NamesTests.old.contains(F024NamesTests.hash($0)) }
                && seen.insert(text).inserted
        }
    }

    @Test func record() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["RECORD"] ?? environment["TEST_RUNNER_RECORD"] else { return }
        let texts = try Self.probes()
        var lines: [String] = [], all = 0
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        for text in texts {
            for typed in [true, false] {
                all += 1
                let probe = run(text, typed: typed)
                // Kept where 1.1.14 hid a word or its last look took one: a probe that went out as written is not kept.
                guard probe.sent != text || !probe.second.isEmpty else { continue }
                lines.append(String(decoding: try encoder.encode(probe), as: UTF8.self))
            }
        }
        try (lines.joined(separator: "\n") + "\n").write(toFile: path, atomically: true, encoding: .utf8)
        print("RECORD \(all) probes, kept \(lines.count) → \(path)")
    }
}
