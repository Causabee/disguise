import Foundation
import Testing
@testable import Disguise

/// Fixes CAU-264, CAU-301 and CAU-304, 28 Nov 2026, on every source — what comes in (mail, screenshots,
/// photos, files and scans), notes, the chat, and tasks and dates added by hand. Every name is made up.
/// Principle 11: a word is hidden only when it clearly is a name or a place; ordinary words go as written
/// (the owner: CAU-258 "a"; CAU-278 "b", only clear cases).
///
/// 1. CAU-264. The second pass, the last look before a send, reads the language of the whole text that
///    leaves, and that text carries Causabee's own English lines around a German note or chat: it asked the
///    English dictionary of `hausverwaltung`, `heizung`, `schlüssel`, `angebot`, and hid them. It asks the
///    other dictionary too now. `kuchen` is on the shipped surname list: after an article (`bring den kuchen
///    mit`) such an everyday word is a noun, unless the tagger reads it as a name. A misspelt compound with
///    its capital (`Jahresabluss`) is no name, and holidays (`Christmas`) are no place or person alone.
/// 2. CAU-301. After a role, an everyday noun no shipped list held (`Physio Zuzahlung`, `Arzt Gutschein`)
///    was taken for a name: the role rule read only the list of the 30,000 commonest words. It reads the
///    everyday nouns of what Causabee holds and the noun ends now. Care words in capitals (`REHA`, `PFLEGE`)
///    go as written, but `ERGO`, the insurer's name, is read as before.
/// 3. CAU-304. A day after a role that is a title too (`Notar Mo`, `Rechtsanwalt Heute`) was a name: N2 read
///    the role as a title. A day is never a name after a role.
@Suite("Fix CAU-264, CAU-301, CAU-304 · Nouns after a role, days, capitals, typos", .serialized)
@MainActor
struct NounsDaysCapitalsTyposRulesTests {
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

    /// Shown in what leaves: in the text, and not taken by the last look.
    func shows(_ word: String, in text: String, typed: Bool) -> Bool {
        let result = run(text, typed: typed)
        return Self.words(result.sent).contains(word) && !result.second.contains(word)
    }

    static func words(_ text: String) -> Set<String> { CareWordsFirstNameRulesTests.words(text) }

    /// What Causabee's own lines put around a note before it leaves, in English.
    static func wrapped(_ text: String) -> String {
        "The email is written in German. Write its to-dos in German.\n<email>\nFrom: Notiz\n\(text)\n</email>"
    }

    // MARK: 1 · CAU-264

    @Test("CAU-264 · The corpora's words written small go as written, with Causabee's English lines around them too")
    func corpusWordsWrittenSmall() {
        let cases = [("hast du schon mit der hausverwaltung gesprochen?", "hausverwaltung"),
                     ("anrufen: frau sandkuhl wegen der heizung, tel 0151 5550 2288", "heizung"),
                     ("schlüssel bei frau Dang", "schlüssel"),
                     ("heute mit herrn behnke telefoniert, er schickt das angebot bis freitag", "angebot"),
                     ("bin um 7 da, bring den kuchen mit", "kuchen"),
                     ("ok. tante marianne kommt um 15 uhr, bring den kuchen von bäckerei Lechner mit", "kuchen")]
        for typed in [true, false] {
            for (text, word) in cases {
                for written in [text, Self.wrapped(text)] {
                    #expect(shows(word, in: written, typed: typed), "typed \(typed): \(written) ⇒ \(run(written, typed: typed))")
                }
            }
        }
    }

    @Test("Guard: names written small stay hidden, with Causabee's English lines around them too")
    func namesWrittenSmallStay() {
        let cases = [("kannst du morgen mit julian reden?", "julian"), ("ruf bitte müller wegen der rechnung an", "müller"),
                     ("termin mit hollenbach morgen um 10", "hollenbach"), ("gruß an gesine", "gesine"),
                     ("ja, herr birkenbach meldet sich morgen", "birkenbach"), ("anrufen: frau sandkuhl wegen der heizung", "sandkuhl"),
                     ("tante marianne kommt um 15 uhr", "marianne"), ("frag quellbrunn morgen", "quellbrunn")]
        for typed in [true, false] {
            for (text, word) in cases {
                for written in [text, Self.wrapped(text)] {
                    #expect(!shows(word, in: written, typed: typed), "typed \(typed): \(written) ⇒ \(run(written, typed: typed))")
                }
            }
        }
    }

    /// The review, 28 Nov 2026: the rule first let every everyday word on the surname list out after an article, and the
    /// commonest surnames with it (`ruf den schmidt an`). Only the chosen plain nouns go now.
    static let commonSurnames = ["müller", "schmidt", "schulz", "scholz", "schmitt", "schmid", "kuhn", "winkler", "schneider",
                                 "weber", "bauer", "schröder", "zimmermann", "könig", "fischer", "meyer", "wagner", "becker",
                                 "hoffmann", "richter", "krüger", "krause", "köhler", "lehmann", "hartmann"]

    @Test("Guard: the commonest surnames written small stay hidden after an article, with Causabee's English lines too")
    func surnamesAfterArticleStay() {
        var shown: [String] = []
        // A surname the device's dictionary knows written small (`weber`, `richter`, `krause`, `winkler` on this Mac) never
        // reaches this rule: 1.1.11 lets it out already, the same way (parked). Printed, and left out here.
        let known = Self.commonSurnames.filter { SystemWords.shared.knows($0) == true }
        print("CAU-264 common surnames the dictionary knows written small, out as in 1.1.11: \(known)")
        for typed in [true, false] {
            for name in Self.commonSurnames where !known.contains(name) {
                for frame in ["ruf den %@ an", "mit der %@ telefoniert", "bring den %@ mit", "die %@ hat angerufen", "frag den %@ morgen"] {
                    let text = String(format: frame, name)
                    for written in [text, Self.wrapped(text)] where shows(name, in: written, typed: typed) { shown.append("typed \(typed): \(written)") }
                }
            }
        }
        #expect(shown.isEmpty, "\(shown.count): \(shown.prefix(30))")
    }

    @Test("CAU-264 · The chosen plain nouns on the surname list go as written after an article; none is a first name")
    func surnameNounsAfterArticle() {
        for word in Ordinary.surnameNouns {
            #expect(NameKnowledge.shared.isFirstName(word) == false && NameKnowledge.shared.isSurname(word) == true, "\(word)")
            #expect(!Self.commonSurnames.contains(word))
        }
        for typed in [true, false] {
            for word in ["kuchen", "krone", "brot", "honig"] {
                let text = "bring den \(word) mit"
                for written in [text, Self.wrapped(text)] { #expect(shows(word, in: written, typed: typed), "typed \(typed): \(written) ⇒ \(run(written, typed: typed))") }
            }
        }
    }

    @Test("CAU-264 · A misspelt word with its capital goes as written: Jahresabluss")
    func capitalTypos() {
        var hidden: [String] = []
        for typed in [true, false] {
            for word in CAU264Words.capitalTypos {
                for frame in ["%@ bis Freitag", "Hey Ilka, kannst du bis Ende der Woche den %@ prüfen.", "Der %@ ist fertig."] {
                    let text = String(format: frame, word)
                    if !shows(word, in: text, typed: typed) { hidden.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed))") }
                }
            }
        }
        // The owner's own case, from the test bench.
        #expect(shows("Jahresabluss", in: "Hey Rosa, kannst di bis ende der Woche den Jahresabluss prüfen. Die Unterlagen liegen im Ordner.", typed: false))
        print("CAU-264 capital typos still hidden: \(hidden.count): \(hidden)")
        #expect(hidden.filter { $0.contains("Jahresabluss") }.isEmpty, "\(hidden)")
        #expect(hidden.count <= 12, "\(hidden)")
    }

    /// What the last look let out of a made-up surname in 1.1.11 (a compound its device dictionary knows the parts
    /// of, `Sternwald`) it lets out still; the typo rule adds none (`nothingLessHiddenThan1111` holds the rest).
    @Test("Guard: no made-up surname with its capital is read as a typo, nor a word right after a title or before a person")
    func madeUpSurnamesNoTypo() {
        var typos: [String] = []
        for name in CAU264Words.madeUpSurnames + CAU264Words.madeUpCompoundSurnames()
        where LookAlikeNames.misspelt(name, at: [], in: name, names: NameKnowledge.shared) { typos.append(name) }
        #expect(typos.isEmpty, "\(typos)")
        for text in ["Herr Rechnug", "frag Rechnug", "Frau Jahresabluss"] {
            let range = text.range(of: text.split(separator: " ").last!)!
            #expect(!LookAlikeNames.misspelt(String(text[range]), at: [range], in: text, names: NameKnowledge.shared), "\(text)")
        }
        #expect(LookAlikeNames.misspelt("Rechnug", at: [], in: "Rechnug", names: NameKnowledge.shared))
        // A name list that cannot be read: never excused.
        #expect(!LookAlikeNames.misspelt("Rechnug", at: [], in: "Rechnug", names: StubNames(first: nil, last: [])))
    }

    @Test("CAU-264 · Christmas and the other holidays are no place and no person alone")
    func holidays() {
        for typed in [true, false] {
            for text in ["Call Mum about Christmas", "Still need to book the chimney sweep before Christmas.", "Frohe Christmas euch allen",
                         "Frohe Weihnachten euch allen", "See you at Easter.", "Wir sehen uns an Ostern.", "Christmas party am Freitag"] {
                let result = run(text, typed: typed)
                #expect(result.sent == text && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result)")
            }
        }
    }

    @Test("Guard: after a title a holiday is a name: Mr Christmas, Frau Ostern")
    func holidayAfterTitle() {
        for typed in [true, false] {
            // The review: `Silvester` is a first name as often, and no holiday here.
            #expect(!shows("Silvester", in: "Hallo Silvester, wie geht es dir?", typed: typed), "\(run("Hallo Silvester, wie geht es dir?", typed: typed))")
            #expect(run("Mr Christmas called.", typed: typed).sent == "Mr [Person A] called.")
            #expect(run("Frau Ostern hat angerufen.", typed: typed).sent == "Frau [Person A] hat angerufen.")
        }
    }

    // MARK: 2 · CAU-301

    @Test("CAU-301 · The owner's cases: Physio Zuzahlung, Arzt Gutschein, Physio Hausbesuch, Arzt Wartezimmer, Ergo Erstgespräch")
    func ownerNounsAfterRole() {
        for typed in [true, false] {
            for text in ["Physio Zuzahlung", "Arzt Gutschein", "Physio Hausbesuch", "Arzt Wartezimmer", "Ergo Erstgespräch",
                         "Termin Physio Zuzahlung morgen", "Ergo Erstgespräch morgen"] {
                let result = run(text, typed: typed)
                #expect(result.sent == text && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result)")
            }
        }
    }

    /// The roles the everyday-noun rule reads: those that are no title too. After `Notar`, `Rechtsanwalt`,
    /// `Steuerberater`, `Hausmeister`, `Nachbar`, `Kollegin`, `Pfleger` every word with a capital is a name, as
    /// 1.1.11 reads them, but a day (CAU-304).
    static let nounRoles = CAU264Words.roles.filter { !Ordinary.isTitle($0) }

    /// What every rule hides of nouns right after a role, typed and not: `Role Noun`.
    func hiddenAfterRole(_ nouns: [String]) -> (share: Double, hidden: [String]) {
        var hidden: [String] = [], all = 0
        for role in Self.nounRoles {
            for noun in nouns {
                for typed in [true, false] {
                    all += 1
                    if !shows(noun, in: "\(role) \(noun)", typed: typed) { hidden.append("\(typed ? "typed " : "")\(role) \(noun)") }
                }
            }
        }
        return (Double(hidden.count) / Double(all), hidden)
    }

    /// The nouns the surname list holds too (`Krone`, `Frist`, `Kurs`) stay hidden after a role: the surname list
    /// wins, as in 1.1.11. Printed.
    @Test("CAU-301 · The list-building nouns go as written after every role that is no title, but those on the surname list")
    func listBuildingAfterRole() {
        let onList = CAU264Words.afterRoleListBuilding.filter { NameKnowledge.shared.isName($0) != false }
        print("CAU-301 list-building nouns on a name list, hidden after a role as in 1.1.11: \(onList)")
        let (share, hidden) = hiddenAfterRole(CAU264Words.afterRoleListBuilding.filter { !onList.contains($0) })
        print("CAU-301 list-building nouns after a role: hidden \(hidden.count) (\(String(format: "%.1f", share * 100)) %): \(hidden.prefix(60))")
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(40))")
    }

    /// The honest measure: nouns of the same kinds, on no list the fix changed. Printed, and bound.
    @Test("CAU-301 · Held-out nouns after a role: what is still hidden, measured and bound")
    func heldOutAfterRole() {
        #expect(CAU264Words.afterRoleHeldOut.count >= 180)
        for noun in CAU264Words.afterRoleHeldOut {
            #expect(!EverydayNouns.contains(noun) && !CAU264Words.afterRoleListBuilding.contains(noun), "\(noun) is no longer held out")
        }
        let (share, hidden) = hiddenAfterRole(CAU264Words.afterRoleHeldOut)
        let onList = Set(CAU264Words.afterRoleHeldOut.filter { NameKnowledge.shared.isName($0) != false })
        let byList = hidden.filter { onList.contains(String($0.split(separator: " ").last!)) }.count
        print("CAU-301 held-out nouns after a role: hidden \(hidden.count) of \(CAU264Words.afterRoleHeldOut.count * Self.nounRoles.count * 2) (\(String(format: "%.1f", share * 100)) %); \(byList) of them on a name list (\(onList.count) nouns); \(hidden.prefix(80))")
        #expect(share <= Self.heldOutBound)
    }

    /// Set from the first run of the fix on the Mac and the simulator (the commit gives both numbers). Raised to 0.72 by the
    /// review of CAU-318 (29 Nov 2026): after a care word (`Physio`, `Ergo`) a noun's end alone no longer lets a word out,
    /// for surnames end so too (`Ergo Hartung`); a held-out noun with such an end that no shipped list holds is hidden there
    /// now (71.0 % on the Mac). The safe side, by the review's choice. Raised to 0.82 by CAU-333 (29 Nov 2026): after a plain
    /// role too a noun's end alone lets no word out, for made-up surnames end so too (`Arzt Hartschaft` went out); a held-out
    /// noun with such an end that no shipped list holds is hidden there now (81.1 % on the Mac, from 71.0 %).
    static let heldOutBound = 0.82

    @Test("Guard: a made-up surname after every role is hidden")
    func surnamesAfterRole() {
        var shown: [String] = []
        for role in CAU264Words.roles {
            for name in CAU264Words.madeUpSurnames {
                for typed in [true, false] where shows(name, in: "\(role) \(name)", typed: typed) { shown.append("\(role) \(name)") }
            }
        }
        #expect(shown.isEmpty, "\(shown)")
    }

    /// The other side of the measure: surnames made as German surnames are made, on no shipped list. What a role
    /// lets out of them is a name that leaves.
    @Test("Measure: made-up compound surnames after a role, what goes out")
    func compoundSurnamesAfterRole() {
        let names = CAU264Words.madeUpCompoundSurnames()
        var shown: [String] = [], all = 0
        for role in ["Arzt", "Physio", "Ergo", "Nachbar", "Steuerberater"] {
            for name in names {
                all += 1
                if shows(name, in: "\(role) \(name)", typed: false) { shown.append("\(role) \(name)") }
            }
        }
        print("CAU-301 made-up compound surnames after a role: \(names.count) names, shown \(shown.count) of \(all): \(shown.prefix(60))")
        #expect(Double(shown.count) / Double(all) <= Self.compoundSurnameBound)
    }

    static let compoundSurnameBound = 0.0

    @Test("The everyday nouns hold no first name or surname of the shipped lists (the extended list too)")
    func everydayNounsHoldNoName() {
        for word in EverydayNouns.words {
            #expect(NameKnowledge.shared.isFirstName(word) == false && NameKnowledge.shared.isSurname(word) == false, "\(word)")
        }
        for noun in TitleRolePOBoxTownRulesTests.heldOutNouns { #expect(!EverydayNouns.contains(noun), "\(noun): held out for CAU-278") }
    }

    @Test("CAU-301 · Care words in capitals go as written: REHA, PFLEGE")
    func careWordsInCapitals() {
        var hidden: [String] = [], differ: [String] = []
        for typed in [true, false] {
            for word in CAU264Words.careInCapitals where word != "ERGO" {
                let written = word.prefix(1) + word.dropFirst().lowercased()
                for frame in ["%@", "Antrag %@ bis Freitag", "Termin %@ Mo 9 Uhr", "Die %@ hat angerufen.", "bei %@", "von %@", "%@ Antrag"] {
                    let text = String(format: frame, word)
                    // Where the word itself is a business's kind (`Kita Antrag`, N6), it is read as written with a capital.
                    if frame != "%@ Antrag" || !Ordinary.isKindWord(word), !shows(word, in: text, typed: typed) {
                        hidden.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed))")
                    }
                    let usual = run(String(format: frame, String(written)), typed: typed).sent.replacingOccurrences(of: String(written), with: word)
                    if run(text, typed: typed).sent != usual { differ.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent), \(written): \(usual)") }
                }
            }
        }
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(40))")
        #expect(differ.isEmpty, "\(differ.count): \(differ.prefix(40))")
    }

    @Test("Guard: ERGO, the insurer, is hidden before Versicherung and AG, as in 1.1.11; after a title a care word is a name")
    func ergoTheInsurer() {
        for typed in [true, false] {
            for (text, sent) in [("ERGO Versicherung", "[Company A]"), ("ERGO AG", "[Company A]"), ("Brief von der ERGO Versicherung", "Brief von der [Company A]"),
                                 ("Herr REHA hat angerufen.", "Herr [Person A] hat angerufen."), ("Herr Reha hat angerufen.", "Herr [Person A] hat angerufen.")] {
                #expect(run(text, typed: typed).sent == sent, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    /// The owner's choice for the care words (CAU-286): `Reha` goes as written, so a person whose first name is
    /// Reha, written before a bare surname, keeps `Reha` visible while the surname is hidden: `Reha [Person A]`
    /// for `Reha Sternwald`. With a title, or with the surname alone, the person is hidden as before. Left as it is
    /// (CAU-301, the lead, 28 Nov 2026).
    @Test("Kept: a person named Reha before a bare surname keeps Reha visible, the surname hidden")
    func rehaBeforeASurname() {
        for typed in [true, false] {
            let sent = run("Reha Sternwald hat angerufen.", typed: typed).sent
            #expect(!sent.contains("Sternwald"), "typed \(typed): \(sent)")
            #expect(run("Frau Reha Sternwald hat angerufen.", typed: typed).sent == "Frau [Person A] hat angerufen.")
        }
    }

    // MARK: 3 · CAU-304

    @Test("CAU-304 · The owner's cases: Rechtsanwalt Heute, Notar Mo, Steuerberater Do 10 Uhr go as written")
    func dayAfterTitleRole() {
        for typed in [true, false] {
            for text in ["Rechtsanwalt Heute", "Notar Mo", "Steuerberater Do 10 Uhr", "Termin Notar Mo 9 Uhr", "Rechtsanwältin Freitag",
                         "Hausmeister Sa", "Nachbarin Heute", "Notar Weihnachten"] {
                let result = run(text, typed: typed)
                #expect(result.sent == text && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result)")
            }
        }
    }

    @Test("CAU-304 · A day after every role goes as written")
    func dayAfterEveryRole() {
        var hidden: [String] = []
        let roles = Ordinary.roles.union(Ordinary.careRoles).sorted().map { $0.prefix(1).uppercased() + $0.dropFirst() }
        for typed in [true, false] {
            for role in roles {
                for day in CAU264Words.days {
                    for frame in ["%@ %@", "Termin %@ %@ 9 Uhr", "%@ %@, dann Einkauf."] {
                        let text = String(format: frame, role, day)
                        if !shows(day, in: text, typed: typed) { hidden.append("typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)") }
                    }
                }
            }
        }
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(40))")
    }

    @Test("Guard: the name after a role is hidden, the day stays; after Herr or Dr. a day is a name")
    func nameBeforeDay() {
        for typed in [true, false] {
            for (text, sent) in [("Notar Sternwald Mo", "Notar [Person A] Mo"), ("Rechtsanwalt Quellbach Heute", "Rechtsanwalt [Person A] Heute"),
                                 ("Steuerberater Frau Sternwald Do 10 Uhr", "Steuerberater Frau [Person A] Do 10 Uhr"),
                                 ("Herr Mo hat angerufen.", "Herr [Person A] hat angerufen."), ("Notar Dr. Mo", "Notar Dr. [Person A]")] {
                #expect(run(text, typed: typed).sent == sent, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    // MARK: Every device, and 1.1.11

    @Test("The same text on every device: the new rules read the shipped lists only")
    func sameTextEverywhere() {
        for typed in [true, false] {
            for (text, sent) in [("Physio Zuzahlung", "Physio Zuzahlung"), ("Arzt Sternwald", "Arzt [Person A]"), ("Notar Mo", "Notar Mo"),
                                 ("Notar Sternwald Mo", "Notar [Person A] Mo"), ("REHA Antrag", "REHA Antrag"), ("ERGO AG", "[Company A]"),
                                 ("Call Mum about Christmas", "Call Mum about Christmas"), ("Der Jahresabluss ist fertig.", "Der Jahresabluss ist fertig.")] {
                let result = run(text, typed: typed)
                #expect(result.sent == sent && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result)")
            }
        }
    }

    typealias Probe = CAU299Record1110Tests.Probe

    /// The words 1.1.11 hid that go as written now, by the fixes' own rules: a day or a holiday right after a role,
    /// or after the name after one (as CAU-299 for kind words); an everyday noun right after a role; a care word in
    /// capitals but `ERGO`; a holiday alone; and in the last look, a word written small that the other language's
    /// dictionary knows with its capital, a noun on the surname list after an article, and a misspelt word.
    static func meantToShow(_ word: String, in probe: Probe) -> Bool { meantToShow(word, text: probe.text, second: probe.second) }

    /// Ordinary words written small that the last look may let out now: the probes' own (`CAU264Words.writtenSmall`) and
    /// the must-stay words of the corpora, written small.
    static let ordinaryWrittenSmall: Set<String> = {
        var words = Set(CAU264Words.writtenSmall)
        for file in ["disguise-corpus.jsonl", "disguise-unseen.jsonl"] {
            guard let text = try? String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(file), encoding: .utf8) else { continue }
            for line in text.split(separator: "\n") {
                guard let item = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                      let stay = item["stay"] as? [String] else { continue }
                for phrase in stay { for part in phrase.split(separator: " ") where part == part.lowercased() { words.insert(String(part)) } }
            }
        }
        // Never a word a name list holds (`bauer`, `fischer`), but the chosen plain nouns.
        return words.filter { NameKnowledge.shared.isName($0) == false || Ordinary.isSurnameNoun($0) }
    }()

    /// The same, for the records of 1.1.7 to 1.1.10 (`second`: what their last look took, where they kept it).
    static func meantToShow(_ word: String, text: String, second: [String] = []) -> Bool {
        let tokens = text.matches(of: /[\p{L}\p{M}]+/).map { String($0.output) }
        let finder = RuleFinder()
        for (i, token) in tokens.enumerated() where token == word {
            // Right after a role or a care word: a day, a holiday, an everyday word on no name list (`Physio Zuzahlung`,
            // `Hort Antrag`, `Arzt Schlüssel`).
            if i > 0, Ordinary.isRole(tokens[i - 1]) || Ordinary.isCare(tokens[i - 1]),
               Ordinary.isDay(word) || Ordinary.isHoliday(word) || finder.everydayAfterRole(word) { return true }
            if Ordinary.isDay(word), (max(0, i - 4)..<i).contains(where: { Ordinary.isRole(tokens[$0]) }) { return true }
        }
        if Ordinary.isHoliday(word) || EverydayNouns.contains(word) { return true }
        // A part of an everyday noun written with a hyphen (`Arzt Kfz-steuer`, `Physio Langzeit-ekg`).
        if text.split(whereSeparator: \.isWhitespace).contains(where: { piece in
            let joined = piece.trimmingCharacters(in: .punctuationCharacters)
            return joined.contains("-") && joined.split(separator: "-").contains { $0 == word } && EverydayNouns.contains(joined)
        }) { return true }
        if Ordinary.isShouted(word), Ordinary.isCare(word) { return true }
        // The last look's words, as 1.1.11 had them in `second`: by lists the rules do not make (the review), the ordinary
        // words written small of the probes and the corpora, the chosen plain nouns, the misspelt words tested by name.
        if second.contains(word) {
            if Self.ordinaryWrittenSmall.contains(word) || Ordinary.isSurnameNoun(word) && word == word.lowercased() { return true }
            if CAU264Words.capitalTypos.contains(word) { return true }
        }
        return false
    }

    /// A word 1.1.11 hid only inside one stand-in with a meant word: `Steuerberater [Person A] 10 Uhr` for `Steuerberater
    /// Do 10 Uhr`, `[Place A] Antrag` for `REHA Antrag`, `[Person A] vom Sanitätshaus` for `Neuer PHYSIO vom Sanitätshaus`.
    /// Alone such a word is no one: a role, a care word, a kind word, a small word, a day, one of the shipped list's
    /// 30,000 commonest words.
    static func shownWithMeant(_ word: String, then probe: Probe) -> Bool {
        shownWithMeant(word, text: probe.text, sent: probe.sent, second: probe.second)
    }

    static func shownWithMeant(_ word: String, text: String, sent: String, second: [String] = []) -> Bool {
        let common = NameKnowledge.shared.isCommonest(word) == true
        guard Ordinary.isRole(word) || Ordinary.isCare(word) || Ordinary.isKindWord(word) || Ordinary.isSmall(word) || Ordinary.isDay(word)
            || common else { return false }
        return CareWordsFirstNameRulesTests.spans(of: sent, in: text).contains { span in
            let inside = words(span)
            // A common word a name list holds too (`Neuer`) only beside a care word in capitals, as 1.1.10 allowed beside one
            // written as usual (`Neuer Rollator`, CAU-286).
            let byCare = inside.contains { $0 != word && Ordinary.isShouted($0) && Ordinary.isCare($0) }
            if common, NameKnowledge.shared.isName(word) != false, !byCare, !Ordinary.isRole(word), !Ordinary.isDay(word) { return false }
            return inside.contains(word) && inside.contains { $0 != word && meantToShow($0, text: text, second: second) }
        }
    }

    /// Against 1.1.11's own output on the same kind of device: recorded from a clean 14e73b7 on the Mac and on the
    /// Causabee Tests iPhone simulator (`CAU264Record1111Tests`). Kept: each probe where 1.1.11 hid a word or its last
    /// look took one.
    @Test("Nothing 1.1.11 hid goes out now but the meant words")
    func nothingLessHiddenThan1111() throws {
        let record = DetectionMeasureTests.isSimulator ? "cau-264-301-304-1.1.11-simulator.jsonl" : "cau-264-301-304-1.1.11.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        let probes = try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
        #expect(probes.count > 30000)
        var lost: [String] = [], shown: [String] = []
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            let then = all.subtracting(Self.words(probe.sent)).union(probe.second)
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            // CAU-318: an everyday word after a title role or a care word (`Notar Termin`, `Kita Antrag`).
            let kept = then.filter { !Self.meantToShow($0, in: probe) && !Self.shownWithMeant($0, then: probe) && !RoleNounsSameKindRulesTests.meantToShow($0, text: probe.text, hiddenNow: hiddenNow) }
            if !kept.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.11 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            if then.contains(where: { !hiddenNow.contains($0) }) { shown.append(probe.text) }
        }
        print("CAU-264 \(record): \(probes.count) probes; a word 1.1.11 hid goes as written in \(shown.count)")
        for line in lost.prefix(80) { print("CAU-264 LOST \(line)") }
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }
}
