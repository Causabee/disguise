import Foundation

/// F021: the vetoes, in one list, for every path — what comes in (mail, screenshots, photos, files
/// and scans), notes, the chat, and tasks and dates added by hand. Small words, titles, greetings
/// and words on the calendar list are never a person or a place alone; a small word is never one at
/// all; a title is never one. A calendar word, or any word the dictionary knows in lowercase, is a
/// name only with an anchor that a rule names.
enum Ordinary {
    static func key(_ word: String) -> String { Pseudonymizer.key(word) }

    /// Articles, prepositions, pronouns: never a name, never a part of one but a particle.
    static func isSmall(_ word: String) -> Bool { Pseudonymizer.smallWords.contains(key(word)) }

    static func isTitle(_ word: String) -> Bool { Pseudonymizer.isTitle(word) }

    /// A greeting or a closing: the old list, and `Grüßen` of `Mit freundlichen Grüßen`.
    static func isGreeting(_ word: String) -> Bool { Pseudonymizer.greetings.contains(key(word)) || ["grüßen", "grüssen"].contains(key(word)) }

    static func isCalendar(_ word: String) -> Bool { Pseudonymizer.calendarWords.contains(key(word)) }

    /// The common-word list (`Pseudonymizer.commonWords`): words that are never disguised alone.
    static func isCommon(_ word: String) -> Bool { Pseudonymizer.commonWords.contains(key(word)) }

    /// `von`, `van`, `de`, `zu`: the lowercase words a name may hold (N5's span rule).
    static let particles: Set<String> = ["von", "van", "de", "zu", "der", "den", "ten", "ter", "da", "di", "del", "du", "la", "le"]

    /// N6: the words that say what a business is. They stay readable, and alone they are no one.
    static let kindWords: Set<String> = Pseudonymizer.companyWords.union([
        "kanzlei", "praxis", "arztpraxis", "tierarztpraxis", "zahnarztpraxis", "hausverwaltung", "verwaltung",
        "krankenkasse", "pflegekasse", "kasse", "fahrdienst", "pflegedienst", "sanitätshaus", "apotheke", "werkstatt",
        "autohaus", "versicherung", "versicherungsbüro", "bank", "sparkasse", "volksbank", "stadtwerke", "bürgeramt",
        "finanzamt", "standesamt", "jobcenter", "amt", "klinik", "klinikum", "krankenhaus", "physiotherapie", "schule",
        "kita", "verein", "notar", "rechtsanwalt", "rechtsanwälte", "steuerberater", "handwerker", "malerbetrieb",
        "pharmacy", "surgery", "clinic", "hospital", "lettings", "insurance", "council", "school", "partner", "partners",
        "service", "support", "team",
        "bkk", "aok", "ikk", "hkk", "reisebüro", "fahrschule", "physiotherapiepraxis", "pflegeheim", "seniorenheim",
        // Fix, 24 Nov 2026: a matter's detail "Büro" was taken for a person.
        "büro",
        // Fix CAU-269, 27 Nov 2026: a housing company said in the chat ("Kaution von Wohnbau …") went out as said.
        "wohnbau", "wohnungsbau", "wohnungsbaugesellschaft", "baugesellschaft", "baugenossenschaft",
        "wohnungsgenossenschaft", "genossenschaft", "immobilien",
    ])

    static func isKindWord(_ word: String) -> Bool { kindWords.contains(key(word)) }

    /// What someone is to the owner, written before a name like a title (`Oma Gretl Furtkamp`,
    /// `Aunt Winifred`): no name, and no part of one.
    static let kin: Set<String> = [
        "mama", "mami", "mutti", "mutter", "papa", "papi", "vati", "vater", "oma", "omi", "opa", "opi", "tante", "onkel",
        "sohn", "tochter", "bruder", "enkel", "enkelin", "cousin", "cousine", "schwager", "schwägerin", "schwiegermutter",
        "schwiegervater", "mum", "mom", "mummy", "mother", "dad", "daddy", "father", "grandma", "grandpa", "granny", "nan",
        "aunt", "auntie", "uncle", "son", "daughter", "brother", "sister", "nephew", "niece",
    ]

    static func isKin(_ word: String) -> Bool { kin.contains(key(word)) }

    /// CAU-205: what someone does, written before a name — `Ergotherapeutin Frau Quellbach`,
    /// `Steuerberater Torvak`, `lawyer Ilka Sternwald`. It stays visible and is no part of the name:
    /// only the name is hidden. The roles that are titles (`Pseudonymizer.roles`) still guard the name
    /// after them; the others only stay out of it. Not the words that are common surnames too
    /// (`Richter`, `Gärtner`, `Schneider`, `Lehrer`): a name made of one is still a name.
    static let roles: Set<String> = Pseudonymizer.roles.union([
        "ergotherapeut", "ergotherapeutin", "physiotherapeut", "physiotherapeutin", "psychotherapeut", "psychotherapeutin",
        "therapeut", "therapeutin", "logopäde", "logopädin", "hausarzt", "hausärztin", "arzt", "ärztin", "zahnarzt", "zahnärztin",
        "kinderarzt", "kinderärztin", "frauenarzt", "frauenärztin", "facharzt", "fachärztin", "augenarzt", "augenärztin",
        "tierarzt", "tierärztin", "neurologe", "neurologin", "orthopäde", "orthopädin", "psychologe", "psychologin",
        "heilpraktiker", "heilpraktikerin", "apotheker", "apothekerin", "hebamme", "krankenschwester", "krankenpfleger",
        "krankenpflegerin", "altenpfleger", "altenpflegerin", "pflegekraft", "betreuer", "betreuerin", "sozialarbeiter",
        "sozialarbeiterin", "klassenlehrer", "klassenlehrerin", "erzieher", "erzieherin", "gutachter", "gutachterin",
        "steuerberaterin", "therapist", "physiotherapist", "lawyer", "attorney", "solicitor", "accountant", "advisor",
        "adviser", "dentist", "gp", "nurse", "carer", "caregiver", "midwife", "neighbour", "neighbor", "caretaker", "teacher",
        "counsellor", "counselor", "psychologist",
        // Fix CAU-333: `Chef Kaiser`, `Chefin Müller` went out where the tagger did not read the surname.
        "chef", "chefin",
        // Fix CAU-337: roles no list held let the surname after them out (`Chefarzt Kaiser`, `Lehrerin Sternwald`). Plain
        // roles, as `Arzt`: the word after them is a name when a shipped list says so. Not a word of the first-name list
        // (`Nanny`, `Matron`), nor a common surname (`Lehrer`, `Richter`, `Gärtner`): a name made of one is still a name. Not a
        // word 1.1.11 read as a name after a role (`Arzt Putzhilfe`).
        // Medical and care.
        "chefarzt", "chefärztin", "oberarzt", "oberärztin", "assistenzarzt", "assistenzärztin", "stationsarzt", "stationsärztin",
        "notarzt", "notärztin", "amtsarzt", "amtsärztin", "betriebsarzt", "betriebsärztin", "hautarzt", "hautärztin",
        "internist", "internistin", "chirurg", "chirurgin", "urologe", "urologin", "kardiologe", "kardiologin", "gynäkologe",
        "gynäkologin", "radiologe", "radiologin", "anästhesist", "anästhesistin", "psychiater", "psychiaterin", "osteopath",
        "osteopathin", "podologe", "podologin", "masseur", "masseurin", "sanitäter", "sanitäterin", "optiker", "optikerin",
        "hörakustiker", "hörakustikerin", "pflegefachkraft", "pflegedienstleiter", "pflegedienstleiterin", "pflegedienstleitung",
        "stationsleitung", "stationsleiter", "stationsleiterin", "pflegeberater", "pflegeberaterin", "fallmanager",
        "fallmanagerin", "haushaltshilfe", "putzfrau", "tagesmutter", "tagesvater",
        // School and childcare.
        "lehrerin", "sportlehrer", "sportlehrerin", "musiklehrer", "musiklehrerin", "mathelehrer", "mathelehrerin",
        "deutschlehrer", "deutschlehrerin", "fachlehrer", "fachlehrerin", "rektor", "rektorin", "konrektor", "konrektorin",
        "schulleiter", "schulleiterin", "schulleitung", "direktor", "direktorin", "referendar", "referendarin", "tutorin",
        "schulsozialarbeiter", "schulsozialarbeiterin", "schulbegleiter", "schulbegleiterin", "integrationshelfer",
        "integrationshelferin", "kitaleitung", "kitaleiter", "kitaleiterin", "trainerin", "professorin", "dozent", "dozentin",
        "fahrlehrer", "fahrlehrerin", "nachhilfelehrer", "nachhilfelehrerin",
        // Office and offices.
        "abteilungsleiter", "abteilungsleiterin", "teamleiter", "teamleiterin", "vorgesetzter", "vorgesetzte",
        "geschäftsführer", "geschäftsführerin", "sekretärin", "personaler", "personalerin", "berater", "beraterin",
        "kundenberater", "kundenberaterin", "bankberater", "bankberaterin", "bürgermeisterin", "pfarrerin", "richterin",
        "polizist", "polizistin", "kommissar", "kommissarin", "gerichtsvollzieher", "gerichtsvollzieherin", "mitarbeiter",
        "mitarbeiterin", "ausbilder", "ausbilderin", "assistent", "assistentin",
        // Trade.
        "elektriker", "elektrikerin", "installateur", "installateurin", "monteur", "monteurin", "dachdecker", "fliesenleger",
        "mechaniker", "mechanikerin", "friseur", "friseurin", "kosmetikerin", "postbote", "postbotin", "handwerkerin", "malerin",
        "tischlerin", "schreinerin",
        // Fix CAU-341: a role that is an adjective, in its forms.
        "sachverständige", "sachverständiger", "sachverständigen",
    ]).union(listOnlyRoles)

    /// Fix CAU-337, the review: the English roles of CAU-337. After them the word is a name only when a shipped name list
    /// holds it (`Manager Kaiser`): the everyday list is German, so an English word of work went as a name (`Manager Excel
    /// öffnen`, `Builder Pattern`: 640 of 1,600 probes). A made-up surname after them goes out, as in 1.1.16.
    static let listOnlyRoles: Set<String> = [
        "surgeon", "consultant", "physician", "paediatrician", "pediatrician", "psychiatrist", "optician", "pharmacist",
        "headteacher", "headmaster", "headmistress", "principal", "childminder", "landlady", "manager", "plumber",
        "electrician", "builder", "mechanic", "colleague", "secretary", "receptionist", "cleaner", "hairdresser", "coach",
    ]

    static func isListOnlyRole(_ word: String) -> Bool { listOnlyRoles.contains(key(word)) }

    /// Fix CAU-337, the review: English words of work and its tools that a shipped name list holds too (`Sprint`, `Login`,
    /// `Teams`): after an English role they go as written (`Coach Sprint planning`). Chosen by hand; read only there.
    static let workWords: Set<String> = [
        "sprint", "login", "logout", "teams", "slack", "jira", "trello", "asana", "notion", "zoom", "webex", "skype",
        "word", "powerpoint", "keynote", "sharepoint", "onedrive", "salesforce", "sap", "github", "gitlab", "standup",
        "retro", "demo", "pitch", "briefing", "kickoff", "offsite", "rota", "shift", "payroll", "invoice", "quote",
        "budget", "forecast", "target", "release", "backlog", "pipeline", "deploy", "build", "pattern", "review",
    ]

    static func isWorkWord(_ word: String) -> Bool { workWords.contains(key(word)) }

    /// Fix CAU-279: the short words of care for who treats someone, written before a title or a name
    /// like a role (`Ergo Frau Sternwald`, `Physio Quellbach`, on a handwritten slip). They stay visible
    /// and guard the name after them as the other roles do. Not written all in capitals: `ERGO` is an
    /// insurer's name, and is read as before (`ERGO Versicherung` is a company).
    static let careRoles: Set<String> = ["physio", "physios", "ergo", "logo", "osteo"]

    /// The review of CAU-318: the titles of nobility, which are surnames too (`Graf`, `Baron`, `Freiherr`). Right after a care
    /// word they are the name, not a title (`Kita Graf Antrag`).
    static let nobility: Set<String> = ["graf", "gräfin", "baron", "baronin", "freiherr", "freifrau", "freiin"]

    static func isNobility(_ word: String) -> Bool { nobility.contains(key(word)) }

    static func isRole(_ word: String) -> Bool { roles.contains(key(word)) || isCareRole(word) }

    /// Fix CAU-341, the review: a role, or a role in another form (`isRoleForm`), where it leads a name: it guards the name
    /// after it and stays readable. Read only where a role leads (`RuleFinder.titled`, and the role cut off a person the
    /// tagger read). Everywhere else a role form is read as in 1.1.17: alone it is hidden as any word is (`Termin mit
    /// Sonnleiter`).
    static func isRoleLead(_ word: String) -> Bool { isRole(word) || isRoleForm(word) }

    /// Fix CAU-341: the ends of German roles. A compound that ends in one, three letters or more before it, is a role
    /// (`Neurochirurg`, `Grundschullehrerin`, `Heimleiterin`, `Pflegeleitung`, `Finanzberater`). Only ends that name a person
    /// as often as a thing never: not `-helfer` (`Einschlafhelfer`), `-assistent` (`Sprachassistent`), `-manager`
    /// (`Passwortmanager`), `-verwalter`, `-trainer` (`Hometrainer`), `-kraft` (`Wasserkraft`), `-meister` (surnames end so).
    static let roleEnds = [
        "arzt", "ärztin", "chirurg", "chirurgin", "lehrer", "lehrerin", "leiter", "leiterin", "leitung", "therapeut", "therapeutin",
        "pfleger", "pflegerin", "berater", "beraterin", "psychologe", "psychologin", "psychiater", "psychiaterin", "pädagoge",
        "pädagogin", "erzieher", "erzieherin", "betreuer", "betreuerin", "sanitäter", "sanitäterin", "logopäde", "logopädin",
        "bearbeiter", "bearbeiterin", "gutachter", "gutachterin", "techniker", "technikerin", "referent", "referentin",
        "dozent", "dozentin", "trainerin",
    ]

    /// Fix CAU-341: the ladders, pipes and lines that end as a role does (`Trittleiter`, `Halbleiter`, `Tonleiter`,
    /// `Wasserleitung`, `Oberleitung`), `Begleitung` (`Schulbegleitung` is a care word), and the words a verb's particle
    /// leads (`Einleitung`, `Umleitung`, `Anleitung`, `Blitzableiter`).
    static let thingFronts: [String: [String]] = [
        "leiter": ["tritt", "steh", "feuer", "strick", "halb", "ton", "wasser", "strom", "gas", "rohr"],
        "leitung": ["wasser", "strom", "gas", "rohr", "ober", "beg"],
    ]
    static let verbParticles: [String] = ["an", "ab", "ein", "um", "zu", "über", "weiter", "durch", "aus", "her", "fort", "rück", "ver"]

    /// Fix CAU-341: a role in another form than the list holds — a plural or a case of a listed role (`Hausärzte`,
    /// `Logopäden`, `Erzieherinnen`, `Kollegen`), or a compound of a role's end (`roleEnds`), and of these the plural too
    /// (`Kinderärzte`, `Projektleiterinnen`). Where it leads a name (`isRoleLead`), as `Arzt` does: the surname after it is
    /// hidden, the role stays readable; elsewhere it is read as in 1.1.17. The compound needs a role's front (`isRoleFront`). Never a
    /// word of the shipped first-name or surname list, nor a common surname: a name made so is still a name; a list that
    /// cannot be read says no role. Not the ladders and pipes (`thingFronts`). Shipped lists only, the same on every device.
    static func isRoleForm(_ word: String) -> Bool {
        let lower = key(word)
        guard lower.count >= 5, !roles.contains(lower), word.first?.isLetter == true else { return false }
        var forms = [lower]
        for (end, cut) in [("innen", 3), ("en", 2), ("en", 1), ("n", 1), ("e", 1)] where lower.hasSuffix(end) {
            forms.append(String(lower.dropLast(cut)))
        }
        forms = forms.map { $0.hasSuffix("ärzte") ? String($0.dropLast(5)) + "arzt" : $0 }
        guard forms.contains(where: { roles.contains($0) || isRoleCompound($0) }) else { return false }
        let written = lower.prefix(1).uppercased() + lower.dropFirst()
        let lists = NameKnowledge.shared
        return lists.isFirstName(written) == false && lists.isSurname(written) == false
            && lists.isSurname(written.replacingOccurrences(of: "ß", with: "ss")) == false && !isCommonSurname(written)
    }

    /// The roles of the list that end in a role's end (`hausarzt`, `schulleiter`, `krankenpfleger`): their fronts make a
    /// compound a role (`haus`, `schul`, `kranken`), and they are ends themselves (`Kinderkrankenpfleger`).
    static let compoundRoles: [String] = roles.filter { role in roleEnds.contains { role.hasSuffix($0) && role.count >= $0.count + 3 } }.sorted()
    static let roleFronts: Set<String> = Set(compoundRoles.flatMap { role in
        roleEnds.filter { role.hasSuffix($0) && role.count >= $0.count + 3 }.map { String(role.dropLast($0.count)) }
    }).union(["neuro", "filial"])

    /// Fix CAU-341, the review: a compound of a role's end (or of a listed role) is a role only when its front is a role's
    /// front (`haus`, `kinder`, `schul`, `neuro`), an everyday word of the shipped lists with or without a link (`Bau`,
    /// `Heim`, `Pflege`, `Klassen`, `Finanz`), or an everyday word before a role's front (`Grund·schul·lehrerin`). A made-up
    /// surname with a role's end has no such front (`Sonnleiter`, `Mitterleiter`, `Gruberleiter`) and stays a name.
    private static func isRoleCompound(_ lower: String) -> Bool {
        if let thing = ["leitung", "leiter"].first(where: { lower.hasSuffix($0) }) {
            let front = String(lower.dropLast(thing.count))
            if thingFronts[thing]?.contains(where: { front.hasSuffix($0) }) == true { return false }
            if verbParticles.contains(where: { front.hasSuffix($0) }) { return false }
        }
        return (roleEnds + compoundRoles).contains { end in
            lower.hasSuffix(end) && lower.count >= end.count + 3 && isRoleFront(String(lower.dropLast(end.count)))
        }
    }

    private static func isRoleFront(_ front: String) -> Bool {
        guard front.count >= 3 else { return false }
        if roleFronts.contains(front) || isEverydayFront(front) { return true }
        return roleFronts.contains { part in
            part.count >= 4 && front.hasSuffix(part) && front.count >= part.count + 3 && isEverydayFront(String(front.dropLast(part.count)))
        }
    }

    private static func isEverydayFront(_ front: String) -> Bool {
        ["", "s", "n", "en", "es"].contains { link in
            // A link cut leaves four letters or more: `Wie·s` is no front (`Wiesleiter`).
            guard front.hasSuffix(link), front.count >= link.count + (link.isEmpty ? 3 : 4) else { return false }
            let stem = String(front.dropLast(link.count))
            let written = stem.prefix(1).uppercased() + stem.dropFirst()
            // The shipped everyday list, not the 50,000 words: those hold verbs and short forms (`wies`, `Wiesleiter`).
            return NameKnowledge.shared.isEveryday(written) == true || EverydayNouns.contains(written)
        }
    }

    static func isCareRole(_ word: String) -> Bool { careRoles.contains(key(word)) && !isShouted(word) }

    /// Fix CAU-286: the ordinary words of care and health — the short names of a therapy or a place of
    /// care (`Reha`, `Pflege`, `Kita`, `Hort`) — and the aids (`Rollator`, `Rollstuhl`, `Hörgerät`). No
    /// list held `Physio`, `Osteo`, `Rollator` or `Kiga`, so a dictionary that did not know them took them for
    /// names; Apple's tagger read `Reha` and `Hort` as places, `Rolli` as a person; and `Ergo`, `Reha`, `Hort`
    /// and `Kita` are on the shipped first-name lists. Now they are never a name or a place alone, on any
    /// device; after a title they are a name still (`Herr Reha`). Weighed against the surname list: none of
    /// them is a common surname there (`Hort`, `Rolli`, `Krücken`, `Massage`, `Kur` are rare ones, `Reha` a
    /// first name, mostly Turkish); a person so named is hidden with a title, or beside a first name. Not
    /// written all in capitals, as a company writes its name (`ERGO`).
    static let careWords: Set<String> = careRoles.union([
        "reha", "pflege", "kita", "kitas", "hort", "kiga", "krippe", "ogs", "tagespflege", "nachtpflege", "kurzzeitpflege",
        "verhinderungspflege", "hospiz", "kur", "massage", "lymphdrainage", "krankengymnastik", "podologie", "fußpflege",
        "ergotherapie", "physiotherapie", "logopädie", "psychotherapie", "dialyse", "chemo", "frühförderung", "schulbegleitung",
        "hausnotruf", "rehasport", "sozialstation",
        "rollator", "rollatoren", "rollstuhl", "rollstühle", "rolli", "rollis", "hörgerät", "hörgeräte", "gehstock", "gehhilfe",
        "gehhilfen", "krücke", "krücken", "gehstützen", "unterarmgehstützen", "pflegebett", "treppenlift", "badelift",
        "badewannenlift", "duschstuhl", "duschhocker", "toilettenstuhl", "toilettensitzerhöhung", "inkontinenzmaterial",
        "windeln", "einlagen", "brille", "prothese", "orthese", "bandage", "kompressionsstrümpfe", "inhalator",
        "sauerstoffgerät", "notrufknopf", "blutzuckermessgerät", "blutdruckmessgerät", "pflegehilfsmittel", "hilfsmittel",
    ])

    /// Fix CAU-299: the nouns of set phrases right after `zu` or `nach` — `zu Hause`, `nach Hause`, `von zu
    /// Hause`, `zu Bett`, `zu Recht`, `zu Tisch`. There they are never a name or a place: in the owner's own
    /// question Apple's tagger read `Hause` of `Wir sind zu Hause` as a person, and the typed question keeps
    /// the tagger's lone guess. After a title they are a name still (`Herr Hause`).
    static let phraseNouns: [String: Set<String>] = [
        "zu": ["hause", "haus", "fuß", "fuss", "ende", "besuch", "gast", "mittag", "abend", "bett", "hilfe", "recht", "tisch"],
        "nach": ["hause", "haus"],
    ]

    static func isPhraseNoun(_ word: String, after before: String) -> Bool {
        phraseNouns[key(before)]?.contains(key(word)) == true && word.first?.isUppercase == true && !isShouted(word)
    }

    /// A care word or an aid (CAU-286), as written. Fix CAU-301: in capitals too (`REHA Antrag`, `PFLEGE`, as a
    /// form or a slip writes them), but not `ERGO`, the insurer's name, read as before (`ERGO Versicherung`, `ERGO AG`).
    static func isCare(_ word: String) -> Bool {
        careWords.contains(key(word)) && !(isShouted(word) && key(word) == "ergo")
    }

    /// Written all in capitals, as a company writes its name: `ERGO`.
    static func isShouted(_ word: String) -> Bool {
        word.count >= 2 && word == word.uppercased() && word != word.lowercased()
    }

    /// Fix, 28 Nov 2026: the word right after a role that is no title (`Arzt`, `our neighbour`), with no
    /// title between, is a name when it is written with a capital and is a first name, a surname the
    /// list holds, or no everyday word: `Arzt Sternwald`, `Our neighbour Bauer`. The surname list wins
    /// over the everyday words (`Arzt Koch`). An everyday noun no list holds as a name goes as written
    /// (`Arzt Termin`), and so does a word written small (CAU-258, the owner's choice a). The lists
    /// ship with the package, so every device answers the same; one that cannot be read hides.
    static func isNameAfterRole(_ word: String, firstName: Bool, opinion: SecondOpinion) -> Bool {
        guard word.first?.isUppercase == true, word.count >= 2, !isSmall(word), !isTitle(word), !isGreeting(word), !isCalendar(word),
              !isDay(word), !isHoliday(word), !isKindWord(word), !isKin(word), !isEveryone(word), !isRole(word) else { return false }
        if firstName || opinion.isSurnameAfterRole(word) { return true }
        // Fix CAU-301: an everyday noun of what Causabee holds, rarer than the shipped list's words (`Physio
        // Zuzahlung`, `Arzt Gutschein`, `Ergo Erstgespräch`), goes as written. The first-name and surname lists still win.
        // Fix CAU-333: a noun's end alone lets no word out here, as after a title role or a care word since CAU-318:
        // made-up surnames end so too (`Arzt Hartschaft`). An everyday noun of the shipped everyday list goes as written
        // still (`Arzt Verordnung`), by the line below.
        if EverydayNouns.contains(word) { return false }
        // A word of the common list (`Groß`) no surname list holds goes as written.
        return !isCommon(word) && opinion.isEveryday(word) != true
    }

    /// The review of CAU-279: a day, its short form, a month or a near day is never a name after a role
    /// (`Physio Do 10:00`, `Ergo heute 15 Uhr`, `Arzt Mo`). The calendar list adds the short days and the
    /// near days only here: elsewhere `Mo`, `So` and `Heute` are read as before.
    static let days: Set<String> = Pseudonymizer.calendarWords.union([
        "mo", "di", "mi", "do", "fr", "sa", "so", "heute", "morgen", "gestern", "übermorgen", "vorgestern",
        "today", "tomorrow", "yesterday", "tonight", "mär", "mrz", "jänner",
    ])

    static func isDay(_ word: String) -> Bool { days.contains(key(word.hasSuffix(".") ? String(word.dropLast()) : word)) }

    /// Fix CAU-264: the holidays. Never a person or a place alone, and never a name after a role (`Call
    /// Mum about Christmas`: Apple's tagger read `Christmas` as a place, and the first-name and surname lists
    /// hold it); after a title they are a name still (`Mr Christmas`). Not `Nikolaus` and `Silvester`: first names as
    /// often (`Hallo Silvester,`, the review).
    static let holidays: Set<String> = [
        "christmas", "xmas", "easter", "halloween", "thanksgiving", "weihnachten", "weihnacht", "ostern", "pfingsten",
        "neujahr", "heiligabend", "karfreitag", "ostersonntag", "ostermontag", "pfingstmontag", "fronleichnam",
        "allerheiligen", "fasching", "karneval", "fastnacht", "advent",
    ]

    static func isHoliday(_ word: String) -> Bool { holidays.contains(key(word)) }

    /// Fix CAU-264, the review: plain nouns the shipped surname list holds too, chosen one by one — things, not people,
    /// and none of them mainly a name. Written small after an article they are the noun (`bring den kuchen mit`). Never
    /// a surname that is mainly a name (`Müller`, `Schmidt`, `Schulz`, `König`), nor one that is also a first name.
    static let surnameNouns: Set<String> = [
        "kuchen", "krone", "brücke", "kurs", "frist", "tape", "mandat", "fieber", "puls", "hecke", "schwindel", "nadel",
        "kanne", "pfanne", "mantel", "stuhl", "senf", "honig", "zucker", "butter", "milch", "brot",
    ]

    static func isSurnameNoun(_ word: String) -> Bool { surnameNouns.contains(key(word)) }

    /// Fix, 28 Nov 2026: the commonest surnames, chosen by hand from the German counts of bearers (the first hundred or
    /// so) and a few English ones, each on the shipped surname list. Written small they stay hidden wherever they stand,
    /// article or not (`ruf weber an`, `richter hat geschrieben`, `der bauer auf dem feld`): a word that is mainly a name.
    /// The device's dictionary knew some as a word (`weber`, `richter`, `krause`, `winkler`, `koch`, `miller`), so they went
    /// out on one device and not on another; the shipped surname list carries no count of bearers, so the cut is this list.
    /// Not the surnames that are mostly everyday words (`klein`, `wolf`, `keller`, `lange`, `ernst`, `frank`, `allen`,
    /// `moore`): they are read as before. Not the chosen plain nouns (`surnameNouns`).
    static let commonSurnames: Set<String> = [
        "müller", "schmidt", "schneider", "fischer", "weber", "meyer", "wagner", "becker", "schulz", "hoffmann", "schäfer",
        "koch", "bauer", "richter", "schröder", "neumann", "zimmermann", "krüger", "hofmann", "hartmann", "schmitt", "werner",
        "schmitz", "krause", "meier", "lehmann", "schmid", "schulze", "maier", "köhler", "herrmann", "könig", "walter", "mayer",
        "huber", "kaiser", "peters", "scholz", "möller", "schubert", "friedrich", "günther", "berger", "winkler", "roth",
        "beck", "lorenz", "baumann", "franke", "albrecht", "schuster", "simon", "ludwig", "böhm", "kraus", "martin",
        "schumacher", "krämer", "vogt", "jäger", "otto", "seidel", "heinrich", "brandt", "haas", "schreiber", "schulte",
        "dietrich", "ziegler", "kuhn", "pohl", "bergmann", "thomas", "voigt", "arnold", "wolff", "pfeiffer", "lindner",
        "hansen", "beyer", "seifert", "hübner", "kroll", "böttcher", "thiel", "wendt", "wenzel", "ritter", "franz",
        "kirchner", "lutz", "nowak", "gebhardt", "schütz", "jansen", "kunz", "marx", "lohmann", "köster", "scherer",
        "smith", "johnson", "williams", "jones", "miller", "wilson", "taylor", "anderson", "jackson", "harris", "thompson",
        "robinson", "lewis", "scott", "adams", "nelson", "campbell", "mitchell", "roberts", "phillips", "evans", "collins",
        "edwards", "stewart", "morris", "murphy", "peterson", "kelly", "richardson", "watson", "bennett", "hughes",
        "davis", "garcia", "martinez",
    ]

    static func isCommonSurname(_ word: String) -> Bool { commonSurnames.contains(key(word)) && !isSurnameNoun(word) }

    /// The articles and pronouns before a noun, and the ends of towns' names, as the rules read them: for the last look (CAU-264).
    static var articles: Set<String> { RuleFinder.Reading.articles }
    static var townEnds: [String] { RuleFinder.townEnds }

    /// Fix CAU-301: an everyday noun: on the everyday nouns of what Causabee holds (`EverydayNouns`), or
    /// with a noun's end no name has (`RuleFinder.nounEnds`, `RuleFinder.caseEnds`: `-ung`, `-heit`,
    /// `-schaft`, `-gebühr`), three letters or more before it; not `-ose` and `-nis`, which names end in too
    /// (`Lindenrose`). Shipped lists only: the same on every device.
    static func isEverydayNoun(_ word: String) -> Bool {
        if EverydayNouns.contains(word) { return true }
        let lower = word.lowercased()
        let ends = (RuleFinder.nounEnds + RuleFinder.caseEnds).filter { !["ose", "nis"].contains($0) }
        return ends.contains { lower.hasSuffix($0) && lower.count >= $0.count + 3 }
    }

    /// Everyone greeted at once: "Sehr geehrte Damen und Herren", "Ladies and Gentlemen". No one
    /// alone, and no part of a name (fix, 24 Nov 2026: "Herren" was taken for a person).
    static let everyone: Set<String> = ["damen", "herren", "ladies", "gentlemen"]

    static func isEveryone(_ word: String) -> Bool { everyone.contains(key(word)) }

    /// `Familie`, `Fräulein`: before a name they anchor it as a title does (`Familie Herren`), though
    /// they are kept out of the stand-in's title (the reviewer, 24 Nov 2026).
    static func anchorsLikeTitle(_ word: String) -> Bool { ["familie", "fräulein", "frl", "frl."].contains(key(word)) }

    /// Fix CAU-278: the words of set phrases after `in`, `aus`, `nach`, `bei` that the shipped everyday
    /// list does not hold, so they go as written there and are no town: English ones (`in Time`, `in
    /// Touch`: the list is German), and German ones the list leaves out, rarer than its 30,000 words or
    /// first names too (`in Person`, `in Kraft`, `in Bar`, `nach Plan`, `in Teilzeit`); and the apps a
    /// source is read in (`in Outlook`, `bei PayPal`), which name no one.
    static let setPhrases: Set<String> = [
        "time", "touch", "advance", "person", "general", "fact", "case", "order", "charge", "mind", "detail", "brief",
        "total", "writing", "progress", "future", "love", "trouble", "town", "bed", "front", "line", "place", "hand", "use",
        "question", "stock", "practice", "short", "particular", "addition", "return", "response", "private",
        "public", "common", "turn", "part", "effect", "full", "transit", "office", "school", "hospital",
        "kraft", "bar", "plan", "kur", "kurzarbeit", "teilzeit", "vollzeit", "textform", "schriftform", "rücksprache",
        "kulanz", "dienstschluss", "glatteis", "pfingsten", "silvester",
        "outlook", "gmail", "excel", "google", "paypal", "telegram", "instagram", "dropbox", "zoom", "safari", "chrome",
    ]

    static func isSetPhrase(_ word: String) -> Bool { setPhrases.contains(key(word)) }

    /// An id of a letter or two and digits — `X1`, `M2`, `T14` — written before a word: no part of a name.
    static func isID(_ word: String) -> Bool { word.wholeMatch(of: /[A-Z]{1,2}[0-9]+/) != nil }

    /// The words that stand before a person: prepositions, and asking, telling, calling (L1, and the
    /// second pass's words written small, CAU-258).
    static let beforePerson: Set<String> = [
        // Not `und`, `and`, `an`, `for`: they stand before ordinary words as often (`and set up`).
        "bei", "mit", "von", "für", "zu", "frag", "frage", "fragt", "sag", "sage", "sagt", "ruf", "rufe", "schreib",
        "schreibe", "grüß", "grüße", "hat", "hast", "meint", "ask", "tell", "call", "ring", "text",
    ]

    /// How a street's name ends (N4, and the second pass's words written small, CAU-258).
    static let streetEnds = ["straße", "strasse", "str", "weg", "allee", "platz", "gasse", "damm", "ufer", "ring", "chaussee", "steig",
                             "pfad", "stieg", "wall", "graben", "markt", "promenade", "zeile", "twiete", "kai", "lane", "road", "street"]

    /// Never a person or a place alone, on any path, typed or not. A role neither (fix, 28 Nov 2026:
    /// `Arzt` alone went out as `[Person A]`, and `Arzt Ilka` as one person, role and all).
    static func neverAlone(_ word: String) -> Bool {
        isSmall(word) || isTitle(word) || isGreeting(word) || isCalendar(word) || isCommon(word) || isKindWord(word) || isKin(word)
            || isEveryone(word) || isRole(word) || isCare(word) || isHoliday(word)
    }

    /// The lowercase test: does the dictionary know the word written small? An ordinary German
    /// noun it knows that way („treffen“, „fragen“, „hecke“); a name it does not („sonja“). Nil when
    /// the device has no dictionary: then nothing is said, and the candidate is kept — it fails
    /// toward hiding.
    static func knowsLower(_ word: String, words: any WordKnowledge) -> Bool? {
        words.knows(word.lowercased())
    }

    /// The lowercase test in the text's own language (N8): a German text asks the German dictionary,
    /// an English one the English. `thore` is a German word and `ada` an English one; neither is
    /// asked of a text in the other language.
    static func knowsLower(_ word: String, words: any WordKnowledge, language: String?) -> Bool? {
        guard let language else { return knowsLower(word, words: words) }
        return words.knows(word.lowercased(), language: language)
    }

    /// Known as written, in German or English. Nil without a dictionary.
    static func knows(_ word: String, words: any WordKnowledge) -> Bool? {
        words.knows(word)
    }
}
