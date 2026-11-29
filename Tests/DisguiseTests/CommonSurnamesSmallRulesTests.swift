import Foundation
import Testing
@testable import Disguise

/// Fix, 28 Nov 2026: a common surname written small went out as written where the device's dictionary knew it as a word
/// (`ruf weber an`, `mit winkler gesprochen`, `richter hat geschrieben`, `bei frau weber anrufen`), already in 1.1.11 and
/// 1.1.12, and the Mac and the iPhone differed, for their dictionaries differ. On every source — what comes in (mail,
/// screenshots, photos, files and scans), notes, the chat, and tasks and dates added by hand. Principle 11: an ordinary word
/// written small goes as written, but a word that is mainly a name stays hidden. Decided by the shipped lists only: a word
/// on the list of the commonest surnames (`Ordinary.commonSurnames`) is hidden written small wherever it stands, article
/// or not; after a title, a word written small that the shipped surname list holds is the name. The surnames are list
/// entries, never a person; every other name is made up.
@Suite("Fix · Common surnames written small", .serialized)
@MainActor
struct CommonSurnamesSmallRulesTests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool, words: any WordKnowledge = SystemWords.shared) -> (sent: String, second: [String]) {
        Detection.$override.withValue(.new) {
            var finder = RuleFinder()
            finder.typed = typed
            let entities = finder.entities(in: text, field: .body)
            var list = Pseudonymizer(Pseudonymizer.Mapping())
            Detection.learn(entities, into: &list)
            let sent = list.disguiser.apply(text).text
            return (sent, LookAlikeNames.find(in: sent, words: words, known: list))
        }
    }

    func shows(_ word: String, in text: String, typed: Bool) -> Bool {
        let result = run(text, typed: typed)
        return Self.words(result.sent).contains(word) && !result.second.contains(word)
    }

    static func words(_ text: String) -> Set<String> { CareWordsFirstNameRulesTests.words(text) }

    /// The probes' surnames, and the fix's own list (some of it no test file may name: F024).
    /// Not `graf`: a title too, never a name alone (`Ordinary.neverAlone`), and read as one.
    static var surnames: [String] { Array(Set(CommonSurnameWords.surnames).union(Ordinary.commonSurnames)).filter { !Ordinary.isTitle($0) }.sorted() }

    @Test("The commonest surnames written small stay hidden where a person is meant, with Causabee's English lines too")
    func commonSurnamesHidden() {
        var shown: [String] = []
        for typed in [true, false] {
            for name in Self.surnames {
                for frame in CommonSurnameWords.personFrames + CommonSurnameWords.nounFrames {
                    let text = String(format: frame, name)
                    for written in [text, String(format: CommonSurnameWords.wrapper, text)] where shows(name, in: written, typed: typed) {
                        shown.append("typed \(typed): \(written)")
                    }
                }
            }
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("The owner's examples: ruf weber an, mit winkler gesprochen, richter hat geschrieben, bei frau weber anrufen")
    func ownersExamples() {
        for typed in [true, false] {
            for (text, word) in [("ruf weber an", "weber"), ("mit winkler gesprochen", "winkler"), ("richter hat geschrieben", "richter"),
                                 ("frag krause wegen der miete", "krause"), ("scholz kommt morgen", "scholz"),
                                 ("bei frau weber anrufen", "weber"), ("met with miller about the flat", "miller")] {
                #expect(!shows(word, in: text, typed: typed), "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
            }
        }
    }

    @Test("After a title, a word written small that the surname list holds is the name, whatever the dictionary knows")
    func afterTitle() {
        // Not a word of the common list (`kurz`), one the surname list holds only spelt otherwise (`groß`, `weiß`), or one of the
        // 2,000 commonest words (`lange`, `ernst`): read as before, printed.
        let asBefore = CommonSurnameWords.everydaySurnames.filter { name in
            Ordinary.neverAlone(name) || NameKnowledge.shared.isSurname(name.prefix(1).uppercased() + name.dropFirst()) != true
                || (NameKnowledge.shared.commonestRank(name) ?? 0) <= 2_000
        }
        print("COMMON-SURNAMES after a title, read as before: \(asBefore)")
        for typed in [true, false] {
            for name in CommonSurnameWords.everydaySurnames.filter({ !asBefore.contains($0) }) + ["winkler", "richter"] {
                for frame in ["bei frau %@ anrufen", "herr %@ hat angerufen", "termin mit dr. %@ am montag", "call mrs %@ tomorrow"] {
                    let text = String(format: frame, name)
                    #expect(!shows(name, in: text, typed: typed), "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
                }
            }
        }
    }

    /// A dictionary that knows every word, and one that knows none: the decision is the shipped lists', the same on every device.
    struct EveryWord: WordKnowledge {
        let answer: Bool
        func knows(_ word: String) -> Bool? { answer }
        func knows(_ word: String, language: String) -> Bool? { answer }
        func has(language: String) -> Bool { true }
        func guesses(_ word: String, language: String) -> [String] { [] }
    }

    @Test("After a role or a rank that is no person's title, and for the commonest words, the title rule says nothing")
    func notAfterRoleOrCommonWord() {
        for typed in [true, false] {
            for (text, word) in [("den nachbarin nicht vergessen", "nicht"), ("von graf kam die rechnung", "kam"),
                                 ("sag der frau nicht bescheid", "nicht"), ("frau lange warten lassen", "lange")] {
                #expect(shows(word, in: text, typed: typed), "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
            }
        }
    }

    /// The review: `Fr`, `Hr` and `Ms` are Friday, HR and MS as often, and are no title here. The check of this fix says
    /// nothing after them, so what follows them goes as 1.1.12 had it: the only change to the last look is this check.
    @Test("The review: after fr, hr or ms the fix says nothing, as 1.1.12 had it (fr muster abholen)")
    func notAfterFridayHRorMS() {
        for text in ["fr muster abholen", "hr muster fragen", "ms muster schicken", "Fr muster abholen"] {
            let ranges = text.ranges(of: "muster")
            #expect(!LookAlikeNames.surnameWrittenSmall("muster", at: ranges, in: text, names: NameKnowledge.shared), "\(text)")
            #expect(!LookAlikeNames.afterPersonTitle(ranges, in: text), "\(text)")
        }
    }

    /// Lists that say the word is a surname but cannot tell its rank: the word after a title hides (the review).
    struct NoRanks: NameKnowing {
        func isFirstName(_ word: String) -> Bool? { false }
        func isSurname(_ word: String) -> Bool? { true }
    }

    @Test("The review: a word list that cannot be read hides the word after a title")
    func unreadableRankHides() {
        for text in ["bei frau quellmoor anrufen", "herr quellmoor hat angerufen", "call mrs quellmoor tomorrow"] {
            let found = LookAlikeNames.find(in: text, words: EveryWord(answer: true), names: NoRanks())
            #expect(found.contains("quellmoor"), "\(text): \(found)")
            #expect(LookAlikeNames.surnameWrittenSmall("quellmoor", at: text.ranges(of: "quellmoor"), in: text, names: NoRanks()), "\(text)")
        }
    }

    @Test("Shipped lists only: a dictionary that knows every word, or none, hides the same common surnames")
    func sameOnEveryDevice() {
        for name in Self.surnames {
            for frame in ["ruf %@ an", "der %@ auf dem feld", "bei frau %@ anrufen"] {
                let text = String(format: frame, name)
                let all = LookAlikeNames.find(in: text, words: EveryWord(answer: true))
                let none = LookAlikeNames.find(in: text, words: EveryWord(answer: false))
                #expect(all.contains(name) && none.contains(name), "\(text): every word \(all), none \(none)")
            }
        }
    }

    @Test("The list: each entry is on the shipped surname list, written small, and not a chosen plain noun")
    func theList() {
        let wrong = Ordinary.commonSurnames.filter { name in
            let capital = name.prefix(1).uppercased() + name.dropFirst()
            return NameKnowledge.shared.isSurname(capital) != true || name != name.lowercased() || Ordinary.isSurnameNoun(name)
                || Ordinary.neverAlone(name) || CommonSurnameWords.everydaySurnames.contains(name)
        }
        #expect(wrong.isEmpty, "\(wrong.sorted())")
    }

    @Test("The other side: surnames that are mostly everyday words go as before, where no title is before them")
    func everydaySurnamesAsBefore() {
        for name in CommonSurnameWords.everydaySurnames { #expect(!Ordinary.isCommonSurname(name), "\(name)") }
    }

    /// Over-hiding, held out: the shipped everyday list (28,664 words, never read to make the list) and the everyday nouns
    /// of what Causabee holds, each written small: which of them the list hides wherever they stand. And the held-out
    /// ordinary words written small of the probes, in their frames, before and after (against 1.1.12's record).
    @Test("Measure: ordinary words written small the fix hides, held out")
    func overHidingHeldOut() throws {
        let everyday = try Self.everydayWords()
        let hidden = everyday.filter(Ordinary.isCommonSurname).sorted()
        print("COMMON-SURNAMES everyday list: \(hidden.count) of \(everyday.count) words written small hidden by the list: \(hidden)")
        let nouns = EverydayNouns.words.filter(Ordinary.isCommonSurname).sorted()
        print("COMMON-SURNAMES everyday nouns: \(nouns.count) of \(EverydayNouns.words.count) hidden by the list: \(nouns)")
        #expect(Double(hidden.count) / Double(everyday.count) < 0.005)
        #expect(nouns.isEmpty)

        var then = 0, now = 0, all = 0, newly: [String] = []
        let probes = try Self.record()
        let byText = Dictionary(grouping: probes, by: { "\($0.typed) \($0.text)" })
        for word in CommonSurnameWords.heldOut {
            for frame in CommonSurnameWords.heldOutFrames {
                for text in [String(format: frame, word), String(format: CommonSurnameWords.wrapper, String(format: frame, word))] {
                    for typed in [true, false] {
                        all += 1
                        let before = byText["\(typed) \(text)"]?.first
                        let hiddenThen = before.map { !Self.words($0.sent).contains(word) || $0.second.contains(word) } ?? false
                        let hiddenNow = !shows(word, in: text, typed: typed)
                        if hiddenThen { then += 1 }
                        if hiddenNow { now += 1 }
                        if hiddenNow, !hiddenThen { newly.append("typed \(typed): \(text)") }
                    }
                }
            }
        }
        print("COMMON-SURNAMES held-out words written small: hidden in 1.1.12 \(then) of \(all), now \(now); newly hidden \(newly.count): \(newly.prefix(20))")
        #expect(newly.isEmpty, "\(newly.count): \(newly.prefix(20))")
    }

    static func everydayWords() throws -> [String] {
        guard let data = NameKnowledge.unpack(NameKnowledge.bundled("everyday")) else { throw CocoaError(.fileReadCorruptFile) }
        return String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init)
    }

    static func record() throws -> [Probe] {
        let record = DetectionMeasureTests.isSimulator ? "surnames-small-1.1.12-simulator.jsonl" : "surnames-small-1.1.12.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        return try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
    }

    /// Against 1.1.12's own output on the same kind of device: recorded from a clean e9d8a11 on the Mac and on the Causabee
    /// Tests iPhone simulator (`SurnamesSmallRecord1112Tests`). Every word it hid is hidden still: the fix only hides.
    @Test("Nothing 1.1.12 hid goes out now")
    func nothingLessHiddenThan1112() throws {
        let probes = try Self.record()
        #expect(probes.count > 30000)
        var lost: [String] = [], more = 0, leaks: [String] = [], newly: [String: Int] = [:]
        let names = Set(Self.surnames)
        var besideName = Set<String>()
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            let then = all.subtracting(Self.words(probe.sent)).union(probe.second)
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            // CAU-318: an everyday word after a title role or a care word (`Notar Termin`, `Kita Antrag`).
            let kept = then.filter { !RoleNounsSameKindRulesTests.meantToShow($0, text: probe.text, hiddenNow: hiddenNow) }
            if !kept.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.12 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            if hiddenNow.count > then.count { more += 1 }
            for word in hiddenNow.subtracting(then) { newly[word, default: 0] += 1 }
            // CAU-306: a surname right after a first name the lists hold, hidden now as one person with it (`Ilka Sternwald`).
            let tokens = probe.text.matches(of: /[\p{L}]+/).map { String($0.output) }
            for (i, token) in tokens.enumerated() where i > 0 && hiddenNow.contains(token) && !then.contains(token)
                && NameKnowledge.shared.isFirstName(tokens[i - 1]) == true && hiddenNow.contains(tokens[i - 1]) { besideName.insert(token) }
            if let name = all.first(where: names.contains), !then.contains(name), CommonSurnameWords.surnames.contains(name) {
                leaks.append(probe.typed ? probe.text : "")
            }
        }
        let leaked = leaks.filter { !$0.isEmpty }
        print("COMMON-SURNAMES 1.1.12 record: \(probes.count) probes; more hidden now in \(more); the leak in 1.1.12, typed: \(leaked.count): \(leaked.prefix(40))")
        print("COMMON-SURNAMES newly hidden words: \(newly.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        // Only the list's surnames are newly hidden, and words the surname list holds right after a title.
        // CAU-306 (1.1.15): a word the shipped lists hold as a name, which the tagger read as a place, is read as a person now
        // (`Lasse`, and the made-up `Sternwald` beside a first name); and a stand-in's own word, `Place` of `[Place A]`, when
        // that stand-in is a person's now.
        let other = newly.keys.filter { !Ordinary.isCommonSurname($0) && !CommonSurnameWords.everydaySurnames.contains($0)
            && NameKnowledge.shared.isName($0) != true && !["Place", "Person", "Company"].contains($0) && !besideName.contains($0) }.sorted()
        print("COMMON-SURNAMES OTHER newly hidden: \(other)")
        #expect(other.isEmpty, "\(other)")
        for line in lost.prefix(80) { print("COMMON-SURNAMES LOST \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }
}
