import Foundation
import Testing
@testable import Disguise

/// Fixes CAU-333 and CAU-334, 29 Nov 2026, on every source — what comes in (mail, screenshots, photos, files and scans),
/// notes, the chat, and tasks and dates added by hand. Every name is made up, or a bare entry of the shipped lists.
/// Principle 11: a word is hidden only when it clearly is a name or a place; the shipped lists decide, never the device's
/// tagger or dictionary, so the Mac and the iPhone send the same text.
///
/// 1. CAU-333. `Chef` and `Chefin` were no role: `Chef Kaiser`, `Chef Groß`, `Chefin Müller` went out where Apple's tagger did
///    not read the surname. They are plain roles now: the word after them is a name when a shipped list says so.
/// 2. CAU-333. After a plain role (`Arzt`, `Betreuer`, `Erzieherin`, `Chef`), a word with a noun's end alone (`-ung`,
///    `-heit`, `-schaft`) went as written, so a made-up surname with such an end went out (`Arzt Hartschaft`). As after a
///    title role, Kita and a care word since 1.1.15, a noun's end lets no word out there: only the shipped lists do.
/// 3. CAU-333. A care word written small before a list surname (`kita Müller`, `hort Müller`): hidden in 1.1.15 on both
///    devices, whatever the tagger reads; kept by a guard.
/// 4. CAU-334. Where the two devices differed in whether a word was hidden at all, and the word was a name: a first name of
///    the list right after `in`, `aus` or `nach` went out where the tagger did not read it (`Gruß aus Mina`, the iPhone); a
///    care word written small after a title went out where the dictionary knew it (`herr reha hat angerufen`, the iPhone).
@Suite("Fix CAU-333, CAU-334 · Chef, a noun's end after a role, the same text on every device", .serialized)
@MainActor
struct ChefNounEndSameDeviceRulesTests {
    typealias Probe = CAU299Record1110Tests.Probe
    typealias EveryWord = CommonSurnamesSmallRulesTests.EveryWord

    func run(_ text: String, typed: Bool) -> Probe { CAU264Record1111Tests().run(text, typed: typed) }

    func shows(_ word: String, in text: String, typed: Bool) -> Bool {
        let result = run(text, typed: typed)
        return Self.words(result.sent).contains(word) && !result.second.contains(word)
    }

    static func words(_ text: String) -> Set<String> { CareWordsFirstNameRulesTests.words(text) }

    /// What goes out with the tagger's reading given and a dictionary that knows every word or none: either device.
    func sent(_ text: String, tagged: [(String, Entity.Kind)] = [], knowsAll: Bool, typed: Bool) -> String {
        Detection.$override.withValue(.new) {
            var finder = RuleFinder(runsTagger: false)
            finder.typed = typed
            finder.words = EveryWord(answer: knowsAll)
            var read = RuleFinder.Reading(text: text, finder: finder)
            read.tagged = tagged.compactMap { word, kind in text.range(of: word).map { RuleFinder.Tagged(kind: kind, range: $0) } }
            read.settleKinds(finder)
            let entities = finder.found(in: read, field: .body).map(\.entity)
            var list = Pseudonymizer(Pseudonymizer.Mapping())
            Detection.learn(entities, into: &list)
            return list.disguiser.apply(text).text
        }
    }

    /// Every way a device may read a lead and the word after it: nothing tagged, either word or both as a person, a place
    /// or a firm; with a dictionary that knows every word and one that knows none.
    func everyReading(_ text: String, _ lead: String, _ word: String, typed: Bool) -> [String] {
        let readings: [[(String, Entity.Kind)]] = [[]] + [Entity.Kind.person, .place, .organization].flatMap { kind in
            [[(lead, kind)], [(word, kind)], [("\(lead) \(word)", kind)]]
        }
        return readings.flatMap { reading in [true, false].map { sent(text, tagged: reading, knowsAll: $0, typed: typed) } }
    }

    // MARK: 1 · Chef

    @Test("CAU-333 · Chef Kaiser, Chef Groß, Chefin Müller: the surname is hidden, the role stays readable, on every reading")
    func chefSurname() {
        var shown: [String] = []
        for typed in [true, false] {
            for role in ["Chef", "Chefin"] {
                for name in CAU333Words.listSurnames {
                    for frame in CAU333Words.roleFrames {
                        let text = String(format: frame, role, name)
                        if shows(name, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                        for out in everyReading(text, role, name, typed: typed) where Self.words(out).contains(name) {
                            shown.append("typed \(typed), read: \(text) ⇒ \(out)")
                        }
                    }
                }
            }
        }
        for typed in [true, false] {
            #expect(run("Chef Kaiser hat angerufen", typed: typed).sent.hasPrefix("Chef [Person A]"), "\(run("Chef Kaiser hat angerufen", typed: typed))")
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-333 · After Chef an everyday noun of the shipped list goes as written: Chef Termin morgen")
    func chefNoun() {
        for typed in [true, false] {
            for text in ["Chef Termin morgen", "Chefin Unterlagen schicken", "Chef Rechnung Do 10 Uhr"] {
                #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
            }
        }
    }

    // MARK: 2 · A noun's end after a plain role

    @Test("CAU-333 · After a plain role a made-up surname with a noun's end is hidden: Arzt Hartschaft, Chef Kaltheit")
    func nounEndAfterPlainRole() {
        var shown: [String] = []
        for typed in [true, false] {
            for role in CAU333Words.plainRoles + CAU333Words.titleRoles {
                for name in CAU333Words.endSurnames {
                    for frame in CAU333Words.roleFrames {
                        let text = String(format: frame, role, name)
                        if shows(name, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                    for out in everyReading("\(role) \(name) morgen", role, name, typed: typed) where Self.words(out).contains(name) {
                        shown.append("typed \(typed), read: \(role) \(name) morgen ⇒ \(out)")
                    }
                }
            }
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("Measure: held-out made-up surnames with a noun's end after every role, none goes out")
    func heldOutEndSurnames() {
        var shown: [String] = [], all = 0
        // Not the English roles of CAU-337: after them only a word of a shipped name list is hidden (its review).
        let roles = CAU333Words.plainRoles + CAU333Words.titleRoles
            + Ordinary.roles.subtracting(Ordinary.listOnlyRoles).sorted().map { $0.prefix(1).uppercased() + $0.dropFirst() }
        for typed in [true, false] {
            for role in Set(roles).sorted() {
                for name in CAU333Words.heldOutEndSurnames + RoleNounsSameKindRulesTests.surnamesWithNounEnds
                    where !EverydayNouns.contains(name) && NameKnowledge.shared.isEveryday(name) != true {
                    all += 1
                    let text = "\(role) \(name) morgen"
                    if shows(name, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                }
            }
        }
        print("CAU-333 held-out surnames with a noun's end after a role: \(all) probes, shown \(shown.count): \(shown.prefix(20))")
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    /// The cost: held-out everyday nouns with a noun's end, after every plain role, hidden in 1.1.15 (its own record) and now.
    /// An everyday noun of the shipped lists (`EverydayNouns`, the shipped everyday list) that 1.1.15 let out goes as written still.
    @Test("Measure: held-out everyday nouns with a noun's end after a plain role, hidden in 1.1.15 and now")
    func heldOutEndNounsCost() throws {
        let probes = try Self.record()
        let byText = Dictionary(grouping: probes, by: { "\($0.typed) \($0.text)" })
        var then = 0, now = 0, all = 0, still: [String: Int] = [:], listed: [String] = []
        for typed in [true, false] {
            for role in CAU333Words.plainRoles {
                for noun in CAU333Words.heldOutEndNouns {
                    for frame in CAU333Words.roleFrames {
                        let text = String(format: frame, role, noun)
                        all += 1
                        var hiddenThen = false
                        if let before = byText["\(typed) \(text)"]?.first, !Self.words(before.sent).contains(noun) || before.second.contains(noun) {
                            then += 1; hiddenThen = true
                        }
                        if !shows(noun, in: text, typed: typed) {
                            now += 1; still[noun, default: 0] += 1
                            // A noun of the shipped lists on no name list that 1.1.15 let out is let out still.
                            if !hiddenThen, EverydayNouns.contains(noun) || NameKnowledge.shared.isEveryday(noun) == true, NameKnowledge.shared.isName(noun) == false {
                                listed.append("typed \(typed): \(text)")
                            }
                        }
                    }
                }
            }
        }
        print("CAU-333 held-out nouns with a noun's end after a plain role: hidden in 1.1.15 \(then) of \(all), now \(now)")
        print("CAU-333 held-out nouns hidden now: \(still.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        #expect(listed.isEmpty, "\(listed.count): \(listed.prefix(30))")
    }

    // MARK: 3 · A care word written small

    @Test("CAU-333 · kita Müller, hort Müller: a list surname after a care word written small is hidden, on every reading")
    func careWordSmall() {
        var shown: [String] = []
        for typed in [true, false] {
            for lead in CAU333Words.careLeads {
                for name in CAU333Words.listSurnames {
                    for frame in CAU333Words.careFrames {
                        let text = String(format: frame, lead, name)
                        if shows(name, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                    for out in everyReading("\(lead) \(name) abgeben", lead, name, typed: typed) where Self.words(out).contains(name) {
                        shown.append("typed \(typed), read: \(lead) \(name) abgeben ⇒ \(out)")
                    }
                }
            }
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    // MARK: 4 · CAU-334, the same text on every device

    @Test("CAU-334 · A first name of the list right after in, aus or nach is hidden as a place, whatever the tagger reads")
    func firstNameAfterPlaceWord() {
        let lines = ["Gruß aus Mina", "In Mina war es kalt", "Wir fahren nach Mina", "Sie kommt aus Jorinde zurück", "Wir waren in Gesche"]
        for typed in [true, false] {
            for line in lines {
                let name = line.split(separator: " ").map(String.init).first { NameKnowledge.shared.isFirstName($0) == true && !Ordinary.isSmall($0) }!
                // Inside Causabee's English lines only after `aus` and `nach`: `in` is an English word too.
                for text in line.hasPrefix("In ") || line.contains(" in ") ? [line] : [line, String(format: CAU333Words.wrapper, line)] {
                    for reading: [(String, Entity.Kind)] in [[], [(name, .place)]] {
                        for knowsAll in [true, false] {
                            let out = sent(text, tagged: reading, knowsAll: knowsAll, typed: typed)
                            #expect(!Self.words(out).contains(name) && out.contains("[Place A]"), "typed \(typed), \(reading.count) tagged, dictionary \(knowsAll): \(text) ⇒ \(out)")
                        }
                    }
                }
            }
        }
    }

    @Test("CAU-334 · Not a common word or a set phrase after in, aus or nach: in Ordnung, nach Hause, aus Liebe, in Rose")
    func notCommonAfterPlaceWord() {
        for typed in [true, false] {
            for text in ["Alles in Ordnung", "Wir fahren nach Hause", "Das war aus Liebe", "Sie war in Rose gekleidet", "Wir sind in Kraft", "Write its to-dos in German.",
                         "Write the reply in English.", String(format: CAU333Words.wrapper, "Termin in Ordnung")] {
                #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
            }
        }
    }

    @Test("CAU-334 · A care word written small after a title is the name, whatever the dictionary knows: herr reha hat angerufen")
    func careWordSmallAfterTitle() {
        for typed in [true, false] {
            for (text, word) in [("herr reha hat angerufen", "reha"), ("frau ergo kommt morgen", "ergo"), ("herr hort ruft an", "hort")] {
                for knowsAll in [true, false] {
                    let out = sent(text, knowsAll: knowsAll, typed: typed)
                    #expect(!Self.words(out).contains(word), "typed \(typed), dictionary \(knowsAll): \(text) ⇒ \(out)")
                }
            }
        }
    }

    // MARK: Against 1.1.15

    static func record(simulator: Bool = DetectionMeasureTests.isSimulator) throws -> [Probe] {
        let record = simulator ? "cau-333-334-1.1.15-simulator.jsonl" : "cau-333-334-1.1.15.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        return try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
    }

    static func everydayAfterChef(_ word: String, in text: String) -> Bool {
        let tokens = text.matches(of: /[\p{L}\p{M}]+/).map { String($0.output) }
        let lists = NameKnowledge.shared
        return tokens.indices.contains { i in
            i > 0 && tokens[i] == word && ["chef", "chefin"].contains(Ordinary.key(tokens[i - 1]))
                && lists.isFirstName(word) == false && SecondOpinion().holdsSurname(word) == false
                && (EverydayNouns.contains(word) || lists.isEveryday(word) == true)
        }
    }

    /// Against 1.1.15's own output on the same kind of device: recorded from a clean 4213652 on the Mac and on the Causabee
    /// Tests iPhone simulator (`CAU333Record1115Tests`), every probe of these fixes kept. Every word it hid is hidden still,
    /// but `Chef` and `Chefin`, a role now, and an everyday word of the shipped lists right after them.
    @Test("Nothing 1.1.15 hid goes out now")
    func nothingLessHiddenThan1115() throws {
        let probes = try Self.record()
        #expect(probes.count > 13000)
        var lost: [String] = [], more: [String: Int] = [:]
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            // `Chef` and `Chefin` are roles now: readable before the name they guard (CAU-205), `Chef [Person A]`; and right after
            // them an everyday word of the shipped lists on no name list goes as written, as after every role (`Chef Verordnung`).
            let then = all.subtracting(Self.words(probe.sent)).union(probe.second).filter { word in
                !["chef", "chefin"].contains(Ordinary.key(word)) && !Self.everydayAfterChef(word, in: probe.text)
            }
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            if !then.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.15 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            for word in hiddenNow.subtracting(then) { more[word, default: 0] += 1 }
        }
        print("CAU-333 1.1.15 record: \(probes.count) probes; words hidden now that 1.1.15 let out: \(more.values.reduce(0, +)) (\(more.count) words)")
        for line in lost.prefix(40) { print("CAU-333 LOST \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }
}
