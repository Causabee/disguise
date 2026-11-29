import Foundation
import Testing
@testable import Disguise

/// CAU-341 and CAU-342: records 1.1.17's own output (clean 3e5c832, the tag 1.1.17) for the probes of the fixes. Kept so the
/// record can be made again from that commit; run once on the Mac and once on the Causabee Tests iPhone simulator with RECORD
/// set to the output path (on the simulator: TEST_RUNNER_RECORD). Every probe is kept, what went out as written too.
@Suite("Record 1.1.17 for CAU-341 and CAU-342", .serialized)
@MainActor
struct CAU341Record1117Tests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool) -> Probe { CAU264Record1111Tests().run(text, typed: typed) }

    static func probes() -> [String] { CAU333Record1115Tests.clean(CAU341Words.probes()) }

    @Test func record() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["RECORD"] ?? environment["TEST_RUNNER_RECORD"] else { return }
        var lines: [String] = []
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        for text in Self.probes() {
            for typed in [true, false] {
                lines.append(String(decoding: try encoder.encode(run(text, typed: typed)), as: UTF8.self))
            }
        }
        try (lines.joined(separator: "\n") + "\n").write(toFile: path, atomically: true, encoding: .utf8)
        print("RECORD \(lines.count) probes → \(path) (device: \(DetectionMeasureTests.isSimulator ? "simulator" : "Mac"))")
    }
}
