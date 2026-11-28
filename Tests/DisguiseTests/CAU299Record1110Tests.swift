import Foundation
import Testing
@testable import Disguise

/// CAU-299: records 1.1.10's own output (clean f67b0ad) for the probes of the fix. Kept so the record can be made again from a clean f67b0ad;
/// run once on the Mac and once on the Causabee Tests iPhone simulator with RECORD set to the output path.
@Suite("Record 1.1.10 for CAU-299", .serialized)
@MainActor
struct CAU299Record1110Tests {
    struct Probe: Codable { var text: String; var typed: Bool; var sent: String; var second: [String] }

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

    static func capital(_ word: String) -> String { word.prefix(1).uppercased() + word.dropFirst() }

    /// The probes of CAU-299: every one is made up.
    static func probes() throws -> [String] {
        var texts: [String] = []
        // 1.1.9's probes (care words, first names after von, mit, für, every field of the corpora, CAU-278's probes).
        for record in ["cau-279-286-1.1.9.jsonl", "cau-279-286-1.1.9-simulator.jsonl"] {
            let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
            for line in text.split(separator: "\n") {
                texts.append(try JSONDecoder().decode(Probe.self, from: Data(line.utf8)).text)
            }
        }
        // 1 · A day after a kind word or a care word.
        let days = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So", "Montag", "Heute", "Morgen", "Gestern", "Mon", "Fri", "Jan", "Mär"]
        let leads = (Ordinary.kindWords.union(Ordinary.careWords)).sorted().map(capital)
        for lead in leads {
            for day in days {
                for frame in ["Termin %@ %@ 9 Uhr", "%@ %@", "%@ %@, dann Einkauf.", "%@ Sternwald %@ 10 Uhr"] {
                    texts.append(String(format: frame, lead, day))
                }
            }
        }
        // 2 · A name after a care word, and everyday words after it.
        let names = ["Sternwald", "Quellbach", "Tannhauf", "Moorlinde", "Erlenbrock", "Tamsin", "Hanno", "Ilka Sternwald", "Frau Sternwald", "Dr. Quellbach"]
        let after = ["Antrag", "Termin", "Bescheid", "Klinik", "Zentrum", "Mama", "Oma", "Nachsorge", "Aufnahme", "Entlassung", "Bad", "Sonnenblume",
                     "Gruppe", "Plan", "Platz", "Kosten", "Zuschuss", "Bericht", "Team", "Leitung"]
        for lead in Ordinary.careWords.sorted().map(capital) {
            for name in names + after {
                for frame in ["%@ %@", "Termin %@ %@", "%@ %@ ruft an.", "Morgen %@ %@, dann Einkauf.", "%@ %@ Do 10 Uhr", "Die %@ %@ hat geschrieben."] {
                    texts.append(String(format: frame, lead, name))
                }
            }
        }
        // 3 · Set phrases after zu and nach, and names after them.
        let phrase = ["Hause", "Haus", "Zuhause", "Fuß", "Ende", "Besuch", "Gast", "Mittag", "Abend", "Bett", "Hilfe", "Recht", "Tisch",
                      "Tamsin", "Ilka", "Hanno", "Sternwald", "Quellbach", "Frau Sternwald"]
        for word in phrase {
            for frame in ["Wir sind zu %@", "Wir sind zu %@.", "Bin um 5 zu %@, ruf an.", "Arbeit von zu %@", "Ich gehe nach %@.", "Familie Quellbach zu %@",
                          "Sie ist zu %@ bei Ilka.", "zu %@", "nach %@"] {
                texts.append(String(format: frame, word))
            }
        }
        var seen = Set<String>()
        return texts.filter { text in
            !F024NamesTests.words(text).contains { F024NamesTests.old.contains(F024NamesTests.hash($0)) } && seen.insert(text).inserted
        }
    }

    @Test func record() throws {
        guard let path = ProcessInfo.processInfo.environment["RECORD"] else { return }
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
