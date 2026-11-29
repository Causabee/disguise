import Foundation
import Testing
@testable import Disguise

/// Fix CAU-341, 29 Nov 2026, on every source — what comes in (mail, screenshots, photos, files and scans), notes, the chat,
/// and tasks and dates added by hand. Every name is made up, or a bare entry of the shipped lists.
///
/// A role in another form than the list holds let the surname after it out: a plural (`Hausärzte Sternwald`, `Logopäden`,
/// `Erzieherinnen`) or a compound (`Neurochirurg`, `Grundschullehrerin`, `Heimleiterin`, `Pflegeleitung`). Now a plural of
/// a listed role, and a compound that ends in a role's end (`-arzt`, `-lehrerin`, `-leiter`, `-therapeut`, `-pfleger`,
/// `-berater` …), is a role, as `Arzt` is: the surname after it is hidden, the role stays readable. Not a word the shipped
/// surname or first-name list holds, and not the ladders and pipes that end so (`Trittleiter`, `Wasserleitung`).
///
/// The review: a compound is a role only with a role's front or an everyday word of the shipped lists in front, and only
/// where it leads a name. A made-up surname with a role's end (`Termin mit Sonnleiter`) is hidden as in 1.1.17.
///
/// CAU-342 is measured here, not fixed: a made-up surname on no list after mit, für, bei, von.
@Suite("Fix CAU-341 · roles in other forms: plurals and compounds", .serialized)
@MainActor
struct RoleFormsRulesTests {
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

    static var names: [String] { CAU341Words.madeUpSurnames + CAU341Words.listSurnames }

    // MARK: 1 · the role forms

    @Test("CAU-341 · Hausärzte Sternwald, Grundschullehrerin Sternwald, Pflegeleitung Kaiser: the surname is hidden, the role readable")
    func roleFormsHideTheSurname() {
        var shown: [String] = [], roleGone: [String] = []
        for typed in [true, false] {
            for role in CAU341Words.buildRoles {
                for name in Self.names {
                    for frame in CAU341Words.roleFrames {
                        let text = String(format: frame, role, name)
                        let out = run(text, typed: typed)
                        if Self.words(out.sent).contains(name) && !out.second.contains(name) { shown.append("typed \(typed): \(text) ⇒ \(out.sent)") }
                        if !Self.words(out.sent).contains(role) { roleGone.append("typed \(typed): \(text) ⇒ \(out.sent)") }
                    }
                }
            }
        }
        print("CAU-341 build roles: a surname shown in \(shown.count), the role hidden in \(roleGone.count): \(roleGone.prefix(8))")
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-341 · After a role form the surname is hidden whatever the tagger reads and the dictionary knows")
    func roleFormsEveryReading() {
        var shown: [String] = []
        for typed in [true, false] {
            for role in ["Hausärzte", "Logopäden", "Erzieherinnen", "Neurochirurg", "Grundschullehrerin", "Heimleiterin", "Pflegeleitung", "Bauleiter"] {
                for name in ["Sternwald", "Kaiser"] {
                    for out in everyReading("\(role) \(name) morgen", role, name, typed: typed) where Self.words(out).contains(name) {
                        shown.append("typed \(typed): \(role) \(name) morgen ⇒ \(out)")
                    }
                }
            }
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-341 · The role forms are roles; none is a first name or a surname of the lists")
    func roleFormsAreRoles() {
        for role in CAU341Words.buildRoles {
            #expect(Ordinary.isRoleLead(role), "\(role)")
            #expect(NameKnowledge.shared.isFirstName(role) == false, "\(role) is a first name")
        }
        // A word of the surname or first-name list is never a role by its end alone: a name made so is still a name.
        for word in ["Lehrer", "Leiter", "Pfleger", "Richter"] where !Ordinary.roles.contains(Ordinary.key(word)) {
            #expect(!Ordinary.isRoleForm(word), "\(word)")
        }
        for word in ["Kaiser", "Sternwald", "Termin", "Leitung", "Leiter", "Lehrer", "Ärztekammer"] {
            #expect(!Ordinary.isRoleForm(word), "\(word)")
        }
    }

    @Test("CAU-341 · After a role form an everyday noun of the shipped list goes as written: Hausärzte Termin morgen")
    func roleFormsEverydayNoun() {
        for typed in [true, false] {
            for text in ["Hausärzte Termin morgen", "Grundschullehrerin Unterlagen schicken", "Bauleiter Rechnung Do 10 Uhr",
                         "Pflegeleitung Termin morgen"] {
                #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    @Test("CAU-341 · Guard: ladders, pipes, a scale and an introduction are no role: Trittleiter, Wasserleitung, Einleitung")
    func thingsAreNoRoles() {
        for thing in CAU341Words.buildThings { #expect(!Ordinary.isRoleLead(thing), "\(thing)") }
    }

    // MARK: The review of CAU-341 · a made-up surname with a role's end

    @Test("The review of CAU-341 · The made-up surnames of a role's end are on no shipped list")
    func roleEndSurnamesOnNoList() {
        let lists = NameKnowledge.shared
        for name in CAU341Words.roleEndSurnames {
            #expect(lists.isSurname(name) == false && lists.isFirstName(name) == false, "\(name) is on a list")
        }
    }

    @Test("The review of CAU-341 · A compound is a role only with a role's front or an everyday word in front: Sonnleiter is none")
    func frontMakesTheRole() {
        for word in ["Sonnleiter", "Mitterleiter", "Wiesleiter", "Gruberleiter", "Kellarzt", "Pellchirurg", "Mirdozent"] {
            #expect(!Ordinary.isRoleForm(word), "\(word)")
        }
    }

    @Test("The review of CAU-341 · Termin mit Sonnleiter, Brief von Sonnleiter: a made-up surname of a role's end is hidden as in 1.1.17")
    func roleEndSurnamesStayHidden() throws {
        let byText = Dictionary(grouping: try Self.record(), by: { "\($0.typed) \($0.text)" })
        var lost: [String] = [], all = 0, hiddenThen = 0
        for typed in [true, false] {
            for name in CAU341Words.roleEndSurnames {
                for frame in CAU341Words.surnameFrames {
                    let line = String(format: frame, name)
                    for text in [line, String(format: CAU341Words.wrapper, line)] {
                        guard let before = byText["\(typed) \(text)"]?.first else { continue }
                        all += 1
                        guard !Self.words(before.sent).contains(name) || before.second.contains(name) else { continue }
                        hiddenThen += 1
                        if shows(name, in: text, typed: typed) { lost.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                }
            }
        }
        print("CAU-341 made-up surnames of a role's end: \(all) probes, hidden in 1.1.17 \(hiddenThen), shown now of those \(lost.count)")
        #expect(all > 1000)
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }

    // MARK: Measures against 1.1.17

    @Test("Measure: held-out role forms, before and after")
    func heldOutRoles() throws {
        let byText = Dictionary(grouping: try Self.record(), by: { "\($0.typed) \($0.text)" })
        var then = 0, now = 0, all = 0, still: Set<String> = [], roles = 0
        for role in CAU341Words.heldOutRoles where Ordinary.isRoleLead(role) { roles += 1 }
        for typed in [true, false] {
            for role in CAU341Words.heldOutRoles {
                for name in Self.names {
                    for frame in CAU341Words.roleFrames {
                        let text = String(format: frame, role, name)
                        guard let before = byText["\(typed) \(text)"]?.first else { continue }
                        all += 1
                        if Self.words(before.sent).contains(name), !before.second.contains(name) { then += 1 }
                        if shows(name, in: text, typed: typed) { now += 1; still.insert(role) }
                    }
                }
            }
        }
        print("CAU-341 held-out role forms: \(roles) of \(CAU341Words.heldOutRoles.count) read as roles; \(all) probes, a surname shown in 1.1.17 \(then), now \(now): \(still.sorted())")
        #expect(now <= then)
    }

    /// The cost: the ordinary nouns that end as a role does, held out, that are read as a role now, and the words after them
    /// hidden now that 1.1.17 let out.
    @Test("Measure: held-out ladders and pipes read as a role, and the words after them")
    func heldOutThingsCost() throws {
        let byText = Dictionary(grouping: try Self.record(), by: { "\($0.typed) \($0.text)" })
        let asRole = CAU341Words.heldOutThings.filter(Ordinary.isRoleLead)
        var more = 0, all = 0, lines: [String] = []
        for typed in [true, false] {
            for thing in CAU341Words.heldOutThings {
                for word in CAU341Words.thingFollowers {
                    let text = String(format: CAU341Words.thingFrames[0], thing, word)
                    guard let before = byText["\(typed) \(text)"]?.first else { continue }
                    all += 1
                    let then = !Self.words(before.sent).contains(word) || before.second.contains(word)
                    if !then, !shows(word, in: text, typed: typed) { more += 1; lines.append(text) }
                }
            }
        }
        print("CAU-341 held-out things read as a role: \(asRole.count) of \(CAU341Words.heldOutThings.count): \(asRole)")
        print("CAU-341 held-out things: an everyday word after them hidden now that 1.1.17 let out: \(more) of \(all): \(lines.prefix(10))")
        #expect(Double(more) / Double(max(all, 1)) <= 0.05)
    }

    // MARK: CAU-342 · measured only

    /// A made-up surname on no list after mit, für, bei, von: what 1.1.17 lets out, and what a rule of surname ends would
    /// take. Not shipped: it would take the everyday compounds that end the same way (`Mischwald`, `Eingabefeld`) and words of
    /// health (`Gallenstein`): no clean case (principle 11).
    static let surnameEnds = ["mann", "berg", "feld", "felder", "wald", "bach", "bacher", "hof", "hoff", "hofer", "stein",
                              "dorf", "burg", "brock", "kamp", "born", "horst", "meier", "mayer", "maier", "meyer", "huber", "inger",
                              "ow", "rath", "roth", "beck", "häuser", "hauser", "leben", "brügge", "weger", "fels", "lepp", "ring",
                              "blut", "witz", "itz"]

    static func surnameEndRule(_ word: String) -> Bool {
        let lists = NameKnowledge.shared, lower = word.lowercased()
        guard word.first?.isUppercase == true, word.count >= 6, !Ordinary.neverAlone(word), !EverydayNouns.contains(word),
              !HealthWords.contains(word), lists.isFirstName(word) == false, lists.isSurname(word) == false,
              lists.isEveryday(word) == false, (lists.commonestRank(word) ?? 0) > RuleFinder.wordListCount else { return false }
        return surnameEnds.contains { lower.hasSuffix($0) && lower.count >= $0.count + 3 }
    }

    @Test("Measure: CAU-342, a made-up surname on no list after mit, für, bei, von, and a rule of surname ends (not shipped)")
    func madeUpAfterWord() throws {
        let byText = Dictionary(grouping: try Self.record(), by: { "\($0.typed) \($0.text)" })
        for (group, list) in [("build made-up", CAU341Words.buildMadeUp), ("held-out made-up", CAU341Words.heldOutMadeUp),
                              ("held-out nouns with a surname's end", CAU341Words.heldOutEndNouns),
                              ("held-out everyday and health nouns", CAU341Words.heldOutNouns)] {
            var then = 0, nowShown = 0, all = 0, out: Set<String> = []
            for typed in [true, false] {
                for prep in CAU341Words.preps {
                    for word in list {
                        for frame in CAU341Words.prepFrames {
                            let text = String(format: frame, prep, word)
                            guard let before = byText["\(typed) \(text)"]?.first else { continue }
                            all += 1
                            if Self.words(before.sent).contains(word), !before.second.contains(word) { then += 1; out.insert(word) }
                            if shows(word, in: text, typed: typed) { nowShown += 1 }
                        }
                    }
                }
            }
            let taken = list.filter(Self.surnameEndRule)
            print("CAU-342 \(group): \(all) probes, shown in 1.1.17 \(then), now \(nowShown) (\(out.count) words: \(out.sorted().prefix(12))); a rule of surname ends would take \(taken.count) of \(list.count) words: \(taken.prefix(30))")
        }
    }

    // MARK: Against 1.1.17

    static func record(simulator: Bool = DetectionMeasureTests.isSimulator) throws -> [Probe] {
        let record = simulator ? "cau-341-342-1.1.17-simulator.jsonl" : "cau-341-342-1.1.17.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        return try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
    }

    /// Against 1.1.17's own output on the same kind of device: recorded from a clean 3e5c832 (the tag 1.1.17) on the Mac and on
    /// the Causabee Tests iPhone simulator (`CAU341Record1117Tests`). Every word it hid is hidden still, but a role form itself,
    /// readable now before the name it guards (CAU-205), an everyday word of the shipped lists right after it, and a title.
    @Test("Nothing 1.1.17 hid goes out now")
    func nothingLessHiddenThan1117() throws {
        let probes = try Self.record()
        #expect(probes.count > 15000)
        var lost: [String] = [], more: [String: Int] = [:]
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            let then = all.subtracting(Self.words(probe.sent)).union(probe.second).filter { word in
                !Self.roleInSlot(word, in: probe.text, hidden: hiddenNow) && !Self.everydayAfterRoleForm(word, in: probe.text)
                    && !Ordinary.isTitle(word)
            }
            if !then.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.17 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            for word in hiddenNow.subtracting(then) { more[word, default: 0] += 1 }
        }
        print("CAU-341 1.1.17 record: \(probes.count) probes; words hidden now that 1.1.17 let out: \(more.values.reduce(0, +)) (\(more.count) words: \(more.sorted { $0.value > $1.value }.prefix(30).map { "\($0.key) \($0.value)" }))")
        for line in lost.prefix(40) { print("CAU-341 LOST \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }

    /// The review of CAU-341: a role form is excused only as the role itself, right before the name it guards, which is
    /// hidden now (`Hausärzte [Person A]`); never as a word elsewhere.
    static func roleInSlot(_ word: String, in text: String, hidden: Set<String>) -> Bool {
        let tokens = text.matches(of: /[\p{L}\p{M}]+/).map { String($0.output) }
        return tokens.indices.contains { i in
            i + 1 < tokens.count && tokens[i] == word && Ordinary.isRoleForm(word) && tokens[i + 1].first?.isUppercase == true
                && hidden.contains(tokens[i + 1]) && text.contains("\(word) \(tokens[i + 1])")
        }
    }

    static func everydayAfterRoleForm(_ word: String, in text: String) -> Bool {
        let tokens = text.matches(of: /[\p{L}\p{M}]+/).map { String($0.output) }
        let lists = NameKnowledge.shared
        return tokens.indices.contains { i in
            i > 0 && tokens[i] == word && Ordinary.isRoleForm(tokens[i - 1])
                && lists.isFirstName(word) == false && SecondOpinion().holdsSurname(word) == false
                && (EverydayNouns.contains(word) || lists.isEveryday(word) == true)
        }
    }
}
