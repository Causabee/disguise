import Foundation
@testable import Disguise

/// The words of the fix "a common surname written small" (28 Nov 2026), written before any rule was changed, on every
/// source — what comes in (mail, screenshots, photos, files and scans), notes, the chat, and tasks and dates added by
/// hand. The surnames are list entries only, the commonest surnames themselves, never a person; every other name is made up.
enum CommonSurnameWords {
    /// Common surnames, written small: the German commonest and a few English ones, the ones the device's dictionary
    /// knows as a word among them (`weber`, `richter`, `krause`, `winkler`, `miller`). Not those F024 holds as an old
    /// detail of a test file: no test file names them.
    static let surnames = [
        "müller", "schmidt", "schneider", "fischer", "weber", "meyer", "wagner", "becker", "schulz", "hoffmann", "schäfer",
        "bauer", "richter", "schröder", "neumann", "zimmermann", "krüger", "hofmann", "hartmann", "schmitt", "werner",
        "schmitz", "krause", "meier", "lehmann", "schmid", "schulze", "maier", "köhler", "herrmann", "könig", "walter", "mayer",
        "huber", "kaiser", "peters", "scholz", "möller", "schubert", "friedrich", "günther", "winkler", "roth", "beck",
        "lorenz", "baumann", "franke", "albrecht", "schuster", "ludwig", "böhm", "kraus", "schumacher", "krämer", "vogt",
        "jäger", "seidel", "brandt", "haas", "schreiber", "graf", "schulte", "dietrich", "ziegler", "kuhn", "pohl", "bergmann",
        "voigt", "beyer", "seifert", "hübner", "böttcher", "thiel", "ritter", "smith", "miller", "johnson", "taylor", "wilson",
    ]

    /// The surnames that are mostly everyday words, for the other side: `klein`, `wolf`, `keller`.
    static let everydaySurnames = [
        "klein", "wolf", "schwarz", "braun", "lange", "lang", "jung", "kurz", "groß", "weiß", "vogel", "hahn",
        "stein", "busch", "horn", "winter", "sommer", "keller", "brand", "sauer", "ernst", "kühn", "frank",
    ]

    /// Where a surname written small is a person: a call, a talk, a letter, a title before it.
    static let personFrames = [
        "ruf %@ an", "mit %@ gesprochen", "%@ hat geschrieben", "frag %@ wegen der miete", "%@ kommt morgen um 10",
        "bei frau %@ anrufen", "herr %@ hat angerufen", "termin bei %@ am montag", "von %@ kam die rechnung",
        "ok. tante marianne kommt um 15 uhr, %@ bringt den schlüssel", "call %@ tomorrow about the flat",
    ]

    /// Where it may be the noun: an article before it, a thing after it.
    static let nounFrames = ["der %@ auf dem feld", "den %@ fragen", "beim %@ abholen", "%@ die nudeln", "die %@ hat angerufen"]

    /// Ordinary words written small, as a chat, a note or a screenshot has them, held out: no rule of this fix is made
    /// from them, and none is on the fix's list. Nouns written small, verbs, adjectives, and words of care.
    static let heldOut = [
        "einkauf", "zahnarzt", "nebenkosten", "abrechnung", "steuer", "versicherung", "krankenkasse", "rezept", "überweisung",
        "kündigung", "vertrag", "formular", "antrag", "unterlagen", "kopie", "quittung", "beleg", "mahnung", "frist", "zählerstand",
        "strom", "gas", "wasser", "internet", "handy", "router", "fahrrad", "kinderwagen", "kindergarten", "schule", "hausaufgaben",
        "elternabend", "zeugnisse", "ferien", "urlaub", "flug", "hotel", "koffer", "pass", "ausweis", "führerschein", "parkplatz",
        "garage", "reifen", "ölwechsel", "inspektion", "tanken", "waschmaschine", "spülmaschine", "kühlschrank", "herd", "backofen",
        "staubsauger", "müll", "altpapier", "glas", "pfand", "einkaufsliste", "eier", "käse", "wurst", "gemüse", "obst", "äpfel",
        "kartoffeln", "nudeln", "linsen", "kaffee", "tee", "saft", "bier", "wein", "geburtstag", "geschenk", "party", "torte",
        "blumen", "karte", "einladung", "hochzeit", "taufe", "beerdigung", "trauerfeier", "besuch", "nachbarin", "hausmeister",
        "vermieter", "mieter", "handwerker", "elektriker", "klempner", "maler", "dachdecker", "tischler", "schlosser", "friseur",
        "bäcker", "metzger", "arzt", "ärztin", "tierarzt", "hund", "katze", "futter", "impfung", "medikamente", "tabletten",
        "blutdruck", "physio", "reha", "pflegegrad", "pflegekasse", "rollator", "brille", "hörgerät", "termin", "anruf",
        "rückruf", "nachricht", "mail", "brief", "paket", "post", "briefkasten", "schlüsseldienst", "tür", "fenster", "heizung",
        "dusche", "bad", "küche", "keller", "dachboden", "balkon", "garten", "rasen", "hecke", "baum", "laub", "schnee", "eis",
        "wichtig", "dringend", "morgen", "später", "gleich", "bald", "fertig", "erledigt", "bezahlt", "offen", "neu", "alt",
        "klein", "groß", "lang", "kurz", "billig", "teuer", "schnell", "langsam", "warm", "kalt", "müde", "krank", "gesund",
        "abholen", "bringen", "kaufen", "bezahlen", "anrufen", "schreiben", "fragen", "kochen", "putzen", "waschen", "packen",
    ]

    /// The frames of the held-out words: no person cue, a person cue, an article.
    static let heldOutFrames = ["bring %@ mit", "%@ ist wichtig", "wegen %@ nachfragen", "den %@ nicht vergessen"]

    /// Causabee's own English lines around a German note, as the text that leaves has them.
    static let wrapper = "The email is written in German. Write its to-dos in German.\n<email>\nFrom: Notiz\n%@\n</email>"

    /// The texts of the probes.
    static func probes() -> [String] {
        var texts: [String] = []
        for word in surnames + everydaySurnames {
            for frame in personFrames + nounFrames {
                let line = String(format: frame, word)
                texts.append(line)
                texts.append(String(format: wrapper, line))
            }
        }
        for word in heldOut {
            for frame in heldOutFrames {
                let line = String(format: frame, word)
                texts.append(line)
                texts.append(String(format: wrapper, line))
            }
        }
        return texts
    }
}
