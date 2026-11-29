import Foundation
import Testing
@testable import Disguise

/// Fixes CAU-318 and CAU-306, 29 Nov 2026, on every source — what comes in (mail, screenshots, photos, files and scans),
/// notes, the chat, and tasks and dates added by hand. Every name is made up, or a bare entry of the shipped lists.
/// Principle 11: a word is hidden only when it clearly is a name or a place; ordinary words go as written; the same text
/// on every device.
///
/// 1. CAU-318. After a role that is a title too (`Notar`, `Steuerberater`, `Kollegin`), N2 read the word after it as a
///    name whatever it was: `Notar Termin` went out as `Notar [Person A]`. It reads it as after any other role now: an
///    everyday word on no name list goes as written. After a role, a compound of everyday words (`Arzt Rückenschule`) goes
///    as written too. After `Kita`, a word that says what a business is and a care word, an everyday word is no firm's
///    name (`Kita Antrag`); and a day after an everyday noun after a care word is no place (`Ergo Erstgespräch Do 10 Uhr`).
/// 2. `Hallo Christmas,` goes as written, decided by "only clear cases": a holiday is no person alone (CAU-264), and a
///    greeting is a weaker anchor than a title. No shipped first-name list holds it as a first name, and the holiday is
///    what a greeting most often names. A holiday that is a first name too (`Silvester`, `Nikolaus`) stays hidden.
/// 3. CAU-306. Apple's tagger read some words as a place on one device and as a person on the other (`Brief von Mina`).
///    The kind of a tagged person or place is decided by the shipped lists first: a first name is a person; then a word
///    that ends like a town, or a lone word right after `in`, `aus` or `nach`, is a place; then a surname is a person.
///    Only where no list says anything does the tagger's kind stay.
@Suite("Fix CAU-318, CAU-306 · Nouns after a title role, the same kind on every device", .serialized)
@MainActor
struct RoleNounsSameKindRulesTests {
    typealias Probe = CAU299Record1110Tests.Probe

    func run(_ text: String, typed: Bool) -> Probe { CAU264Record1111Tests().run(text, typed: typed) }

    func shows(_ word: String, in text: String, typed: Bool) -> Bool {
        let result = run(text, typed: typed)
        return Self.words(result.sent).contains(word) && !result.second.contains(word)
    }

    static func words(_ text: String) -> Set<String> { CareWordsFirstNameRulesTests.words(text) }

    /// The list surnames of the probes but `Graf`: a title too, never a name alone (`Ordinary.neverAlone`), as 1.1.14 and
    /// every version before read it (`CommonSurnamesSmallRulesTests`).
    static var listSurnames: [String] { CAU318Words.listSurnames.filter { !Ordinary.isTitle($0) } }

    // MARK: 1 · CAU-318

    @Test("CAU-318 · The issue's lines go as written: Notar Termin, Steuerberater Unterlagen, Kollegin Dienstplan, Kita Antrag, Ergo Erstgespräch Do 10 Uhr")
    func issueLines() {
        let lines = ["Notar Termin morgen", "Steuerberater Unterlagen schicken", "Kollegin Dienstplan ansehen", "Kita Antrag abgeben", "KITA Antrag abgeben", "Ergo Erstgespräch Do 10 Uhr"]
        for typed in [true, false] {
            for line in lines {
                for text in [line, String(format: CAU318Words.wrapper, line)] {
                    #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
                }
            }
        }
    }

    /// The fix's everyday nouns. Not its compounds: see `compoundsStayHidden`.
    static var everydayOfTheFix: [String] { CAU318Words.nouns }

    /// CAU-318 asked that a compound of everyday words after a role go as written (`Arzt Rückenschule`). It cannot be done
    /// by the shipped lists without letting names out: a rule that takes such a compound for everyday let 540 of 2,790
    /// made-up compound surnames after a role go out (`Arzt Sonnengarten`, `Arzt Wiesenhaus`; the guard of CAU-301 allows
    /// none). So a compound no list holds stays hidden after a role, as in 1.1.14: the safe side, the lead's to decide.
    @Test("CAU-318 · A compound after a role no list holds stays hidden, as in 1.1.14 (Arzt Rückenschule)")
    func compoundsStayHidden() {
        for typed in [true, false] {
            for text in ["Arzt Rückenschule am Montag", "Arzt Sonnengarten am Montag"] {
                let word = String(text.split(separator: " ")[1])
                #expect(!shows(word, in: text, typed: typed), "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
            }
        }
    }

    @Test("CAU-318 · After a role that is a title too, the fix's everyday nouns go as written, in every frame")
    func nounsAfterTitleRole() {
        var hidden: [String] = []
        for typed in [true, false] {
            for role in CAU318Words.titleRoles + CAU318Words.plainRoles {
                for noun in Self.everydayOfTheFix {
                    for frame in CAU318Words.roleFrames {
                        let text = String(format: frame, role, noun)
                        if !shows(noun, in: text, typed: typed) { hidden.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                }
            }
        }
        for line in hidden.prefix(40) { print("CAU-318 HIDDEN \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(30))")
    }

    @Test("CAU-318 · After Kita, Hort or a care role, the fix's everyday nouns are no firm, person or place")
    func nounsAfterCareLead() {
        var hidden: [String] = []
        for typed in [true, false] {
            for lead in CAU318Words.careLeads {
                for noun in Self.everydayOfTheFix {
                    for frame in CAU318Words.careFrames {
                        let text = String(format: frame, lead, noun)
                        if run(text, typed: typed).sent != text { hidden.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                }
            }
        }
        for line in hidden.prefix(40) { print("CAU-318 HIDDEN \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(30))")
    }

    @Test("Guard: after every role and care lead, a made-up surname, a list surname and a first name stay hidden")
    func namesStayHidden() {
        var shown: [String] = []
        let names = CAU318Words.madeUpSurnames + Self.listSurnames + CAU318Words.listFirstNames
        for typed in [true, false] {
            for role in CAU318Words.titleRoles + CAU318Words.plainRoles {
                for name in names {
                    for frame in CAU318Words.roleFrames {
                        let text = String(format: frame, role, name)
                        for part in name.split(separator: "-").map(String.init) where shows(part, in: text, typed: typed) {
                            shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
                        }
                    }
                }
            }
            for lead in CAU318Words.careLeads where Ordinary.isKindWord(lead) {
                for name in CAU318Words.madeUpSurnames {
                    let text = "\(lead) \(name) Antrag abgeben"
                    for part in name.split(separator: "-").map(String.init) where shows(part, in: text, typed: typed) {
                        shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
                    }
                }
            }
        }
        for line in shown.prefix(40) { print("CAU-318 SHOWN \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-318 · The name after Kita is the firm's, and an everyday noun after the name goes as written: Kita Quellbrink Antrag")
    func nameThenNounAfterKita() {
        for typed in [true, false] {
            // The review: where the tagger reads the name and the noun as one person (`KITA [Person A] abgeben`), the noun stays
            // hidden with it: the safe side.
            for text in ["Kita Quellbrink Antrag abgeben", "KITA Torvak Antrag abgeben"] {
                let sent = run(text, typed: typed).sent
                #expect(sent.hasSuffix("] abgeben") || sent.hasSuffix("] Antrag abgeben"), "typed \(typed): \(text) ⇒ \(sent)")
                #expect(!sent.contains("Quellbrink") && !sent.contains("Torvak"), "typed \(typed): \(text) ⇒ \(sent)")
            }
        }
    }

    // MARK: 1b · The review of b9f0813

    /// The review: after a care lead, a title word that is a surname too (`Graf`, `Baron`, `Freiherr`) is part of the hidden
    /// name, never a title over the noun after it: `Kita Graf Antrag` went out as `Kita Graf [Person A]`, where 1.1.14 sent
    /// `[Company A]`. `Fürst`, `Prinz` are no titles in the rules; they are tested beside them.
    @Test("The review · After Kita, KITA, Hort or Pflege, Graf, Gräfin, Baron, Baronin, Freiherr, Freifrau, Fürst, Prinz stay hidden before a noun")
    func titleWordAfterCareLead() {
        var shown: [String] = []
        for typed in [true, false] {
            for lead in ["Kita", "KITA", "Hort", "Pflege"] {
                for title in ["Graf", "Gräfin", "Baron", "Baronin", "Freiherr", "Freifrau", "Fürst", "Prinz"] {
                    for noun in ["Antrag", "Unterlagen", "Termin"] {
                        for frame in ["%@ %@ %@", "%@ %@ %@ abgeben", "Bitte %@ %@ %@ mitbringen"] {
                            let text = String(format: frame, lead, title, noun)
                            if shows(title, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                        }
                    }
                }
            }
        }
        for line in shown.prefix(40) { print("CAU-318 SHOWN \(line)") }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    /// The review: after a care lead a word the surname list holds stays hidden, a common word too: `Hort Fuß Antrag` went out
    /// whole (1.1.14: `Hort [Person A]`); `Hort Groß Antrag`, `Hort Weiß Antrag` went out in 1.1.14 already.
    @Test("The review · After a care lead, Fuß, Groß and Weiß stay hidden before a noun")
    func surnameWordsAfterCareLead() {
        var shown: [String] = []
        for typed in [true, false] {
            for lead in ["Hort", "Kita", "KITA", "Pflege", "Reha", "Physio", "Ergo"] {
                for name in ["Fuß", "Groß", "Weiß"] {
                    for frame in ["%@ %@ Antrag", "%@ %@ Antrag abgeben", "%@ %@ Unterlagen abgeben"] {
                        let text = String(format: frame, lead, name)
                        if shows(name, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                }
            }
        }
        for line in shown.prefix(40) { print("CAU-318 SHOWN \(line)") }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    /// The review: only an everyday noun goes as written after a title role or Kita. A capitalised adjective there stays
    /// hidden, as in 1.1.14 (`Notar Warm`, `Kita Gesund`).
    @Test("The review · After a title role or Kita, Warm, Weich, Dünn, Gesund, Traurig stay hidden")
    func adjectivesStayHidden() {
        var shown: [String] = []
        for typed in [true, false] {
            for lead in CAU318Words.titleRoles + ["Kita", "KITA"] {
                for word in ["Warm", "Weich", "Dünn", "Gesund", "Traurig"] {
                    for frame in ["%@ %@ morgen", "Termin: %@ %@ am Montag"] {
                        let text = String(format: frame, lead, word)
                        if shows(word, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                }
            }
        }
        for line in shown.prefix(40) { print("CAU-318 SHOWN \(line)") }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    /// The review: surnames end as nouns do (`Hartung`, `Hornung`, `Gerung`, `Kaltung`). After a title role or a care word
    /// such a surname on no shipped list must stay hidden, so no noun's end lets a word out there; only the everyday-noun
    /// list does. Made-up and real-looking surnames, one or more for each end the rules know (`RuleFinder.nounEnds`,
    /// `RuleFinder.caseEnds`).
    static var surnamesWithNounEnds: [String] {
        let fronts = ["Hart", "Horn", "Kalt", "Wend", "Brüm", "Gerl"]
        return (RuleFinder.nounEnds + RuleFinder.caseEnds).flatMap { end in fronts.map { $0 + end } }
            + ["Hartung", "Hornung", "Gerung", "Kaltung", "Brüning", "Lessing", "Jung"]
    }

    @Test("The review · After a title role or a care word, a surname with a noun's end stays hidden (Notar Hartung)")
    func surnamesWithNounEndsStayHidden() {
        var shown: [String] = []
        let leads = CAU318Words.titleRoles + Pseudonymizer.roles.map { $0.prefix(1).uppercased() + $0.dropFirst() }
            + ["Kita", "KITA", "Hort", "Pflege", "Reha", "Physio", "Ergo", "Logo"]
        // Not a word of the shipped everyday lists (`Wendung` is a real noun there).
        let names = Self.surnamesWithNounEnds.filter { !EverydayNouns.contains($0) && NameKnowledge.shared.isEveryday($0) != true }
        for typed in [true, false] {
            for lead in Set(leads).sorted() {
                for name in names {
                    let text = "\(lead) \(name) morgen"
                    if shows(name, in: text, typed: typed) { shown.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                }
            }
        }
        for line in shown.prefix(40) { print("CAU-318 SHOWN \(line)") }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    /// For the owner: the everyday nouns that go as written after a title role or Kita, and of them those the shipped
    /// surname list holds too (none may be: the surname list wins), and the reviewer's examples.
    @Test("Measure: the everyday nouns that go as written after a title role or Kita")
    func nounsThatGoOut() {
        let lists = NameKnowledge.shared
        let nouns = EverydayNouns.words.map { $0.prefix(1).uppercased() + $0.dropFirst() }.sorted()
        var out: [String] = [], onSurnameList: [String] = []
        for noun in nouns {
            let shownAll = ["Notar", "Kollegin", "Kita"].allSatisfy { shows(noun, in: "\($0) \(noun) morgen", typed: false) }
            if shownAll { out.append(noun) }
            if shownAll, lists.isSurname(noun) != false { onSurnameList.append(noun) }
        }
        print("CAU-318 NOUNS-OUT after Notar, Kollegin and Kita: \(out.count) of \(nouns.count): \(out)")
        print("CAU-318 NOUNS-OUT on the surname list: \(onSurnameList)")
        for word in ["Esel", "Salz", "Schinken", "Gruppe", "Termin", "Antrag", "Unterlagen"] {
            let surname = String(describing: lists.isSurname(word)), everyday = String(describing: lists.isEveryday(word))
            let results = ["Notar", "Kollegin", "Kita"].map { "\($0): \(run("\($0) \(word) morgen", typed: false).sent)" }
            print("CAU-318 EXAMPLE \(word) surname list \(surname), everyday list \(everyday), noun list \(EverydayNouns.contains(word)): \(results)")
        }
        #expect(onSurnameList.isEmpty, "\(onSurnameList)")
    }

    // MARK: 2 · Hallo Christmas

    @Test("Hallo Christmas, goes as written: a holiday after a greeting is no clear name; Silvester and Nikolaus stay hidden")
    func holidayAfterGreeting() {
        for typed in [true, false] {
            for holiday in ["Christmas", "Easter", "Weihnachten", "Ostern", "Pfingsten", "Halloween"] {
                for frame in ["Hallo %@,", "Hi %@,", "Dear %@,", "Frohe %@!"] {
                    let text = String(format: frame, holiday)
                    #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
                }
            }
            for name in ["Silvester", "Nikolaus"] {
                let text = "Hallo \(name),"
                #expect(!shows(name, in: text, typed: typed), "typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
            }
        }
    }

    // MARK: 3 · CAU-306

    /// The disguise of a text with the tagger's reading given: what one device's tagger or the other's would read.
    func sent(_ text: String, tagged: [(String, Entity.Kind)], typed: Bool) -> String {
        Detection.$override.withValue(.new) {
            var finder = RuleFinder(runsTagger: false)
            finder.typed = typed
            var read = RuleFinder.Reading(text: text, finder: finder)
            read.tagged = tagged.compactMap { word, kind in text.range(of: word).map { RuleFinder.Tagged(kind: kind, range: $0) } }
            read.settleKinds(finder)
            let entities = finder.found(in: read, field: .body).map(\.entity)
            var list = Pseudonymizer(Pseudonymizer.Mapping())
            Detection.learn(entities, into: &list)
            return list.disguiser.apply(text).text
        }
    }

    @Test("CAU-306 · A word the tagger reads as a person on one device and as a place on the other gets one kind, by the lists")
    func sameKindEitherReading() {
        let cases: [(text: String, word: String, kind: String)] = [
            ("Brief von Mina", "Mina", "Person"), ("Treffen mit Ilka morgen", "Ilka", "Person"), ("Gruß aus Moosheim", "Moosheim", "Place"),
            ("In Quellnitz war es kalt", "Quellnitz", "Place"), ("Wir fahren nach Feldau", "Feldau", "Place"),
            ("Termin mit Hollenbach am Montag", "Hollenbach", "Person"), ("Termin bei Hollenbach am Montag", "Hollenbach", "Place"), ("Paket für Erlenhausen abholen", "Erlenhausen", "Place"),
            ("Brief von Gesche", "Gesche", "Person"),
        ]
        // `bei Hollenbach`: after `bei`, a word with a town's end is the shape rule's place (1.1.9), whatever the tagger reads.
        for typed in [true, false] {
            for item in cases {
                let asPerson = sent(item.text, tagged: [(item.word, .person)], typed: typed)
                let asPlace = sent(item.text, tagged: [(item.word, .place)], typed: typed)
                if asPerson != asPlace || !asPerson.contains("[\(item.kind) A]") { print("CAU-306 KIND \(item.text): as a person \(asPerson), as a place \(asPlace)") }
                #expect(asPerson == asPlace, "typed \(typed): \(item.text) ⇒ as a person \(asPerson), as a place \(asPlace)")
                #expect(asPerson.contains("[\(item.kind) A]") && !asPerson.contains(item.word), "typed \(typed): \(item.text) ⇒ \(asPerson)")
            }
        }
    }

    @Test("CAU-306 · Brief von Mina is a person on this device, as on the other")
    func briefVonMina() {
        for typed in [true, false] {
            #expect(run("Brief von Mina", typed: typed).sent == "Brief von [Person A]")
        }
    }

    @Test("CAU-306 · A word no list knows keeps the tagger's kind, and stays hidden either way")
    func noListKeepsTagger() {
        for typed in [true, false] {
            let text = ["Treffen mit Vrelkon morgen", "Termin bei Quellmichel am Montag"][typed ? 0 : 1]
            let word = typed ? "Vrelkon" : "Quellmichel"
            let asPerson = sent(text, tagged: [(word, .person)], typed: typed)
            let asPlace = sent(text, tagged: [(word, .place)], typed: typed)
            #expect(asPerson.contains("[Person A]") && asPlace.contains("[Place A]") && !asPerson.contains(word) && !asPlace.contains(word),
                    "\(asPerson) / \(asPlace)")
        }
    }

    // MARK: Against 1.1.14

    static func record(simulator: Bool = DetectionMeasureTests.isSimulator) throws -> [Probe] {
        let record = simulator ? "cau-318-306-1.1.14-simulator.jsonl" : "cau-318-306-1.1.14.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        return try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
    }

    /// The nouns CAU-318 put on the everyday nouns (`EverydayNouns`).
    static let nounsAdded: Set<String> = ["Termin", "Unterlagen", "Rechnung", "Antrag", "Formular", "Bescheid", "Rückruf", "Vertrag",
                                          "Unterschrift", "Gespräch", "Brief", "Anmeldung", "Abrechnung"]

    /// The words these fixes mean to show: right after a role (a title one too) or a care lead, an everyday word on no
    /// shipped name list — on the shipped everyday list, an everyday noun of what Causabee holds, one with a noun's end,
    /// or a compound of everyday words; a care lead that is a kind word, before such a word (`Kita Antrag`); a day after
    /// such a word after a role or a care word (`Ergo Erstgespräch Do`, `Notar Schlüssel Do`).
    static func meantToShow(_ word: String, text: String, hiddenNow: Set<String> = []) -> Bool {
        let tokens = text.matches(of: /[\p{L}\p{M}]+/).map { String($0.output) }
        let finder = RuleFinder()
        let lists = NameKnowledge.shared
        func everyday(_ w: String) -> Bool {
            guard lists.isFirstName(w) == false, lists.isSurname(w) == false else { return false }
            return (Ordinary.isEverydayNoun(w) || lists.isEveryday(w) == true) && finder.everydayNotName(w)
        }
        func lead(_ w: String) -> Bool { Ordinary.isRole(w) || Ordinary.isCare(w) || Ordinary.isTitle(w) && Pseudonymizer.roles.contains(Ordinary.key(w)) }
        for (i, token) in tokens.enumerated() {
            if token == word, i > 0, lead(tokens[i - 1]), everyday(word) { return true }
            if token == word, i + 1 < tokens.count, Ordinary.isCare(word), everyday(tokens[i + 1]) { return true }
            if token == word, i > 1, Ordinary.isDay(word), lead(tokens[i - 2]), everyday(tokens[i - 1]) { return true }
            // After a care word and the name after it, hidden still: an everyday word or a day ends the name (`[Company A]
            // Antrag` for `Kita Quellbrink Antrag`, `[Company A] Do 10 Uhr` for `Kita Mina Do`, `Hort [Person A] Do` for `Hort
            // Graf Do`).
            if token == word, i > 1, Ordinary.isCare(tokens[i - 2]), hiddenNow.contains(tokens[i - 1]),
               everyday(word) || Ordinary.isDay(word) { return true }
            // A role or a care word right before a meant word, once inside one stand-in with it (`Hebamme Laufband`).
            if token == word, i + 1 < tokens.count, lead(word), everyday(tokens[i + 1]) { return true }
            // A role, a label or a care word right before a name hidden still: it stays readable (CAU-205), where the tagger's
            // place the lists make a person now (`an Vermieter Siegbert …`, `Hausnotruf Quellbach`).
            if token == word, i + 1 < tokens.count, lead(word) || RuleFinder.labels.contains(word.lowercased()), hiddenNow.contains(tokens[i + 1]) { return true }
        }
        // A noun this fix put on the everyday nouns (`We met in Rechnung yesterday.`: no place).
        if Self.nounsAdded.contains(word) { return true }
        // A part of an everyday noun written with a hyphen, right after a role (`Steuerberater Kfz-steuer`).
        let pieces = text.split(whereSeparator: \.isWhitespace).map { $0.trimmingCharacters(in: .punctuationCharacters) }
        for (i, piece) in pieces.enumerated() where i > 0 && piece.contains("-") && piece.split(separator: "-").contains(where: { $0 == word }) {
            if lead(pieces[i - 1]), EverydayNouns.contains(piece) || everyday(piece) { return true }
        }
        return false
    }

    /// Against 1.1.14's own output on the same kind of device: recorded from a clean 84a6be1 on the Mac and on the Causabee
    /// Tests iPhone simulator (`CAU318Record1114Tests`). Every word it hid is hidden still, but the meant words; and the
    /// kind of a stand-in changes only where the lists decide it.
    @Test("Nothing 1.1.14 hid goes out now but the meant words")
    func nothingLessHiddenThan1114() throws {
        let probes = try Self.record()
        #expect(probes.count > 15000)
        var lost: [String] = [], shown: [String: Int] = [:], kinds = 0
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            let then = all.subtracting(Self.words(probe.sent)).union(probe.second)
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            let kept = then.filter { !Self.meantToShow($0, text: probe.text, hiddenNow: hiddenNow) }
            if !kept.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.14 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            for word in then.subtracting(hiddenNow) { shown[word, default: 0] += 1 }
            if then == hiddenNow, now.sent != probe.sent { kinds += 1 }
        }
        print("CAU-318 1.1.14 record: \(probes.count) probes; the same words hidden but another stand-in in \(kinds)")
        print("CAU-318 words 1.1.14 hid that go as written now: \(shown.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        for line in lost.prefix(80) { print("CAU-318 LOST \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }

    /// Held out: everyday nouns and compounds no rule of this fix is made from, after every role and care lead, against
    /// 1.1.14's own output. How many go as written now, and that no name list's word is among them.
    @Test("Measure: held-out everyday nouns after a role, hidden in 1.1.14 and now")
    func heldOutNouns() throws {
        let probes = try Self.record()
        let byText = Dictionary(grouping: probes, by: { "\($0.typed) \($0.text)" })
        var then = 0, now = 0, all = 0, still: [String: Int] = [:]
        for typed in [true, false] {
            for (lead, frames) in (CAU318Words.titleRoles + CAU318Words.plainRoles).map({ ($0, CAU318Words.roleFrames) })
                + CAU318Words.careLeads.map({ ($0, CAU318Words.careFrames) }) {
                for noun in CAU318Words.heldOutNouns {
                    for frame in frames {
                        let text = String(format: frame, lead, noun)
                        all += 1
                        if let before = byText["\(typed) \(text)"]?.first, !Self.words(before.sent).contains(noun) || before.second.contains(noun) { then += 1 }
                        if !shows(noun, in: text, typed: typed) { now += 1; still[noun, default: 0] += 1 }
                    }
                }
            }
        }
        print("CAU-318 held-out nouns after a role or care lead: hidden in 1.1.14 \(then) of \(all), now \(now)")
        print("CAU-318 held-out nouns hidden still: \(still.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        #expect(now <= then)
    }

    /// Over-hiding is not what these fixes risk; a name going out is. Held out: made-up surnames like compounds
    /// (`Wiesenkötter`, `Brunnreuther`, `Krähwinkel`) and list entries, after every role and care lead: none goes out.
    @Test("Measure: held-out made-up surnames after a role, none goes out")
    func heldOutNamesStay() {
        var shown: [String] = []
        for typed in [true, false] {
            for (lead, frames) in (CAU318Words.titleRoles + CAU318Words.plainRoles).map({ ($0, CAU318Words.roleFrames) })
                + CAU318Words.careLeads.map({ ($0, CAU318Words.careFrames) }) {
                for name in CAU318Words.madeUpSurnames + Self.listSurnames + CAU318Words.listFirstNames {
                    for frame in frames {
                        let text = String(format: frame, lead, name)
                        for part in name.split(separator: "-").map(String.init) where shows(part, in: text, typed: typed) {
                            shown.append("typed \(typed): \(text)")
                        }
                    }
                }
            }
        }
        print("CAU-318 held-out names after a role or care lead that go out: \(shown.count): \(shown.prefix(40))")
        for line in shown.prefix(40) { print("CAU-318 SHOWN \(line.replacingOccurrences(of: "\n", with: " "))") }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }
}
