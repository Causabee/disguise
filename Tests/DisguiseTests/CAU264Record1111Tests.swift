import Foundation
import Testing
@testable import Disguise

/// CAU-264, CAU-301, CAU-304: records 1.1.11's own output (clean 14e73b7) for the probes of the fixes. Kept so the
/// record can be made again from that commit; run once on the Mac and once on the Causabee Tests iPhone simulator with
/// RECORD set to the output path (on the simulator: TEST_RUNNER_RECORD).
@Suite("Record 1.1.11 for CAU-264, CAU-301, CAU-304", .serialized)
@MainActor
struct CAU264Record1111Tests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool) -> Probe {
        Detection.$override.withValue(.new) {
            var finder = RuleFinder()
            finder.typed = typed
            let entities = finder.entities(in: text, field: .body)
            var list = Pseudonymizer(Pseudonymizer.Mapping())
            Detection.learn(entities, into: &list)
            let sent = list.disguiser.apply(text).text
            return Probe(text: text, typed: typed, sent: sent, second: LookAlikeNames.find(in: sent, words: SystemWords.shared, known: list))
        }
    }

    /// 1.1.10's probes (every earlier record's, the corpora's fields), and the probes of these fixes. Every one is made up.
    static func probes() throws -> [String] {
        var texts: [String] = []
        for record in ["cau-299-1.1.10.jsonl", "cau-299-1.1.10-simulator.jsonl"] {
            let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
            for line in text.split(separator: "\n") {
                texts.append(try JSONDecoder().decode(Probe.self, from: Data(line.utf8)).text)
            }
        }
        texts += CAU264Words.probes()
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
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        for text in texts {
            for typed in [true, false] {
                all += 1
                let probe = run(text, typed: typed)
                guard probe.sent != text || !probe.second.isEmpty else { continue }
                lines.append(String(decoding: try encoder.encode(probe), as: UTF8.self))
            }
        }
        try (lines.joined(separator: "\n") + "\n").write(toFile: path, atomically: true, encoding: .utf8)
        print("RECORD \(all) probes, kept \(lines.count) → \(path)")
    }
}
