import Foundation
import Testing
@testable import Disguise

/// The fix "a common surname written small": records 1.1.12's own output (clean e9d8a11) for the probes of the fix. Kept
/// so the record can be made again from that commit; run once on the Mac and once on the Causabee Tests iPhone simulator
/// with RECORD set to the output path (on the simulator: TEST_RUNNER_RECORD).
@Suite("Record 1.1.12 for the common surnames written small", .serialized)
@MainActor
struct SurnamesSmallRecord1112Tests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool) -> Probe { CAU264Record1111Tests().run(text, typed: typed) }

    /// 1.1.11's probes (every earlier record's, the corpora's fields, the probes of CAU-264, CAU-301, CAU-304), and the
    /// probes of this fix.
    static func probes() throws -> [String] {
        var texts: [String] = []
        for record in ["cau-264-301-304-1.1.11.jsonl", "cau-264-301-304-1.1.11-simulator.jsonl"] {
            let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
            for line in text.split(separator: "\n") {
                texts.append(try JSONDecoder().decode(Probe.self, from: Data(line.utf8)).text)
            }
        }
        texts += CommonSurnameWords.probes()
        var seen = Set<String>()
        return texts.filter { text in
            !F024NamesTests.words(text).contains { F024NamesTests.old.contains(F024NamesTests.hash($0)) } && seen.insert(text).inserted
        }
    }

    @Test func record() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["RECORD"] ?? environment["TEST_RUNNER_RECORD"] else { return }
        let texts = try Self.probes()
        var lines: [String] = [], all = 0
        let own = Set(CommonSurnameWords.probes())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        for text in texts {
            for typed in [true, false] {
                all += 1
                let probe = run(text, typed: typed)
                // Every probe of this fix is kept, what went out as written too: the before of the leak.
                guard probe.sent != text || !probe.second.isEmpty || own.contains(text) else { continue }
                lines.append(String(decoding: try encoder.encode(probe), as: UTF8.self))
            }
        }
        try (lines.joined(separator: "\n") + "\n").write(toFile: path, atomically: true, encoding: .utf8)
        print("RECORD \(all) probes, kept \(lines.count) → \(path)")
    }
}
