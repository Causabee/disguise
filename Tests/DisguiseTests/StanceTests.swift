import Foundation
import Testing
@testable import Disguise

/// F042 · Hide private people, not the world (disguise 1.2.0). With the stance on, what the rules are sure is an
/// organisation, a place or a firm's own number goes as written; every person, every other number and every private
/// address is hidden as before; and an explicit "on" of the owner keeps anything hidden. With the stance off, the
/// package hides exactly as 1.1.18 did (`F024GoldenTests` and every older record hold). Every name, firm and number
/// here is made up.
@Suite("F042 · The stance")
struct StanceTests {
    /// What the rules find in `text`, learned into a fresh list, and the text as it would be sent.
    static func sent(_ text: String, stance: Bool = true, switches: [String: Pseudonymizer.Mapping.Switch]? = nil) -> (out: String, list: Pseudonymizer) {
        Stance.$override.withValue(stance) {
            let found = Detection.finder().entities(in: text, field: .body)
            var list = Pseudonymizer(mode: .placeholder)
            Detection.learn(found, into: &list)
            if let switches { list.kept = Stance.kept(switches); list.off = Set(switches.filter { $0.value.state == .off }.keys) }
            return (list.disguiser.apply(text).text, list)
        }
    }

    static func found(_ text: String, stance: Bool = true) -> [Entity] {
        Stance.$override.withValue(stance) { Detection.finder().entities(in: text, field: .body) }
    }

    // MARK: Organisations (AC-11)

    @Test("F042 AC-11 · an insurer, a firm with its legal form and a practice go as written, placed by the rules")
    func organisationsAsWritten() {
        let text = "Die Weserland BKK hat geschrieben. Die Rechnung kam von Sanitätshaus Quellbrink GmbH und der Kanzlei Torvalden."
        let (out, list) = Self.sent(text)
        #expect(out.contains("Weserland BKK"))
        #expect(out.contains("Sanitätshaus Quellbrink GmbH"))
        #expect(out.contains("Kanzlei Torvalden"))
        #expect(list.entries.contains { $0.original == "Weserland BKK" && $0.placed == .organisation })
    }

    @Test("F042 AC-11 · an insurer and a public body go as written with the stance on, and stay hidden with it off")
    func insurersAndOffices() {
        let text = "Die Techniker Krankenkasse zahlt. Das Finanzamt Quellbrück schreibt. Die Agentur für Arbeit ruft an. Barmer und Wesertal Versicherung auch."
        let (on, _) = Self.sent(text)
        #expect(on.contains("Techniker Krankenkasse"), "\(on)")
        #expect(on.contains("Finanzamt Quellbrück"), "\(on)")
        #expect(on.contains("Agentur für Arbeit"), "\(on)")
        #expect(on.contains("Wesertal Versicherung"), "\(on)")
        let (off, _) = Self.sent(text, stance: false)
        #expect(!off.contains("Techniker Krankenkasse"), "\(off)")
        #expect(!off.contains("Wesertal"), "\(off)")
        for name in ["hkk", "AOK", "TK", "Barmer", "Knappschaft", "Debeka", "Techniker Krankenkasse", "Landratsamt Quellbrück",
                     "Universitätsklinikum Wesertal"] {
            #expect(Placing.of(name, kind: .organization) == .organisation, "\(name)")
        }
        // A lone hkk the list holds (a party): as written with the stance on, hidden with it off.
        var mapping = Pseudonymizer.Mapping()
        mapping.placeholder = [.init(kind: .organization, original: "hkk", standIn: "[Company A]")]
        let line = "finde hkk telefonnummer im netz"
        #expect(Stance.$override.withValue(true) { Pseudonymizer(mapping).disguiser.apply(line).text } == line)
        #expect(Stance.$override.withValue(false) { Pseudonymizer(mapping).disguiser.apply(line).text } != line)
    }

    @Test("F042 AC-11 · before the owner has confirmed the sort, the same text hides every firm as 1.1.18 did")
    func organisationsHiddenWithTheStanceOff() {
        let text = "Die Weserland BKK hat geschrieben. Die Rechnung kam von Sanitätshaus Quellbrink GmbH und der Kanzlei Torvalden."
        let (out, list) = Self.sent(text, stance: false)
        #expect(!out.contains("Weserland"))
        #expect(!out.contains("Quellbrink"))
        #expect(!out.contains("Torvalden"))
        #expect(list.entries.allSatisfy { $0.placed == nil })
    }

    @Test("F042 AC-11 · decision 2: a firm named after a person goes as written; the person beside it stays hidden")
    func firmNamedAfterAPerson() {
        let (alone, _) = Self.sent("Die Tischlerei Quellbach kommt am Montag. Physio Sternwald hat abgesagt.")
        #expect(alone.contains("Tischlerei Quellbach kommt"))
        #expect(alone.contains("Physio Sternwald hat"))
        // A person with the firm's surname in the same text: the person is hidden, and the surname with it inside the
        // firm's name — the send hides more, never less (the spec's "Herr Brunner" case).
        let (out, _) = Self.sent("Die Tischlerei Quellbach kommt am Montag. Herr Quellbach hat angerufen.")
        #expect(out.contains("Herr [Person"), "the person with the firm's surname is still a person: \(out)")
        #expect(!out.contains("Quellbach"))
    }

    @Test("F042 AC-11 · a title or a first name after a trade word keeps the person's path; an everyday noun makes no firm")
    func tradeWordGuards() {
        let (titled, _) = Self.sent("Physio Dr. Sternwald hat angerufen.")
        #expect(!titled.contains("Sternwald"))
        let (first, _) = Self.sent("Physio Mina Sternwald hat angerufen.")
        #expect(!first.contains("Sternwald"))
        #expect(Self.found("Physio Termin am Donnerstag").allSatisfy { $0.kind != .organization })
        #expect(Self.found("Kita Antrag abgeben").allSatisfy { $0.kind != .organization })
    }

    @Test("F042 AC-11 · a firm with & Sohn goes as written")
    func andSon() {
        let (out, _) = Self.sent("Das Angebot von Wenzhold & Sohn Dachdeckerei liegt bei.")
        #expect(out.contains("Wenzhold & Sohn"), "\(out)")
    }

    @Test("F042 AC-11 · an organisation the tagger alone read is not placed: it stays hidden and is asked")
    func taggerAloneIsNotPlaced() {
        let finder = RuleFinder(runsTagger: false)
        let read = Stance.$override.withValue(true) { () -> [Gate.Admitted] in
            var reading = RuleFinder.Reading(text: "Termin bei Quorvex morgen", finder: finder)
            if let range = reading.text.range(of: "Quorvex") { reading.tagged = [.init(kind: .organization, range: range)] }
            return finder.found(in: reading, field: .body)
        }
        let org = read.first { $0.entity.text == "Quorvex" }
        #expect(org == nil || org?.entity.placed == nil)
    }

    @Test("F042 AC-11 · a practice with a doctor's title in its name is not placed; the person in it stays hidden")
    func practiceWithATitle() {
        let (out, _) = Self.sent("Praxis Dr. Feldhausen, Tel. 0521 555 0100")
        #expect(!out.contains("Feldhausen"))
        #expect(!out.contains("0521 555 0100"))
    }

    // MARK: First sight in a send (the spec's test)

    @Test("F042 AC-8 AC-11 · first sight of an insurer goes as written in that very send; first sight of a private person is hidden")
    func firstSight() {
        Stance.$override.withValue(true) {
            var list = Pseudonymizer(mode: .placeholder)
            let line = "Ruf bitte die Weserland BKK wegen Frau Wiesentaler an."
            Detection.learn(Detection.finder().entities(in: line, field: .body), into: &list)
            let out = list.disguiser.apply(line).text
            #expect(out.contains("Weserland BKK"))
            #expect(!out.contains("Wiesentaler"))
            #expect(list.entries.contains { $0.original == "Weserland BKK" && $0.placed == .organisation })
        }
    }

    @Test("F042 AC-10 AC-18 · the owner's explicit on keeps a placed firm hidden, whatever the rules placed")
    func keptPrivateStaysHidden() {
        let switches = [Pseudonymizer.Mapping.hashed("Weserland BKK"): Pseudonymizer.Mapping.Switch(.on, at: Date(), ways: true)]
        let (out, _) = Self.sent("Die Weserland BKK hat geschrieben.", switches: switches)
        #expect(!out.contains("Weserland"))
    }

    // MARK: Places (decision 3)

    @Test("F042 AC-11 · a town goes as written; a first name of the list is never a place that goes as written")
    func places() {
        let (town, _) = Self.sent("Wir fahren morgen nach Quellenstadt und dann nach Bielefeld.")
        #expect(town.contains("Bielefeld"))
        let (mina, list) = Self.sent("Liebe Grüße aus Mina")
        #expect(!mina.contains("Mina"), "a first name after aus stays hidden: \(mina)")
        #expect(list.entries.filter { $0.original == "Mina" }.allSatisfy { $0.placed == nil || $0.placed == .unsure })
    }

    @Test("F042 AC-7 AC-20 · a place word with a number after it is an address: hidden, in that send and in the next")
    func placeWithANumber() {
        for text in ["Wir feiern bei uns, Lindenhof 3, ab 15 Uhr.", "in der Hermannstr. 28, 2. Stock, Quellwalde 42275, haben wir"] {
            let (out, list) = Self.sent(text)
            // The town before a postcode is hidden with it; a postcode no rule finds goes as it did with the stance off.
            #expect(!out.contains("Lindenhof 3") && !out.contains("Quellwalde"), "\(out)")
            // Read again from the list, the next send hides it too: the rules were not sure, and it is never placed by its name alone.
            var mapping = Pseudonymizer.Mapping()
            mapping.placeholder = list.entries
            let again = Stance.$override.withValue(true) { Pseudonymizer(mapping).disguiser.apply(text).text }
            #expect(again == out, "\(again)")
        }
    }

    @Test("F042 AC-11 · a first name with a possessive is no place: „Ethan's trip“ keeps Ethan hidden")
    func possessiveFirstName() {
        #expect(!Placing.isPlaceWord("Ethan's", opinion: SecondOpinion()))
    }

    @Test("F042 AC-11 · FirstNameNeverPlace: not in learn, not in learnAdmitted, not in Placing.of")
    func firstNameNeverPlace() {
        #expect(Placing.of("Mina", kind: .place) == nil)
        #expect(Placing.of("Bielefeld", kind: .place) == .place)
        Stance.$override.withValue(true) {
            var list = Pseudonymizer(mode: .placeholder)
            list.learn(.place, "Mina")
            list.learnAdmitted([Entity(kind: .place, text: "Mina", field: .body, start: 0, length: 4, source: .onDevice, placed: nil)])
            #expect([nil, .unsure].contains(list.entries.first { $0.original == "Mina" }?.placed))
            #expect(list.disguiser.apply("Gruß aus Mina").text != "Gruß aus Mina")
        }
    }

    @Test("F042 AC-7 · a private address keeps its street, house number and postcode hidden; its town goes as written")
    func privateAddress() {
        let (out, _) = Self.sent("Bitte an Roonhagenstraße 27, 50674 Köln schicken.")
        #expect(!out.contains("Roonhagenstraße"))
        #expect(!out.contains("50674"))
        #expect(out.contains("Köln"), "\(out)")
        let (off, _) = Self.sent("Bitte an Roonhagenstraße 27, 50674 Köln schicken.", stance: false)
        #expect(!off.contains("Köln"))
    }

    // MARK: Numbers (decision 4, AC-7)

    @Test("F042 AC-7 · a firm's hotline and its switchboard go as written; a mobile number, an IBAN and a person's line stay hidden")
    func numbers() {
        let (hotline, _) = Self.sent("Die Hotline der Weserland BKK: 0800 5550 123")
        #expect(hotline.contains("0800 5550 123"))
        let (board, _) = Self.sent("Sanitätshaus Quellbrink GmbH, Tel. 0521 555 0123")
        #expect(board.contains("0521 555 0123"), "\(board)")
        let (mobile, _) = Self.sent("Sanitätshaus Quellbrink GmbH, mobil 0176 5550 1234")
        #expect(!mobile.contains("0176 5550 1234"))
        let (person, _) = Self.sent("Frau Wiesentaler, Tel. 0521 555 0177")
        #expect(!person.contains("0521 555 0177"))
        let (iban, _) = Self.sent("IBAN DE00 1234 5678 9012 3456 78 der Weserland BKK")
        #expect(!iban.contains("DE00 1234"))
        let (reference, _) = Self.sent("Aktenzeichen 12 C 345/26 beim Amtsgericht")
        #expect(!reference.contains("345/26"))
    }

    @Test("F042 AC-7 · a register number is found by no rule: it goes as written, with the stance on or off")
    func registerNumber() {
        #expect(Self.sent("Quellbrink GmbH, Amtsgericht Bielefeld HRB 44120").out.contains("HRB 44120"))
        #expect(Self.sent("Quellbrink GmbH, Amtsgericht Bielefeld HRB 44120", stance: false).out.contains("HRB 44120"))
    }

    @Test("F042 AC-7 · mobile numbers by form")
    func mobileForms() {
        for number in ["0176 5550 1234", "+49 151 5550 1234", "+49 (0)160 5550", "07700 900123", "+44 7700 900123"] {
            #expect(Numbers.isMobile(number), "\(number)")
        }
        for number in ["0521 555 0123", "+49 30 5550 123", "0800 5550 123"] { #expect(!Numbers.isMobile(number), "\(number)") }
        #expect(Numbers.isService("0800 5550 123") && Numbers.isService("01805 555 012") && !Numbers.isService("0521 555 0123"))
    }

    // MARK: Placing, titles, the list's file

    @Test("F042 AC-16 · Placing.of reads a name alone: an insurer's short name, a firm, a person")
    func placingOf() {
        #expect(Placing.of("hkk", kind: .organization) == .organisation)
        #expect(Placing.of("Sanitätshaus Quellbrink GmbH", kind: .organization) == .organisation)
        #expect(Placing.of("Tischlerei Quellbach", kind: .person) == .organisation)
        #expect(Placing.of("Wiesentaler", kind: .person) == nil)
        #expect(Placing.of("Quorvex", kind: .organization) == nil)
        #expect(Placing.of("0800 5550 123", kind: .phone) == .serviceNumber)
        #expect(Placing.of("0176 5550 1234", kind: .phone) == nil)
        #expect(Placing.of("Roonhagenstraße 27", kind: .street) == nil)
    }

    @Test("F042 AC-1 · decision 1: a professional title suggests public; Herr and Frau do not")
    func professionalTitles() {
        for name in ["Dr. Feldhausen", "Rechtsanwältin Kernbach", "Notar Brandquell", "Prof. Dr. Quellmann"] {
            #expect(Placing.professionalTitle(in: name), "\(name)")
        }
        for name in ["Herr Feldhausen", "Frau Kernbach", "Monsieur Brandquell", "Wiesentaler"] {
            #expect(!Placing.professionalTitle(in: name), "\(name)")
        }
    }

    @Test("F042 AC-15 · the list's file: level 2, `placed` is optional and an older list reads as before")
    func listFile() throws {
        #expect(Pseudonymizer.Mapping.level == 2)
        var mapping = Pseudonymizer.Mapping()
        mapping.placeholder = [.init(kind: .organization, original: "Weserland BKK", standIn: "[Company A]", placed: .organisation)]
        let data = try JSONEncoder().encode(mapping)
        #expect(String(decoding: data, as: UTF8.self).contains(#""placed":"organisation""#))
        let back = try JSONDecoder().decode(Pseudonymizer.Mapping.self, from: data)
        #expect(back.placeholder.first?.placed == .organisation)
        let old = #"{"version":7,"placeholder":[{"kind":"organization","original":"Weserland BKK","stand_in":"[Company A]"}],"standin":[]}"#
        let older = try JSONDecoder().decode(Pseudonymizer.Mapping.self, from: Data(old.utf8))
        #expect(older.placeholder.first?.placed == nil)
    }

    @Test("F042 AC-15 AC-16 · an entry of a list from before is placed when the list is read with the stance on, never with it off")
    func oldListPlacedOnRead() {
        var mapping = Pseudonymizer.Mapping()
        mapping.placeholder = [.init(kind: .organization, original: "Weserland BKK", standIn: "[Company A]"),
                               .init(kind: .person, original: "Frau Wiesentaler", standIn: "[Person A]")]
        let text = "Die Weserland BKK schreibt an Frau Wiesentaler."
        let on = Stance.$override.withValue(true) { Pseudonymizer(mapping).disguiser.apply(text).text }
        let off = Stance.$override.withValue(false) { Pseudonymizer(mapping).disguiser.apply(text).text }
        #expect(on == "Die Weserland BKK schreibt an [Person A].")
        #expect(off == "Die [Company A] schreibt an [Person A].")
    }

    @Test("F042 AC-12 · the second pass leaves a name the owner marked public that the list does not hold")
    func secondPassLeavesPublic() {
        PublicNamesLock.run {
            let before = LookAlikeNames.find(in: "Bitte Quorvexa anrufen", words: SystemWords.shared)
            PublicNames.set(["Quorvexa"])
            defer { PublicNames.set([]) }
            let after = LookAlikeNames.find(in: "Bitte Quorvexa anrufen", words: SystemWords.shared)
            #expect(!after.contains("Quorvexa"))
            _ = before
        }
    }

    @Test("F042 AC-17 · with the stance off the new rules are dormant: the same finds as 1.1.18")
    func dormant() {
        let text = "Tischlerei Quellbach, Physio Sternwald und Wenzhold & Sohn. Hotline 0800 5550 123. 50674 Köln."
        let off = Self.found(text, stance: false)
        #expect(off.allSatisfy { $0.placed == nil })
        #expect(!off.contains { $0.text == "Tischlerei Quellbach" && $0.kind == .organization })
    }
}

/// `PublicNames` is one list for the process: the tests that set it take turns.
enum PublicNamesLock {
    private static let lock = NSLock()
    static func run(_ body: () -> Void) { lock.lock(); defer { lock.unlock() }; body() }
}
