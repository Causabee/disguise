import Foundation
import Testing
@testable import Disguise

/// Fixes CAU-337 and CAU-336, 29 Nov 2026, on every source — what comes in (mail, screenshots, photos, files and scans),
/// notes, the chat, and tasks and dates added by hand. Every name is made up, or a bare entry of the shipped lists.
///
/// 1. CAU-337. A role no list held let the surname after it out: `Chefarzt Sternwald`, `Oberärztin Sternwald`, `Lehrerin
///    Sternwald`, `Rektor Sternwald`, `plumber Sternwald`. They are plain roles now, as `Arzt` and `Chef`: the surname is
///    hidden, the role stays readable; an everyday noun of the shipped lists goes as written (`Chefarzt Termin`).
/// 2. CAU-336. A lone surname of the shipped surname list right after `mit`, `für`, `bei` or `von` was hidden only where the
///    Mac's tagger read it (`Es geht mit Riester weiter.`). Now it is a name on every device when it clearly is one: on the
///    shipped surname list, on no shipped everyday list and not among the 50,000 words of the shipped word list (`mit
///    Klingel` goes as written), or one of the commonest surnames chosen by hand (`bei Krause`).
@Suite("Fix CAU-337, CAU-336 · roles no list held, a surname of the list after mit, für, bei, von", .serialized)
@MainActor
struct RolesSurnameAfterWordRulesTests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool) -> Probe { CAU264Record1111Tests().run(text, typed: typed) }

    func shows(_ word: String, in text: String, typed: Bool) -> Bool {
        let result = run(text, typed: typed)
        return Self.words(result.sent).contains(word) && !result.second.contains(word)
    }

    static func words(_ text: String) -> Set<String> { CareWordsFirstNameRulesTests.words(text) }

    func everyReading(_ text: String, _ lead: String, _ word: String, typed: Bool) -> [String] {
        ChefNounEndSameDeviceRulesTests().everyReading(text, lead, word, typed: typed)
    }

    // MARK: 1 · CAU-337, roles no list held

    @Test("CAU-337 · Chefarzt Sternwald, Lehrerin Sternwald, plumber Sternwald: the surname is hidden, the role stays readable")
    func newRolesHideTheSurname() {
        var shown: [String] = [], inFirm: [String] = [], all = 0
        for typed in [true, false] {
            for role in CAU337Words.newRoles {
                // After an English role only a surname of the list (the review): a made-up one goes out, as in 1.1.16.
                let names = Ordinary.isListOnlyRole(role) ? CAU337Words.listSurnamesAfterRole : CAU337Words.madeUpSurnames + CAU337Words.listSurnamesAfterRole
                for name in names {
                    for frame in CAU337Words.roleFrames {
                        let text = String(format: frame, role, name)
                        all += 1
                        let out = run(text, typed: typed)
                        if Self.words(out.sent).contains(name) && !out.second.contains(name) { shown.append("typed \(typed): \(text) ⇒ \(out.sent)") }
                        // Where the tagger reads the role and the name as one firm, both are hidden (`[Company A] morgen`), as
                        // after every role: counted, not failed.
                        if !Self.words(out.sent).contains(role) { inFirm.append("typed \(typed): \(text) ⇒ \(out.sent)") }
                    }
                }
            }
        }
        print("CAU-337 new roles: \(all) probes, a surname shown in \(shown.count), the role hidden with the name as a firm in \(inFirm.count): \(inFirm.prefix(8))")
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-337 · After a new role the surname is hidden whatever the tagger reads and the dictionary knows")
    func newRolesEveryReading() {
        var shown: [String] = []
        for typed in [true, false] {
            for role in ["Chefarzt", "Oberärztin", "Lehrerin", "Rektor", "Sekretärin", "Elektriker", "plumber", "headteacher"] {
                for name in Ordinary.isListOnlyRole(role) ? ["Kaiser", "Hollenbach"] : ["Sternwald", "Kaiser"] {
                    for out in everyReading("\(role) \(name) morgen", role, name, typed: typed) where Self.words(out).contains(name) {
                        shown.append("typed \(typed): \(role) \(name) morgen ⇒ \(out)")
                    }
                }
            }
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-337 · After a new role an everyday noun of the shipped list goes as written: Chefarzt Termin morgen")
    func newRolesEverydayNoun() {
        for typed in [true, false] {
            for text in ["Chefarzt Termin morgen", "Lehrerin Unterlagen schicken", "Elektriker Rechnung Do 10 Uhr", "Rektorin Termin morgen"] {
                #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
            }
        }
    }

    @Test("CAU-337 · The new roles are roles, and none is on the first-name list or among the commonest surnames")
    func newRolesOnTheList() {
        for role in CAU337Words.newRoles {
            #expect(Ordinary.isRole(role), "\(role)")
            #expect(NameKnowledge.shared.isFirstName(role) == false, "\(role) is a first name")
            #expect(!Ordinary.isCommonSurname(role), "\(role) is a common surname")
        }
    }

    @Test("Measure: held-out roles, before and after")
    func heldOutRoles() throws {
        let byText = Dictionary(grouping: try Self.record(), by: { "\($0.typed) \($0.text)" })
        var then = 0, now = 0, all = 0, still: Set<String> = []
        for typed in [true, false] {
            for role in CAU337Words.heldOutRoles {
                for name in CAU337Words.madeUpSurnames + CAU337Words.listSurnamesAfterRole {
                    for frame in CAU337Words.roleFrames {
                        let text = String(format: frame, role, name)
                        guard let before = byText["\(typed) \(text)"]?.first else { continue }
                        all += 1
                        if Self.words(before.sent).contains(name), !before.second.contains(name) { then += 1 }
                        if shows(name, in: text, typed: typed) { now += 1; still.insert(role) }
                    }
                }
            }
        }
        print("CAU-337 held-out roles: \(all) probes, a surname shown in 1.1.16 \(then), now \(now): \(still.sorted())")
        #expect(now <= then)
    }

    // MARK: 2 · CAU-336, a surname of the list after mit, für, bei, von

    /// What goes out with the tagger's reading given and a dictionary that knows every word or none: either device.
    func sent(_ text: String, tagged: [(String, Entity.Kind)] = [], knowsAll: Bool, typed: Bool) -> String {
        ChefNounEndSameDeviceRulesTests().sent(text, tagged: tagged, knowsAll: knowsAll, typed: typed)
    }

    func surnameShownOnSomeDevice(_ name: String, _ text: String, typed: Bool) -> [String] {
        var shown: [String] = []
        for reading: [(String, Entity.Kind)] in [[], [(name, .person)], [(name, .place)]] {
            for knowsAll in [true, false] {
                let out = sent(text, tagged: reading, knowsAll: knowsAll, typed: typed)
                if Self.words(out).contains(name) { shown.append("typed \(typed), \(reading.count) tagged, dictionary \(knowsAll): \(text) ⇒ \(out)") }
            }
        }
        return shown
    }

    @Test("CAU-336 · Es geht mit Riester weiter: a surname of the list after mit, für, bei, von is hidden on every device")
    func listSurnameAfterWord() {
        var shown: [String] = []
        for typed in [true, false] {
            for prep in CAU337Words.preps {
                for name in CAU337Words.buildSurnames + CAU337Words.commonSurnames {
                    for frame in CAU337Words.prepFrames {
                        let line = String(format: frame, prep, name)
                        for text in [line, String(format: CAU337Words.wrapper, line)] {
                            shown += surnameShownOnSomeDevice(name, text, typed: typed)
                        }
                    }
                }
            }
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-336 · Guard: an everyday word of the shipped lists after mit, für, bei, von is no surname there: mit Klingel")
    func everydayAfterWordStays() {
        let finder = RuleFinder(runsTagger: false)
        for text in ["Es geht mit Klingel weiter.", "Termin bei Wagner morgen", "Es geht mit Termin weiter.", "Rechnung für Mai",
                     "Brief von Mama", "Es geht mit Rose weiter.", "Termin bei ERGO", "Infos von Ergo", "Schreiben vom Amt",
                     "Es geht mit Kuchen weiter.", "Es geht mit Paket weiter."] {
            let found = finder.surnamesAfterWord(RuleFinder.Reading(text: text, finder: finder), field: .body)
            #expect(found.isEmpty, "\(text) ⇒ \(found.map(\.text))")
        }
    }

    @Test("CAU-336 · Guard: in an English run the rule says nothing: Call Riester for details")
    func notInEnglish() {
        let finder = RuleFinder(runsTagger: false)
        for text in ["Please write to the landlord about the heating, then call Riester for details.", "We met for Stills and coffee."] {
            let found = finder.surnamesAfterWord(RuleFinder.Reading(text: text, finder: finder), field: .body)
            #expect(found.isEmpty, "\(text) ⇒ \(found.map(\.text))")
        }
    }

    @Test("Measure: held-out surnames of the list after mit, für, bei, von, before and after")
    func heldOutSurnames() throws {
        let byText = Dictionary(grouping: try Self.record(), by: { "\($0.typed) \($0.text)" })
        var then = 0, now = 0, all = 0, still: Set<String> = [], everyDevice: [String] = []
        for typed in [true, false] {
            for prep in CAU337Words.preps {
                for name in CAU337Words.heldOutSurnames {
                    for frame in CAU337Words.prepFrames {
                        let text = String(format: frame, prep, name)
                        guard let before = byText["\(typed) \(text)"]?.first else { continue }
                        all += 1
                        if Self.words(before.sent).contains(name), !before.second.contains(name) { then += 1 }
                        if shows(name, in: text, typed: typed) { now += 1; still.insert(name) }
                        if frame == CAU337Words.prepFrames[0] { everyDevice += surnameShownOnSomeDevice(name, text, typed: typed) }
                    }
                }
            }
        }
        print("CAU-336 held-out list surnames: \(all) probes, shown in 1.1.16 \(then), now \(now): \(still.sorted())")
        print("CAU-336 held-out list surnames, any device reading: shown \(everyDevice.count): \(everyDevice.prefix(10))")
        #expect(now <= then)
        // On the shipped surname list and on no other shipped list: the rule hides every one, whatever the device.
        let lists = NameKnowledge.shared
        let clear = everyDevice.filter { line in
            CAU337Words.heldOutSurnames.contains { line.contains(" \($0) ") && (lists.commonestRank($0) ?? 0) > 50_000 && lists.isEveryday($0) == false }
        }
        #expect(clear.isEmpty, "\(clear.count): \(clear.prefix(20))")
    }

    @Test("Measure: made-up surnames on no list after mit, für, bei, von")
    func madeUpSurnames() {
        var shown: Set<String> = [], count = 0, all = 0
        for typed in [true, false] {
            for prep in CAU337Words.preps {
                for name in CAU337Words.madeUpSurnames {
                    for frame in CAU337Words.prepFrames {
                        all += 1
                        if shows(name, in: String(format: frame, prep, name), typed: typed) { count += 1; shown.insert(name) }
                    }
                }
            }
        }
        print("CAU-336 made-up surnames on no list after mit, für, bei, von: \(all) probes, shown \(count): \(shown.sorted())")
    }

    /// The cost: held-out everyday nouns after mit, für, bei, von that the new rule takes, and that any rule hides, against
    /// 1.1.16's own record on this kind of device.
    @Test("Measure: held-out everyday nouns after mit, für, bei, von: the new rule takes at most 3 in 100")
    func heldOutNounsCost() throws {
        let byText = Dictionary(grouping: try Self.record(), by: { "\($0.typed) \($0.text)" })
        let finder = RuleFinder(runsTagger: false)
        var taken: Set<String> = [], then = 0, now = 0, all = 0, ruleProbes = 0
        // Held out: on no shipped list of everyday nouns (those the rule never takes, by `EverydayNouns`).
        let held = CAU337Words.heldOutNouns.filter { !EverydayNouns.contains($0) }
        let nouns = held + TitleRolePOBoxTownRulesTests.heldOutNouns
        for prep in CAU337Words.preps {
            for noun in nouns {
                let text = "Es geht \(prep) \(noun) weiter."
                ruleProbes += 1
                if !finder.surnamesAfterWord(RuleFinder.Reading(text: text, finder: finder), field: .body).isEmpty { taken.insert("\(prep) \(noun)") }
            }
        }
        for typed in [true, false] {
            for prep in CAU337Words.preps {
                for noun in held {
                    for frame in CAU337Words.prepFrames {
                        let text = String(format: frame, prep, noun)
                        // Only the probes 1.1.16's record holds (it leaves out every text with an old detail of F024).
                        guard let before = byText["\(typed) \(text)"]?.first else { continue }
                        all += 1
                        if !Self.words(before.sent).contains(noun) || before.second.contains(noun) { then += 1 }
                        if !shows(noun, in: text, typed: typed) { now += 1 }
                    }
                }
            }
        }
        let share = Double(taken.count) / Double(ruleProbes)
        print("CAU-336 held-out nouns: the new rule takes \(taken.count) of \(ruleProbes) (\(String(format: "%.1f", share * 100)) %): \(taken.sorted())")
        print("CAU-336 held-out nouns hidden by any rule: 1.1.16 \(then) of \(all), now \(now)")
        #expect(share <= 0.03)
    }

    // MARK: The review of CAU-336 · words of health and care

    @Test("The review of CAU-336 · Rezept für Insulin morgen holen, lebt mit Parkinson: a word of health and care goes as written")
    func healthWordsStay() {
        let finder = RuleFinder(runsTagger: false)
        for typed in [true, false] {
            for word in CAU337Words.reviewHealthWords {
                for frame in CAU337Words.healthFrames {
                    let text = String(format: frame, word)
                    #expect(finder.surnamesAfterWord(RuleFinder.Reading(text: text, finder: finder), field: .body).isEmpty, "\(text)")
                    // By the shipped lists and a dictionary that knows the words, with no tagger, it goes as written on every
                    // device; what a device's tagger alone hid in 1.1.16 (`Termin bei Valium` on the Mac) it hides still.
                    let out = sent(text, knowsAll: true, typed: typed)
                    #expect(out == text, "typed \(typed): \(text) ⇒ \(out)")
                }
            }
        }
    }

    @Test("The review of CAU-336 · The words of health and care are folded, on no first-name list, no common surname, no old detail")
    func healthWordsList() {
        #expect(HealthWords.words.count >= 300)
        for word in HealthWords.words {
            #expect(word == Pseudonymizer.key(word), "\(word)")
            #expect(NameKnowledge.shared.isFirstName(word.prefix(1).uppercased() + word.dropFirst()) == false, "\(word) is a first name")
            #expect(!Ordinary.isCommonSurname(word), "\(word) is a common surname")
            #expect(!F024NamesTests.old.contains(F024NamesTests.hash(word)), "an old detail")
        }
    }

    /// The cost: held-out words of health and care, on no line of `HealthWords`, that the rule still takes after mit, für, bei,
    /// von. Printed, with a bound.
    @Test("Measure: held-out words of health and care after mit, für, bei, von: the rule takes at most 5 in 100")
    func heldOutHealthCost() {
        let finder = RuleFinder(runsTagger: false)
        var taken: Set<String> = [], probes = 0
        for word in CAU337Words.heldOutHealthWords {
            #expect(!HealthWords.contains(word), "\(word) is no longer held out")
            for prep in CAU337Words.preps {
                let text = "Es geht \(prep) \(word) weiter."
                probes += 1
                if !finder.surnamesAfterWord(RuleFinder.Reading(text: text, finder: finder), field: .body).isEmpty { taken.insert(word) }
            }
        }
        let share = Double(taken.count * CAU337Words.preps.count) / Double(probes)
        print("CAU-336 held-out health words: the rule takes \(taken.count) of \(CAU337Words.heldOutHealthWords.count) words (\(String(format: "%.1f", share * 100)) % of \(probes) probes): \(taken.sorted())")
        #expect(share <= 0.05)
    }

    // MARK: The review of CAU-337 · after an English role, measured only

    @Test("The review of CAU-337 · After an English role an English word of work goes as written, a surname of the list is hidden")
    func englishRoleListOnly() {
        for typed in [true, false] {
            for text in ["Manager Excel öffnen", "Builder Pattern erklärt", "Coach Sprint planning"] {
                #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
            for role in ["Manager", "Builder", "Coach", "plumber"] {
                for name in CAU337Words.listSurnamesAfterRole {
                    let text = "\(role) \(name) morgen"
                    #expect(!shows(name, in: text, typed: typed), "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
                    for out in everyReading(text, role, name, typed: typed) {
                        #expect(!Self.words(out).contains(name), "typed \(typed), read: \(text) ⇒ \(out)")
                    }
                }
            }
        }
    }

    @Test("Measure: an everyday word after an English role: Manager Excel öffnen, Builder Pattern")
    func englishRoleCost() {
        var hidden: [String] = [], all = 0, byWord: [String: Int] = [:]
        for typed in [true, false] {
            for role in CAU337Words.englishRoles {
                for word in CAU337Words.englishFollowers {
                    for frame in CAU337Words.englishFrames {
                        let text = String(format: frame, role, word)
                        all += 1
                        if !shows(word, in: text, typed: typed) { hidden.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)"); byWord[word, default: 0] += 1 }
                    }
                }
            }
        }
        var heldHidden: [String: Int] = [:], heldAll = 0
        for typed in [true, false] {
            for role in CAU337Words.englishRoles {
                for word in CAU337Words.heldOutEnglishFollowers {
                    #expect(!Ordinary.isWorkWord(word), "\(word) is no longer held out")
                    let text = "\(role) \(word) öffnen"
                    heldAll += 1
                    if !shows(word, in: text, typed: typed) { heldHidden[word, default: 0] += 1 }
                }
            }
        }
        print("CAU-337 English role cost, held-out words: \(heldAll) probes, hidden \(heldHidden.values.reduce(0, +)): \(heldHidden.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        print("CAU-337 English role cost: \(all) probes, the word after the role hidden in \(hidden.count): \(byWord.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
    }

    // MARK: Against 1.1.16

    static func record(simulator: Bool = DetectionMeasureTests.isSimulator) throws -> [Probe] {
        let record = simulator ? "cau-337-336-1.1.16-simulator.jsonl" : "cau-337-336-1.1.16.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        return try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
    }

    /// Against 1.1.16's own output on the same kind of device: recorded from a clean 544558d (the tag 1.1.16) on the Mac and on
    /// the Causabee Tests iPhone simulator (`CAU337Record1116Tests`). Every word it hid is hidden still, but a new role itself,
    /// readable now before the name it guards (CAU-205), an everyday word of the shipped lists right after it, and a title.
    @Test("Nothing 1.1.16 hid goes out now")
    func nothingLessHiddenThan1116() throws {
        let probes = try Self.record()
        #expect(probes.count > 20000)
        let roles = Set(CAU337Words.newRoles.map(Ordinary.key))
        var lost: [String] = [], more: [String: Int] = [:]
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            let then = all.subtracting(Self.words(probe.sent)).union(probe.second).filter { word in
                // A title stays readable before the name, as everywhere (`Frau [Person A]`): 1.1.16 hid it only inside a place
                // the tagger read (`Frau Podologe` as `[Place A]`).
                !roles.contains(Ordinary.key(word)) && !Self.everydayAfterNewRole(word, in: probe.text) && !Ordinary.isTitle(word)
            }
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            if !then.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.16 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            for word in hiddenNow.subtracting(then) { more[word, default: 0] += 1 }
        }
        print("CAU-337 1.1.16 record: \(probes.count) probes; words hidden now that 1.1.16 let out: \(more.values.reduce(0, +)) (\(more.count) words)")
        for line in lost.prefix(40) { print("CAU-337 LOST \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }

    static func everydayAfterNewRole(_ word: String, in text: String) -> Bool {
        let tokens = text.matches(of: /[\p{L}\p{M}]+/).map { String($0.output) }
        let roles = Set(CAU337Words.newRoles.map(Ordinary.key))
        let lists = NameKnowledge.shared
        return tokens.indices.contains { i in
            i > 0 && tokens[i] == word && roles.contains(Ordinary.key(tokens[i - 1]))
                && lists.isFirstName(word) == false && SecondOpinion().holdsSurname(word) == false
                && (EverydayNouns.contains(word) || lists.isEveryday(word) == true)
        }
    }
}
