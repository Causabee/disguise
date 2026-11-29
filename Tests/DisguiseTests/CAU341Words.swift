import Foundation
@testable import Disguise

/// The words of CAU-341 and CAU-342 (29 Nov 2026), written before any rule was changed, on every source — what comes in
/// (mail, screenshots, photos, files and scans), notes, the chat, and tasks and dates added by hand. Every name is made
/// up, or a bare entry of the shipped lists (a surname), never a person.
enum CAU341Words {
    // MARK: CAU-341 · roles in other forms: plurals and compounds

    /// The role forms the issue names (and CAU-337's held-out roles): plurals and compounds of roles 1.1.17 holds or does
    /// not. The words the fix is made from.
    static let buildRoles = [
        "Hausärzte", "Zahnärztinnen", "Logopäden", "Erzieherinnen", "Neurochirurg", "Kinderchirurgin", "Grundschullehrerin",
        "Klassenleiterin", "Schulpsychologin", "Heimleiterin", "Filialleiterin", "Bauleiter", "Pflegeleitung",
        "Sachverständiger", "Ergotherapeuten", "Hausmeisterin", "Nachbarin", "Betreuerin",
    ]

    /// Held out: role forms of the same kinds no rule of this fix is made from, read only to measure.
    static let heldOutRoles = [
        "Kinderärzte", "Augenärztinnen", "Fachärzte", "Tierärztinnen", "Zahnärzte", "Stationsärzte", "Oberärzte",
        "Hausärztinnen", "Physiotherapeuten", "Psychotherapeutinnen", "Logopädinnen", "Kieferchirurg", "Unfallchirurgin",
        "Herzchirurg", "Gymnasiallehrer", "Realschullehrerin", "Förderschullehrerin", "Englischlehrerin", "Kunstlehrer",
        "Lehrerinnen", "Klassenlehrerinnen", "Fahrlehrerinnen", "Kursleiterin", "Projektleiter", "Gruppenleiterin",
        "Wohnbereichsleitung", "Praxisleitung", "Einrichtungsleitung", "Hortleitung", "Marktleiter", "Werkstattleiter",
        "Bereichsleiterin", "Schulleiterinnen", "Kinderkrankenpfleger", "Intensivpflegerin", "Finanzberater",
        "Schuldnerberaterin", "Rentenberater", "Ernährungsberaterin", "Pflegeberaterinnen", "Familientherapeutin",
        "Musiktherapeutin", "Sprachtherapeut", "Kinderpsychologin", "Kinderpsychiater", "Psychiaterinnen", "Sozialpädagogin",
        "Heilpädagoge", "Kinderpflegerin", "Notfallsanitäter", "Rettungssanitäterin", "Erziehern", "Betreuerinnen",
        "Sachbearbeiterinnen", "Gutachterinnen", "Sachverständige", "Zahntechniker", "Datenschutzbeauftragte",
    ]

    /// Ordinary nouns that end as a role does: ladders and pipes, a scale, an introduction. The guard the fix is made from.
    static let buildThings = [
        "Trittleiter", "Stehleiter", "Feuerleiter", "Strickleiter", "Halbleiter", "Tonleiter", "Wasserleitung",
        "Stromleitung", "Gasleitung", "Rohrleitung", "Bedienungsanleitung", "Einleitung", "Umleitung", "Weiterleitung",
        // Found on the shipped everyday list by the rule's first draft.
        "Oberleitung", "Begleitung", "Schulbegleitung",
    ]

    /// Held out: ordinary nouns of the same ends, read only to measure what a rule of role ends would read as a role.
    static let heldOutThings = [
        "Teleskopleiter", "Aluleiter", "Bockleiter", "Anlegeleiter", "Hühnerleiter", "Wärmeleiter", "Blitzableiter",
        "Abwasserleitung", "Gebrauchsanleitung", "Fernwärmeleitung", "Zuleitung", "Bauanleitung", "Datenleitung",
        "Telefonleitung", "Hauptleitung", "Druckleitung", "Heizungsleitung", "Ableitung", "Standleitung", "Spielanleitung",
        "Kupferleitung", "Glasfaserleitung", "Hochspannungsleitung", "Trinkwasserleitung", "Erdleitung", "Kaltwasserleitung",
        "Warmwasserleitung", "Sprossenleiter", "Dachleiter", "Schiebeleiter",
    ]

    /// Made-up surnames, and bare entries of the shipped surname list, after a role.
    static let madeUpSurnames = ["Sternwald", "Quellbach", "Torvak", "Brenning", "Hallweger", "Dellbrügge"]
    static let listSurnames = ["Kaiser", "Groß", "Wolf", "Hollenbach"]

    static let roleFrames = ["%@ %@ morgen", "Termin: %@ %@ am Montag"]
    /// A role form stays a word where it stands alone, and a name after a title stays one.
    static let roleAloneFrames = ["Die %@ hat angerufen", "Herr %@ kommt morgen"]

    /// What stands after an ordinary noun of a role's end in a note: everyday words, a day.
    static let thingFollowers = ["Reparatur", "Keller", "Baumarkt", "Montag", "Angebot", "Rechnung"]
    static let thingFrames = ["%@ %@ morgen"]

    // MARK: The review of CAU-341 · made-up surnames that end in a role's end

    /// Made-up surnames on no shipped list that end as a role does (`Sonnleiter`): one or two for each end, a few with an
    /// everyday word in front (`Bergleiter`). Wherever they stand they are hidden at least as in 1.1.17.
    static let roleEndSurnames = [
        "Sonnleiter", "Mitterleiter", "Wiesleiter", "Gruberleiter", "Bergleiter", "Hesselleitung", "Kornleitung", "Hollpfleger",
        "Waldpfleger", "Ostberater", "Wendberater", "Steinarzt", "Kellarzt", "Tollärztin", "Ammerlehrer", "Stadlehrer",
        "Brucklehrerin", "Pellchirurg", "Wendtherapeut", "Moorerzieher", "Haldbetreuer", "Fennsanitäter", "Kressgutachter",
        "Vohltechniker", "Gaulreferent", "Mirdozent", "Lindpsychologe", "Raupädagoge", "Rottbearbeiter", "Kesstrainerin",
        "Hirschberater", "Feldleiter",
    ]

    /// Where a surname stands alone in a note: after mit, für, bei, von, at a line's start, after a title, a first name, a
    /// care word or a role.
    static let surnameFrames = ["Termin mit %@ am Montag", "Brief von %@", "Es geht bei %@ weiter.", "Rechnung für %@ morgen",
                                "%@ hat angerufen", "Gruß, %@", "Frau %@ kommt morgen", "Ilka %@ ruft an", "Kita %@ morgen",
                                "Arzt %@ morgen"]

    // MARK: CAU-342 · a made-up surname on no list after mit, für, bei, von

    static let preps = ["mit", "für", "bei", "von"]
    static let prepFrames = ["Termin %@ %@ morgen", "Es geht %@ %@ weiter."]

    /// Made-up surnames, on no shipped list (the test checks it): the set a rule would be made from.
    static let buildMadeUp = [
        "Sternwald", "Quellbach", "Torvak", "Brenning", "Hallweger", "Dellbrügge", "Ellerbrock", "Hassenkamp", "Wittenborg",
        "Morlinger", "Ruppertsmann", "Tiefenbacher", "Grauberg", "Kellmann", "Ostenfeld", "Wernstein", "Lorbach", "Haldorf",
    ]

    /// Held out: other made-up surnames, German-sounding and not, read only to measure.
    static let heldOutMadeUp = [
        "Sternfeld", "Brockhoff", "Heidmann", "Quirnbach", "Talberger", "Wendelstein", "Morgenroth", "Fallersleben",
        "Gründemann", "Hollerath", "Kesselring", "Lindwurm", "Marquardsen", "Nettelbeck", "Ortlepp", "Pellwitz", "Quandtmeier",
        "Rabenhorst", "Schönwälder", "Tannhuber", "Ulbrichter", "Vossberg", "Wallhäuser", "Zellhofer", "Achternbusch",
        "Birkenfels", "Dornacher", "Eschwald", "Finkbeiner", "Gollwitzer", "Hagelstein", "Irmscher", "Jungblut",
        "Kraftsdorf", "Lessmöllmann", "Mertenskötter", "Nolting", "Oberwinkler", "Prellberg", "Riedmüller", "Sandkühler",
        "Uhlenbrock", "Vierling", "Wiesmayer", "Zirnstein", "Brakovic", "Torvanen", "Elsiro", "Morandi",
    ]

    /// Held out: everyday nouns of what Causabee holds with the ends a made-up surname has (`-feld`, `-berg`, `-mann`,
    /// `-wald`, `-bach`, `-hof`, `-stein`): what a rule of surname ends would hide after mit, für, bei, von.
    static let heldOutEndNouns = [
        "Eingabefeld", "Suchfeld", "Datumsfeld", "Textfeld", "Pflichtfeld", "Spielfeld", "Umfeld", "Vorfeld", "Arbeitsfeld",
        "Aufgabenfeld", "Kornfeld", "Rapsfeld", "Fußballfeld", "Kraftfeld", "Tätigkeitsfeld", "Wäscheberg", "Papierberg",
        "Schuldenberg", "Eisberg", "Weinberg", "Aktenberg", "Müllberg", "Fachmann", "Schneemann", "Ehemann", "Hausmann",
        "Kaufmann", "Feuerwehrmann", "Weihnachtsmann", "Seemann", "Strohmann", "Mischwald", "Nadelwald", "Stadtwald",
        "Laubwald", "Regenwald", "Bergwald", "Wildbach", "Mühlbach", "Gebirgsbach", "Bauernhof", "Hinterhof", "Friedhof",
        "Schulhof", "Bahnhof", "Innenhof", "Gasthof", "Grabstein", "Nierenstein", "Gallenstein", "Pflasterstein",
        "Ziegelstein", "Meilenstein", "Grundstein", "Zahnstein", "Backstein", "Kalkstein", "Spielberg", "Hamburg",
        "Dachboden", "Sternberg", "Eckstein", "Schlussstein",
    ]

    /// Held out: everyday and health nouns after mit, für, bei, von with no surname end, as CAU-336 measured them.
    static var heldOutNouns: [String] { CAU337Words.heldOutNouns + CAU337Words.heldOutHealthWords }

    // MARK: The probes

    static var wrapper: String { CommonSurnameWords.wrapper }

    static func roleLines() -> [String] {
        var lines: [String] = []
        for role in buildRoles + heldOutRoles {
            for name in madeUpSurnames + listSurnames {
                for frame in roleFrames { lines.append(String(format: frame, role, name)) }
            }
            for frame in roleAloneFrames { lines.append(String(format: frame, role)) }
        }
        for thing in buildThings + heldOutThings {
            for word in thingFollowers + madeUpSurnames.prefix(2) + listSurnames.prefix(2) {
                for frame in thingFrames { lines.append(String(format: frame, thing, word)) }
            }
        }
        return lines
    }

    static func prepLines() -> [String] {
        var lines: [String] = []
        for prep in preps {
            for word in buildMadeUp + heldOutMadeUp + heldOutEndNouns + heldOutNouns {
                for frame in prepFrames { lines.append(String(format: frame, prep, word)) }
            }
        }
        return lines
    }

    static func surnameLines() -> [String] {
        roleEndSurnames.flatMap { name in surnameFrames.map { String(format: $0, name) } }
    }

    /// Each line alone; the role lines' first frame inside Causabee's English lines too; the made-up surnames of a role's end
    /// alone and inside them.
    static func probes() -> [String] {
        roleLines().flatMap { line in line.hasSuffix(" morgen") ? [line, String(format: wrapper, line)] : [line] } + prepLines()
            + surnameLines().flatMap { [$0, String(format: wrapper, $0)] }
    }
}
