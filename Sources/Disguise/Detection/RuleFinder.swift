import Foundation
import NaturalLanguage

/// F021: the new rules, in the owner's order — A names, B places and numbers, C dates of birth —
/// on every source: what comes in (mail, screenshots, photos, files and scans), notes, the chat,
/// and tasks and dates added by hand. Each rule proposes candidates with their evidence; only the
/// gate (`Gate.admit`) decides what is learned. Reached only through `Detection`, and only while the
/// new rules decide or a test sets them.
public struct RuleFinder: NameFinding {
    public var language: NLLanguage?
    public var runsTagger: Bool
    /// The owner's own question to the chat (2b): N5's lone-word test is skipped.
    public var typed = false
    var words: any WordKnowledge = SystemWords.shared
    var opinion = SecondOpinion()
    /// F042: read as with the stance on, whatever the app set (`Placing.of`, through `Detection.placing`).
    var forcesStance = false

    public init(language: NLLanguage? = nil, runsTagger: Bool = true) {
        self.language = language
        self.runsTagger = runsTagger
    }

    public func entities(in email: Email) -> [Entity] {
        var found: [Entity] = []
        found += entities(in: email.subject, field: .subject)
        found += entities(in: email.body, field: .body)
        found += sender(email.from, field: .from).map(\.entity)
        for address in email.to { found += sender(address, field: .to).map(\.entity) }
        for address in email.cc { found += sender(address, field: .cc).map(\.entity) }
        for attachment in email.attachments { found += entities(in: attachment.filename, field: .attachmentName) }
        return found
    }

    public func entities(in text: String, field: Entity.Field) -> [Entity] {
        found(in: text, field: field).map(\.entity)
    }

    /// What the gate admitted from one text, each with the rule that found it.
    func found(in text: String, field: Entity.Field) -> [Gate.Admitted] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        return found(in: Reading(text: text, finder: self), field: field)
    }

    /// What the gate admitted from one text as read: the tagger's reading given, as a test gives either device's.
    func found(in read: Reading, field: Entity.Field) -> [Gate.Admitted] {
        let text = read.text
        var candidates: [Gate.Candidate] = []
        candidates += titled(read, field: field)
        candidates += pairs(read, field: field)
        candidates += namesAfterCare(read, field: field)
        candidates += taggedPeople(read, field: field)
        candidates += companies(read, field: field)
        candidates += unknownWords(read, field: field)
        candidates += lowercaseFirstNames(read, field: field)
        candidates += taggedPlaces(read, field: field)
        candidates += addressTowns(read, field: field)
        candidates += townsAfterWord(read, field: field)
        candidates += firstNamesAfterWord(read, field: field)
        candidates += firstNamesAfterPlaceWord(read, field: field)
        candidates += surnamesAfterWord(read, field: field)
        candidates += Shapes.candidates(in: text, field: field)
        candidates += fileNames(in: text, field: field)
        // F042, decision 2: read only with the stance on, so a list of 1.1.18 finds what it found.
        let stance = forcesStance || Stance.isOn
        if stance { candidates += tradeFirms(read, field: field) + bodies(read, field: field) }
        var admitted = candidates.compactMap { candidate in
            Gate.admit(candidate, typed: typed, words: words).map { settledKind($0, candidate, in: read) }
        }
        guard stance else { return Self.resolvingOverlaps(admitted) }
        // What found the same span of the same kind is one find: its evidence together, so the tagger's reading of an
        // insurer does not hide the word that placed it (`Techniker Krankenkasse`).
        var evidence: [String: Set<Gate.Evidence>] = [:]
        func spot(_ item: Gate.Admitted) -> String { "\(item.entity.field.rawValue)|\(item.entity.start)|\(item.entity.length)|\(item.entity.kind.rawValue)" }
        for item in admitted { evidence[spot(item), default: []].formUnion(item.evidence) }
        for i in admitted.indices { admitted[i].evidence = evidence[spot(admitted[i])] ?? admitted[i].evidence }
        // A firm named after a person is one firm: the person inside it is not a find of its own (`Physio Lehmann`).
        let firms = admitted.filter { $0.evidence.contains(.tradeWord) }.map(\.entity)
        admitted.removeAll { item in
            item.entity.kind == .person && firms.contains { $0.field == item.entity.field && $0.range.lowerBound <= item.entity.range.lowerBound
                && $0.range.upperBound >= item.entity.range.upperBound }
        }
        return placing(Self.resolvingOverlaps(admitted), in: text)
    }

    // MARK: F042 · what the rules are sure of

    /// F042: each find with what the rules were sure of (`Entity.placed`), with the stance on. An organisation only
    /// from a legal form, a kind word, a trade word or a sender's company, never from the tagger alone, and never
    /// with a title or a first name of the list in it. Every place but a first-name word. A phone number of a
    /// firm's form (0800 …), or one in the same line as a placed organisation with no person or title in that line,
    /// and never a mobile number.
    func placing(_ found: [Gate.Admitted], in text: String) -> [Gate.Admitted] {
        var out = found
        for i in out.indices {
            let entity = out[i].entity
            switch entity.kind {
            case .organization:
                guard !out[i].evidence.isDisjoint(with: [.legalForm, .kindWord, .tradeWord]) else { continue }
                let words = Pseudonymizer.words(entity.text).map { $0.trimmingCharacters(in: .punctuationCharacters) }
                if words.contains(where: { Ordinary.isTitle($0) || Ordinary.isTitle($0 + ".") }) { continue }
                if words.contains(where: { opinion.isFirstName($0) && !Ordinary.isKindWord($0) && !TradeWords.isLeading($0) }) { continue }
                out[i].entity.placed = .organisation
            case .place:
                // A place word with a number right after it is an address, never a place that goes as written:
                // „Lindenhof 3“, „Wuppertal 42275“, „Toronto M4C 1B2“ (the measure, F042 AC-20).
                let ns = text as NSString
                let end = entity.start + entity.length
                if entity.length > 0, end <= ns.length {
                    let after = ns.substring(from: end).prefix(12)
                    if after.range(of: #"^[ ,]{0,2}(\d{1,5}[a-zA-Z]?\b|[A-Z]\d[A-Z]\b)"#, options: .regularExpression) != nil { continue }
                }
                if Placing.isPlaceWord(entity.text, opinion: opinion) { out[i].entity.placed = .place }
            default:
                continue
            }
        }
        let ns = text as NSString
        func line(_ entity: Entity) -> NSRange {
            guard entity.length > 0, entity.start + entity.length <= ns.length else { return NSRange(location: NSNotFound, length: 0) }
            return ns.lineRange(for: NSRange(location: entity.start, length: entity.length))
        }
        for i in out.indices where out[i].entity.kind == .phone {
            let phone = out[i].entity
            if Numbers.isMobile(phone.text) { continue }
            if Numbers.isService(phone.text) { out[i].entity.placed = .serviceNumber; continue }
            let range = line(phone)
            guard range.location != NSNotFound else { continue }
            let inLine = out.filter { $0.entity.field == phone.field && $0.entity.length > 0 && NSIntersectionRange(line($0.entity), range).length > 0
                && NSLocationInRange($0.entity.start, range) }
            guard inLine.contains(where: { $0.entity.kind == .organization && $0.entity.placed == .organisation }),
                  !inLine.contains(where: { $0.entity.kind == .person }) else { continue }
            let words = ns.substring(with: range).split(whereSeparator: { !$0.isLetter && $0 != "." }).map(String.init)
            if words.contains(where: { Ordinary.isTitle($0) && !Ordinary.isKindWord($0) }) { continue }
            out[i].entity.placed = .serviceNumber
        }
        return out
    }

    /// F042, AC-11: an insurer or a public body by its word (`Techniker Krankenkasse`, `Finanzamt Quellbrück`, `Agentur für
    /// Arbeit`) or its well-known short name or brand alone (`hkk`, `Barmer`): one organisation, placed by the word.
    func bodies(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let tokens = read.tokens
        func add(_ range: Range<String.Index>) {
            let at = read.offset(range)
            out.append(Gate.Candidate(kind: .organization, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                      evidence: [.tradeWord], rule: .N6))
        }
        func isName(_ j: Int) -> Bool {
            let word = tokens[j].text
            return tokens[j].capital && !Ordinary.isSmall(word) && !Ordinary.isDay(word) && !Ordinary.isGreeting(word)
                && !Ordinary.isTitle(tokens[j].withDot) && !Ordinary.isTitle(word) && !opinion.isFirstName(word) && !read.inCode(j)
                && !(EverydayNouns.contains(word) && !opinion.holdsSurname(word)) && !TradeWords.isBodyWord(word)
                && !(Ordinary.isCommon(word) && !Ordinary.isKindWord(word))
        }
        for i in tokens.indices {
            let word = tokens[i].text
            if TradeWords.isBodyWord(word) {
                var from = i, to = i
                while from > 0, i - from < 3, read.joined(from), isName(from - 1) { from -= 1 }
                while to + 1 < tokens.count, to - i < 2, read.joined(to + 1), isName(to + 1) { to += 1 }
                if from < i || to > i { add(tokens[from].range.lowerBound..<tokens[to].range.upperBound) }
            } else if TradeWords.isBody(word), word.count >= 2, !read.inCode(i) {
                add(tokens[i].range)
            }
        }
        for phrase in TradeWords.bodyPhrases {
            var start = read.text.startIndex
            while let found = read.text.range(of: phrase, range: start..<read.text.endIndex) {
                add(found)
                start = found.upperBound
            }
        }
        return out
    }

    /// F042, decision 2: a trade or practice word (`TradeWords`), then one to three capitalised words that are no title,
    /// day, first name or everyday noun: one firm (`Tischlerei Brunner`, `Physio Lehmann`). A name, `&` and `Sohn`,
    /// `Söhne` or `Partner`, with a trade word after it or none: one firm too (`Fuchs & Sohn Dachdeckerei`). A title or a
    /// first name after the trade word keeps the person's path (`Physio Dr. Lehmann`, `Physio Anna Lehmann`); an everyday
    /// noun after it is no firm (`Physio Termin`).
    func tradeFirms(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let tokens = read.tokens
        func near(_ j: Int) -> Bool {
            let gap = tokens[j].gap.trimmingCharacters(in: .whitespaces)
            return read.joined(j) || gap == "&" || gap == "-"
        }
        func blocks(_ j: Int) -> Bool {
            let word = tokens[j].text
            return Ordinary.isTitle(tokens[j].withDot) || Ordinary.isTitle(word) || Ordinary.anchorsLikeTitle(word) || opinion.isFirstName(word)
        }
        func isFirmName(_ j: Int) -> Bool {
            let word = tokens[j].text
            guard tokens[j].capital, !Ordinary.isSmall(word), !Ordinary.isDay(word), !Ordinary.isHoliday(word), !Ordinary.isGreeting(word),
                  !read.inCode(j) else { return false }
            if EverydayNouns.contains(word) && !opinion.holdsSurname(word) { return false }
            if everydayNotName(word) { return false }
            return true
        }
        func add(_ from: Int, _ to: Int) {
            let range = tokens[from].range.lowerBound..<tokens[to].range.upperBound
            let at = read.offset(range)
            out.append(Gate.Candidate(kind: .organization, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                      evidence: [.tradeWord], rule: .N6))
        }
        for i in tokens.indices where TradeWords.isLeading(tokens[i].text) && (tokens[i].capital) {
            var end = i
            var person = false
            while end + 1 < tokens.count, end - i < 3, near(end + 1) {
                if blocks(end + 1) { person = true; break }
                guard isFirmName(end + 1) || (end > i && TradeWords.isEnding(tokens[end + 1].text) && tokens[end + 1].gap.contains("&")) else { break }
                end += 1
            }
            if !person, end > i { add(i, end) }
        }
        for k in tokens.indices where k > 0 && TradeWords.isEnding(tokens[k].text) && tokens[k].gap.contains("&") {
            var from = k
            while from - 1 >= 0, k - from < 3, from == k || read.joined(from), isFirmName(from - 1), !blocks(from - 1),
                  !TradeWords.isLeading(tokens[from - 1].text) { from -= 1 }
            guard from < k else { continue }
            var end = k
            if end + 1 < tokens.count, read.joined(end + 1), TradeWords.isLeading(tokens[end + 1].text) || Ordinary.isKindWord(tokens[end + 1].text)
                || tokens[end + 1].text.lowercased().hasSuffix("ei") && tokens[end + 1].capital { end += 1 }
            add(from, end)
        }
        return out
    }

    /// Fix CAU-306: a lone word the tagger alone read as a person, admitted, gets a place's stand-in where the text and the
    /// shipped lists say place: right after `in`, `aus` or `nach`, or with a town's end, and on no first-name list (nor, for
    /// the town's end, the surname list). Only the kind changes: what the gate let through is hidden as before.
    func settledKind(_ admitted: Gate.Admitted, _ candidate: Gate.Candidate, in read: Reading) -> Gate.Admitted {
        guard admitted.entity.kind == .person, candidate.evidence.contains(.tagger) || candidate.rule == .N4, [.N4, .N5, .L1].contains(candidate.rule),
              !candidate.evidence.contains(.title), !candidate.evidence.contains(.label) else { return admitted }
        let inside = read.tokens.indices.filter { read.offset(read.tokens[$0].range).start >= candidate.start
            && read.offset(read.tokens[$0].range).start < candidate.start + candidate.length }
        guard inside.count == 1, let i = inside.first else { return admitted }
        let word = read.tokens[i].text
        guard !Ordinary.neverAlone(word), !Ordinary.isDay(word), !opinion.isFirstName(word) else { return admitted }
        let townEnd = hasTownEnd(word) && !isEverydayCompound(word) && !opinion.holdsSurname(word)
        guard read.placeWordBefore(i) || townEnd else { return admitted }
        var settled = admitted
        settled.entity.kind = .place
        return settled
    }

    // MARK: Reading a text

    /// A word of the text, with what stands before it.
    struct Token {
        var range: Range<String.Index>
        var text: String
        /// The text between the word before and this one.
        var gap: Substring
        /// A full stop right after it: `Dr.`, `G.`, or a sentence's end.
        var dot: Bool
        var capital: Bool { text.first?.isUppercase == true }
        var withDot: String { dot ? text + "." : text }
    }

    /// A text cut into words, with the tagger's people where the tagger runs.
    struct Reading {
        var text: String
        var tokens: [Token] = []
        /// What the tagger read, and the ranges it read as a person.
        var tagged: [Tagged] = []
        var people: [Range<String.Index>] = []
        /// N8: each run of the text with the language it is read in.
        var languages: [(Range<String.Index>, NLLanguage)] = []

        /// The words of a file's name, read as a line: no word opens a sentence there.
        var fileLine = false

        init(text: String, finder: RuleFinder, fileLine: Bool = false) {
            self.text = text
            self.fileLine = fileLine
            var last = text.startIndex
            for match in text.matches(of: /[\p{L}\p{M}]+(?:['’\-][\p{L}\p{M}]+)*/) {
                let range = match.range
                let dot = range.upperBound < text.endIndex && text[range.upperBound] == "."
                tokens.append(Token(range: range, text: String(text[range]), gap: text[last..<range.lowerBound], dot: dot))
                last = range.upperBound
            }
            languages = RuleFinder.runs(of: text, main: finder.language ?? RuleFinder.language(of: text), forced: finder.language != nil)
            if finder.runsTagger {
                tagged = finder.tagged(text)
                settleKinds(finder)
            }
        }

        /// Fix CAU-306: Apple's tagger read some words as a place on one device and as a person on another (`Brief von
        /// Mina`), so both hid them with another kind of stand-in. Here, before any rule reads them, a tagged place becomes
        /// a person when it stands after no `in`, `aus` or `nach` and the shipped first-name or surname list holds a word
        /// of it: the person's rules hide at least what the place's did. The other way,
        /// a person to a place, only the stand-in's kind changes, after the gate (`settledKind`), so nothing hidden goes out.
        /// Where no list says anything, the tagger's kind stays. Shipped lists only, the same on every device.
        mutating func settleKinds(_ finder: RuleFinder) {
            for index in tagged.indices where [.person, .place].contains(tagged[index].kind) {
                let range = tagged[index].range
                let inside = tokens.indices.filter { range.overlaps(tokens[$0].range) }
                guard let first = inside.first else { continue }
                // A day, a role, a title or another word that is never a name alone says nothing of the kind (`Kollege Tomorrow`).
                let words = inside.map { tokens[$0].text }.filter { !Ordinary.neverAlone($0) && !Ordinary.isDay($0) }
                guard !words.isEmpty else { continue }
                // After `in`, `aus` or `nach` a place stays one, a first name too (`in German`, Causabee's own line).
                guard tagged[index].kind == .place, !placeWordBefore(first) else { continue }
                if words.contains(where: finder.opinion.isFirstName) || words.contains(where: finder.opinion.holdsSurname) {
                    tagged[index].kind = .person
                }
            }
            people = tagged.filter { $0.kind == .person }.map(\.range)
        }

        /// Right after `in`, `aus` or `nach`, with only a space between.
        func placeWordBefore(_ i: Int) -> Bool {
            joined(i) && ["in", "aus", "nach"].contains(tokens[i - 1].text.lowercased())
        }

        /// Only spaces or tabs between this word and the one before: the same run of words.
        func joined(_ i: Int) -> Bool {
            i > 0 && !tokens[i].gap.isEmpty && tokens[i].gap.allSatisfy { $0 == " " || $0 == "\t" }
        }

        /// The word opens a line or a sentence: nothing before it, a line break, or a sentence's end
        /// that is no title's or initial's dot.
        func opens(_ i: Int) -> Bool {
            if fileLine { return false }
            guard i > 0 else { return true }
            let gap = tokens[i].gap
            if gap.contains(where: \.isNewline) { return true }
            let before = tokens[i - 1]
            if gap.contains(where: { "!?".contains($0) }) { return true }
            if gap.hasPrefix(".") && before.dot {
                return !(Ordinary.isTitle(before.withDot) || before.text.count == 1)
            }
            return false
        }

        static let articles: Set<String> = [
            "der", "die", "das", "den", "dem", "des", "ein", "eine", "einen", "einem", "einer", "eines", "kein", "keine",
            "mein", "meine", "meinen", "meinem", "meiner", "dein", "deine", "sein", "seine", "seinen", "ihr", "ihre", "ihren",
            "ihrem", "unser", "unsere", "unseren", "euer", "eure", "am", "im", "beim", "zum", "zur", "vom", "ins",
            "the", "my", "your", "his", "her", "our", "their",
        ]

        /// Right after an article or a pronoun that stands before a noun: `der Krankenkasse`, `am Sonntag`.
        func afterArticle(_ i: Int) -> Bool {
            joined(i) && Self.articles.contains(tokens[i - 1].text.lowercased())
        }

        /// The language the word at `index` is read in: `de` or `en`.
        func language(_ index: String.Index) -> String {
            (languages.first { $0.0.contains(index) }?.1 ?? languages.last?.1) == .english ? "en" : "de"
        }

        /// The word is glued to a digit: part of a code (`DEUTDEFF500`, `kd4471`), never a name.
        func inCode(_ i: Int) -> Bool {
            let range = tokens[i].range
            if range.upperBound < text.endIndex, text[range.upperBound].isNumber { return true }
            if range.lowerBound > text.startIndex, text[text.index(before: range.lowerBound)].isNumber { return true }
            return false
        }

        /// Fix CAU-299: the noun of a set phrase right after `zu` or `nach`, with only a space between: `zu Hause`.
        func inPhrase(_ i: Int) -> Bool {
            joined(i) && Ordinary.isPhraseNoun(tokens[i].text, after: tokens[i - 1].text)
        }

        /// Fix CAU-299: a day, with only a space between, right after a word that says what a business is or
        /// a care word: `Kita Mo`, `Hort Sa`, `Ltd Do`.
        func dayAfterKind(_ i: Int) -> Bool {
            guard joined(i), Ordinary.isDay(tokens[i].text) else { return false }
            let before = tokens[i - 1].text
            return Ordinary.isKindWord(before) || Ordinary.isCare(before)
        }

        /// Fix CAU-318: a day, with only a space between, after an everyday noun right after a care word or a role:
        /// `Ergo Erstgespräch Do 10 Uhr`, `Notar Termin Mo`.
        func dayAfterLeadNoun(_ i: Int, _ finder: RuleFinder) -> Bool {
            guard i > 1, joined(i), joined(i - 1), Ordinary.isDay(tokens[i].text) else { return false }
            let lead = tokens[i - 2].text
            return (Ordinary.isCare(lead) || Ordinary.isRole(lead)) && finder.everydayNotName(tokens[i - 1].text)
        }

        /// The tagger read this word as (part of) a person.
        func taggedPerson(_ i: Int) -> Bool {
            people.contains { $0.overlaps(tokens[i].range) }
        }

        func offset(_ range: Range<String.Index>) -> (start: Int, length: Int) {
            let ns = NSRange(range, in: text)
            return (ns.location, ns.length)
        }
    }

    /// A first name: the tagger read it as a person, or the list of first names has it (second opinion).
    func isFirstName(_ i: Int, in read: Reading) -> Bool {
        let token = read.tokens[i]
        guard token.capital, !Ordinary.neverAlone(token.text), !Self.labels.contains(token.text.lowercased()) else { return false }
        return read.taggedPerson(i) || opinion.isFirstName(token.text)
    }

    /// Fix CAU-286: a care word the first-name list holds, as 1.1.9 read it beside a name (`Hort Quellbach`).
    func isCareFirstName(_ i: Int, in read: Reading) -> Bool {
        let token = read.tokens[i]
        guard token.capital, Ordinary.isCare(token.text), !Ordinary.isKindWord(token.text), !Self.labels.contains(token.text.lowercased()) else { return false }
        return read.taggedPerson(i) || opinion.lists.isFirstName(token.text) == true
    }

    /// Fix CAU-301: a lone word the tagger read is an everyday noun, no person and no place: one of the everyday nouns of
    /// what Causabee holds (no shipped name list holds one), or right after a role that is no title, one with a noun's end
    /// that no surname list holds. Never right after a title (`Herr Zuzahlung` is a name).
    func everydayNounAlone(_ i: Int, in read: Reading) -> Bool {
        let word = read.tokens[i].text
        if i > 0, read.joined(i), Ordinary.isTitle(read.tokens[i - 1].withDot) || Ordinary.isTitle(read.tokens[i - 1].text),
           !Ordinary.isRole(read.tokens[i - 1].text) { return false }
        if EverydayNouns.contains(word) { return true }
        guard i > 0, read.joined(i) else { return false }
        let before = read.tokens[i - 1].text
        if Ordinary.isRole(before), !Ordinary.isTitle(before) { return everydayAfterRole(word) }
        // Fix CAU-318: after a role that is a title too (`Notar Termin`) or a care word (`Ergo Erstgespräch`), an everyday word
        // no list holds as a name, the surname list read as after a role (`Notar Groß` is a name).
        return (Ordinary.isRole(before) || Ordinary.isCare(before)) && everydayNotName(word)
    }

    /// Fix CAU-301: right after a role, a word that is everyday and on no name list: an everyday noun of what Causabee
    /// holds, or one of the shipped list's everyday words (`Arzt Bilanz`, `Hausarzt Vergleich`). Fix CAU-333: not a word by
    /// a noun's end alone, which made-up surnames have too (`Arzt Hartschaft`).
    func everydayAfterRole(_ word: String) -> Bool {
        guard opinion.lists.isFirstName(word) == false, !opinion.holdsSurname(word) else { return false }
        return EverydayNouns.contains(word) || opinion.isEveryday(word) == true
    }

    /// Fix CAU-318: an everyday noun right after a title role, a care word or a role's noun that no list holds as a name: on
    /// the shipped everyday nouns (`EverydayNouns`), never a word the first-name list holds, and the surname list read as after
    /// a role (`Notar Groß` stays a name). Not the everyday words of the 30,000: a capitalised adjective there (`Notar Warm`,
    /// `Kita Gesund`) stays hidden, as in 1.1.14; nor a word by a noun's end alone, which surnames have too (`Notar Hartung`,
    /// the review).
    func everydayNotName(_ word: String) -> Bool {
        EverydayNouns.contains(word) && opinion.lists.isFirstName(word) == false && !opinion.isSurnameAfterRole(word)
    }

    /// Fix, 28 Nov 2026: the word after a role, with no title between, is a name (`Ordinary.isNameAfterRole`).
    func isNameAfterRole(_ i: Int, in read: Reading) -> Bool {
        // Fix CAU-301: the tagger alone does not make an everyday word a first name here (`Hausarzt Vergleich`).
        let word = read.tokens[i].text
        // Fix CAU-337, the review: after an English role of CAU-337, only a word a shipped name list holds (`Manager Kaiser`).
        if i > 0, Ordinary.isListOnlyRole(read.tokens[i - 1].text) {
            guard word.first?.isUppercase == true, !read.inCode(i), !Ordinary.neverAlone(word), !Ordinary.isDay(word),
                  !Ordinary.isHoliday(word), !Ordinary.isSetPhrase(word), !Ordinary.isWorkWord(word) else { return false }
            return opinion.isFirstName(word) || [word, word.replacingOccurrences(of: "ß", with: "ss")].contains { opinion.lists.isSurname($0) == true }
        }
        let firstName = isFirstName(i, in: read) && (opinion.isFirstName(word) || !everydayAfterRole(word))
        // The review of CAU-318: after a care word, a noun's end alone makes no word everyday (`Ergo Hartung` is a name);
        // only the shipped lists do (`Ergo Erstgespräch`, `Physio Verordnung`).
        if i > 0, Ordinary.isCare(read.tokens[i - 1].text), !read.inCode(i), Ordinary.isEverydayNoun(word), !EverydayNouns.contains(word),
           opinion.isEveryday(word) != true, word.first?.isUppercase == true, !Ordinary.isCommon(word) { return true }
        return !read.inCode(i) && Ordinary.isNameAfterRole(word, firstName: firstName, opinion: opinion)
    }

    /// Fix CAU-278: a name stands at `j`, right after a title, as N2 reads one there: on the same line,
    /// after a space or a title's dot, no small word, title or pronoun, and written with a capital. A word
    /// written small never is one here, whatever the device's dictionary says of it (`Herr Pfleger
    /// whatsappt`): the role word is the name, the same on every device.
    func nameFollowsTitle(_ j: Int, in read: Reading) -> Bool {
        let next = read.tokens[j]
        let gap = next.gap.trimmingCharacters(in: .whitespaces)
        guard !next.gap.contains(where: \.isNewline), gap.isEmpty || gap == "." else { return false }
        guard !Ordinary.isSmall(next.text), !Ordinary.isTitle(next.withDot), !Self.notAfterTitle.contains(next.text.lowercased()) else { return false }
        return next.capital
    }

    /// The word written small after a title that N2 has always read as a name (`frau wojciechowski`):
    /// unknown to the dictionary in lowercase. After a role word that is the name, 1.1.8 hid it, and it
    /// stays hidden as a name of its own; it no longer decides whether the role word is hidden.
    func smallNameAfterTitle(_ j: Int, in read: Reading) -> Bool {
        let next = read.tokens[j]
        let gap = next.gap.trimmingCharacters(in: .whitespaces)
        guard !next.gap.contains(where: \.isNewline), gap.isEmpty, !next.capital, !Ordinary.isSmall(next.text),
              !Self.notAfterTitle.contains(next.text.lowercased()) else { return false }
        return next.text.count >= 3 && !Ordinary.isCommon(next.text) && Ordinary.knowsLower(next.text, words: words) == false
    }

    // MARK: N2 · a title or a label

    /// The words after which a name stands, whatever word it is: a form's label, a greeting.
    static let labels: Set<String> = [
        "versicherungsnehmer", "versicherungsnehmerin", "versicherte", "versicherter", "patient", "patientin", "mieter", "mieterin",
        "vermieter", "vermieterin", "kunde", "kundin", "inhaber", "inhaberin", "inh", "empfänger", "empfängerin", "absender", "absenderin",
        "antragsteller", "antragstellerin", "ansprechpartner", "ansprechpartnerin", "kontoinhaber", "kontoinhaberin", "name",
        "policyholder", "passenger", "tenant", "landlord", "customer", "recipient", "applicant", "holder", "willkommen", "welcome",
    ]
    static let greetingLabels: Set<String> = ["hallo", "hi", "hey", "liebe", "lieber", "moin", "servus", "dear"]

    /// What a title never stands before as a name: a pronoun, a group of people. Not `Damen` or
    /// `Herren`: right after a title they are a surname (`Herr Herren`, 24 Nov 2026).
    static let notAfterTitle: Set<String> = [
        "sie", "ihr", "ihre", "ihnen", "du", "dich", "dir", "euch", "wir", "uns", "ich", "mich", "mir", "the", "and", "und",
        "grüße", "gruß", "leute", "alle", "zusammen", "team", "kollegen", "kolleginnen", "angehörige",
        "angehörigen", "mitglieder", "beiratsmitglieder", "nachbarn", "eigentümer", "eigentümerinnen", "freunde", "freundinnen",
        "eltern", "kinder", "familie", "beirat", "beiräte", "doktor",
    ]

    func titled(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let tokens = read.tokens
        for i in tokens.indices {
            let word = tokens[i]
            let key = word.text.lowercased()
            // `med.`, `dent.`, `phil.` stand between a title and a name, never in front alone: `med. Beträge` is no person.
            let between: Set<String> = ["med", "dent", "vet", "rer", "nat", "phil", "jur", "habil", "ing", "mag"]
            // `Inh.`, `Inhaber`: a title as the old rules read it, kept in the name: `Inh. Martina Baume`.
            let owner = ["inh", "inhaber", "inhaberin"].contains(key)
            // `Herren`, `Damen` before a name work as a title: `die Herren Weber und Kurz` (24 Nov 2026).
            let titleWord = (Ordinary.isTitle(word.withDot) || Ordinary.isTitle(word.text) || owner || Ordinary.isEveryone(word.text)
                           || Ordinary.anchorsLikeTitle(word.text) || Ordinary.anchorsLikeTitle(word.withDot)) && !between.contains(key)
            let isLabel = Self.labels.contains(key) || (Self.greetingLabels.contains(key) && word.capital)
            // Fix, 28 Nov 2026: a role anchors the name after it too (`Arzt Sternwald`, `Our neighbour Sternwald`),
            // but only a name: with no title between, an everyday noun after it goes as written (`Arzt Termin`).
            let isRole = Ordinary.isRoleLead(word.text) && !between.contains(key)
            guard titleWord || isLabel || isRole else { continue }
            // The review of CAU-318: right after a care word, a title of nobility is a surname, part of the name the care word
            // leads, never a title over the noun after it (`Kita Graf Antrag` went out as `Kita Graf [Person A]`).
            if i > 0, read.joined(i), Ordinary.isCare(tokens[i - 1].text), Ordinary.isNobility(word.text) { continue }
            // Further titles and particles: `Dr. med.`, `Freiherr von`.
            var j = i + 1
            while j < tokens.count, read.joined(j) || [".", ".-"].contains(tokens[j].gap.trimmingCharacters(in: .whitespaces)) && tokens[j - 1].dot,
                  Ordinary.isTitle(tokens[j].withDot) || Ordinary.isTitle(tokens[j].text) || Ordinary.particles.contains(tokens[j].text.lowercased()) && tokens[j].text.first?.isLowercase == true {
                j += 1
            }
            // Fix CAU-278: after a title (`Frau`, `Herr`, `Dr.`), a role word that is a surname too (`Pfleger`,
            // `Nachbar`: on the shipped surname list) was read as a second title, and `Herr Pfleger hat
            // geschrieben` went out as written. With no name after it, that word is the name: `Herr [Person A]
            // hat geschrieben`. With one, it stays a visible role, as before: `Herr Pfleger [Person A]`. A role
            // no list holds as a surname stays a role (`Herr Hausmeister kommt`, `Sehr geehrte Frau Rechtsanwältin`).
            var roleAsName = false
            if titleWord, !Ordinary.isRole(word.text), j - 1 > i, tokens[j - 1].capital, Ordinary.isRole(tokens[j - 1].text),
               opinion.isSurnameAfterRole(tokens[j - 1].text), j == tokens.count || !nameFollowsTitle(j, in: read) {
                // What 1.1.8 hid after the role, a word written small the dictionary does not know, stays hidden.
                if j < tokens.count, smallNameAfterTitle(j, in: read) {
                    let at = read.offset(tokens[j].range)
                    out.append(Gate.Candidate(kind: .person, text: tokens[j].text, field: field, start: at.start, length: at.length,
                                              evidence: [.title], rule: .N2))
                }
                j -= 1
                roleAsName = true
            }
            guard j < tokens.count else { continue }
            let first = tokens[j]
            // Only roles before the name, no title among them (`Frau`, `Herr`, `Dr.`): the role's own, weaker anchor.
            let roleOnly = isRole && !titleWord && (i..<j).allSatisfy { Ordinary.isRoleLead(tokens[$0].text) }
            if roleOnly {
                guard isNameAfterRole(j, in: read) else { continue }
            } else if !titleWord && !isLabel { continue }
            // Fix CAU-304: a day or a holiday right after a role that is a title too, with no `Frau`, `Herr` or `Dr.`
            // between, is no name, as after every other role: `Notar Mo`, `Rechtsanwalt Heute`, `Steuerberater Do 10 Uhr`.
            // After such a title it is one still (`Herr Mo`, `Notar Dr. Mo`).
            if !roleAsName, (i..<j).allSatisfy({ Ordinary.isRoleLead(tokens[$0].text) }), Ordinary.isDay(first.text) || Ordinary.isHoliday(first.text) {
                continue
            }
            // Fix CAU-318: so is an everyday word on no name list, as after every other role: `Notar Termin`, `Steuerberater
            // Unterlagen`, `Kollegin Dienstplan`. After `Frau`, `Herr` or `Dr.` it is one still (`Notar Dr. Termin`).
            if !roleAsName, !roleOnly, first.capital, (i..<j).allSatisfy({ Ordinary.isRoleLead(tokens[$0].text) }), everydayNotName(first.text),
               !(isFirstName(j, in: read) && opinion.isFirstName(first.text)) {
                continue
            }
            let isTitle = titleWord || roleOnly
            let gap = first.gap.trimmingCharacters(in: .whitespaces)
            // A label may have its colon or comma: `Versicherungsnehmer: Gerwin Schiefbein`, `Hallo Bertram,`.
            let allowed = isLabel && !isTitle ? ["", ":", ",", "."] : ["", "."]
            guard !first.gap.contains(where: \.isNewline) || (isLabel && gap == ":"), allowed.contains(gap) || gap.isEmpty else { continue }
            let firstKey = first.text.lowercased()
            // After a title a greeting word is a name: `Herr Sehr` (24 Nov 2026); after a label it is not.
            if !roleAsName, Ordinary.isSmall(first.text) || Ordinary.isTitle(first.withDot) || Ordinary.isGreeting(first.text) && !isTitle
                || Self.notAfterTitle.contains(firstKey) { continue }
            if roleAsName {
                // The role word is the name (CAU-278), whatever it is alone.
            } else if first.capital {
                // A label is weaker than a title: the word after it is a name, not a common word.
                if !isTitle, Ordinary.neverAlone(first.text) { continue }
                if !isTitle, Self.greetingLabels.contains(key), !isFirstName(j, in: read), Ordinary.knowsLower(first.text, words: words) == true { continue }
            } else {
                // `frau wojciechowski`: lowercase after a title, only where the dictionary does not know it. Fix CAU-334: a word of
                // care is a name there on every device, as with a capital (`herr reha`: the iPhone's dictionary knew `reha`).
                guard isTitle, first.text.count >= 3, !Ordinary.isCommon(first.text),
                      Ordinary.knowsLower(first.text, words: words) == false || Ordinary.isCare(first.text) else { continue }
            }
            var end = j
            // An initial and the surname after it: `Mrs D. Whittington`.
            let initial = first.text.count == 1 && first.dot && first.capital
            if roleAsName {
                // Nothing after it joins it: no name follows (`nameFollowsTitle`).
            } else if initial {
                guard j + 1 < tokens.count, tokens[j + 1].capital, tokens[j + 1].gap == ". " else { continue }
                end = j + 1
            } else if j + 1 < tokens.count, read.joined(j + 1), tokens[j + 1].capital, first.capital {
                // A second word joins only if the first is a first name, or the second is no word the
                // dictionary knows in lowercase.
                let second = tokens[j + 1].text
                let ordinary = Ordinary.isSmall(second) || Ordinary.isTitle(second) || Ordinary.isGreeting(second)
                if !ordinary, isFirstName(j, in: read) || (!Ordinary.isCommon(second) && !Ordinary.isKindWord(second) && Ordinary.knowsLower(second, words: words) != true) {
                    end = j + 1
                }
            }
            // A label is not part of the name; a title is, and stays readable in the disguise.
            // `Familie`, `Herren` anchor the name like a title but stay outside it: `Familie [Person A]`.
            let keptOutside = Ordinary.anchorsLikeTitle(word.text) || Ordinary.anchorsLikeTitle(word.withDot) || Ordinary.isEveryone(word.text)
            // CAU-205: a role guards the name like a title but stays outside it, and visible:
            // `Steuerberater [Person A]`, `Steuerberater Frau [Person A]`. The title after it stays in the name.
            var titleAt = i
            while titleAt < j, Ordinary.isRoleLead(tokens[titleAt].text) { titleAt += 1 }
            let start = isTitle && !keptOutside ? tokens[titleAt].range.lowerBound : first.range.lowerBound
            let range = start..<tokens[end].range.upperBound
            let at = read.offset(range)
            out.append(Gate.Candidate(kind: .person, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                      evidence: [isTitle ? .title : .label], rule: .N2))
        }
        return out
    }

    // MARK: N3 · a pair

    /// A first name beside a capitalised word is a person, the second word the surname whatever the
    /// dictionary says of it (`Sonja Sonntag`). At the start of a line or a sentence, where any word
    /// is capitalised, a first name from the list alone needs a second word no dictionary knows
    /// (`Gesche Mühlenhoff wegen …`).
    func pairs(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let tokens = read.tokens
        for i in tokens.indices.dropLast() {
            let first = tokens[i], second = tokens[i + 1]
            guard read.joined(i + 1), !first.dot, second.capital, second.text.count >= 2, !read.inCode(i), !read.inCode(i + 1) else { continue }
            // Fix CAU-286: a care word that is a first name on the list too (`Hort`, `Reha`, `Ergo`) is no first name
            // now, but the name after it is found as before, without it: `Hort [Person A]`, as 1.1.9 hid `Hort Quellbach`.
            let careLead = isCareFirstName(i, in: read)
            guard !read.afterArticle(i), careLead || isFirstName(i, in: read) else { continue }
            // Fix CAU-318: right after a role or a care word, a word the tagger alone read as a first name is no first name
            // when it is an everyday noun on no name list (`Ergo Erstgespräch Do`).
            if i > 0, read.joined(i), Ordinary.isRole(tokens[i - 1].text) || Ordinary.isCare(tokens[i - 1].text), !opinion.isFirstName(first.text),
               everydayNotName(first.text) { continue }
            // The review of CAU-318: after a care word, a word the surname list holds is the name, a common word or a title of
            // nobility too (`Hort Groß Antrag`, `Hort Fuß Antrag`, `Pflege Graf Antrag`); the checks below say nothing of it.
            let careName = careLead && isNameAfterCare(i + 1, in: read)
            if !careName {
                if Ordinary.isSmall(second.text) || Ordinary.isTitle(second.withDot) || Ordinary.isGreeting(second.text) || Ordinary.isKindWord(second.text)
                    || Ordinary.isKin(second.text) || Ordinary.isCare(second.text) { continue }
                // The review: after a care word a day is no surname (`Hort Do 16 Uhr`).
                if careLead, Ordinary.isDay(second.text) || Ordinary.isHoliday(second.text) { continue }
                // Fix CAU-301: after a care word, an everyday noun is no surname, as after a role (`Ergo Erstgespräch morgen`).
                // The review of CAU-318: by the shipped lists only, never a noun's end alone (`Hort Hartung` is a name).
                if careLead, !opinion.holdsSurname(second.text), EverydayNouns.contains(second.text) || opinion.isEveryday(second.text) == true { continue }
                // Fix CAU-264: a holiday after a word the tagger alone read as a first name is no surname (`Frohe Christmas`);
                // after a first name of the list it is one still, as a day is (`Ilka Ostern`).
                if Ordinary.isHoliday(second.text), !opinion.isFirstName(first.text) { continue }
                if Ordinary.isCommon(second.text), !Ordinary.isCalendar(second.text) { continue }
                // A code, not a surname: `M-RW`, `KFZ`.
                if !second.text.contains(where: \.isLowercase), second.text.count <= 4 { continue }
                // A first name that is an ordinary word too (`Miete`, `Kay`), or a word of a file's name, needs
                // a second word that is no ordinary one: on the list of surnames, unknown to the dictionary,
                // or read by the tagger with it.
                let taggedBoth = read.people.contains { $0.contains(first.range.lowerBound) && $0.upperBound >= second.range.upperBound }
                let language = read.language(first.range.lowerBound)
                let secondOrdinary = Ordinary.isCalendar(second.text) || Ordinary.knowsLower(second.text, words: words, language: language) == true && !opinion.holdsSurname(second.text)
                if read.fileLine || Ordinary.knowsLower(first.text, words: words, language: language) == true, secondOrdinary, !taggedBoth { continue }
                // At the start of a line, the list alone needs a second word no dictionary knows, or the
                // tagger's reading of both as one name (`Alfons Rosenhagen`, read as a place). A day or a
                // month beside a first name is that person's surname there too (N3, F021 AC-11): „<First>
                // Mittwoch ist meine Schwester“ went out with the day and came back with a stranger's surname.
                // Fix CAU-318 (its held-out check): not after a care word the first-name list holds, which leads a name as a role
                // does (`Hort Quellbach`): at a line's start `Hort <surname> abgeben` went out where the tagger read `Hort` as a place.
                if read.opens(i), !careLead, !read.taggedPerson(i), !Ordinary.isCalendar(second.text), Ordinary.knows(second.text, words: words) == true,
                   !read.tagged.contains(where: { $0.range.contains(first.range.lowerBound) && $0.range.upperBound >= second.range.upperBound }) { continue }
            }
            let range = (careLead ? second.range.lowerBound : first.range.lowerBound)..<second.range.upperBound
            let at = read.offset(range)
            out.append(Gate.Candidate(kind: .person, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                      evidence: [.firstName], rule: .N3))
        }
        return out
    }

    /// The review of CAU-318: right after a care word, a capitalised word is the name unless a shipped list calls it everyday:
    /// a word the surname list holds, a common word or a title of nobility too (`Pflege Groß Antrag`, `Pflege Graf Antrag`),
    /// and a word no list holds (`Pflege Hartschaft`), as after a care word the first-name list holds (`pairs`). An everyday
    /// noun on no name list (`Pflege Antrag`) and a word of the shipped list of the 30,000 commonest that no name list holds
    /// (`Pflege Wendung`) go as written; a noun's end alone never makes a word everyday there. Shipped lists only, the same on
    /// every device.
    func isNameAfterCare(_ i: Int, in read: Reading) -> Bool {
        let token = read.tokens[i], word = token.text
        guard i > 0, read.joined(i), Ordinary.isCare(read.tokens[i - 1].text), !read.tokens[i - 1].dot, token.capital, word.count >= 2,
              !read.inCode(i) else { return false }
        guard !Ordinary.isSmall(word), !Ordinary.isDay(word), !Ordinary.isHoliday(word), !Ordinary.isCare(word), !Ordinary.isKindWord(word),
              !Ordinary.isKin(word), !Ordinary.isRole(word), !Ordinary.isGreeting(word), !Ordinary.isEveryone(word),
              !Ordinary.isTitle(word) || Ordinary.isNobility(word) else { return false }
        if Ordinary.isNobility(word) { return true }
        if opinion.isSurnameAfterRole(word) { return !everydayNotName(word) }
        if Ordinary.isCalendar(word) || EverydayNouns.contains(word) || opinion.isEveryday(word) == true { return false }
        // Not a common word alone (`Neue`, `Alle`), nor one of the first-name list's that the common list holds.
        return !Ordinary.isCommon(word)
    }

    func namesAfterCare(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        read.tokens.indices.filter { isNameAfterCare($0, in: read) }.map { i in
            let at = read.offset(read.tokens[i].range)
            return Gate.Candidate(kind: .person, text: read.tokens[i].text, field: field, start: at.start, length: at.length,
                                  evidence: [.firstName], rule: .N3)
        }
    }

    // MARK: N5 · the tagger's guess

    /// The span rule: a person is one to four words, each capitalised or a particle (`von`, `van`,
    /// `de`, `zu`); a small word inside it ends the span (`Kasse den Fahrdienst` is two pieces, and
    /// no name). Particles only between two capitalised words.
    static func span(of text: String) -> [[String]] {
        pieces(of: text.split(whereSeparator: \.isWhitespace).map(String.init)) { $0 }
    }

    static func pieces<T>(of items: [T], _ word: (T) -> String) -> [[T]] {
        var out: [[T]] = [], current: [T] = []
        func end() {
            while let last = current.last, word(last).first?.isLowercase == true { current.removeLast() }
            if !current.isEmpty { out.append(current) }
            current = []
        }
        for item in items {
            let text = word(item)
            let previous = current.last.map(word)
            // `von`, `van`, `de`, `zu` after a capitalised word; `der`, `den` only after `von`, `van`.
            let particle = previous.map { ["von", "van", "de", "zu"].contains(text) && $0.first?.isUppercase == true
                || ["der", "den"].contains(text) && ["von", "van"].contains($0) } ?? false
            if text.first?.isUppercase == true, !Ordinary.isSmall(text) {
                if current.count == 4 { end() }
                current.append(item)
            } else if particle {
                current.append(item)
            } else {
                end()
            }
        }
        end()
        return out
    }

    /// N5: the tagger's people, cut by the span rule, with the words before the first name taken
    /// off that the dictionary knows as written (`Vater Arnulf Hufnagel`, `Patientin Rosemarie
    /// Ossenkamp`) — what someone is, not who.
    func taggedPeople(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        for tag in read.tagged where tag.kind == .person {
            let inside = read.tokens.indices.filter { tag.range.overlaps(read.tokens[$0].range) }
            for var piece in Self.pieces(of: inside, { read.tokens[$0].text }) {
                // What someone is, before or after the name: `Oma Gretl Furtkamp`, `Aunt Winifred`.
                // An id before a word (`X1 Büro`) and everyone greeted at once (`Damen`, `Herren`) are no part of a name.
                while let first = piece.first, piece.count > 1, Ordinary.isID(read.tokens[first].text) || Ordinary.isEveryone(read.tokens[first].text) { piece.removeFirst() }
                // `Damen und Herren` at the end, never after a title: `Herr Herren` is a name.
                while let last = piece.last, piece.count > 1, Ordinary.isEveryone(read.tokens[last].text),
                      !Ordinary.isTitle(read.tokens[piece[piece.count - 2]].withDot) { piece.removeLast() }
                while let first = piece.first, piece.count > 1, Ordinary.isKin(read.tokens[first].text) { piece.removeFirst() }
                while let last = piece.last, piece.count > 1, Ordinary.isKin(read.tokens[last].text) { piece.removeLast() }
                // CAU-205: what someone does, before the name, is no part of it: `Ergotherapeutin Dr. Ilka Sternwald`.
                // Only in front: a surname may be a role word (`Ilka Pfleger`).
                while let first = piece.first, piece.count > 1, Ordinary.isRoleLead(read.tokens[first].text) { piece.removeFirst() }
                // Fix CAU-299: `zu Hause`, `nach Hause` are no name, nor part of one (`Familie Quellbach zu Hause`).
                while let last = piece.last, read.inPhrase(last) {
                    piece.removeLast()
                    if let particle = piece.last, particle == last - 1 { piece.removeLast() }
                }
                // Fix CAU-299: a day after a kind word or a care word is no name, nor part of one (`Hort Sa`, `Kur Mo`).
                while let last = piece.last, read.dayAfterKind(last) || read.dayAfterLeadNoun(last, self) { piece.removeLast() }
                // The review of CAU-279: a day right after a role is no name (`Physio Sonntag`, `Arzt Do`).
                if piece.count == 1, Ordinary.isDay(read.tokens[piece[0]].text), piece[0] > 0, read.joined(piece[0]),
                   Ordinary.isRole(read.tokens[piece[0] - 1].text) { continue }
                // A lone word right after an article is a noun: `Ihr Tarif`, `die Nachbarn` (N5's lone-word test).
                if piece.count == 1, !typed, read.afterArticle(piece[0]) { continue }
                // Fix CAU-301: an everyday noun is no person alone, typed or not (`Physio Zuzahlung`).
                if piece.count == 1, everydayNounAlone(piece[0], in: read) { continue }
                // L1 with N5 (the lead's reading of 6b): a lone word the tagger read as a person and
                // the first-name list holds is kept, though the dictionary knows it in lowercase
                // (`Gernot`, `Ada`). Never a small word, a title, a calendar or a kinship word; never
                // by the surname list.
                // Greetings and common words at either end are no part of a name: `Liebe Frau Stein`.
                while let first = piece.first, piece.count > 1, Ordinary.isGreeting(read.tokens[first].text) || Ordinary.isCommon(read.tokens[first].text) && !Ordinary.isCalendar(read.tokens[first].text) { piece.removeFirst() }
                while let last = piece.last, piece.count > 1, Ordinary.isGreeting(read.tokens[last].text) || Ordinary.isCommon(read.tokens[last].text) && !Ordinary.isCalendar(read.tokens[last].text) { piece.removeLast() }
                // The first name's token, taken before the piece is cut: its place in the piece moves (TestFlight 276).
                if let at = piece.firstIndex(where: { opinion.isFirstName(read.tokens[$0].text) }), at > 0 {
                    let anchor = piece[at]
                    while piece.count > 1, let first = piece.first, first != anchor, !opinion.isFirstName(read.tokens[first].text),
                          !Ordinary.isTitle(read.tokens[first].withDot), Ordinary.knows(read.tokens[first].text, words: words) == true {
                        piece.removeFirst()
                    }
                }
                guard let first = piece.first, let last = piece.last else { continue }
                let range = read.tokens[first].range.lowerBound..<read.tokens[last].range.upperBound
                let at = read.offset(range)
                let word = read.tokens[first].text
                let listed = piece.count == 1 && (opinion.isFirstName(word) || opinion.cannotTell(word))
                out.append(Gate.Candidate(kind: .person, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                          evidence: listed ? [.tagger, .secondOpinion] : [.tagger], rule: listed ? .L1 : .N5,
                                          language: read.language(range.lowerBound)))
            }
        }
        return out
    }

    // MARK: N4 · a word no dictionary knows

    static var streetEnds: [String] { Ordinary.streetEnds }

    /// A capitalised word in running text that neither the German nor the English dictionary knows,
    /// as written or small, that is not on a list of ordinary words and does not look like a
    /// company, a street or a word made of two known ones, is a person. Not at the start of a
    /// sentence, not after an article.
    func unknownWords(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let tokens = read.tokens
        for i in tokens.indices {
            let token = tokens[i], text = token.text
            guard token.capital, text.count >= 3, !read.opens(i), !read.afterArticle(i), !Ordinary.neverAlone(text), !read.inCode(i) else { continue }
            // An abbreviation: `AOK`, `TÜV`.
            if text == text.uppercased(), text.count <= 4 { continue }
            let lower = text.lowercased()
            if Self.streetEnds.contains(where: { lower.hasSuffix($0) }) || Self.labels.contains(lower) { continue }
            if i + 1 < tokens.count, Self.legalForms.contains(tokens[i + 1].text.lowercased()) { continue }
            // Fix CAU-301: an everyday noun of what Causabee holds is no one, though the device's dictionary may not know it
            // (`Arzt Anamnesebogen`). Fix CAU-333: right after a role, a noun's end alone lets no word out (`Arzt Hartschaft`),
            // as after a care word since the review of CAU-318 (`Ergo Hartung`).
            if EverydayNouns.contains(text) { continue }
            let asked = text == text.uppercased() ? text.prefix(1) + text.dropFirst().lowercased() : Substring(text)
            guard Ordinary.knows(String(asked), words: words) == false, Ordinary.knowsLower(text, words: words) == false else { continue }
            // `Kuendigung` is `Kündigung`; `Badewannensitz` is two words the dictionary knows.
            let umlauts = LookAlikeNames.withUmlauts(String(asked))
            if umlauts != String(asked), words.knows(umlauts) == true { continue }
            if isCompound(String(asked)) { continue }
            if text.contains("-"), text.split(separator: "-").contains(where: { words.knows(String($0)) == true && !opinion.isName(String($0)) }) { continue }
            let at = read.offset(token.range)
            out.append(Gate.Candidate(kind: .person, text: text, field: field, start: at.start, length: at.length,
                                      evidence: [.unknownWord], rule: .N4))
        }
        return out
    }

    /// `Badewannensitz`, `Anhörungsbogen`: two words the dictionary knows, with `s`, `n`, `es` or `en`
    /// between. Not when the end is a name the list holds (`Kottmeier` is no `Brink` and `Meier`):
    /// the list raises, it never lowers.
    func isCompound(_ word: String) -> Bool {
        let letters = Array(word)
        guard letters.count >= 7 else { return false }
        for cut in 3...(letters.count - 3) {
            let rest = String(letters[cut...])
            let right = rest.prefix(1).uppercased() + rest.dropFirst()
            guard words.knows(right) == true, !opinion.isName(right) else { continue }
            let left = String(letters[..<cut])
            for link in ["", "s", "n", "es", "en", "e"] where left.hasSuffix(link) {
                let stem = String(left.dropLast(link.count))
                if stem.count >= 3, words.knows(stem) == true || words.knows(stem.lowercased()) == true { return true }
            }
        }
        return false
    }

    // MARK: A file's name

    static let fileName = try! NSRegularExpression(
        pattern: #"(?<![\p{L}\p{N}])[\p{L}\p{N}][\p{L}\p{N}_\-.]*\.(?i:pdf|jpe?g|png|heic|tiff?|gif|docx?|xlsx?|txt|eml|emlx|pages|numbers|odt|rtf)(?![\p{L}\p{N}])"#)

    /// `Arztbrief_Simone_Hollenbach_2026` → Arztbrief, Simone, Hollenbach, 2026; `ScanLottaLemke` too.
    static func pieces(ofStem stem: String) -> [String] {
        var out: [String] = []
        for part in stem.split(whereSeparator: { "_-. ".contains($0) }) {
            var current = ""
            for character in part {
                if character.isUppercase, let last = current.last, last.isLowercase { out.append(current); current = "" }
                current.append(character)
            }
            if !current.isEmpty { out.append(current) }
        }
        return out
    }

    /// A file's name is cut where its words meet, and its words read as a line by the same rules:
    /// `Kuendigung_Casper_Hermanns.pdf` teaches Casper Hermanns, `scan-lotta-lemke.jpg` lotta lemke,
    /// learned as written in the name.
    func fileNames(in text: String, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let ns = NSRange(text.startIndex..., in: text)
        for match in Self.fileName.matches(in: text, range: ns) {
            guard let range = Range(match.range, in: text) else { continue }
            let written = String(text[range])
            let stem = URL(fileURLWithPath: written).deletingPathExtension().lastPathComponent
            // A plain word with an extension is no file's name in running text (`Rechnung.pdf` is one).
            guard field == .attachmentName || stem.contains(where: { "_-".contains($0) }) || stem.contains(where: \.isUppercase) && stem.dropFirst().contains(where: \.isUppercase) else { continue }
            let pieces = Self.pieces(ofStem: stem).filter { $0.count >= 2 && !$0.contains(where: \.isNumber) }
            guard !pieces.isEmpty else { continue }
            let line = pieces.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
            let read = Reading(text: line, finder: self, fileLine: true)
            var candidates = titled(read, field: field) + pairs(read, field: field) + taggedPeople(read, field: field)
                + companies(read, field: field) + unknownWords(read, field: field)
            candidates = candidates.filter { $0.kind == .person || $0.kind == .organization }
            // The line's capitals are the reader's, not the writer's: a company there needs a name
            // word that is no ordinary one (`bank_details.pdf` names no company).
            candidates = candidates.filter { candidate in
                candidate.kind != .organization || Pseudonymizer.words(candidate.text).contains { word in
                    !Ordinary.isKindWord(word) && Ordinary.knowsLower(word, words: words) != true
                }
            }
            for candidate in candidates {
                let words = candidate.text.split(separator: " ").map { word in pieces.first { $0.lowercased() == word.lowercased() } ?? String(word) }
                var named = candidate
                named.text = words.joined(separator: " ")
                named.start = match.range.location
                named.length = 0
                out.append(named)
            }
        }
        return out
    }

    // MARK: L1 · a first name written small

    /// The words that stand before a person: prepositions, and asking, telling, calling.
    static var beforePerson: Set<String> { Ordinary.beforePerson }

    /// What the owner types in a chat or a note is often all in lowercase (`frag tobias …`, `anruf bei
    /// ulrike`). A lowercase word the list holds as a first name is a person where the word before
    /// it stands before a person, or where it owns something (`sina's idea`): the list raises a
    /// word another rule's anchor doubts (L1), whatever this device's dictionary knows of it. Never
    /// a small word, a title, a calendar or kinship word, or a word of the common list.
    func lowercaseFirstNames(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let tokens = read.tokens
        for i in tokens.indices {
            let token = tokens[i]
            guard token.text.count >= 3, token.text == token.text.lowercased(), !token.text.contains("-"), !Ordinary.neverAlone(token.text) else { continue }
            var word = token.text, range = token.range
            // `sina's`: the name, without its ending.
            let owns = word.hasSuffix("'s") || word.hasSuffix("’s")
            if owns { word = String(word.dropLast(2)); range = range.lowerBound..<read.text.index(range.upperBound, offsetBy: -2) }
            let anchored = owns || (read.joined(i) && Self.beforePerson.contains(tokens[i - 1].text.lowercased()))
            guard anchored, !token.dot || range.upperBound < token.range.upperBound,
                  opinion.isFirstName(word.prefix(1).uppercased() + word.dropFirst()) else { continue }
            // `bei max. 20`: an abbreviation, not a name.
            if token.dot && !owns { continue }
            let at = read.offset(range)
            out.append(Gate.Candidate(kind: .person, text: word, field: field, start: at.start, length: at.length,
                                      evidence: [.secondOpinion, .label], rule: .L1))
        }
        return out
    }

    // MARK: S4 · a place the tagger reads

    /// A town alone only if the tagger read it as a place, the dictionary does not know it in
    /// lowercase (in the text's language), and it is not a small word; the vetoes as for a person.
    func taggedPlaces(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        for tag in read.tagged where tag.kind == .place {
            let inside = read.tokens.indices.filter { tag.range.overlaps(read.tokens[$0].range) }
            for var piece in Self.pieces(of: inside, { read.tokens[$0].text }) {
                // CAU-205: a role before a name read as a place (`Nachbarin Herr Tannhauf anrufen`): the role
                // stays visible, and a title after it makes the rest a person's, which N2 finds.
                if let lead = piece.first, Ordinary.isRole(read.tokens[lead].text) {
                    while let first = piece.first, piece.count > 1, Ordinary.isRole(read.tokens[first].text) { piece.removeFirst() }
                    if let first = piece.first, Ordinary.isTitle(read.tokens[first].withDot) || Ordinary.isTitle(read.tokens[first].text) { continue }
                }
                // Fix CAU-299: `nach Hause` is no place, nor a day after a care word (`Psychotherapie Sa`).
                while let last = piece.last, read.inPhrase(last) {
                    piece.removeLast()
                    if let particle = piece.last, particle == last - 1 { piece.removeLast() }
                }
                while let last = piece.last, read.dayAfterKind(last) || read.dayAfterLeadNoun(last, self) { piece.removeLast() }
                guard let first = piece.first, let last = piece.last else { continue }
                if piece.count == 1, read.afterArticle(first) { continue }
                // Fix CAU-301: an everyday noun is no place alone (`Hausarzt Zuzahlung`).
                if piece.count == 1, everydayNounAlone(first, in: read) { continue }
                let range = read.tokens[first].range.lowerBound..<read.tokens[last].range.upperBound
                let at = read.offset(range)
                out.append(Gate.Candidate(kind: .place, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                          evidence: [.tagger], rule: .S4, language: read.language(range.lowerBound)))
            }
        }
        return out
    }

    // MARK: S4 · a town in an address line

    /// The words a town stands after in an address line: `wir wohnen in …`, `sie kommt aus …`.
    static let townBefore: Set<String> = ["in", "aus"]

    /// Fix, 28 Nov 2026: a made-up town (`Feldau`) went out, because the spell checker knows it as
    /// written and the tagger did not read it. On a line that holds an address part — a street, a
    /// postcode with its town, a PO box — a capitalised word right after `in` or `aus`, or right after
    /// the address part and a comma (`Lindenweg 4, Feldau`), is a town, unless it is an everyday word
    /// (`aus Versehen`, `in Ordnung`). A town after a postcode is the postcode's shape (S4).
    func addressTowns(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        let text = read.text
        // Every address part has a number, but a street's name alone (`Lindenstraße`).
        guard text.contains(where: \.isNumber) || text.contains(where: \.isUppercase) else { return [] }
        let whole = NSRange(text.startIndex..., in: text)
        var parts: [Range<String.Index>] = []
        for regex in Shapes.streets + [Shapes.opened, Shapes.poBox] + Shapes.postal {
            for match in regex.matches(in: text, range: whole) {
                if let range = Range(match.range, in: text) { parts.append(range) }
            }
        }
        guard !parts.isEmpty else { return [] }
        func line(of index: String.Index) -> Range<String.Index> {
            let start = text[..<index].lastIndex(where: \.isNewline).map { text.index(after: $0) } ?? text.startIndex
            let end = text[index...].firstIndex(where: \.isNewline) ?? text.endIndex
            return start..<end
        }
        let lines = parts.map { line(of: $0.lowerBound) }
        var out: [Gate.Candidate] = []
        for i in read.tokens.indices {
            let token = read.tokens[i]
            guard token.capital, token.text.count >= 2, lines.contains(where: { $0.contains(token.range.lowerBound) }),
                  !parts.contains(where: { $0.overlaps(token.range) }), !read.inCode(i) else { continue }
            let afterWord = read.joined(i) && Self.townBefore.contains(read.tokens[i - 1].text.lowercased())
            let afterPart = parts.contains { $0.upperBound <= token.range.lowerBound
                && text[$0.upperBound..<token.range.lowerBound].trimmingCharacters(in: .whitespaces) == "," }
            // A word right before the next address part names it, not a town: `1010 Wien, Zweigstelle 8001 Zürich`.
            let beforePart = parts.contains { $0.lowerBound >= token.range.upperBound
                && text[token.range.upperBound..<$0.lowerBound].allSatisfy { $0 == " " || $0 == "\t" } }
            guard afterWord || afterPart, !beforePart, !Ordinary.neverAlone(token.text), opinion.isEveryday(token.text) != true else { continue }
            let at = read.offset(token.range)
            out.append(Gate.Candidate(kind: .place, text: token.text, field: field, start: at.start, length: at.length,
                                      evidence: [.shape], rule: .S4, language: read.language(token.range.lowerBound)))
        }
        return out
    }

    /// The words a town stands after in running text: `Treffen in …`, `aus …`, `nach …`, `bei …`.
    static let placeBefore: Set<String> = ["in", "aus", "nach", "bei"]

    /// Fix CAU-278, as the owner chose on 28 Nov ("b — only clear cases"): a made-up town in running
    /// text, with no address on the line, is hidden when it is clearly a town: right after `in`, `aus`,
    /// `nach` or `bei`, a word written with a capital that ends as towns do (`Erlenhausen`, `Moosheim`,
    /// `Lindenstadt`), on no shipped everyday list, no set phrase and no everyday noun. A town without such
    /// an end goes as written there, as in 1.1.8 (`Treffen in Kleinhorst`); in an address it is hidden
    /// (`addressTowns`). Shipped lists only: the same on every device; without them, nothing changes.
    func townsAfterWord(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        for i in read.tokens.indices where read.joined(i) {
            let token = read.tokens[i]
            guard token.capital, token.text.count >= 2, token.text.contains(where: \.isLowercase),
                  Self.placeBefore.contains(read.tokens[i - 1].text.lowercased()), !read.inCode(i), !read.inCode(i - 1) else { continue }
            let word = token.text
            guard hasTownEnd(word), !Ordinary.neverAlone(word), !Ordinary.isSetPhrase(word), !EverydayNouns.contains(word),
                  opinion.isEveryday(word) == false, !isEverydayCompound(word) else { continue }
            let at = read.offset(token.range)
            out.append(Gate.Candidate(kind: .place, text: word, field: field, start: at.start,
                                      length: at.length, evidence: [.shape], rule: .S4, language: read.language(token.range.lowerBound)))
        }
        return out
    }

    /// The words a lone first name stands after in running text (CAU-279): `infos von …`, `Termin mit …`.
    static let firstNameBefore: Set<String> = ["von", "mit", "für", "an", "bei", "zu"]

    /// Fix CAU-279: with no names learned yet, `Das sind infos von <first name> zur Ergotherapeutin` went out
    /// as written unless Apple's tagger read the name. Right after `von`, `mit`, `für`, `an`, `bei` or `zu`, with
    /// only a space between, a word with a capital that the shipped first-name list holds is a person — when it
    /// clearly is one (principle 11): not among the shipped list's 30,000 commonest words (`mit Rose`, `im
    /// Sommer`, `an Bord`; common first names, `Peter`, are left to the tagger, as before), no care word (`von
    /// Ergo`), no kin word (`an Mama`), no day or month (`von Mai`), and not written all in capitals (`bei
    /// ERGO`, a company). In a German run only: `an` is an English word too. Shipped lists only, the same on
    /// every device; a list that cannot be read hides.
    func firstNamesAfterWord(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        for i in read.tokens.indices where read.joined(i) {
            let token = read.tokens[i], word = token.text
            guard token.capital, word.count >= 3, !Ordinary.isShouted(word), Self.firstNameBefore.contains(read.tokens[i - 1].text.lowercased()),
                  !read.inCode(i), !read.inPhrase(i), read.language(token.range.lowerBound) == "de" else { continue }
            guard !Ordinary.neverAlone(word), !Ordinary.isSetPhrase(word), !EverydayNouns.contains(word), opinion.isFirstName(word),
                  opinion.isEveryday(word) != true, opinion.isCommonest(word) != true else { continue }
            let at = read.offset(token.range)
            out.append(Gate.Candidate(kind: .person, text: word, field: field, start: at.start, length: at.length,
                                      evidence: [.firstName, .secondOpinion], rule: .L1))
        }
        return out
    }

    /// The words a lone surname stands after in running text (CAU-336): `Termin mit …`, `Brief von …`.
    static let surnameBefore: Set<String> = ["mit", "für", "bei", "von"]

    /// Fix CAU-336: a lone surname of the shipped list right after `mit`, `für`, `bei` or `von` was hidden only where the Mac's
    /// tagger read it (`Es geht mit Riester weiter.`); on the iPhone it went out. Now a word there, with only a space between,
    /// written with a capital, is a person when it clearly is a surname (principle 11): on the shipped surname list and on no
    /// other shipped list — not on the first-name list (the rule above reads those), not among the 50,000 words of the shipped
    /// word list nor on the everyday lists (`mit Klingel`, `mit Termin`), no set phrase, care word, day or title, not in
    /// capitals (`bei ERGO`), no word of health and care (`HealthWords`: `Rezept für Insulin`, `lebt mit Parkinson`, the
    /// review) — or one of the commonest surnames chosen by hand (`bei Krause`). Not the test of a compound of
    /// everyday words the town rule reads: surnames are made so as often (`Grobschmidt`, `Hardung`). In a German run only.
    /// Shipped lists only, the same on every device; a list that cannot be read says nothing.
    func surnamesAfterWord(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        for i in read.tokens.indices where read.joined(i) {
            let token = read.tokens[i], word = token.text
            guard token.capital, word.count >= 3, word.contains(where: \.isLowercase), !Ordinary.isShouted(word),
                  Self.surnameBefore.contains(read.tokens[i - 1].text.lowercased()), !read.inCode(i), !read.inPhrase(i),
                  read.language(token.range.lowerBound) == "de" else { continue }
            guard !Ordinary.neverAlone(word), !Ordinary.isSetPhrase(word), !Ordinary.isDay(word), !Ordinary.isHoliday(word),
                  !Ordinary.isSurnameNoun(word), !EverydayNouns.contains(word), !HealthWords.contains(word),
                  opinion.lists.isFirstName(word) == false else { continue }
            let spelled = [word, word.replacingOccurrences(of: "ß", with: "ss")]
            let clear = spelled.contains(where: { opinion.lists.isSurname($0) == true }) && opinion.lists.isEveryday(word) == false
                && (opinion.lists.commonestRank(word) ?? 0) > Self.wordListCount
            guard clear || Ordinary.isCommonSurname(word) else { continue }
            let at = read.offset(token.range)
            out.append(Gate.Candidate(kind: .person, text: word, field: field, start: at.start, length: at.length,
                                      evidence: [.secondOpinion, .label], rule: .L1))
        }
        return out
    }

    /// The words of the shipped word list, ranked: a word past them is on none of them.
    static let wordListCount = 50_000

    /// Fix CAU-334: right after `in`, `aus` or `nach`, a first name of the shipped list went out on the iPhone, where Apple's
    /// tagger did not read it, and was hidden as a place on the Mac, where it did (`Gruß aus Mina`, `In Mina war es kalt`).
    /// Now a word there, with a capital, that the shipped first-name list holds is a place, with the guards of the rule
    /// above: not among the 30,000 commonest words nor on the shipped everyday list (`in Rose`, `aus Liebe`), no set phrase
    /// (`in Kraft`, `nach Hause`), no care word, day or title, not in capitals; after `in` only in a German run. Where the
    /// tagger read it as a person it stays that (CAU-306). Shipped lists only, the same on every device.
    func firstNamesAfterPlaceWord(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        for i in read.tokens.indices where read.placeWordBefore(i) {
            let token = read.tokens[i], word = token.text
            guard token.capital, word.count >= 3, !Ordinary.isShouted(word), !read.inCode(i), !read.inCode(i - 1), !read.inPhrase(i),
                  !read.taggedPerson(i) else { continue }
            // `in` is an English word too: there only in a German run (`Write its to-dos in German.`, Causabee's own line).
            if read.tokens[i - 1].text.lowercased() == "in", read.language(token.range.lowerBound) != "de" { continue }
            guard !Ordinary.neverAlone(word), !Ordinary.isSetPhrase(word), !EverydayNouns.contains(word), opinion.isFirstName(word),
                  opinion.isEveryday(word) != true, opinion.isCommonest(word) != true else { continue }
            let at = read.offset(token.range)
            out.append(Gate.Candidate(kind: .place, text: word, field: field, start: at.start, length: at.length,
                                      evidence: [.shape], rule: .S4, language: read.language(token.range.lowerBound)))
        }
        return out
    }

    /// The ends that make a word in running text clearly a town (the owner's "b"), with three letters
    /// or more before them. Not the ends everyday words have as often (`-tal`, `-hof`, `-see`, `-holz`).
    static let proseTownEnds = ["heim", "stadt", "hausen", "dorf", "burg", "berg", "feld", "felde", "furt", "hofen", "ingen", "ow",
                                "itz", "bach", "au", "stein", "wiesen", "born", "rode", "leben", "stedt", "büttel", "beck", "hagen",
                                "horst", "brück", "kirchen", "weiler", "walde", "hain"]

    /// `-au` is a town's end (`Feldau`, `Lindenau`), but not where an everyday word ends the word:
    /// `Bau`, `Ausbau`, `Umbau`, `Frau`, `Stau`, `Schau`.
    func hasTownEnd(_ word: String) -> Bool {
        let lower = word.lowercased()
        guard let end = Self.proseTownEnds.filter({ lower.hasSuffix($0) && lower.count >= $0.count + 3 }).max(by: { $0.count < $1.count })
        else { return false }
        if end == "au" {
            let letters = Array(lower)
            for cut in 0...(letters.count - 3) {
                let tail = String(letters[cut...])
                if opinion.isEveryday(tail) == true || EverydayNouns.contains(tail) { return false }
            }
        }
        return true
    }

    /// The ends of German town names: `-heim`, `-feld`, `-stadt`, `-hausen`. A compound of everyday words
    /// with one of them is a town still (`Steinfeld`, `Neustadt`).
    static let townEnds = ["heim", "feld", "felde", "stadt", "dorf", "berg", "burg", "hausen", "ingen", "bach", "hof", "kirchen",
                           "kirch", "brück", "brücken", "tal", "thal", "wald", "walde", "horst", "hagen", "born", "furt", "rode",
                           "leben", "stedt", "büttel", "beck", "see", "hain", "weiler", "werder", "winkel", "bruch", "heide",
                           "kamp", "holz", "münster", "brunn", "bronn", "dingen", "lingen", "hude", "siek", "lohe", "ow", "itz",
                           "stein", "wiese", "wiesen"]

    /// Fix CAU-278: an everyday German noun rarer than the list's 30,000 words, after `bei`, `aus`, `nach`,
    /// `in`: one with a noun's end no town has (`Verjährung`, `Mobilisation`, `Bronchitis`, `Mammographie`),
    /// or a compound of everyday words, of two or more (`Rückfragen`, `Terminabsprache`,
    /// `Kontoführungsgebühr`). Not when it ends as a town does (`Steinfeld`). Read from shipped lists only:
    /// the same on every device.
    func isEverydayCompound(_ word: String) -> Bool {
        let lower = word.lowercased()
        // The second review: ends of papers, the body and fees, before the town ends (`Beinbruch`).
        if Self.caseEnds.contains(where: { lower.hasSuffix($0) && lower.count >= $0.count + 3 }) { return true }
        if Self.townEnds.contains(where: { lower.hasSuffix($0) }) { return false }
        if Self.nounEnds.contains(where: { lower.hasSuffix($0) && lower.count >= $0.count + 3 }) { return true }
        return isCompound(of: lower, depth: 0)
    }

    /// A word on a shipped everyday list, or a compound of them: front, link (`s`, `n`, `es`, `en`, `e`), end.
    private func isEverydayPart(_ part: String, depth: Int) -> Bool {
        if opinion.isEveryday(part) == true || Ordinary.isSetPhrase(part) || EverydayNouns.contains(part) { return true }
        return depth < 2 && isCompound(of: part, depth: depth + 1)
    }

    private func isCompound(of lower: String, depth: Int) -> Bool {
        let letters = Array(lower)
        guard letters.count >= 6 else { return false }
        for cut in 2...(letters.count - 3) {
            let right = String(letters[cut...])
            guard opinion.isEveryday(right) == true || Ordinary.isSetPhrase(right) || EverydayNouns.contains(right) else { continue }
            let left = String(letters[..<cut])
            if Self.compoundFronts.contains(left) { return true }
            for link in ["", "s", "n", "es", "en", "e"] where left.hasSuffix(link) {
                let stem = String(left.dropLast(link.count))
                guard stem.count >= 3 else { continue }
                // `Hüftoperation`, `Sparbuch`, `Lieferadresse`: the first word loses its end in the compound.
                if ["", "e", "en", "n"].contains(where: { opinion.isEveryday(stem + $0) == true }) || isEverydayPart(stem, depth: depth) { return true }
            }
        }
        return false
    }

    /// The ends of German nouns no town name has: `-ung`, `-heit`, `-keit`, `-schaft`, `-tion`.
    static let nounEnds = ["ung", "ungen", "heit", "keit", "schaft", "tion", "tionen", "sion", "ität", "ismus", "itis", "ose", "graphie",
                           "grafie", "therapie", "skopie", "logie", "ierung", "nis"]

    /// The second review's ends: `Geburtsurkunde`, `Kniegelenk`, `Zahnspange`, `Beinbruch`, `Nierenstein`,
    /// `Parkgebühren`, `Bremsbeläge`, `Feiertagszuschlag`. Checked before the town ends. Not `-bruch` and
    /// `-stein`: towns end so too, and the made-up `Moorbruch` and `Mergelstein` went out with them.
    static let caseEnds = ["urkunde", "gelenk", "spange", "gebühr", "gebühren", "beläge", "zuschlag"]

    /// The fronts of German compounds that are no word alone: `Rückfragen`, `Hauptsache`, `Nebenkosten`.
    static let compoundFronts: Set<String> = ["rück", "haupt", "neben", "zusatz", "sonder", "gesamt", "zwischen", "wieder",
                                              "gegen", "ober", "unter", "über", "vor", "nach", "ab", "an", "auf", "aus", "ein",
                                              "mit", "zu", "fehl", "miss", "teil", "voll", "halb", "fern", "nah"]

    // MARK: N6 · a company

    static let legalForms: Set<String> = ["gmbh", "mbh", "ag", "ug", "kg", "ohg", "gbr", "se", "kgaa", "ltd", "inc", "llc", "plc", "partg", "e.v"]

    /// The words that name a business when they stand after its name: `Weserland BKK`.
    static let kindsAfter: Set<String> = ["bkk", "ikk", "aok", "hkk", "versicherung", "bank", "apotheke", "werkstatt", "lettings", "ltd"]

    /// A legal form (`GmbH`, `AG`, `e. V.`) after one to four capitalised words, or a word that says
    /// what a business is (`Kanzlei`, `Praxis`, `Werkstatt`, `Krankenkasse`) beside a capitalised
    /// name; and the tagger's organisations. The gate keeps a company of one ordinary word out.
    func companies(_ read: Reading, field: Entity.Field) -> [Gate.Candidate] {
        var out: [Gate.Candidate] = []
        let tokens = read.tokens
        func key(_ i: Int) -> String { tokens[i].text.lowercased() }
        func isName(_ i: Int) -> Bool {
            tokens[i].capital && !Ordinary.isSmall(tokens[i].text) && !Ordinary.isGreeting(tokens[i].text) && !Ordinary.isCalendar(tokens[i].text)
                && !(Ordinary.isCommon(tokens[i].text) && !Ordinary.isKindWord(tokens[i].text))
        }
        func near(_ i: Int) -> Bool { read.joined(i) || tokens[i].gap.trimmingCharacters(in: .whitespaces) == "&" }
        func add(_ from: Int, _ to: Int, _ evidence: Gate.Evidence) {
            // N6 (the lead, 17 November, at Build): the whole company is hidden, its kind word too —
            // `[Company A]` for `Sanitätshaus Krull KG` — as the old rules do. The kind word alone is
            // still no one, and is never learned as a part (`Pseudonymizer.organization`).
            guard (from...to).contains(where: { !Ordinary.isKindWord(tokens[$0].text) }) else { return }
            // `e. V.`, `Ltd.`, `Inc.`: the legal form's own full stop belongs to it.
            let dotted = tokens[to].dot && ["v", "ltd", "inc", "co"].contains(key(to))
            let range = tokens[from].range.lowerBound..<(dotted ? read.text.index(after: tokens[to].range.upperBound) : tokens[to].range.upperBound)
            let at = read.offset(range)
            out.append(Gate.Candidate(kind: .organization, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                      evidence: [evidence], rule: .N6))
        }
        for i in tokens.indices {
            let k = key(i)
            // `e. V.`: two tokens.
            let isLegal = Self.legalForms.contains(k) || k == "v" && i > 0 && tokens[i - 1].text.lowercased() == "e" && tokens[i - 1].dot
            if isLegal, i > 0, near(i) || tokens[i].gap == ". " {
                var start = i - (k == "v" ? 1 : 0)
                var from = start
                while from > 0, from - 1 >= 0, near(from), isName(from - 1), start - from < 4 { from -= 1 }
                // What stands before the kind word and the dictionary knows is no part of the name: `Rückruf Sanitätshaus Krull KG`.
                if let kind = (from..<start).first(where: { Ordinary.isKindWord(tokens[$0].text) }) {
                    while from < kind, Ordinary.knows(tokens[from].text, words: words) == true { from += 1 }
                }
                start = from
                if start < i - (k == "v" ? 1 : 0) { add(start, i, .legalForm) }
                continue
            }
            guard Ordinary.isKindWord(tokens[i].text), tokens[i].capital || Self.kindsAfter.contains(k) else { continue }
            // The kind word, then its name: `Werkstatt Sadowski`, `Kanzlei Eisenhut & Partner`, `BKK Hafenwerk`.
            var end = i
            // Fix CAU-299: a day is no business's name (`Termin Kita Mo 9 Uhr`); it ends the name (`[Company A] Mo 9 Uhr` for `Kita Sternwald Mo 9 Uhr`).
            // Fix CAU-318: after a care word, an everyday word on no name list is no business's name, and ends it (`Kita
            // Antrag`, `KITA Antrag`; `[Company A] Antrag` for `Kita Quellbrink Antrag`).
            let careKind = Ordinary.isCare(tokens[i].text)
            func careName(_ j: Int) -> Bool { careKind && j == i + 1 && isNameAfterCare(j, in: read) }
            while end + 1 < tokens.count, near(end + 1), isName(end + 1) || careName(end + 1), !Ordinary.isDay(tokens[end + 1].text), end - i < 3,
                  !Self.legalForms.contains(key(end + 1)), !(careKind && !Ordinary.isTitle(tokens[end + 1].text) && everydayNotName(tokens[end + 1].text)) { end += 1 }
            // CAU-205: a role before a name is a person's (`Steuerberater Frau Quellbach`, `Notar Torvak`): the role
            // stays visible (N2). Only with a firm's sign after it is it a company: `Steuerberater Torvak & Partner`.
            let firm = end > i && (i + 1...end).contains { tokens[$0].gap.contains("&") || Ordinary.isKindWord(tokens[$0].text) && !Ordinary.isRole(tokens[$0].text) }
            if Ordinary.isRole(tokens[i].text), !firm { continue }
            if end > i { add(i, end, .kindWord) }
            // The name, then its kind: `Weserland BKK`.
            if Self.kindsAfter.contains(k), i > 0, near(i), isName(i - 1), !Ordinary.isKindWord(tokens[i - 1].text) { add(i - 1, i, .kindWord) }
        }
        for tag in read.tagged where tag.kind == .organization {
            let inside = read.tokens.indices.filter { tag.range.overlaps(read.tokens[$0].range) }
            for var piece in Self.pieces(of: inside, { read.tokens[$0].text }) {
                // Fix CAU-279: a role before a title is a person's, not a firm's: the tagger read `Ergo Frau Sternwald`
                // as the insurer. The role stays visible, and N2 finds the name after the title (`Ergo Frau [Person A]`).
                if let lead = piece.first, Ordinary.isCareRole(read.tokens[lead].text) {
                    while let first = piece.first, piece.count > 1, Ordinary.isCareRole(read.tokens[first].text) { piece.removeFirst() }
                    if let first = piece.first, Ordinary.isTitle(read.tokens[first].withDot) || Ordinary.isTitle(read.tokens[first].text) { continue }
                    // The review: a day after the role is no firm (`Physio Do 10:00`); nor, fix CAU-301, an everyday noun
                    // no surname list holds (`Ergo Erstgespräch morgen`). Fix CAU-333: by the shipped list, never a noun's end alone.
                    if piece.allSatisfy({ Ordinary.isDay(read.tokens[$0].text) || Ordinary.isCareRole(read.tokens[$0].text)
                        || EverydayNouns.contains(read.tokens[$0].text) && !opinion.holdsSurname(read.tokens[$0].text) }) { continue }
                }
                // Fix CAU-299: after a word that says what a business is, or a care word, a day is no part of its name.
                if let lead = piece.first, Ordinary.isKindWord(read.tokens[lead].text) || Ordinary.isCare(read.tokens[lead].text) {
                    while let last = piece.last, piece.count > 1, Ordinary.isDay(read.tokens[last].text) { piece.removeLast() }
                }
                // Fix CAU-318: nor, after a care word, an everyday word on no name list (`Kita Antrag`).
                if let lead = piece.first, Ordinary.isCare(read.tokens[lead].text) {
                    while let last = piece.last, piece.count > 1, everydayNotName(read.tokens[last].text) { piece.removeLast() }
                }
                guard let first = piece.first, let last = piece.last else { continue }
                if Self.isPOBox(piece, in: read) { continue }
                // Fix CAU-301: an everyday noun alone is no firm (`Arzt Bilanz`), nor a role and one (`Zahnarzt Röntgenbilder`).
                if piece.count == 1, everydayNounAlone(first, in: read) { continue }
                if piece.count == 2, Ordinary.isRole(read.tokens[first].text), !Ordinary.isTitle(read.tokens[first].text),
                   everydayNounAlone(last, in: read) { continue }
                // Fix CAU-337: nor a role and a day (`Psychiatrist Sa`), as CAU-304 reads a day after every role.
                if piece.count == 2, Ordinary.isRole(read.tokens[first].text), !Ordinary.isTitle(read.tokens[first].text),
                   Ordinary.isDay(read.tokens[last].text) || Ordinary.isHoliday(read.tokens[last].text) { continue }
                let range = read.tokens[first].range.lowerBound..<read.tokens[last].range.upperBound
                let at = read.offset(range)
                out.append(Gate.Candidate(kind: .organization, text: String(read.text[range]), field: field, start: at.start, length: at.length,
                                          evidence: [.tagger], rule: .N6))
            }
        }
        return out
    }

    /// Fix CAU-278: the tagger read `PO` of `Check the PO box today` as a company. `PO box` is an everyday
    /// phrase; with its number it is an address part, which the PO box shape hides (S4).
    static func isPOBox(_ piece: [Int], in read: Reading) -> Bool {
        let words = piece.map { read.tokens[$0].text.lowercased() }
        guard let first = words.first, ["po", "p"].contains(first), words.allSatisfy({ ["po", "p", "o", "box"].contains($0) }) else { return false }
        if words.contains("box") { return true }
        guard let last = piece.last, last + 1 < read.tokens.count, read.tokens[last + 1].text.lowercased() == "box" else { return false }
        return read.joined(last + 1) || read.tokens[last + 1].gap.trimmingCharacters(in: .whitespaces) == "."
    }

    // MARK: N7 · a sender

    /// The shown name of a sender is a name when it is two words or more, or has a legal form, or
    /// the list knows it as a name and the dictionary does not know it in lowercase, or the address
    /// carries it. A one-word shown name the dictionary knows is no person (`Krankenkasse <…>`); the
    /// address is found by its own rule (S1).
    func sender(_ line: String, field: Entity.Field) -> [Gate.Admitted] {
        guard !line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        var candidates = Shapes.candidates(in: line, field: field)
        if let name = Email.displayName(in: line) {
            let at = (line as NSString).range(of: name)
            let parts = Pseudonymizer.words(name)
            let legal = CompanyForm.looksIncorporated(name) && !(parts.count == 1 && Ordinary.isKindWord(name))
            let kind = parts.count >= 2 && parts.contains(where: Ordinary.isKindWord)
            var person = parts.count >= 2 || legal
            // One word: the cheap tests first, the list last, so a list is loaded only for a word
            // that passes every other (F020 AC-17).
            // N7 is the sender's: a recipient's shown name is learned as before (F020 AC-13).
            if !person, field != .from { person = true }
            if !person {
                person = CompanyForm.addressParts(of: line).contains(Pseudonymizer.key(name))
                    || Ordinary.knows(name, words: words) != true
                    || Ordinary.knowsLower(name, words: words) != true && opinion.mayBeName(name)
            }
            if person, at.location != NSNotFound {
                let company = legal || kind
                candidates.append(Gate.Candidate(kind: company ? .organization : .person, text: name, field: field, start: at.location,
                                                 length: at.length, evidence: legal ? [.legalForm] : kind ? [.kindWord] : [.sender], rule: .N7))
            }
        }
        let admitted = Self.resolvingOverlaps(candidates.compactMap { Gate.admit($0, typed: false, words: words) })
        return forcesStance || Stance.isOn ? placing(admitted, in: line) : admitted
    }

    // MARK: The tagger

    struct Tagged { var kind: Entity.Kind; var range: Range<String.Index> }

    /// On iPhone, Apple's name tagger stays empty for the whole process when it is used before its
    /// language models are asked for. No error, just no names (probes on an iPhone 15 Pro, iOS 27.0.1,
    /// 19 November 2026). So the models of the languages it reads (N8: German and English) are asked
    /// for once, before the first tagging, and waited for, at most three seconds. If they don't answer
    /// in time, tagging goes on as before.
    static let modelsAsked: Bool = {
        let languages: [NLLanguage] = [.german, .english]
        askedLock.lock(); askedLanguages = languages; askedLock.unlock()
        let group = DispatchGroup()
        for language in languages {
            group.enter()
            NLTagger.requestAssets(for: language, tagScheme: .nameType) { _, _ in group.leave() }
        }
        return group.wait(timeout: .now() + 3) == .success
    }()

    /// The languages whose models were asked for, in the one-time setup above.
    static var asked: [NLLanguage] { askedLock.lock(); defer { askedLock.unlock() }; return askedLanguages }
    private static let askedLock = NSLock()
    nonisolated(unsafe) private static var askedLanguages: [NLLanguage] = []

    /// N8: each paragraph in its own language when German or English is clear, German when it is
    /// not; paragraphs of one language read together, as the tagger reads that run alone.
    func tagged(_ text: String) -> [Tagged] {
        _ = Self.modelsAsked
        var out: [Tagged] = []
        for (range, language) in Self.runs(of: text, main: language ?? Self.language(of: text), forced: language != nil) {
            let part = String(text[range])
            let tagger = NLTagger(tagSchemes: [.nameType])
            tagger.string = part
            tagger.setLanguage(language, range: part.startIndex..<part.endIndex)
            tagger.enumerateTags(in: part.startIndex..<part.endIndex, unit: .word, scheme: .nameType,
                                 options: [.omitWhitespace, .omitPunctuation, .omitOther, .joinNames]) { tag, found in
                let kind: Entity.Kind? = switch tag {
                case .personalName?: .person
                case .placeName?: .place
                case .organizationName?: .organization
                default: nil
                }
                guard let kind else { return true }
                let lower = text.index(range.lowerBound, offsetBy: part.distance(from: part.startIndex, to: found.lowerBound))
                let upper = text.index(lower, offsetBy: part.distance(from: found.lowerBound, to: found.upperBound))
                out.append(Tagged(kind: kind, range: lower..<upper))
                return true
            }
            // German read once more by the English tagger, for people only, and only one word right
            // after the words that stand before a person: `bei Manuela`, `dann zu Gretl`.
            guard language == .german else { continue }
            let english = NLTagger(tagSchemes: [.nameType])
            english.string = part
            english.setLanguage(.english, range: part.startIndex..<part.endIndex)
            english.enumerateTags(in: part.startIndex..<part.endIndex, unit: .word, scheme: .nameType,
                                  options: [.omitWhitespace, .omitPunctuation, .omitOther, .joinNames]) { tag, found in
                guard tag == .personalName else { return true }
                var found = found
                if let space = part[found].lastIndex(of: " ") { found = part.index(after: space)..<found.upperBound }
                let before = part[..<found.lowerBound].split(whereSeparator: \.isWhitespace).last.map { $0.lowercased() } ?? ""
                guard part[found].first?.isUppercase == true, ["bei", "zu", "mit", "an", "von", "für", "und"].contains(before) else { return true }
                let lower = text.index(range.lowerBound, offsetBy: part.distance(from: part.startIndex, to: found.lowerBound))
                let upper = text.index(lower, offsetBy: part.distance(from: found.lowerBound, to: found.upperBound))
                if !out.contains(where: { $0.range.overlaps(lower..<upper) && $0.kind == .person }) { out.append(Tagged(kind: .person, range: lower..<upper)) }
                return true
            }
        }
        return out
    }

    /// German or English when the recognizer is more than half sure; German otherwise.
    static func language(of text: String) -> NLLanguage {
        clearLanguage(of: text) ?? .german
    }

    static func clearLanguage(of text: String) -> NLLanguage? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let best = recognizer.dominantLanguage, best == .german || best == .english,
              let confidence = recognizer.languageHypotheses(withMaximum: 1)[best], confidence > 0.5 else { return nil }
        return best
    }

    /// The paragraphs, each with its language (its own when clear and at least 20 letters long, else
    /// the text's), joined into runs of one language.
    static func runs(of text: String, main: NLLanguage, forced: Bool) -> [(Range<String.Index>, NLLanguage)] {
        if forced { return [(text.startIndex..<text.endIndex, main)] }
        var out: [(Range<String.Index>, NLLanguage)] = []
        var start = text.startIndex
        while start < text.endIndex {
            let end = text[start...].firstIndex(where: \.isNewline) ?? text.endIndex
            let paragraph = text[start..<end]
            var language = main
            if paragraph.filter(\.isLetter).count >= 20, let clear = clearLanguage(of: String(paragraph)) { language = clear }
            let upper = end < text.endIndex ? text.index(after: end) : end
            if let last = out.last, last.1 == language { out[out.count - 1] = (last.0.lowerBound..<upper, language) }
            else { out.append((start..<upper, language)) }
            start = upper
        }
        return out.isEmpty ? [(text.startIndex..<text.endIndex, main)] : out
    }

    // MARK: Overlaps

    /// The longest span wins; at the same length, the rule that comes first in How's table.
    static func resolvingOverlaps(_ found: [Gate.Admitted]) -> [Gate.Admitted] {
        let order = Gate.Rule.allCases
        let sorted = found.sorted {
            if $0.entity.length != $1.entity.length { return $0.entity.length > $1.entity.length }
            // A shape is never a name: at the same length, `COBADEFFXXX` after `BIC` is S1's, not N4's.
            let shapes: Set<Gate.Rule> = [.S1, .S2, .S3, .S4, .C1]
            if shapes.contains($0.rule) != shapes.contains($1.rule) { return shapes.contains($0.rule) }
            // The same digits after `Kontonummer:` are the account's, not a phone's: a shape loses to a label.
            if ($0.entity.kind == .phone) != ($1.entity.kind == .phone) { return $1.entity.kind == .phone }
            if $0.rule != $1.rule { return order.firstIndex(of: $0.rule)! < order.firstIndex(of: $1.rule)! }
            return $0.entity.start < $1.entity.start
        }
        var kept: [Gate.Admitted] = []
        for item in sorted {
            // A name read out of a file's name has no length of its own and overlaps nothing.
            if item.entity.length > 0, kept.contains(where: { $0.entity.field == item.entity.field && $0.entity.length > 0 && $0.entity.range.overlaps(item.entity.range) }) { continue }
            kept.append(item)
        }
        return kept.sorted { $0.entity.start < $1.entity.start }
    }
}

extension RuleFinder {
    /// Fix CAU-324: the finder `LabelWords` asks whether a word ends like a town, with the lists it is given. Made here,
    /// where every finder is made (F021 AC-8); it finds nothing itself.
    static func forLabels(lists: any NameKnowing) -> RuleFinder {
        var finder = RuleFinder(runsTagger: false)
        finder.opinion = SecondOpinion(lists: lists)
        return finder
    }
}
