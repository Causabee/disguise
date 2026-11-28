import Foundation
@testable import Disguise

/// The words of the fixes CAU-264, CAU-301 and CAU-304 (28 Nov 2026), written before any rule was
/// changed, on every source — what comes in (mail, screenshots, photos, files and scans), notes, the
/// chat, and tasks and dates added by hand. Every name is made up.
enum CAU264Words {
    /// Roles written before a name, of each kind: care roles, roles that are titles too (`Notar`), the
    /// others (`Arzt`), English ones.
    static let roles = [
        "Arzt", "Ärztin", "Hausarzt", "Zahnarzt", "Physio", "Ergo", "Logo", "Osteo", "Ergotherapeutin", "Physiotherapeut",
        "Therapeutin", "Hebamme", "Betreuerin", "Nachbar", "Hausmeister", "Steuerberater", "Rechtsanwalt", "Notar", "Anwältin",
        "Pfleger", "Kollegin", "Lawyer", "Neighbour",
    ]

    /// The roles of the record's probes: one or two of each kind.
    static let recordRoles = ["Arzt", "Hausarzt", "Physio", "Ergo", "Logo", "Ergotherapeutin", "Hebamme", "Nachbar", "Steuerberater",
                              "Rechtsanwalt", "Notar", "Lawyer"]

    /// Days, their short forms, near days and holidays: never a name after a role (CAU-304).
    static let days = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So", "Montag", "Freitag", "Heute", "Morgen", "Gestern", "Übermorgen",
                       "Mon", "Fri", "Today", "Tomorrow", "Jan", "Mär", "Weihnachten", "Ostern", "Silvester", "Christmas", "Easter"]

    /// CAU-301: nouns written after a role on a slip or in a note, the list the everyday nouns are
    /// extended from (`EverydayNouns`). The fix may add any of them to the list.
    static let afterRoleListBuilding = [
        "Zuzahlung", "Gutschein", "Hausbesuch", "Wartezimmer", "Erstgespräch", "Befundbericht", "Kostenvoranschlag",
        "Therapieplatz", "Wartezeit", "Wartenummer", "Terminzettel", "Folgerezept", "Privatrezept", "Kassenrezept",
        "Doppelstunde", "Einzelstunde", "Probestunde", "Absage", "Ausfallhonorar", "Honorar", "Quittung", "Rechnungskopie",
        "Rückruf", "Sprechzeit", "Sprechzeiten", "Telefonsprechstunde", "Videosprechstunde", "Praxisurlaub", "Fahrtkosten",
        "Anfahrt", "Parkplatz", "Hintereingang", "Aufzug", "Fragebogen", "Anamnesebogen", "Einverständniserklärung",
        "Chipkarte", "Überweisungsschein", "Laborzettel", "Röntgenbild", "Röntgenbilder", "Befund", "Medikamentenliste",
        "Impfpass", "Impftermin", "Nachkontrolle", "Wundkontrolle", "Fäden", "Fadenziehen", "Verbandswechsel", "Nüchternwert",
        "Ergebnis", "Laborergebnis", "Gutachten", "Stellungnahme", "Antrag", "Widerspruch", "Kostenübernahme", "Kostenzusage",
        "Eigenanteil", "Selbstzahler", "Privatleistung", "Behandlungsvertrag", "Terminkarte", "Bonusheft", "Zahnstein",
        "Kontrolltermin", "Rezept", "Übungsblatt", "Hausaufgaben", "Übungen", "Eigenübungen", "Theraband", "Kinesiotape",
        "Tape", "Wärmepackung", "Fangopackung", "Eisspray", "Schiene", "Aufbissschiene", "Knirscherschiene", "Abdruck",
        "Provisorium", "Füllung", "Krone", "Brücke", "Vorsorge", "Kinderuntersuchung",
        "Mutterpass", "Wochenbett", "Nachsorgetermin", "Stillberatung", "Rückbildung", "Geburtsvorbereitung", "Kurs",
        "Kursgebühr", "Elterngespräch", "Entwicklungsbericht", "Förderziele", "Abrechnung", "Monatsabrechnung", "Stundenzettel",
        "Leistungsnachweis", "Pflegeprotokoll", "Pflegeplanung", "Einsatzplan", "Dienstplan", "Urlaubsplan", "Schlüsselübergabe",
        "Hausschlüssel", "Wohnungsschlüssel", "Briefkasten", "Mülltonnen", "Treppenhaus", "Heizungsablesung", "Wasseruhr",
        "Stromzähler", "Kellerraum", "Waschkeller", "Hofeinfahrt", "Tiefgarage", "Stellplatz", "Nebenkosten", "Hausgeld",
        "Mandat", "Vollmacht", "Akte", "Aktenzeichen", "Schriftsatz", "Klage", "Frist", "Fristverlängerung", "Vergleich",
        "Kostennote", "Vorschuss", "Beratung", "Erstberatung", "Beratungstermin", "Unterlagen", "Belege", "Steuerunterlagen",
        "Jahresabschluss", "Bilanz", "Umsatzsteuervoranmeldung", "Lohnbuchhaltung", "Beurkundung", "Kaufvertragsentwurf",
        "Grundschuld", "Auflassung", "Testament", "Erbvertrag", "Unterschrift", "Termin", "Terminabsage", "Terminverschiebung",
    ]

    /// CAU-301: nouns of the same kinds, written apart and never added to any list (the test checks
    /// it): the honest measure of what a role still hides after the fix.
    static let afterRoleHeldOut = [
        "Rückenschule", "Beckenboden", "Faszienrolle", "Igelball", "Gymnastikball", "Sprossenwand", "Laufband", "Ergometer",
        "Bewegungsbad", "Stangerbad", "Rotlicht", "Elektrotherapie", "Reizstrom", "Stoßwelle", "Manualtherapie", "Atemtherapie",
        "Handtherapie", "Spiegeltherapie", "Feinmotorik", "Grobmotorik", "Handschrift", "Stifthaltung", "Schreibschrift",
        "Sprachanbahnung", "Mundmotorik", "Schluckdiagnostik", "Stimmübungen", "Lautbildung", "Wortschatz", "Satzbau",
        "Lesetraining", "Rechenschwäche", "Konzentration", "Aufmerksamkeit", "Wahrnehmung", "Gleichgewicht", "Koordination",
        "Kraftaufbau", "Ausdauer", "Beweglichkeit", "Narbenpflege", "Ödem", "Schwellung", "Bluterguss", "Bänderriss",
        "Sehnenriss", "Muskelfaserriss", "Ermüdungsbruch", "Wirbelblockade", "Nackenverspannung", "Schulterschmerzen",
        "Kopfschmerzen", "Schwindel", "Tinnitus", "Zahnfleisch", "Wurzelbehandlung", "Zahnspange", "Weisheitszahn",
        "Milchzahn", "Karies", "Zahnfüllung", "Zahnseide", "Mundspülung", "Zahnbürste", "Prothesenreiniger", "Hörtest",
        "Sehschärfe", "Augendruck", "Brillenrezept", "Kontaktlinsen", "Blutdruck", "Puls", "Körpergewicht", "Fieber",
        "Fiebersaft", "Zäpfchen", "Tropfen", "Salbe", "Creme", "Pflaster", "Kühlpack", "Wärmflasche", "Tabletten",
        "Kapseln", "Spritze", "Thrombosespritze", "Insulin", "Pen-Nadeln", "Messgerät", "Tagebuch", "Schmerztagebuch",
        "Essprotokoll", "Trinkmenge", "Ausscheidung", "Hautpflege", "Lagerung", "Mobilisation", "Transfer", "Aufstehhilfe",
        "Haltegriff", "Duschsitz", "Pflegesessel", "Nachtstuhl", "Urinflasche", "Bettschutz", "Pflegehandschuhe",
        "Desinfektion", "Mundschutz", "Schutzkittel", "Begleitung", "Einkaufshilfe", "Haushaltshilfe", "Putzhilfe",
        "Besuchsdienst", "Vorlesen", "Spaziergang", "Gedächtnistraining", "Kaffeerunde", "Singkreis", "Bastelgruppe",
        "Wochenmarkt", "Mietminderungsschreiben", "Wohnungsabnahme", "Zählerablesung", "Rauchmelderwartung", "Dachrinnenreinigung",
        "Schornsteinfeger", "Kehrtermin", "Heizöl", "Öltank", "Gartentor", "Hecke", "Rasenmäher", "Laubbläser", "Streusalz",
        "Schneeschippen", "Sperrmüll", "Biotonne", "Gelber-Sack", "Hausflur", "Klingel", "Gegensprechanlage", "Türschloss",
        "Schließzylinder", "Fensterdichtung", "Schimmel", "Feuchtigkeit", "Lüftung", "Rollladen", "Markise", "Balkontür",
        "Einspruchsfrist", "Mahnbescheid", "Vollstreckungsbescheid", "Gerichtskosten", "Anwaltskosten", "Streitwert",
        "Rechtsschutz", "Deckungszusage", "Zeugenaussage", "Beweismittel", "Ortstermin", "Mediationstermin", "Einigung",
        "Vergleichsangebot", "Abfindungsangebot", "Kündigungsschutzklage", "Arbeitsgericht", "Sozialgericht", "Familiengericht",
        "Sorgerecht", "Umgangsrecht", "Unterhalt", "Scheidung", "Ehevertrag", "Grundbuchauszug", "Flurkarte", "Teilungserklärung",
        "Kaufpreis", "Notarkosten", "Grunderwerbsteuer", "Einkommensteuer", "Steuerklasse", "Kinderfreibetrag",
        "Kirchensteuer", "Spendenbescheinigung", "Fahrtenbuch", "Bewirtungsbeleg", "Reisekosten", "Arbeitszimmer",
        "Abschreibung", "Rücklagen", "Liquidität", "Kontoauszüge", "Belegordner", "Quartalsabschluss",
    ]

    /// Made-up surnames on no shipped list: after a role they are hidden, before and after the fix.
    static let madeUpSurnames = [
        "Sternwald", "Quellbach", "Tannhauf", "Moorlinde", "Erlenbrock", "Quellbrunn", "Wolkenfried", "Ostergaard", "Birkenbach",
        "Sandkuhl", "Kalkmöller", "Torvak", "Ellerkamp", "Grünspecht", "Fennwick", "Larkholm", "Veddersen",
        "Brakelmann", "Ruthenkamp", "Zeisigmann", "Kranewitt", "Ottmersberg", "Lindqvarn", "Haberlinde",
    ]

    /// Surnames made the way German surnames are made, from a front and an end that are everyday words or
    /// names' parts (`Lindenbaum`, `Sonnenblatt`), each on no shipped list: the measure of a rule that reads
    /// compounds after a role. Most are no real surname, and none the shipped lists hold.
    static func madeUpCompoundSurnames() -> [String] {
        let fronts = ["Linden", "Birken", "Eichen", "Tannen", "Moor", "Stern", "Wolken", "Sonnen", "Rosen", "Wiesen", "Kirsch",
                      "Apfel", "Berg", "Feld", "Stein", "Brunnen", "Dachs", "Hasen", "Reiher", "Falken", "Quell", "Erlen", "Ulmen",
                      "Heide", "Kiesel"]
        let ends = ["wald", "bach", "berg", "feld", "stein", "hof", "mann", "horst", "kamp", "brink", "meier", "linde", "rose",
                    "garten", "haus", "baum", "blatt", "zweig", "licht", "quell", "brock", "kötter", "huber", "schmidt", "korn"]
        let lists = NameKnowledge.shared
        return fronts.flatMap { front in ends.map { front + $0 } }.filter { name in
            lists.isFirstName(name) == false && lists.isSurname(name) == false && lists.isEveryday(name) != true && !EverydayNouns.contains(name)
        }
    }

    /// CAU-264: ordinary words written small, as a chat, a note or a screenshot has them (the corpora's
    /// must-stay words, nouns that are surnames too, and plain nouns).
    static let writtenSmall = [
        "kuchen", "angebot", "hausverwaltung", "heizung", "schlüssel", "bauer", "fischer", "jäger", "keller",
        "vogel", "winter", "sommer", "brot", "milch", "rechnung", "termin", "paket", "brief", "auto", "miete", "wohnung",
        "kaution", "zeugnis", "übergabe", "umzug", "tüv", "werkstatt", "bäckerei", "apotheke", "garten", "nachbar",
    ]

    /// CAU-264: names written small, which stay hidden.
    static let namesWrittenSmall = ["julian", "müller", "hollenbach", "gesine", "birkenbach", "sandkuhl", "marianne", "quellbrunn"]

    /// CAU-264: ordinary words with their capital, misspelt.
    static let capitalTypos = [
        "Jahresabluss", "Rechnug", "Kündigumg", "Termn", "Nebenkostenabrechung", "Steuerklärung", "Versicherungsnumer",
        "Überweisng", "Wohnungsübergbe", "Arbeitsvertag", "Zahnarztermin", "Krankenkase", "Mietvertarg", "Geburtsurkunfe",
    ]

    /// CAU-264: holidays, never a person or a place alone.
    static let holidays = ["Christmas", "Xmas", "Easter", "Halloween", "Thanksgiving", "Weihnachten", "Ostern", "Pfingsten",
                           "Silvester", "Neujahr", "Heiligabend", "Karfreitag", "Fasching", "Karneval", "Advent"]

    /// CAU-301: care words; written all in capitals in the probes.
    static let careInCapitals = ["REHA", "PFLEGE", "KITA", "HORT", "KUR", "PHYSIO", "LOGO", "OSTEO", "ERGO", "TAGESPFLEGE",
                                 "ROLLATOR", "HÖRGERÄT", "MASSAGE", "DIALYSE", "HOSPIZ", "KRIPPE"]

    /// The texts of the probes.
    static func probes() -> [String] {
        var texts: [String] = []
        // 1 · CAU-304: a day after every role.
        let allRoles = Ordinary.roles.union(Ordinary.careRoles).sorted().map { $0.prefix(1).uppercased() + $0.dropFirst() }
        for role in allRoles {
            for day in days {
                for frame in ["%@ %@", "Termin %@ %@ 9 Uhr", "%@ Sternwald %@"] {
                    texts.append(String(format: frame, role, day))
                }
            }
        }
        // 2 · CAU-301: nouns and names after a role (the everyday nouns as the build ships them: 1.1.11's, in its record).
        let nouns = afterRoleListBuilding + afterRoleHeldOut + madeUpSurnames + EverydayNouns.words.sorted().map { $0.prefix(1).uppercased() + $0.dropFirst() }
        for role in recordRoles {
            for noun in nouns { texts.append("\(role) \(noun)") }
        }
        // 3 · CAU-301: care words in capitals.
        for word in careInCapitals {
            for frame in ["%@", "%@ Antrag", "Antrag %@ bis Freitag", "Termin %@ Mo 9 Uhr", "%@ Sternwald", "Die %@ hat angerufen.", "bei %@",
                          "von %@", "%@ Versicherung", "%@ AG", "Brief von der %@ Versicherung", "%@ Frau Sternwald", "Herr %@"] {
                texts.append(String(format: frame, word))
            }
        }
        // 4 · CAU-264: words written small, with and without Causabee's own English lines around them.
        let wrapper = "The email is written in German. Write its to-dos in German.\n<email>\nFrom: Notiz\n%@\n</email>"
        for word in writtenSmall + namesWrittenSmall {
            for frame in ["bring den %@ mit", "ruf bitte %@ an", "%@ liegt im Flur", "hast du mit der %@ gesprochen?", "frag %@ morgen",
                          "wegen der %@, tel 0151 5550 2288", "ok. tante marianne kommt um 15 uhr, bring den %@ mit"] {
                let line = String(format: frame, word)
                texts.append(line)
                texts.append(String(format: wrapper, line))
            }
        }
        // 5 · CAU-264: typos with their capital, and holidays.
        for word in capitalTypos {
            for frame in ["%@ bis Freitag", "Hey Ilka, kannst du bis Ende der Woche den %@ prüfen.", "Der %@ ist fertig.", "%@"] {
                texts.append(String(format: frame, word))
            }
        }
        for word in holidays {
            for frame in ["Call Mum about %@", "Still need to book the chimney sweep before %@.", "Frohe %@ euch allen", "%@ party am Freitag",
                          "Wir sehen uns an %@.", "%@", "Mr %@ called.", "Frau %@ hat angerufen."] {
                texts.append(String(format: frame, word))
            }
        }
        var seen = Set<String>()
        return texts.filter { seen.insert($0).inserted }
    }
}
