import Foundation
import Testing
@testable import Disguise

/// Fix CAU-299, 28 Nov 2026, on every source — what comes in (mail, screenshots, photos, files and
/// scans), notes, the chat, and tasks and dates added by hand. Every name is made up. Principle 11: a
/// word is hidden only when it clearly is a name or a place; ordinary words go as written.
///
/// 1. `Termin Kita Mo 9 Uhr` went out as `Termin [Company A] 9 Uhr`: N6 read the day after a word that
///    says what a business is (`Kita`, `Praxis`, `Physiotherapie`) as the business's name. A day is never
///    that name, nor part of it: `Termin Kita Mo 9 Uhr`, `[Company A] Mo 9 Uhr` for `Kita Sternwald Mo 9 Uhr`.
/// 2. In the owner's own question, `Wir sind zu Hause` went out as `Wir sind zu [Person A]`: Apple's tagger
///    read `Hause` as a person, and the typed question keeps the tagger's lone guess. The nouns of set
///    phrases right after `zu` and `nach` are never a name or a place there: `zu Hause`, `nach Hause`, `von
///    zu Hause`, and the same cause's `zu Bett`, `zu Mittag`, `zu Recht`, `zu Tisch`.
///
/// Not here: a clinic's name after a care word at the start of a line (`Reha Sternwald`). With the shipped
/// lists alone, three drafts each took far more everyday words than the bound on a held-out set; that case
/// goes back to the lead.
@Suite("Fix CAU-299 · A day after Kita, and zu Hause", .serialized)
@MainActor
struct DayZuHauseRulesTests {
    func run(_ text: String, typed: Bool) -> (sent: String, second: [String]) {
        Detection.$override.withValue(.new) {
            var finder = RuleFinder()
            finder.typed = typed
            let entities = finder.entities(in: text, field: .body)
            var list = Pseudonymizer(Pseudonymizer.Mapping())
            Detection.learn(entities, into: &list)
            let sent = list.disguiser.apply(text).text
            return (sent, LookAlikeNames.find(in: sent, words: SystemWords.shared, known: list))
        }
    }

    static func words(_ text: String) -> Set<String> { CareWordsFirstNameRulesTests.words(text) }
    static func capital(_ word: String) -> String { word.prefix(1).uppercased() + word.dropFirst() }

    // MARK: 1 · A day after a word that says what a business is

    static let days = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So", "Heute", "Gestern", "Übermorgen", "Mon", "Tue", "Fri", "Today", "Mär"]

    @Test("CAU-299 · The owner's case: Termin Kita Mo 9 Uhr goes as written")
    func kitaMonday() {
        for typed in [true, false] {
            for text in ["Termin Kita Mo 9 Uhr", "Kita Mo 9 Uhr", "Termin Physiotherapie Mo 9 Uhr", "Termin Kita Di 9 Uhr", "Praxis Do 10 Uhr",
                         "Apotheke Heute bis 18 Uhr"] {
                let result = run(text, typed: typed)
                #expect(result.sent == text && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result.sent) \(result.second)")
            }
        }
    }

    /// Not the kind words that are titles too (`Notar`, `Rechtsanwalt`, `Steuerberater`): after a title a
    /// word is a name whatever it is (`Notar Mo`, as `Herr Mo`), as in 1.1.10.
    @Test("CAU-299 · A day after any kind word or care word goes as written")
    func dayAfterKindWord() {
        var hidden: [String] = []
        for typed in [true, false] {
            for lead in Ordinary.kindWords.union(Ordinary.careWords).sorted().map(Self.capital) where !Ordinary.isTitle(lead) {
                for day in Self.days {
                    for frame in ["Termin %@ %@ 9 Uhr", "%@ %@", "%@ %@, dann Einkauf."] {
                        let text = String(format: frame, lead, day)
                        let sent = run(text, typed: typed).sent
                        if !Self.words(sent).contains(day) { hidden.append("typed \(typed): \(text) ⇒ \(sent)") }
                    }
                }
            }
        }
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(40))")
    }

    @Test("Guard: the business's name before the day is hidden still, the day stays")
    func nameBeforeDay() {
        for typed in [true, false] {
            for (text, sent) in [("Kita Sternwald Mo 9 Uhr", "[Company A] Mo 9 Uhr"), ("Kanzlei Quellbach Do 10 Uhr", "[Company A] Do 10 Uhr"),
                                 ("Praxis Tannhauf Fr", "[Company A] Fr"), ("Kita Sternwald", "[Company A]"),
                                 ("Sanitätshaus Quellbach KG", "[Company A]")] {
                #expect(run(text, typed: typed).sent == sent, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    // MARK: 2 · zu Hause

    static let phrases = ["Wir sind zu Hause", "Wir sind zu Hause.", "Bin um 5 zu Hause, ruf an.", "Arbeit von zu Hause", "Ich bin von zu Hause los.",
                          "Sie geht nach Hause.", "Wir sind zuhause", "Ich arbeite von Zuhause.", "zu Hause", "Wir sind zu Haus.", "Ich gehe zu Bett.",
                          "Wir essen zu Mittag.", "Wir essen zu Abend.", "Das ist zu Recht so.", "Bitte zu Tisch.", "Wir sind zu Fuß da.",
                          "Sie ist zu Besuch.", "Komm mir zu Hilfe.", "Das ist zu Ende."]

    @Test("CAU-299 · The owner's case: Wir sind zu Hause goes as written, in the owner's own question too")
    func zuHause() {
        for typed in [true, false] {
            for text in Self.phrases {
                let result = run(text, typed: typed)
                #expect(result.sent == text && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result.sent) \(result.second)")
            }
        }
    }

    @Test("Guard: a name beside zu Hause, or after zu, is hidden still; after a title Hause is a name")
    func nameBesideZuHause() {
        for typed in [true, false] {
            for (text, sent) in [("Familie Quellbach zu Hause", "Familie [Person A] zu Hause"), ("Wir sind zu Hause bei Ilka.", "Wir sind zu Hause bei [Person A]."),
                                 ("Ich gehe zu Ilka.", "Ich gehe zu [Person A]."), ("Herr Hause hat geschrieben.", "Herr [Person A] hat geschrieben."),
                                 ("Wir fahren nach Erlenhausen.", "Wir fahren nach [Place A].")] {
                #expect(run(text, typed: typed).sent == sent, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    // MARK: Every device, and 1.1.10

    @Test("The same text on every device: the new rules read the shipped lists only")
    func sameTextEverywhere() {
        for typed in [true, false] {
            for (text, sent) in [("Termin Kita Mo 9 Uhr", "Termin Kita Mo 9 Uhr"), ("Kita Sternwald Mo 9 Uhr", "[Company A] Mo 9 Uhr"),
                                 ("Wir sind zu Hause", "Wir sind zu Hause"), ("Familie Quellbach zu Hause", "Familie [Person A] zu Hause"),
                                 ("Ich gehe zu Bett.", "Ich gehe zu Bett."), ("Bitte zu Tisch.", "Bitte zu Tisch.")] {
                let result = run(text, typed: typed)
                #expect(result.sent == sent && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result.sent) \(result.second)")
            }
        }
    }

    typealias Probe = CareWordsFirstNameRulesTests.Probe

    /// The words 1.1.10 hid that go as written now: a day right after a kind word or a care word, or after
    /// the name that follows one (`Kita Mo`, `Kita Sternwald Mo`, `Kita Frau Sternwald Do`); and the noun of a set phrase
    /// right after `zu` or `nach` (`zu Hause`).
    static func meantToShow(_ word: String, in text: String) -> Bool {
        let tokens = text.matches(of: /[\p{L}\p{M}]+/).map { String($0.output) }
        for (i, token) in tokens.enumerated() where token == word {
            if i > 0, Ordinary.isPhraseNoun(word, after: tokens[i - 1]) { return true }
            if Ordinary.isDay(word), i > 0 {
                let lead = { (w: String) in Ordinary.isKindWord(w) || Ordinary.isCare(w) }
                // The business's name is up to three words (`Kita Frau Sternwald Do`), as N6 reads it.
                if (max(0, i - 4)..<i).contains(where: { lead(tokens[$0]) }) { return true }
            }
        }
        return false
    }

    /// A kind word or a care word 1.1.10 hid only inside one stand-in with a day: `Apotheke Heute`, read as
    /// one company. Alone such a word is no one (N6, CAU-286).
    static func shownWithDay(_ word: String, then probe: Probe) -> Bool {
        guard Ordinary.isKindWord(word) || Ordinary.isCare(word) else { return false }
        return CareWordsFirstNameRulesTests.spans(of: probe.sent, in: probe.text).contains { span in
            let inside = words(span)
            return inside.contains(word) && inside.contains { meantToShow($0, in: probe.text) }
        }
    }

    /// Against 1.1.10's own output on the same kind of device: recorded from a clean f67b0ad on the Mac and
    /// on the Causabee Tests iPhone simulator, 56,484 probes each (`CAU299Record1110Tests`). Kept: each probe
    /// where 1.1.10 hid a word or its last look took one.
    @Test("Nothing 1.1.10 hid goes out now: every word it hid is hidden still, but the days and zu Hause")
    func nothingLessHiddenThan1110() throws {
        let record = DetectionMeasureTests.isSimulator ? "cau-299-1.1.10-simulator.jsonl" : "cau-299-1.1.10.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        let probes = try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
        #expect(probes.count > 26000)
        var lost: [String] = [], shown: [String] = []
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            let then = all.subtracting(Self.words(probe.sent)).union(probe.second)
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            let kept = then.filter { !Self.meantToShow($0, in: probe.text) && !Self.shownWithDay($0, then: probe)
                // CAU-318: an everyday word after a title role or a care word (`Notar Termin`, `Kita Antrag`).
                && !RoleNounsSameKindRulesTests.meantToShow($0, text: probe.text, hiddenNow: hiddenNow)
                // CAU-264, CAU-301, CAU-304: what those fixes mean to show (`REHA`, `Ergo Antrag`, `Notar Mo`).
                && !NounsDaysCapitalsTyposRulesTests.meantToShow($0, text: probe.text, second: probe.second)
                && !NounsDaysCapitalsTyposRulesTests.shownWithMeant($0, text: probe.text, sent: probe.sent, second: probe.second) }
            if !kept.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.10 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            if then.contains(where: { !hiddenNow.contains($0) }) { shown.append(probe.text) }
        }
        print("CAU-299 \(record): \(probes.count) probes; a word 1.1.10 hid goes as written in \(shown.count): \(Set(shown).sorted().prefix(30))")
        for line in lost.prefix(60) { print("CAU-299 LOST \(line)") }
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }
}
