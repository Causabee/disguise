import Foundation
@testable import Disguise

/// The words of CAU-318 and CAU-306 (29 Nov 2026), written before any rule was changed, on every source — what comes in
/// (mail, screenshots, photos, files and scans), notes, the chat, and tasks and dates added by hand. Every name is made
/// up, or a bare entry of the shipped lists (a first name, a surname), never a person.
enum CAU318Words {
    /// The roles that are titles too (`Pseudonymizer.roles`), as a slip or a note writes them before a word.
    static let titleRoles = ["Notar", "Notarin", "Steuerberater", "Rechtsanwalt", "Anwältin", "Kollegin", "Kollege", "Nachbarin",
                             "Hausmeister", "Makler", "Architektin", "Sachbearbeiterin", "Verwalter"]
    /// Roles that are no title (`Ordinary.roles`).
    static let plainRoles = ["Arzt", "Hausärztin", "Zahnarzt", "Physiotherapeutin", "Ergotherapeut", "Betreuerin", "Erzieherin"]
    /// Words of care that are kind words or care roles: what a business is, or who treats someone.
    static let careLeads = ["Kita", "KITA", "Hort", "Physio", "Ergo", "Logo", "Reha"]

    /// Everyday nouns a slip writes after a role: the set the rules of this fix may be made from.
    static let nouns = ["Termin", "Unterlagen", "Dienstplan", "Rechnung", "Antrag", "Vollmacht", "Formular", "Bescheid",
                        "Rückruf", "Vertrag", "Unterschrift", "Gespräch", "Brief", "Anmeldung", "Abrechnung", "Erstgespräch"]
    /// Compounds of everyday words after a role: the set the rules of this fix may be made from.
    static let compounds = ["Rückenschule", "Wassergymnastik", "Elternbrief", "Sommerfest", "Zahnreinigung", "Mietvertrag",
                            "Steuererklärung", "Schlüsselübergabe"]

    /// Held out: everyday nouns and compounds no rule of this fix is made from, read only to measure.
    static let heldOutNouns = ["Kostenvoranschlag", "Bescheinigung", "Mahnung", "Zeugnis", "Überweisung", "Nachweis", "Quittung",
                               "Schlüssel", "Protokoll", "Kündigung", "Fragebogen", "Zahlung", "Gutachten", "Beratung",
                               "Sprechstunde", "Hausaufgaben", "Ausflug", "Essensgeld", "Wartezeit", "Parkplatz", "Widerspruch",
                               "Kopie", "Akte", "Rezept", "Impfung", "Notfall", "Urlaub", "Schichtplan", "Lohnzettel", "Elterngespräch",
                               "Sturzprophylaxe", "Kinderturnen", "Bastelnachmittag", "Hautscreening", "Vorsorgeuntersuchung",
                               "Laborbefund", "Nebenkostenabrechnung", "Grundsteuerbescheid", "Wohnungsübergabe", "Treppenhausreinigung",
                               "Fahrradkeller", "Zählerstand", "Abschlussgespräch", "Gruppenstunde", "Hilfsmittelantrag", "Wochenplan"]

    /// Made-up surnames, some of them like compounds of everyday words: after a role they are names and stay hidden.
    static let madeUpSurnames = ["Quellbrink", "Torvak", "Quellmichel", "Feldauer", "Sonnwiesler", "Moosbacher", "Kalkhuber",
                                 "Wiesenkötter", "Brunnreuther", "Lindenkamp", "Haselbrock", "Steinwender", "Rimbach-Oltrup",
                                 "Mergelbaum", "Krähwinkel", "Tannreuter"]
    /// Bare entries of the shipped lists: surnames that are everyday words too, and first names.
    static let listSurnames = ["Bauer", "Fischer", "Vogel", "Sommer", "Winter", "Brandt", "Graf"]
    static let listFirstNames = ["Mina", "Ilka", "Gesche", "Tamina", "Hella", "Jorinde", "Ada"]

    /// Made-up towns, with a town's end and without one.
    static let madeUpTowns = ["Feldau", "Moosheim", "Quellnitz", "Erlenhausen", "Lindenstadt", "Kleinhorst", "Rabenfurt", "Tannweiler"]

    static let roleFrames = ["%@ %@ morgen", "Termin: %@ %@ am Montag", "%@ %@ Do 10 Uhr"]
    static let careFrames = ["%@ %@ abgeben", "%@ %@ Do 10 Uhr", "Bitte %@ %@ mitbringen"]

    /// A greeting or a wish before a holiday, or a first name that is a holiday's too.
    static let greetings = ["Hallo %@,", "Hi %@,", "Liebe %@,", "Lieber %@,", "Frohe %@!", "Dear %@,", "Hallo %@, wie geht es dir?"]
    static let holidays = ["Christmas", "Easter", "Weihnachten", "Ostern", "Pfingsten", "Halloween", "Silvester", "Nikolaus"]

    /// CAU-306: where Apple's tagger may read a word as a place on one device and as a person on another.
    static let kindFrames = ["Brief von %@", "Treffen mit %@", "Wir fahren nach %@", "%@ hat angerufen", "In %@ war es kalt",
                             "Gruß aus %@", "Termin bei %@ am Montag", "Paket für %@ abholen"]

    /// Causabee's own English lines around a German note, as the text that leaves has them.
    static var wrapper: String { CommonSurnameWords.wrapper }

    static func lines() -> [String] {
        var lines: [String] = []
        for role in titleRoles + plainRoles {
            for word in nouns + compounds + heldOutNouns + madeUpSurnames + listSurnames + listFirstNames {
                for frame in roleFrames { lines.append(String(format: frame, role, word)) }
            }
        }
        for lead in careLeads {
            for word in nouns + compounds + heldOutNouns + madeUpSurnames + listSurnames + listFirstNames {
                for frame in careFrames { lines.append(String(format: frame, lead, word)) }
            }
            for name in madeUpSurnames.prefix(4) { lines.append("\(lead) \(name) Antrag abgeben") }
        }
        for holiday in holidays {
            for frame in greetings { lines.append(String(format: frame, holiday)) }
        }
        for word in listFirstNames + listSurnames + madeUpSurnames + madeUpTowns {
            for frame in kindFrames { lines.append(String(format: frame, word)) }
        }
        return lines
    }

    /// The texts of the probes: each line alone; inside Causabee's English lines too, the first frame of each role and care
    /// lead, the greetings and the kind frames.
    static func probes() -> [String] {
        let wrapped = Set(lines().filter { line in
            !(titleRoles + plainRoles + careLeads).contains { line.hasPrefix($0 + " ") || line.hasPrefix("Termin: \($0) ") || line.hasPrefix("Bitte \($0) ") }
                || line.hasSuffix(" morgen") || line.hasSuffix(" abgeben")
        })
        return lines().flatMap { wrapped.contains($0) ? [$0, String(format: wrapper, $0)] : [$0] }
    }
}
