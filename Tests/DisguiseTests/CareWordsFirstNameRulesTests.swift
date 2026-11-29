import Foundation
import Testing
@testable import Disguise

/// Fix CAU-279 and CAU-286, 28 Nov 2026, on every source — what comes in (mail, screenshots, photos,
/// files and scans), notes, the chat, and tasks and dates added by hand. Every name is made up.
///
/// CAU-286: "Physio", "Ergo", "Reha" and "Rollator" went out as name stand-ins, and a contact from
/// "Physio 0176 …" came back named "Physio", with no role. The causes, one by one: no list holds
/// "Physio", "Osteo", "Rollator" or "Kiga", so the device's dictionary called them unknown, and N4 and
/// the last look before a send (`LookAlikeNames`) took them for names; Apple's tagger read "Reha" and
/// "Hort" as places, "Rolli" and "Rollstuhl" as people; and "Ergo", "Reha", "Hort" and "Kita" are on the
/// shipped first-name and surname lists, so "Hort Quellbach" was read as one person. Now these care
/// and health words, and the aids, are ordinary: never a name or a place alone, on any device. After a
/// title they are still a name (`Herr Reha`). The owner's CAU-258 "a"; principle 11: a word is hidden
/// only when it clearly is a name or a place.
///
/// CAU-279: with no names learned yet, a lone first name after "von" (`infos von Tamsin zur
/// Ergotherapeutin`) went out unless the tagger read it. Now, right after von, mit, für, an, bei or zu, a
/// word with a capital the shipped first-name list holds is a person, when it is no everyday word. And
/// "Ergo" before a title or a name is a role (`Ergo Frau [Person A]`); "ERGO" in capitals, the
/// insurer's name, is read as before (`ERGO Versicherung` stays a company).
@Suite("Fix CAU-279 and CAU-286 · Care words go as written; a first name after von, mit, für", .serialized)
@MainActor
struct CareWordsFirstNameRulesTests {
    func run(_ text: String, typed: Bool) -> (found: [String], sent: String, second: [String], list: Pseudonymizer) {
        Detection.$override.withValue(.new) {
            var finder = RuleFinder()
            finder.typed = typed
            let entities = finder.entities(in: text, field: .body)
            var list = Pseudonymizer(Pseudonymizer.Mapping())
            Detection.learn(entities, into: &list)
            let sent = list.disguiser.apply(text).text
            return (entities.map(\.text), sent, LookAlikeNames.find(in: sent, words: SystemWords.shared, known: list), list)
        }
    }

    static func words(_ text: String) -> Set<String> { Set(text.matches(of: /[\p{L}]+/).map { String($0.output) }) }

    /// The care and health words the issue names, and the aids: what goes as written now.
    static let careWords = [
        "Physio", "Physios", "Ergo", "Logo", "Osteo", "Reha", "Pflege", "Kita", "Kitas", "Hort", "Kiga", "Krippe", "OGS",
        "Tagespflege", "Nachtpflege", "Kurzzeitpflege", "Verhinderungspflege", "Hospiz", "Kur", "Massage", "Lymphdrainage",
        "Krankengymnastik", "Podologie", "Fußpflege", "Ergotherapie", "Physiotherapie", "Logopädie", "Psychotherapie",
        "Dialyse", "Chemo", "Frühförderung", "Schulbegleitung", "Hausnotruf", "Rehasport", "Sozialstation",
        "Rollator", "Rollatoren", "Rollstuhl", "Rollstühle", "Rolli", "Rollis", "Hörgerät", "Hörgeräte", "Gehstock",
        "Gehhilfe", "Gehhilfen", "Krücke", "Krücken", "Gehstützen", "Unterarmgehstützen", "Pflegebett", "Treppenlift",
        "Badelift", "Badewannenlift", "Duschstuhl", "Duschhocker", "Toilettenstuhl", "Toilettensitzerhöhung",
        "Inkontinenzmaterial", "Windeln", "Einlagen", "Brille", "Prothese", "Orthese", "Bandage", "Kompressionsstrümpfe",
        "Inhalator", "Sauerstoffgerät", "Notrufknopf", "Blutzuckermessgerät", "Blutdruckmessgerät", "Pflegehilfsmittel",
        "Hilfsmittel",
    ]

    /// The frames with no title before the care word: it goes as written in each.
    static let plainFrames = [
        "%@", "%@ kommt morgen.", "Morgen %@, dann Einkauf.", "Termin %@", "Termin %@ Mo 9 Uhr", "%@ 0176 12345678",
        "%@: 0176 12345678", "Die %@ war da.", "Er geht zur %@.", "Infos von %@", "Termin mit %@", "Das ist für %@.",
        "Brief an %@", "Wir sind bei %@.", "Sie geht zu %@.", "Sie ist in %@.", "Er kommt aus %@.", "Wir fahren nach %@.",
        "Neuer %@ vom Sanitätshaus", "Ilka Sternwald, %@", "%@ und Ilka", "Bitte %@ anrufen.", "%@ abgesagt, neuer Termin am 3. März.",
        "Mit %@ geht es besser.",
    ]

    @Test("CAU-286 · A care word or an aid with no title before it goes as written, and the last look leaves it")
    func careWordsGoAsWritten() {
        var hidden: [String] = []
        for typed in [true, false] {
            for word in Self.careWords {
                for frame in Self.plainFrames {
                    // CAU-299: `Kita` or `Physiotherapie` before `Mo` was read as a firm named Mo in 1.1.9 and
                    // 1.1.10 (`Termin [Company A] 9 Uhr`); now the day goes as written, and the frame holds for all.
                    let text = String(format: frame, word)
                    let (_, sent, second, _) = run(text, typed: typed)
                    if !Self.words(sent).contains(word) || second.contains(word) { hidden.append("typed \(typed): \(text) ⇒ \(sent) \(second)") }
                }
            }
        }
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(40))")
    }

    @Test("CAU-286 · The owner's case: Physio 0176 … keeps Physio, so the contact keeps its role")
    func physioWithNumber() {
        for typed in [true, false] {
            for (text, sent) in [("Physio 0176 12345678", "Physio [Phone A]"), ("Physio: 0176 12345678", "Physio: [Phone A]"),
                                 ("Ergo Frau Sternwald 0176 12345678", "Ergo Frau [Person A] [Phone A]"),
                                 ("Termin Physio", "Termin Physio"), ("Mit Rollator geht es besser.", "Mit Rollator geht es besser."),
                                 ("Reha ab Montag", "Reha ab Montag"), ("Sie ist in Reha.", "Sie ist in Reha."), ("Hort bis 16 Uhr", "Hort bis 16 Uhr"),
                                 ("Rolli muss zur Reparatur", "Rolli muss zur Reparatur"), ("Ilka Sternwald, Physio", "[Person A], Physio")] {
                let result = run(text, typed: typed)
                #expect(result.sent == sent, "typed \(typed): \(text) ⇒ \(result.sent)")
                #expect(result.second.isEmpty, "typed \(typed): \(text) ⇒ the last look takes \(result.second)")
            }
        }
    }

    /// Not `Kita`: a word that says what a business is (`Kita Sonnenblume`) is no name after a title, as in 1.1.9.
    /// Written small, only the words the device's dictionary does not know written small were hidden in 1.1.9,
    /// and they still are: `herr physio`, `herr osteo`. That differs by device, as in 1.1.9: the Mac hides
    /// `herr reha`, the simulator does not, then and now (the 1.1.9 test below holds each device to its own).
    @Test("Guard: after a title a care word is a name, and hidden: Herr Reha, Frau Physio, herr physio")
    func careWordAfterTitle() {
        for typed in [true, false] {
            for word in ["Reha", "Physio", "Ergo", "Hort", "Rollator", "Logo", "Rolli", "Osteo"] {
                for frame in ["Herr %@ hat geschrieben.", "Frau %@ kommt.", "Dr. %@ ruft an."] {
                    let text = String(format: frame, word)
                    let sent = run(text, typed: typed).sent
                    #expect(!Self.words(sent).contains(word), "typed \(typed): \(text) ⇒ \(sent)")
                }
            }
            for word in ["Physio", "Hort", "Rollator", "Osteo"] {
                let small = "herr \(word.lowercased()) hat angerufen"
                let result = run(small, typed: typed)
                #expect(!Self.words(result.sent).contains(word.lowercased()) || result.second.contains(word.lowercased()),
                        "typed \(typed): \(small) ⇒ \(result.sent) \(result.second)")
            }
        }
    }

    @Test("Guard: the name after a care word is hidden still; the care word stays as the role")
    func nameAfterCareWord() {
        for typed in [true, false] {
            for (text, sent) in [("Physio Frau Sternwald", "Physio Frau [Person A]"), ("Ergo Dr. Quellbach Do 10 Uhr", "Ergo Dr. [Person A] Do 10 Uhr"),
                                 ("Ergo Frau Sternwald Do 10 Uhr", "Ergo Frau [Person A] Do 10 Uhr"),
                                 ("Ergo\nFrau Sternwald\nDo 10 Uhr", "Ergo\nFrau [Person A]\nDo 10 Uhr"),
                                 ("Ergo Sternwald", "Ergo [Person A]"), ("Physio Quellbach", "Physio [Person A]"),
                                 ("Ergo Hanno Sternwald", "Ergo [Person A]"), ("Logo Frau Tannhauf", "Logo Frau [Person A]"),
                                 ("Hort Quellbach", "Hort [Person A]")] {
                let result = run(text, typed: typed)
                #expect(result.sent == sent, "typed \(typed): \(text) ⇒ \(result.sent)")
            }
        }
    }

    @Test("CAU-279 · Ergo before a title is the role, and comes back as written")
    func ergoRoundTrip() {
        for typed in [true, false] {
            for text in ["Ergo Dr. Quellbach am Donnerstag", "Ergo Frau Sternwald hat abgesagt.", "Zettel:\nErgo Frau Sternwald\nPhysio Herr Tannhauf"] {
                let (_, sent, _, list) = run(text, typed: typed)
                #expect(sent.contains("Ergo") && !sent.contains("Sternwald") && !sent.contains("Quellbach") && !sent.contains("Tannhauf"),
                        "typed \(typed): \(text) ⇒ \(sent)")
                #expect(list.restore(sent) == text)
            }
        }
    }

    /// The review of the fix: with Physio, Ergo, Logo and Osteo roles, the word after a role was taken for a
    /// name even when it was a day (`Physio Do 10:00` ⇒ `Physio [Person A] 10:00`). A day, its short form, a
    /// month, `heute`, `morgen` are never a name after a role. `Arzt Do 10:00` was hidden so in 1.1.9 too; now
    /// it goes as written: a day, not a name.
    static let dayWords = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag",
                           "Sonntag", "Heute", "Morgen", "Gestern", "Übermorgen", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun", "Today",
                           "Tomorrow", "Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez", "Januar", "Dezember"]

    @Test("The review: a day, a month, heute or morgen after a care role or Arzt goes as written")
    func dayAfterRole() {
        var hidden: [String] = []
        for typed in [true, false] {
            for role in ["Physio", "Ergo", "Logo", "Osteo", "Arzt", "Hausarzt", "Zahnärztin"] {
                for day in Self.dayWords {
                    for frame in ["%@ %@ 10:00", "Termin %@ %@ 9 Uhr", "%@ %@", "%@ %@, dann Einkauf."] {
                        let text = String(format: frame, role, day)
                        let sent = run(text, typed: typed).sent
                        if sent != text { hidden.append("typed \(typed): \(text) ⇒ \(sent)") }
                    }
                }
            }
        }
        #expect(hidden.isEmpty, "\(hidden.count): \(hidden.prefix(40))")
    }

    @Test("The review's cases: Physio Do 10:00, Termin Physio Mo 9 Uhr")
    func reviewCases() {
        for typed in [true, false] {
            for text in ["Physio Do 10:00", "Termin Physio Mo 9 Uhr", "Ergo heute 15 Uhr", "Arzt Do 10:00", "Logo Fr 9"] {
                #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
            // A name after the role is still hidden, the day after it stays.
            #expect(run("Physio Quellbach Do 10:00", typed: typed).sent == "Physio [Person A] Do 10:00")
        }
    }

    @Test("Guard: ERGO in capitals, the insurer's name, is read as in 1.1.9: with Versicherung it is a company")
    func ergoTheInsurer() {
        for typed in [true, false] {
            for (text, sent) in [("ERGO Versicherung", "[Company A]"), ("ERGO Lebensversicherung AG", "[Company A]"),
                                 ("Ergo Versicherung", "[Company A]"), ("Kündigung an die ERGO Versicherung AG", "Kündigung an die [Company A] AG")] {
                #expect(run(text, typed: typed).sent == sent, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    /// Made-up people with first names on the shipped list, none an old detail of F024.
    static let firstNames = ["Tamsin", "Marit", "Hanno", "Ilka", "Fenna", "Ronja", "Joris", "Ortrun", "Swantje", "Talea", "Arvid", "Jelka"]

    @Test("The first names of these tests are on the shipped list, and none is an old detail of F024")
    func firstNamesOnTheList() {
        for name in Self.firstNames {
            #expect(NameKnowledge.shared.isFirstName(name) == true, "\(name)")
            #expect(!F024NamesTests.old.contains(F024NamesTests.hash(name)), "an old detail")
        }
    }

    @Test("CAU-279 · The owner's case: infos von <first name> zur Ergotherapeutin hides the first name")
    func ownersCase() {
        for typed in [true, false] {
            for name in Self.firstNames {
                let text = "Das sind infos von \(name) zur Ergotherapeutin."
                #expect(run(text, typed: typed).sent == "Das sind infos von [Person A] zur Ergotherapeutin.",
                        "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    @Test("CAU-279 · A lone first name right after von, mit, für, an, bei or zu is hidden")
    func firstNameAfterWord() {
        for typed in [true, false] {
            for name in Self.firstNames {
                for frame in ["Infos von %@", "Termin mit %@", "Geschenk für %@", "Brief an %@", "Der Schlüssel ist bei %@.",
                              "Ich gehe zu %@.", "Von %@ kam nichts.", "Ist das von %@ oder von Ilka?", "Bitte an %@ schreiben."] {
                    let text = String(format: frame, name)
                    let sent = run(text, typed: typed).sent
                    #expect(!sent.contains(name), "typed \(typed): \(text) ⇒ \(sent)")
                }
            }
        }
    }

    @Test("Guard: an everyday word, a care word or a kin word after von, mit, für, an goes as written")
    func everydayAfterWordStays() {
        for typed in [true, false] {
            for text in ["Infos von Ergo", "Termin mit Physio", "Brief an Reha", "Anruf von Hort", "Infos von Kita", "Brief an Pflege",
                         "Infos von Post", "Termin mit Arzt", "Brief an Mama", "Das ist für Oma.", "Brief an Kasse", "Infos von Mai",
                         "Vertrag bei ERGO", "Ich bin mit Auto da.", "Das geht an Bord.", "Termin mit Rose"] {
                #expect(run(text, typed: typed).sent == text, "typed \(typed): \(text) ⇒ \(run(text, typed: typed).sent)")
            }
        }
    }

    @Test("The same text on every device: the care words and the first names are read from shipped lists only")
    func sameTextEverywhere() {
        for typed in [true, false] {
            for (text, sent) in [("Das sind infos von Tamsin zur Ergotherapeutin.", "Das sind infos von [Person A] zur Ergotherapeutin."),
                                 ("Termin mit Marit", "Termin mit [Person A]"), ("Physio 0176 12345678", "Physio [Phone A]"),
                                 ("Sie ist in Reha.", "Sie ist in Reha."), ("Mit Rollator geht es besser.", "Mit Rollator geht es besser."),
                                 ("Herr Reha hat geschrieben.", "Herr [Person A] hat geschrieben."), ("Ergo Sternwald", "Ergo [Person A]"),
                                 ("Hort bis 16 Uhr", "Hort bis 16 Uhr"), ("Rolli muss zur Reparatur", "Rolli muss zur Reparatur")] {
                let result = run(text, typed: typed)
                #expect(result.sent == sent && result.second.isEmpty, "typed \(typed): \(text) ⇒ \(result.sent) \(result.second)")
            }
        }
    }

    /// Written for this fix before the rule, and never used to tune it: ordinary German words of every kind,
    /// many of them first names too (`Luna`, `Iris`, `Flora`, `Rose`). The measure of what the first-name rule
    /// takes that it has not seen.
    static let heldOutWords = [
        "Sonne", "Regen", "Rose", "Lilie", "Jasmin", "Sommer", "Winter", "Frühling", "Wolf", "Bär",
        "Falke", "Stern", "Himmel", "Glück", "Freude", "Hoffnung", "Liebe", "Ehre", "Treue", "Fels", "Stein", "Berg", "Meer", "Fluss",
        "Wald", "Heide", "Linde", "Eiche", "Birke", "Erle", "Tanne", "Ahorn", "Holunder", "Flieder", "Nelke", "Tulpe", "Veilchen",
        "Klee", "Moos", "Kakao", "Kaffee", "Tee", "Zucker", "Honig", "Butter", "Käse", "Wurst", "Brot", "Kuchen", "Torte", "Keks",
        "Apfel", "Birne", "Pflaume", "Kirsche", "Beere", "Melone", "Olive", "Paprika", "Salbei", "Minze", "Basilikum", "Rosmarin",
        "Thymian", "Lavendel", "Kamille", "Pfeffer", "Ingwer", "Zimt", "Vanille", "Karamell", "Schokolade", "Marzipan", "Nougat",
        "Krone", "König", "Kaiser", "Prinz", "Ritter", "Graf", "Papst", "Bischof", "Pfarrer", "Mönch", "Nonne", "Jäger", "Fischer",
        "Bäcker", "Schmied", "Meister", "Lehrling", "Geselle", "Bote", "Diener", "Wächter", "Hirte", "Pilot", "Kapitän",
        "Matrose", "Soldat", "Major", "General", "Professor", "Teufel", "Riese", "Zwerg", "Hexe", "Fee", "Drache", "Einhorn", "Atlas",
        "Merkur", "Venus", "Mars", "Jupiter", "Saturn", "Luna", "Aurora", "Iris", "Flora", "Fauna", "Viktoria", "Fortuna", "Harmonie",
        "Melodie", "Polka", "Tango", "Salsa", "Samba", "Disco", "Radio", "Video", "Kino", "Theater", "Oper", "Ballett", "Zirkus",
        "Museum", "Galerie", "Atelier", "Studio", "Labor", "Garage", "Garten", "Balkon", "Terrasse", "Keller", "Dach", "Fenster",
        "Tür", "Treppe", "Flur", "Küche", "Bad", "Sofa", "Sessel", "Tisch", "Stuhl", "Bett", "Schrank", "Regal", "Lampe", "Kerze",
        "Spiegel", "Teppich", "Vorhang", "Kissen", "Decke", "Handtuch", "Seife", "Bürste", "Kamm", "Schere", "Nadel", "Faden",
        "Knopf", "Gürtel", "Mantel", "Jacke", "Hose", "Rock", "Kleid", "Bluse", "Hemd", "Schal", "Mütze", "Hut", "Handschuh",
        "Schuh", "Stiefel", "Socke", "Tasche", "Koffer", "Rucksack", "Schirm", "Uhr", "Ring", "Kette", "Perle", "Diamant", "Rubin",
        "Saphir", "Smaragd", "Opal", "Bernstein", "Gold", "Silber", "Kupfer", "Eisen", "Stahl", "Blei", "Zinn", "Glas", "Holz",
        "Papier", "Karton", "Plastik", "Gummi", "Leder", "Wolle", "Seide", "Leinen", "Samt", "Filz", "Bus", "Bahn", "Zug", "Taxi",
        "Fahrrad", "Roller", "Moped", "Boot", "Fähre", "Schiff", "Flugzeug", "Hund", "Katze", "Pferd", "Esel", "Ziege", "Schaf",
        "Kuh", "Schwein", "Huhn", "Ente", "Gans", "Taube", "Amsel", "Meise", "Spatz", "Eule", "Schwan", "Biene", "Hummel",
        "Käfer", "Spinne", "Schnecke",
    ]

    /// What the first-name rule itself takes after the six words, and what any rule hides there (the older
    /// rules: the tagger's lone guess, the dictionary's unknown word, which differ by device, as in 1.1.9).
    func overHiding(_ words: [String], _ name: String) -> (taken: Double, hidden: Double) {
        var taken: [String] = [], hidden: [String] = [], probes = 0
        for word in words {
            for before in ["von", "mit", "für", "an", "bei", "zu"] {
                let text = "Es geht \(before) \(word) weiter."
                probes += 1
                let finder = RuleFinder()
                if !finder.firstNamesAfterWord(RuleFinder.Reading(text: text, finder: finder), field: .body).isEmpty { taken.append("\(before) \(word)") }
                if !run(text, typed: false).sent.contains(word) { hidden.append("\(before) \(word)") }
            }
        }
        let share = (Double(taken.count) / Double(probes), Double(hidden.count) / Double(probes))
        print("CAU-279 \(name): the first-name rule takes \(taken.count) of \(probes) (\(String(format: "%.1f", share.0 * 100)) %): \(taken)")
        print("CAU-279 \(name): hidden by any rule \(hidden.count) of \(probes) (\(String(format: "%.1f", share.1 * 100)) %)")
        return share
    }

    /// The hard set, chosen to collide: nouns that are first names too. The rule leaves the 30,000 commonest
    /// words alone (`Rose`, `Sommer`, `Winter`); rarer nouns the first-name list holds are taken (`Klee`, `Opal`,
    /// `Rubin`, `Kamille`), and so are rare names (`Luna`, `Aurora`, `Viktoria`). Measured with the lists alone,
    /// before the bound was set: 26 of the 263 words, 9.9 %; then six words F024 holds as old details were taken
    /// out, not replaced: 25 of 257, 9.7 %, the same on the Mac and the simulator. The bound: 12 in 100.
    @Test("Held-out nouns that are first names too: the first-name rule takes at most 12 in 100")
    func overHidingCollisions() {
        #expect(Self.heldOutWords.count >= 250)
        #expect(overHiding(Self.heldOutWords, "held-out nouns that are first names too").taken <= 0.12)
    }

    /// CAU-278's held-out nouns of care, health, money, housing, work and shopping, never used to build this rule.
    @Test("Held-out nouns of care and everyday matters: the first-name rule takes at most 1 in 100")
    func overHidingEverydayNouns() {
        #expect(overHiding(TitleRolePOBoxTownRulesTests.heldOutNouns, "CAU-278's held-out nouns").taken <= 0.01)
    }

    @Test("The care words stay off the lists' reach: which of them the shipped name lists hold, as weighed")
    func careWordsOnTheLists() {
        let lists = NameKnowledge.shared
        let onLists = Self.careWords.filter { lists.isFirstName($0) == true || lists.isSurname($0) == true }
        print("CAU-286 care words on a shipped name list: \(onLists)")
        // Weighed in the fix: none is a common surname. Ergo, Reha, Hort and Kita are first names or rare
        // surnames on Wikidata; Rolli, Krücken, Massage and Kur rare surnames. After a title each is a name.
        #expect(Set(onLists).isSubset(of: ["Ergo", "Reha", "Hort", "Kita", "Rolli", "Krücken", "Massage", "Kur", "Krücke", "Brille", "Krippe",
                                           "Bandage", "Einlagen", "Windeln", "Chemo", "Logo", "Physio", "Osteo", "Pflege", "Kitas", "Rollis", "OGS"]), "\(onLists)")
        for word in Self.careWords { #expect(Ordinary.isCare(word), "\(word)") }
        #expect(!Ordinary.isCare("ERGO"))
    }

    struct Probe: Codable { var text: String; var typed: Bool; var sent: String; var second: [String] }

    /// The words 1.1.9 hid that go as written now: the care words, where no title stands right before them.
    static func meantToShow(_ word: String, in text: String) -> Bool {
        // CAU-299: a day after a kind word or a care word, and `zu Hause` (`Termin Pflegedienst Mo 9 Uhr`, `ich bin zu Hause`).
        if DayZuHauseRulesTests.meantToShow(word, in: text) { return true }
        // The review: a day right after a care word or a role goes as written (`Termin Hort Mo 9 Uhr`, `Arzt Do 10:00`).
        if dayWords.contains(word) || Ordinary.isDay(word), text.range(of: #"\b\p{L}+ "# + NSRegularExpression.escapedPattern(for: word) + #"\b"#,
                                                                     options: .regularExpression).map({ range in
            let before = text[range].split(separator: " ").first.map(String.init) ?? ""
            return Ordinary.isCare(before) || Ordinary.isRole(before)
        }) == true { return true }
        guard Ordinary.isCare(word) || Ordinary.isCare(word.prefix(1).uppercased() + word.dropFirst()) else { return false }
        return text.range(of: #"(?i)\b(herr|herrn|frau|dr\.|prof\.)\s+"# + NSRegularExpression.escapedPattern(for: word) + #"\b"#,
                          options: .regularExpression) == nil
    }

    /// What 1.1.9 put behind each stand-in of `sent`, read back against `text`.
    static func spans(of sent: String, in text: String) -> [String] {
        let pattern = sent.split(separator: /\[[^\[\]\n]{1,40}\]/, omittingEmptySubsequences: false)
            .map { NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: "(.+?)")
        guard let regex = try? NSRegularExpression(pattern: "^" + pattern + "$", options: [.dotMatchesLineSeparators]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return [] }
        return (1..<max(match.numberOfRanges, 1)).compactMap { Range(match.range(at: $0), in: text).map { String(text[$0]) } }
    }

    /// An ordinary word 1.1.9 hid only inside one stand-in with a care word, as part of a name it misread:
    /// `Neuer` of `Neuer Rollator vom Sanitätshaus` (1.1.9: `[Person A] vom Sanitätshaus`, a first name and a
    /// surname), `Infos von` of `Infos von Krücken` (1.1.9: one place). A small word, or one of the shipped
    /// list's 30,000 commonest words, or the plural of one (`Infos`): never a name the stand-in stood for
    /// (`Hort Quellbach` keeps `Quellbach` hidden).
    static func shownWithCareWord(_ word: String, then probe: Probe) -> Bool {
        let common = { (word: String) in NameKnowledge.shared.isCommonest(word) == true }
        guard Ordinary.isSmall(word) || common(word) || word.hasSuffix("s") && common(String(word.dropLast())) else { return false }
        return spans(of: probe.sent, in: probe.text).contains { span in
            let inside = words(span)
            return inside.contains(word) && inside.contains { meantToShow($0, in: probe.text) }
        }
    }

    /// Against 1.1.9's own output on the same kind of device: recorded from a clean addb845 on the Mac and
    /// on the Causabee Tests iPhone simulator, 23,786 probes each (the care words in 38 frames, first names
    /// after the words before a person, everyday nouns after them, the insurer, every field of the corpora,
    /// and CAU-278's probes). Kept: each probe where 1.1.9 hid a word or its last look took one.
    @Test("Nothing 1.1.9 hid goes out now: every word it hid is hidden still, but the care words")
    func nothingLessHiddenThan119() throws {
        let record = DetectionMeasureTests.isSimulator ? "cau-279-286-1.1.9-simulator.jsonl" : "cau-279-286-1.1.9.jsonl"
        let text = try String(contentsOf: F024GoldenTests.fixtures.appendingPathComponent(record), encoding: .utf8)
        let probes = try text.split(separator: "\n").map { try JSONDecoder().decode(Probe.self, from: Data($0.utf8)) }
        #expect(probes.count > 10000)
        var lost: [String] = [], shown: [String] = []
        for probe in probes {
            let now = run(probe.text, typed: probe.typed)
            let all = Self.words(probe.text)
            let hiddenNow = all.subtracting(Self.words(now.sent)).union(now.second)
            let hiddenThen = all.subtracting(Self.words(probe.sent)).union(probe.second)
                .filter { !Self.meantToShow($0, in: probe.text) && !Self.shownWithCareWord($0, then: probe)
                    // CAU-318: an everyday word after a title role or a care word (`Notar Termin`, `Kita Antrag`).
                    && !RoleNounsSameKindRulesTests.meantToShow($0, text: probe.text, hiddenNow: hiddenNow)

                    // CAU-299: a kind word 1.1.9 hid only inside one stand-in with a day (`Pflegedienst Mo`).
                    && !DayZuHauseRulesTests.shownWithDay($0, then: probe)
                    // CAU-264, CAU-301, CAU-304: what those fixes mean to show (`REHA`, `Ergo Antrag`, `Notar Mo`).
                    && !NounsDaysCapitalsTyposRulesTests.meantToShow($0, text: probe.text, second: probe.second)
                    && !NounsDaysCapitalsTyposRulesTests.shownWithMeant($0, text: probe.text, sent: probe.sent, second: probe.second) }
            if !hiddenThen.isSubset(of: hiddenNow) {
                lost.append("typed \(probe.typed): \(probe.text) ⇒ 1.1.9 \(probe.sent) \(probe.second), now \(now.sent) \(now.second)")
            }
            if all.subtracting(Self.words(probe.sent)).union(probe.second).contains(where: { !Self.meantToShow($0, in: probe.text) && Self.shownWithCareWord($0, then: probe) && !hiddenNow.contains($0) }) {
                shown.append(probe.text)
            }
        }
        print("CAU-286 \(record): \(probes.count) probes; an ordinary word beside a care word goes as written in \(shown.count): \(Set(shown).sorted().prefix(20))")
        #expect(lost.isEmpty, "\(lost.count): \(lost.prefix(30))")
    }
}
