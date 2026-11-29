import Foundation

/// F042 · Hide private people, not the world (disguise 1.2.0). What the rules were sure of: this find is an
/// organisation, a place, or a company's own number. A person is never placed, and nothing the tagger alone read
/// as an organisation is placed; a place is, whatever found it, unless its word is a first name of the shipped list.
public enum Placed: String, Codable, Sendable, CaseIterable {
    case organisation
    case place
    case serviceNumber = "service_number"
    /// The rules looked, in its context, and were not sure: hidden, and never placed again by the name alone.
    case unsure
}

/// F042: the stance. Off, the disguise hides exactly as 1.1.18 did: every find is hidden until the owner turns it
/// off. On, a placed entry goes as written unless the owner said "keep private" (an explicit `on` in the list's
/// switches); every person, every other number, every private address and every name the rules are not sure of
/// is hidden as before. The app sets it once the owner has confirmed the one-time sort, on that device only.
public enum Stance {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var on = false

    /// Set by tests only, for one run: the stance as if the app had set it.
    @TaskLocal public static var override: Bool?

    public static var isOn: Bool {
        if let override { return override }
        lock.lock(); defer { lock.unlock() }
        return on
    }

    /// The app's word: the owner confirmed the sort on this device (or the list was empty).
    public static func set(_ value: Bool) {
        lock.lock(); on = value; lock.unlock()
    }

    /// The hashes of the names the owner (or the list itself, after a delete) said "on" for: hidden, whatever
    /// the rules placed (`Mapping.hashed`).
    public static func kept(_ switches: [String: Pseudonymizer.Mapping.Switch]?) -> Set<String> {
        Set((switches ?? [:]).filter { $0.value.state == .on }.keys)
    }

    /// The one rule, read in `Pseudonymizer.init(_ mapping:)`, in `learn` and `learnAdmitted`, and in `hidden`, so a
    /// name met for the first time in a send follows it in that very send: does this whole go out as written?
    /// Only with the stance on, only a whole that is placed, and only when no "on" of the owner stands on it or on
    /// the row it is a way of writing.
    public static func writes(_ entry: Pseudonymizer.Entry, switches: [String: Pseudonymizer.Mapping.Switch]?) -> Bool {
        writes(entry, kept: kept(switches))
    }

    public static func writes(_ entry: Pseudonymizer.Entry, kept: Set<String>) -> Bool {
        guard isOn, entry.partOf == nil, let placed = entry.placed, placed != .unsure else { return false }
        if kept.contains(Pseudonymizer.Mapping.hashed(entry.original)) { return false }
        if let row = entry.formOf, kept.contains(Pseudonymizer.Mapping.hashed(row)) { return false }
        return true
    }
}

/// F042: what a name is, read by the package's own rules and lists, the same on every device. The sort of the
/// old list, a matter's card and the look-up's guard ask here, so the app holds no second list.
public enum Placing {
    nonisolated(unsafe) private static var cache: [String: Placed?] = [:]
    private static let lock = NSLock()

    /// The insurers' own short names, which stand alone in a line ("hkk", "AOK"): an organisation.
    static var insurers: Set<String> { TradeWords.bodies }

    /// What an entry is: what was kept with it, or, for an entry from before 1.2.0, what the rules say of its name alone;
    /// nil when the rules were not sure.
    public static func resolved(_ placed: Placed?, _ name: String, kind: Entity.Kind) -> Placed? {
        if let placed { return placed == .unsure ? nil : placed }
        return of(name, kind: kind)
    }

    /// What the rules say of a name alone: they run over the name with no tagger, and the one find that covers it
    /// decides. Nothing is sent and nothing is looked up.
    public static func of(_ name: String, kind: Entity.Kind) -> Placed? {
        let text = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 2 else { return nil }
        let key = kind.rawValue + "|" + text
        lock.lock()
        if let known = cache[key] { lock.unlock(); return known }
        lock.unlock()
        let placed = read(text, kind: kind)
        lock.lock(); cache[key] = placed; lock.unlock()
        return placed
    }

    private static func read(_ text: String, kind: Entity.Kind) -> Placed? {
        switch kind {
        case .place:
            return isPlaceWord(text, opinion: SecondOpinion()) ? .place : nil
        case .phone:
            return Numbers.isService(text) ? .serviceNumber : nil
        case .organization, .person:
            if Pseudonymizer.words(text).count == 1, insurers.contains(Pseudonymizer.key(text)) { return .organisation }
            let found = Detection.placing(text)
            let length = (text as NSString).length
            return found.first { $0.start == 0 && $0.length == length && $0.kind == .organization }?.placed == .organisation ? .organisation : nil
        default:
            return nil
        }
    }

    /// A place goes as written unless a word of it is a first name of the shipped list, or the list cannot be read.
    static func isPlaceWord(_ text: String, opinion: SecondOpinion) -> Bool {
        // A possessive or a hyphen's parts are read as their words: „Ethan's“ is Ethan's.
        let words = Pseudonymizer.words(text).flatMap { $0.split(separator: "-").map(String.init) }
            .map { $0.replacingOccurrences(of: #"['’]s$"#, with: "", options: .regularExpression).trimmingCharacters(in: .punctuationCharacters) }
            .filter { !$0.isEmpty && !Ordinary.isSmall($0) }
        guard !words.isEmpty else { return false }
        return !words.contains { opinion.isFirstName($0) || opinion.cannotTell($0) || opinion.isFirstName(capitalised($0)) }
    }

    private static func capitalised(_ word: String) -> String { word.prefix(1).uppercased() + word.dropFirst() }

    /// Decision 1: a professional title in front of a person's name (Dr., Prof., Rechtsanwältin, Notar, Ärztin …),
    /// which makes the card suggest "public?". Herr, Frau, Monsieur and the like are no such title.
    public static func professionalTitle(in name: String) -> Bool {
        let words = Pseudonymizer.words(name)
        return words.prefix(3).contains { word in
            let key = Pseudonymizer.key(word.hasSuffix(".") ? String(word.dropLast()) : word)
            if personalTitles.contains(key) { return false }
            return professional.contains(key) || Ordinary.isRole(word) && !Ordinary.isCareRole(word) && !Ordinary.isKin(word)
        }
    }

    /// Decision 2: a firm named after a person (`Tischlerei Brunner`, `Fuchs & Sohn`), which the card lists with
    /// "a person's name is in it" so the owner can keep it private.
    public static func namedAfterPerson(_ name: String) -> Bool {
        let words = Pseudonymizer.words(name)
        if let first = words.first, TradeWords.isLeading(first), words.count >= 2 { return true }
        return zip(words, words.dropFirst()).contains { $0.0 == "&" && TradeWords.isEnding($0.1) && Pseudonymizer.key($0.1) != "partner" }
    }

    static let personalTitles: Set<String> = ["herr", "herrn", "frau", "fräulein", "frl", "monsieur", "madame", "mademoiselle",
                                               "mme", "mlle", "mr", "mrs", "ms", "miss", "familie"]
    static let professional: Set<String> = ["dr", "prof", "professor", "professorin", "dipl", "ing", "rechtsanwalt", "rechtsanwältin",
                                            "notar", "notarin", "steuerberater", "steuerberaterin", "arzt", "ärztin", "zahnarzt",
                                            "zahnärztin", "dres", "priv-doz", "doz", "mag"]
}

/// F042, decision 4: whose a number is, by its form alone.
enum Numbers {
    static func digits(_ text: String) -> String {
        var out = text.replacingOccurrences(of: "(0)", with: "").filter { $0.isNumber || $0 == "+" }
        if out.hasPrefix("+49") { out = "0" + out.dropFirst(3) }
        if out.hasPrefix("0049") { out = "0" + out.dropFirst(4) }
        if out.hasPrefix("+44") { out = "0" + out.dropFirst(3) }
        if out.hasPrefix("0044") { out = "0" + out.dropFirst(4) }
        return out
    }

    /// A firm's line that points at no one: 0800, 0180x, 0900.
    static func isService(_ text: String) -> Bool {
        let number = digits(text)
        guard !isMobile(text), !text.trimmingCharacters(in: .whitespaces).hasPrefix("+44") else { return false }
        return number.hasPrefix("0800") || number.hasPrefix("0180") || number.hasPrefix("0900")
    }

    /// A mobile number is always a person's: 015x, 016x, 017x (and +49 15/16/17), and the UK's 07.
    static func isMobile(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let number = digits(text)
        if trimmed.hasPrefix("+44") || trimmed.hasPrefix("0044") { return number.hasPrefix("07") }
        // A bare 07 of eleven digits may be a UK mobile: hidden, the safe side (a German 07 line loses only a firm's number).
        if number.hasPrefix("07"), number.count == 11 { return true }
        return number.hasPrefix("015") || number.hasPrefix("016") || number.hasPrefix("017")
    }
}

/// F042, decision 2: the trade and practice words that make the capitalised name right after them a firm
/// ("Tischlerei Brunner", "Physio Lehmann"), and the endings that do the same ("Fuchs & Sohn"). Shipped with the
/// package and read on the device; read only while the stance is on.
enum TradeWords {
    static let leading: Set<String> = [
        "tischlerei", "schreinerei", "dachdeckerei", "malerbetrieb", "sanitär", "elektro", "bäckerei", "autohaus",
        "fahrschule", "praxis", "physiopraxis", "physio", "ergo", "logopädie", "kanzlei", "zimmerei", "metzgerei",
        "gärtnerei", "optik",
    ]
    /// After "&": `Fuchs & Sohn`, `Wenzel & Söhne`, `Quast & Partner`.
    static let endings: Set<String> = ["sohn", "söhne", "soehne", "partner"]

    /// F042, decision 2 and AC-11 (the lead, 29 November): the words that make the phrase around them an organisation —
    /// an insurer, an office, a court, a public utility, a hospital, a savings bank — with the name before or after them
    /// (`Techniker Krankenkasse`, `Finanzamt Quellbrück`). Read only with the stance on.
    static let bodyWords: Set<String> = [
        "krankenkasse", "krankenversicherung", "pflegekasse", "rentenversicherung", "berufsgenossenschaft", "versicherung",
        "finanzamt", "jobcenter", "bürgeramt", "standesamt", "landratsamt", "amtsgericht", "landgericht", "stadtwerke",
        "klinikum", "krankenhaus", "universitätsklinikum", "sparkasse", "volksbank",
    ]
    /// Whole names of the same kind, written as one phrase.
    static let bodyPhrases: [String] = ["Agentur für Arbeit", "Deutsche Rentenversicherung"]
    /// The well-known short names and brands of insurers and public bodies, alone: an organisation.
    static let bodies: Set<String> = ["hkk", "aok", "bkk", "ikk", "dak", "kkh", "tk", "barmer", "knappschaft", "drv", "gkv",
                                      "allianz", "huk", "ergo", "debeka"]

    static func isBodyWord(_ word: String) -> Bool { bodyWords.contains(Pseudonymizer.key(word)) }
    static func isBody(_ word: String) -> Bool { bodies.contains(Pseudonymizer.key(word)) }

    static func isLeading(_ word: String) -> Bool { leading.contains(Pseudonymizer.key(word)) }
    static func isEnding(_ word: String) -> Bool { endings.contains(Pseudonymizer.key(word)) }
}
