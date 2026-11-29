import Foundation
import NaturalLanguage
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// What the system's own dictionary says of a word. Asked on the device; no word is sent anywhere.
public protocol WordKnowledge: Sendable {
    /// Known as written, in German or in English. Nil when this device has no dictionary to ask.
    func knows(_ word: String) -> Bool?
    /// Whether this device has a dictionary for the language: `de`, `en`.
    func has(language: String) -> Bool
    /// F021: known as written in one language's dictionary (`de`, `en`).
    func knows(_ word: String, language: String) -> Bool?
    /// CAU-258: what the dictionary of one language (`de`, `en`) offers for a word it does not know.
    /// Empty when it offers nothing or cannot tell.
    func guesses(_ word: String, language: String) -> [String]
}

extension WordKnowledge {
    public func has(language: String) -> Bool { true }
    /// F021: known in one language's dictionary (`de`, `en`) — a text read in its own language.
    /// A dictionary that cannot tell answers as `knows`.
    public func knows(_ word: String, language: String) -> Bool? { knows(word) }
    /// A dictionary that cannot tell offers nothing: no word is taken for a typo by it.
    public func guesses(_ word: String, language: String) -> [String] { [] }
}

/// The system's spell checker: `NSSpellChecker` on the Mac, `UITextChecker` on iPhone and iPad.
/// Verdicts are remembered for the life of the process, and asked one at a time.
public final class SystemWords: WordKnowledge, @unchecked Sendable {
    public static let shared = SystemWords()
    private let lock = NSLock()
    private var verdicts: [String: Bool] = [:]
    private lazy var languages: (de: String?, en: String?) = Self.findLanguages()
    #if canImport(AppKit)
    private lazy var tag = NSSpellChecker.uniqueSpellDocumentTag()
    #endif

    public func has(language: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return language == "de" ? languages.de != nil : language == "en" ? languages.en != nil : false
    }

    public func knows(_ word: String) -> Bool? {
        lock.lock(); defer { lock.unlock() }
        if let known = verdicts[word] { return known }
        let found = [languages.de, languages.en].compactMap { $0 }
        guard !found.isEmpty else { return nil }
        let known = found.contains { Self.spelledRight(word, language: $0, tag: tagged) }
        verdicts[word] = known
        return known
    }

    /// F021: known as written in one language's dictionary; nil when the device has none for it.
    public func knows(_ word: String, language: String) -> Bool? {
        lock.lock(); defer { lock.unlock() }
        let key = language + "\u{0}" + word
        if let known = verdicts[key] { return known }
        guard let found = language == "en" ? languages.en : languages.de else { return nil }
        let known = Self.spelledRight(word, language: found, tag: tagged)
        verdicts[key] = known
        return known
    }

    /// CAU-258: the spell checker's own guesses for a word, in one language; asked on the device.
    public func guesses(_ word: String, language: String) -> [String] {
        lock.lock()
        let picked = language == "en" ? languages.en : languages.de
        lock.unlock() // never held while the main thread is waited for (iOS, below)
        guard let found = picked else { return [] }
        #if canImport(AppKit)
        lock.lock(); defer { lock.unlock() }
        return NSSpellChecker.shared.guesses(forWordRange: NSRange(location: 0, length: (word as NSString).length), in: word,
                                             language: found, inSpellDocumentWithTag: tagged) ?? []
        #elseif canImport(UIKit)
        // UITextChecker is the main actor's on iOS (1.1.5: 1.1.4 did not build for the iPhone).
        let length = (word as NSString).length
        let ask: @MainActor @Sendable () -> [String] = {
            UITextChecker().guesses(forWordRange: NSRange(location: 0, length: length), in: word, language: found) ?? []
        }
        if Thread.isMainThread { return MainActor.assumeIsolated(ask) }
        return DispatchQueue.main.sync(execute: ask)
        #else
        return []
        #endif
    }

    private var tagged: Int {
        #if canImport(AppKit)
        return tag
        #else
        return 0
        #endif
    }

    private static func findLanguages() -> (de: String?, en: String?) {
        #if canImport(AppKit)
        let all = NSSpellChecker.shared.availableLanguages
        #elseif canImport(UIKit)
        let all = UITextChecker.availableLanguages
        #else
        let all: [String] = []
        #endif
        func pick(_ prefix: String, preferred: [String]) -> String? {
            preferred.first(where: all.contains) ?? all.first { $0 == prefix || $0.hasPrefix(prefix + "_") || $0.hasPrefix(prefix + "-") }
        }
        return (pick("de", preferred: ["de", "de_DE"]), pick("en", preferred: ["en", "en_US", "en_GB"]))
    }

    private static func spelledRight(_ word: String, language: String, tag: Int) -> Bool {
        #if canImport(AppKit)
        let range = NSSpellChecker.shared.checkSpelling(of: word, startingAt: 0, language: language, wrap: false,
                                                        inSpellDocumentWithTag: tag, wordCount: nil)
        return range.location == NSNotFound
        #elseif canImport(UIKit)
        let checker = UITextChecker()
        let range = checker.rangeOfMisspelledWord(in: word, range: NSRange(location: 0, length: (word as NSString).length),
                                                  startingAt: 0, wrap: false, language: language)
        return range.location == NSNotFound
        #else
        return true
        #endif
    }
}

/// F019 AC-4, AC-9: the second pass. A word the rules, the tagger and the list did not take, and
/// that neither the German nor the English dictionary knows as written, looks like a name: it is
/// disguised for this one send. Lowercase too (the owner's answer 1a): `julian` in a chat goes,
/// even though a lowercase German noun goes with it. Without a dictionary for the text's language
/// the pass is left out for that text (answer 2a); the rules, the owner's words and the check still run.
/// CAU-258: a word written small that is an ordinary word, or a typo of one, is no name
/// (`writtenSmall`): `schlüssel`, `umzug`, `morgn`, `dne` go as written; `julian` still goes hidden.
public enum LookAlikeNames {
    /// Never name-like: legal forms, units, the request's own words.
    static let allowed: Set<String> = [
        "gmbh", "mbh", "ag", "ug", "kg", "ohg", "gbr", "ltd", "inc", "llc", "plc", "ev",
        "eur", "usd", "gbp", "chf", "kwh", "qm", "km", "cm", "mm", "kg", "std", "min", "ca", "inkl", "zzgl", "evtl", "bzgl", "usw", "ggf",
        "iban", "bic", "pdf", "jpg", "jpeg", "png", "heic", "docx", "xlsx", "txt", "eml", "emlx", "ok", "okay", "email", "mails",
        "whatsapp", "imessage", "telegram", "threema", "causabee", "todo", "todos", "nachname", "vorname",
        "screenshot", "screenshots", "chat", "chats", "link", "links", "online", "newsletter", "app", "apps",
    ]

    /// The distinct words of a text that look like names, outside stand-ins, links and words with
    /// digits. `ordinary`: words the caller knows are its own — a matter's key.
    public static func find(in text: String, words: any WordKnowledge, known: Pseudonymizer? = nil, ordinary: Set<String> = []) -> [String] {
        find(in: text, words: words, names: NameKnowledge.shared, known: known, ordinary: ordinary)
    }

    /// The same, with the name lists to ask (`NameKnowledge.shared` in the app).
    static func find(in text: String, words: any WordKnowledge, names: any NameKnowing, known: Pseudonymizer? = nil, ordinary: Set<String> = []) -> [String] {
        // A stand-in leaves a mark that is no word, so a title before it anchors no word after it
        // (CAU-258: `frau [Person C] abhohlen`).
        let prose = text.replacing(/\[[^\[\]\n]{1,40}\]/, with: " · ")
            .replacing(/\S+@\S+|https?:\/\/\S+|www\.\S+/, with: " ")
        let language = Self.language(of: prose)
        guard words.has(language: language) else { return [] }
        var counts: [String: Int] = [:]
        var order: [String] = []
        var at: [String: [Range<String.Index>]] = [:]
        for match in prose.matches(of: /\p{L}[\p{L}\p{M}]*/) {
            let word = String(match.output)
            if counts[word] == nil { order.append(word) }
            counts[word, default: 0] += 1
            at[word, default: []].append(match.range)
        }
        let lowered = Dictionary(grouping: order, by: { $0.lowercased() }).mapValues { forms in forms.reduce(0) { $0 + counts[$1, default: 0] } }
        var out: [String] = []
        for word in order where word.count >= 3 {
            let key = word.lowercased()
            if allowed.contains(key) || ordinary.contains(key) { continue }
            // Fix CAU-286: a care word or an aid (`Physio`, `Osteo`, `Rollator`, `kiga`) is no name, though no
            // dictionary may know it; after a title it is one still (`Frau Physio`, `herr osteo`).
            if Ordinary.isCare(word), !afterTitle(at[word] ?? [], in: prose) { continue }
            // An abbreviation: `AOK`, `KFZ`. A shouted name is read by its capitalised form.
            if word == word.uppercased(), word.count <= 4 { continue }
            // A word the text itself uses again and again is ordinary.
            if lowered[key, default: 0] >= 5 { continue }
            if Pseudonymizer.isListed(word) || Pseudonymizer.particles.contains(key) { continue }
            if let known, known.standIn(for: word) != nil { continue }
            // F042: a name the owner marked public, which the list may not hold (a lone `hkk`), is left as written too.
            if PublicNames.covers(word) { continue }
            // Fix, 28 Nov 2026: a surname written small, by the shipped lists, before the dictionary is asked (`ruf weber an`).
            if surnameWrittenSmall(word, at: at[word] ?? [], in: prose, names: names) { out.append(word); continue }
            let asked = word == word.uppercased() ? word.prefix(1) + word.dropFirst().lowercased() : word
            guard let knows = words.knows(String(asked)) else { return [] }
            if knows { continue }
            // `Kuendigung`, typed without its umlaut, is `Kündigung`.
            let umlauts = withUmlauts(String(asked))
            if umlauts != String(asked), words.knows(umlauts) == true { continue }
            if word.first?.isUppercase == true, isCompound(String(asked), words: words) { continue }
            if word.first?.isUppercase == true, word != word.uppercased(), misspelt(word, at: at[word] ?? [], in: prose, names: names) { continue }
            // Fix CAU-301: an everyday noun of what Causabee holds, though this device's dictionary may not know it (`Kinesiotape`);
            // right after a role, one with a noun's end too (`Arzt Heizungsablesung`). Never right after a title.
            if word.first?.isUppercase == true, !afterTitle(at[word] ?? [], in: prose),
               EverydayNouns.contains(word) || Ordinary.isEverydayNoun(word) && afterRole(at[word] ?? [], in: prose) { continue }
            if writtenSmall(word, at: at[word] ?? [], in: prose, language: language, words: words, names: names) { continue }
            out.append(word)
        }
        return out
    }

    /// Fix, 28 Nov 2026: a word written small that is mainly a surname, decided by the shipped lists only and never by the
    /// device's dictionary, so every device sends the same text. One of the commonest surnames (`Ordinary.commonSurnames`)
    /// wherever it stands, article or not: `ruf weber an`, `mit winkler gesprochen`, `richter hat geschrieben`. And right
    /// after a title of a person (`frau`, `herr`, `dr.`, `mrs`; not a role or a rank, `nachbarin`, `graf`), a word the
    /// shipped surname list holds that is not among the 2,000 commonest words of the shipped word list (`bei frau klein
    /// anrufen`, `herr schwarz`; not `frau nicht`, `herr kam`, which the surname list holds too), and never a word that is
    /// no name alone. The dictionary knew `weber`, `richter`, `krause`, `winkler` as words on the Mac, `scholz` too on the
    /// iPhone simulator, and let them out.
    static func surnameWrittenSmall(_ word: String, at ranges: [Range<String.Index>], in text: String, names: any NameKnowing) -> Bool {
        guard word.count >= 3, word == word.lowercased(), !word.contains("-") else { return false }
        if Ordinary.isCommonSurname(word) { return true }
        guard afterPersonTitle(ranges, in: text), !Ordinary.neverAlone(word), !Ordinary.isSurnameNoun(word) else { return false }
        let capital = word.prefix(1).uppercased() + word.dropFirst()
        guard names.isSurname(capital) == true else { return false }
        // A word list that cannot be read hides (the review).
        return (names.commonestRank(word) ?? .max) > 2_000
    }

    /// The titles of a person, as written before a name: `Herr`, `Frau`, `Dr.`, `Prof.`, `Mr`, `Mrs`. Not `Fr`, `Hr` and
    /// `Ms`: Friday, HR and MS as often (`fr muster abholen`; the review).
    static let personTitles: Set<String> = ["herr", "herrn", "frau", "frl", "dr", "prof", "mr", "mrs", "miss",
                                            "mister", "madame", "monsieur", "mme", "mlle"]

    /// A title of a person stands right before one of the places the word stands, with only a space between.
    static func afterPersonTitle(_ ranges: [Range<String.Index>], in text: String) -> Bool {
        ranges.contains { range in
            guard text[..<range.lowerBound].last?.isWhitespace == true,
                  let word = text[..<range.lowerBound].split(whereSeparator: \.isWhitespace).last else { return false }
            return personTitles.contains(word.lowercased().trimmingCharacters(in: .punctuationCharacters))
        }
    }

    /// CAU-258: a word written small is an ordinary word, not a name, when the dictionary knows it
    /// with a capital (`schlüssel`, `umzug`: a noun written small) and the tagger, reading the text
    /// with that capital, sees no name or place in it; or when it is one letter off a word the
    /// dictionary knows written small (`morgn`, `kanst`, `abhohlen`, `dne`). Never when a name list
    /// holds it, or cannot be read (`julian`, `müller` stay hidden); never a street (`lindenstraße`); never right after a title
    /// (`frau`, `herr`, `dr.`, `mrs`), whatever it is; never right after a word that stands before a
    /// person (`bei`, `frag`), unless what it is one letter off is a small word (`für dne`). Everything else stays as the second pass had it: hidden.
    static func writtenSmall(_ word: String, at ranges: [Range<String.Index>], in text: String, language: String,
                             words: any WordKnowledge, names: any NameKnowing) -> Bool {
        guard word.count >= 3, word == word.lowercased(), !word.contains("-") else { return false }
        let capital = word.prefix(1).uppercased() + word.dropFirst()
        // The word right before each place it stands, when only a space is between.
        let before: [(word: String, key: String)] = ranges.compactMap { range in
            guard let word = text[..<range.lowerBound].split(whereSeparator: \.isWhitespace).last,
                  text[..<range.lowerBound].last?.isWhitespace == true else { return nil }
            return (String(word), word.lowercased().trimmingCharacters(in: .punctuationCharacters))
        }
        // Fix CAU-264: one of the plain nouns the surname list holds too (`Ordinary.surnameNouns`), with an article right
        // before it wherever it stands (`bring den kuchen mit`), is a noun, not a name, unless the tagger reads it as one.
        // Never a surname that is mainly a name (`ruf den schmidt an` stays hidden; the review, 28 Nov 2026).
        let surnameNoun = Ordinary.isSurnameNoun(word) && names.isFirstName(capital) == false
            && !ranges.isEmpty && before.count == ranges.count && before.allSatisfy { Ordinary.articles.contains($0.key) }
        guard names.isName(capital) == false || surnameNoun else { return false }
        // A street written small is an address, not a noun: `lindenstraße 4`.
        if Ordinary.streetEnds.contains(where: { word.hasSuffix($0) && word != $0 }) { return false }
        // After a title a word is never excused, whatever it is one letter off: `herr sevn` stays hidden.
        if before.contains(where: { Ordinary.isTitle($0.word) || Ordinary.isTitle($0.key) }) { return false }
        let anchored = before.contains { Ordinary.beforePerson.contains($0.key) }
        // Fix CAU-264: the language is the whole text's, and a text that leaves carries Causabee's own lines (the
        // request's English lines around a German note read the note as English): the other dictionary is asked too, but
        // only of a word the shipped lists hold as an everyday word (`heizung`, `hausverwaltung`), so a name a dictionary
        // knows (`birkenbach`, a town too) is never let out by it (the review, 28 Nov 2026).
        let shipped = names.isEveryday(capital) == true || EverydayNouns.contains(word) || Ordinary.isKindWord(word) || Ordinary.isCare(word)
            || Ordinary.isSurnameNoun(word)
        let languages = shipped ? [language, language == "en" ? "de" : "en"] : [language]
        // A noun written small: the dictionary knows it with its capital, and nothing reads it as a name.
        if !anchored, let known = languages.first(where: { words.knows(capital, language: $0) == true }),
           !readAsName(capital, at: ranges, in: text, language: known) {
            return true
        }
        if surnameNoun { return false }
        // A typo: one letter off a word the dictionary knows written small.
        let near = languages.flatMap { language in
            words.guesses(word, language: language).filter { guess in
                guess == guess.lowercased() && guess != word && oneOff(word, guess) && words.knows(guess, language: language) == true
            }
        }
        guard !near.isEmpty else { return false }
        return !anchored || near.contains(where: Ordinary.isSmall)
    }

    /// Fix CAU-264: a word with its capital that the dictionary does not know is a misspelt everyday word, not a
    /// name, when a word of the shipped everyday lists opens with the same four letters, is as long or longer (a
    /// typo leaves letters out more often than it adds them), seven letters or more, and is one edit off for each
    /// four letters of the word, one at least: `Jahresabluss` for `Jahresabschluss` (three letters left out of
    /// twelve), `Rechnug` for `Rechnung`. Never when a name list holds it or cannot be read; never with a town's end
    /// or `-mann` (`Moorsheim`); never right after a title or a word that stands before a person (`Herr Rechnug`,
    /// `frag Rechnug`). Shipped lists only: the same on every device.
    static func misspelt(_ word: String, at ranges: [Range<String.Index>], in text: String, names: any NameKnowing) -> Bool {
        guard word.count >= 7, !word.contains("-"), names.isName(word) == false else { return false }
        let lower = Pseudonymizer.key(word)
        if Ordinary.townEnds.contains(where: { lower.hasSuffix($0) }) || lower.hasSuffix("mann") { return false }
        let anchored = ranges.contains { range in
            guard text[..<range.lowerBound].last?.isWhitespace == true,
                  let before = text[..<range.lowerBound].split(whereSeparator: \.isWhitespace).last else { return false }
            let key = before.lowercased().trimmingCharacters(in: .punctuationCharacters)
            return Ordinary.isTitle(String(before)) || Ordinary.isTitle(key) || Ordinary.beforePerson.contains(key)
        }
        if anchored { return false }
        let prefix = String(lower.prefix(4))
        guard let listed = names.everyday(withPrefix: prefix) else { return false }
        let candidates = Set(listed).union(EverydayNouns.words.filter { $0.hasPrefix(prefix) })
        let allowed = max(1, lower.count / 4)
        return candidates.contains { candidate in
            guard candidate != lower, candidate.count >= 7, candidate.count >= lower.count, candidate.count - lower.count <= allowed else { return false }
            // One letter off (`oneOff`); more only as letters left out (`Jahresabluss`), never changed (`Sonnenbrink`).
            return oneOff(lower, candidate) || isLeftOut(lower, of: candidate)
        }
    }

    /// `a` is `b` with letters left out, in order: `jahresabluss` of `jahresabschluss`.
    static func isLeftOut(_ a: String, of b: String) -> Bool {
        var rest = b[...]
        for letter in a {
            guard let at = rest.firstIndex(of: letter) else { return false }
            rest = rest[rest.index(after: at)...]
        }
        return true
    }

    /// A role that is no title stands right before every place the word stands, with only a space between.
    static func afterRole(_ ranges: [Range<String.Index>], in text: String) -> Bool {
        !ranges.isEmpty && ranges.allSatisfy { range in
            guard text[..<range.lowerBound].last?.isWhitespace == true,
                  let word = text[..<range.lowerBound].split(whereSeparator: \.isWhitespace).last else { return false }
            return Ordinary.isRole(String(word)) && !Ordinary.isTitle(String(word))
        }
    }

    /// A title stands right before one of the places the word stands, with only a space between.
    static func afterTitle(_ ranges: [Range<String.Index>], in text: String) -> Bool {
        ranges.contains { range in
            guard text[..<range.lowerBound].last?.isWhitespace == true,
                  let word = text[..<range.lowerBound].split(whereSeparator: \.isWhitespace).last else { return false }
            return Ordinary.isTitle(String(word)) || Ordinary.isTitle(word.trimmingCharacters(in: .punctuationCharacters))
        }
    }

    /// The tagger reads the text with the word capitalised, where it stands, as a person, a place or a company.
    static func readAsName(_ capital: String, at ranges: [Range<String.Index>], in text: String, language: String) -> Bool {
        guard !ranges.isEmpty else { return false }
        var written = text
        for range in ranges.reversed() { written.replaceSubrange(range, with: capital) }
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = written
        tagger.setLanguage(language == "en" ? .english : .german, range: written.startIndex..<written.endIndex)
        var named = false
        tagger.enumerateTags(in: written.startIndex..<written.endIndex, unit: .word, scheme: .nameType,
                             options: [.omitWhitespace, .omitPunctuation, .omitOther, .joinNames]) { tag, found in
            if [.personalName, .placeName, .organizationName].contains(tag),
               written[found].split(whereSeparator: { !$0.isLetter }).contains(where: { String($0) == capital }) { named = true; return false }
            return true
        }
        return named
    }

    /// One letter added, left out, changed, or two beside each other swapped.
    static func oneOff(_ a: String, _ b: String) -> Bool {
        let x = Array(a), y = Array(b)
        if x == y { return false }
        if x.count == y.count {
            let diff = x.indices.filter { x[$0] != y[$0] }
            if diff.count == 1 { return true }
            return diff.count == 2 && diff[1] == diff[0] + 1 && x[diff[0]] == y[diff[1]] && x[diff[1]] == y[diff[0]]
        }
        let (short, long) = x.count < y.count ? (x, y) : (y, x)
        guard long.count == short.count + 1 else { return false }
        var i = 0
        while i < short.count, short[i] == long[i] { i += 1 }
        return Array(short[i...]) == Array(long[(i + 1)...])
    }

    /// `Kuendigung` as `Kündigung`: `ae`, `oe`, `ue` as the umlauts they stand for.
    public static func withUmlauts(_ word: String) -> String {
        word.replacingOccurrences(of: "ae", with: "ä").replacingOccurrences(of: "oe", with: "ö").replacingOccurrences(of: "ue", with: "ü")
            .replacingOccurrences(of: "Ae", with: "Ä").replacingOccurrences(of: "Oe", with: "Ö").replacingOccurrences(of: "Ue", with: "Ü")
    }

    /// `Badewannensitz`: two words the dictionary knows, with `s`, `n`, `es` or `en` between.
    static func isCompound(_ word: String, words: any WordKnowledge) -> Bool {
        let letters = Array(word)
        guard letters.count >= 7 else { return false }
        for cut in 3...(letters.count - 3) {
            let rest = String(letters[cut...])
            let right = rest.prefix(1).uppercased() + rest.dropFirst()
            guard words.knows(right) == true else { continue }
            let left = String(letters[..<cut])
            for link in ["", "s", "n", "es", "en", "e"] where left.hasSuffix(link) {
                let stem = String(left.dropLast(link.count))
                if stem.count >= 3, words.knows(stem) == true || words.knows(stem.lowercased()) == true { return true }
            }
        }
        return false
    }

    /// German or English, by the words; German when it cannot be told.
    static func language(of text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.german, .english]
        recognizer.processString(String(text.prefix(2_000)))
        return recognizer.dominantLanguage == .english ? "en" : "de"
    }
}
