import Foundation

/// Fix CAU-324: with an empty list of names (a fresh list), a made-up name in a label position went out as written where
/// the rules cannot tell a name from a German noun: a note's first word („Grauvogel kommt mit“), a link's title
/// („Hollritz-Blog“), an appointment's place („Sporthalle Quellnitz“). On every source: what comes in (mail, screenshots,
/// photos, files and scans), notes, the chat, and tasks and dates added by hand. The owner chose "b", only clear cases
/// (28 November 2026), as for CAU-278: in a label position, a capitalised word, or a part of a hyphened one, is hidden
/// when the shipped surname list holds it and it is not among the 30,000 commonest words, or it ends like a town (1.1.9's
/// town ends, `RuleFinder.hasTownEnd`) — never an everyday word. Everything else there goes as written, as before. Shipped lists only, never the device's dictionary:
/// the same on every device. A list that cannot be read hides.
public enum LabelWords {
    /// Where a word stands. A note is read by its first word only; every other label whole.
    public enum Position: String, Sendable, CaseIterable {
        case noteStart, linkTitle, place, fileTitle, detailLabel
    }

    /// The words of a label to hide: surnames as people, town ends as places (in a place, both as places).
    public static func names(in text: String, at position: Position, lists: any NameKnowing = NameKnowledge.shared) -> [Entity] {
        let finder = RuleFinder.forLabels(lists: lists)
        var out: [Entity] = []
        let matches = Array(text.matches(of: /[\p{L}\p{M}]+(?:['’\-][\p{L}\p{M}]+)*/))
        for (n, match) in matches.enumerated() {
            if position == .noteStart && n > 0 { break }
            var at = match.range.lowerBound
            for part in String(match.output).split(separator: "-", omittingEmptySubsequences: false) {
                let range = at..<text.index(at, offsetBy: part.count)
                at = text.index(range.upperBound, offsetBy: 1, limitedBy: text.endIndex) ?? text.endIndex
                guard let kind = kind(of: String(part), finder: finder, lists: lists) else { continue }
                let start = text.utf16.distance(from: text.startIndex, to: range.lowerBound)
                let length = text.utf16.distance(from: range.lowerBound, to: range.upperBound)
                out.append(Entity(kind: position == .place ? .place : kind, text: String(part), field: .body,
                                  start: start, length: length, source: .rule))
            }
        }
        return out
    }

    /// A surname of the list (a person) or a town's end (a place); nil: an ordinary word, as written.
    static func kind(of word: String, finder: RuleFinder, lists: any NameKnowing) -> Entity.Kind? {
        guard word.count >= 3, word.first?.isUppercase == true else { return nil }
        // An abbreviation: `AOK`, `TÜV`, `PDF`.
        if word == word.uppercased(), word.count <= 4 { return nil }
        if Ordinary.neverAlone(word) || Ordinary.isSetPhrase(word) || Ordinary.isID(word) { return nil }
        // Shouted, judged as written in the ordinary way: `GRAUVOGEL` as `Grauvogel`.
        let w = word == word.uppercased() ? String(word.prefix(1) + word.dropFirst().lowercased()) : word
        // Never an everyday word: on the shipped list, or a noun of what Causabee holds.
        if EverydayNouns.contains(w) || lists.isEveryday(w) == true { return nil }
        // A surname of the list that is not among the 30,000 commonest words: `Keller`, `Raum`, `Main` go as written.
        if lists.isSurname(w) != false, lists.isCommonest(w) != true { return .person }
        if finder.hasTownEnd(w), !finder.isEverydayCompound(w) { return .place }
        return nil
    }
}
