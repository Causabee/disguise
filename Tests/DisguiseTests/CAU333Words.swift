import Foundation
@testable import Disguise

/// The words of CAU-333 and CAU-334 (29 Nov 2026), written before any rule was changed, on every source — what comes in
/// (mail, screenshots, photos, files and scans), notes, the chat, and tasks and dates added by hand. Every name is made
/// up, or a bare entry of the shipped lists (a surname), never a person.
enum CAU333Words {
    /// Care words as a chat or a note writes them: small, and as written.
    static let careLeads = ["kita", "hort", "reha", "pflege", "ergo", "physio", "logo", "kiga", "krippe", "tagespflege",
                            "Kita", "Hort", "Reha", "Pflege", "Kiga", "Krippe"]
    /// Bare entries of the shipped surname list: the commonest, and those that are common words too.
    static let listSurnames = ["Müller", "Kaiser", "Groß", "Klein", "Wolf", "Lange", "Bauer", "Fischer", "Weber", "Krause",
                               "Schmidt", "Becker", "Weiß", "Vogel", "Hahn", "Braun"]
    /// Roles that are no title, and `Chef`, as a slip or a note writes them before a word.
    static let plainRoles = ["Chef", "Chefin", "Arzt", "Ärztin", "Zahnarzt", "Hausarzt", "Physiotherapeutin", "Betreuer",
                             "Erzieherin", "Psychologin"]
    /// Roles that are titles too, for the other side.
    static let titleRoles = ["Anwalt", "Anwältin", "Notar", "Steuerberater", "Kollegin"]

    /// Made-up surnames with a noun's end (`-ung`, `-heit`, `-keit`, `-schaft`, `-tion`, `-ität`): the set the rules of this
    /// fix may be made from.
    static let endSurnames = ["Hartschaft", "Kaltheit", "Brennung", "Moorkeit", "Feldschaft", "Linderheit", "Quellung", "Tannkeit"]
    /// Held out: made-up surnames with a noun's end no rule of this fix is made from, read only to measure.
    static let heldOutEndSurnames = ["Kesslung", "Brakheit", "Ommerschaft", "Velkeit", "Sarnität", "Dorbung", "Wesselheit",
                                     "Gorschaft", "Rimmelung", "Pankeit", "Halverung", "Trostion"]

    /// Held out: everyday nouns with a noun's end, written after a role, no rule of this fix is made from; the cost of
    /// reading a noun's end as no proof after a plain role.
    static let heldOutEndNouns = ["Verordnung", "Bestätigung", "Erinnerung", "Mitteilung", "Krankmeldung", "Untersuchung",
                                  "Behandlung", "Freistellung", "Gelegenheit", "Krankheit", "Schwangerschaft", "Mitgliedschaft",
                                  "Operation", "Information", "Endoskopie", "Bronchitis", "Mobilität", "Zuständigkeit",
                                  "Dringlichkeit", "Terminvereinbarung", "Rechnungsprüfung", "Überweisungsbestätigung",
                                  "Impfung", "Beratung", "Kündigung", "Mahnung", "Bescheinigung", "Zahlung", "Lieferung",
                                  "Bewerbung", "Einladung", "Anfrage", "Rückmeldung", "Vereinbarung", "Abholung", "Erstattung",
                                  "Vollmachtserteilung", "Wohnungsbesichtigung", "Kostenübernahmeerklärung", "Elternversammlung"]

    static let roleFrames = ["%@ %@ morgen", "Termin: %@ %@ am Montag", "%@ %@ Do 10 Uhr"]
    static let careFrames = ["%@ %@ abgeben", "%@ %@ Do 10 Uhr", "Bitte %@ %@ mitbringen", "morgen %@ %@ anrufen"]

    static var wrapper: String { CommonSurnameWords.wrapper }

    static func lines() -> [String] {
        var lines: [String] = []
        for lead in careLeads {
            for name in listSurnames + endSurnames + heldOutEndSurnames {
                for frame in careFrames { lines.append(String(format: frame, lead, name)) }
            }
        }
        for role in plainRoles + titleRoles {
            for word in listSurnames + endSurnames + heldOutEndSurnames + heldOutEndNouns {
                for frame in roleFrames { lines.append(String(format: frame, role, word)) }
            }
        }
        return lines
    }

    /// Each line alone; the first frame of each lead inside Causabee's English lines too.
    static func probes() -> [String] {
        lines().flatMap { line in
            line.hasSuffix(" abgeben") || line.hasSuffix(" morgen") ? [line, String(format: wrapper, line)] : [line]
        }
    }
}
