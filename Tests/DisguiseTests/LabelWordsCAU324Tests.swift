import Foundation
import Testing
@testable import Disguise

/// Fix CAU-324, the owner's "b" (28 November 2026): in a label position — a note's first word, a link's title, an
/// appointment's place, a file's name, a detail's label — a capitalised word, or a part of a hyphened one, is hidden when
/// the shipped surname list holds it or it ends like a town; never an everyday word; everything else as written. On every
/// source: what comes in (mail, screenshots, photos, files and scans), notes, the chat, and tasks and dates added by hand.
/// Every name here is made up (F024).
@Suite("Fix CAU-324 · Names in label positions: only clear cases")
struct LabelWordsCAU324Tests {
    func hidden(_ text: String, _ position: LabelWords.Position, lists: any NameKnowing = NameKnowledge.shared) -> [String] {
        LabelWords.names(in: text, at: position, lists: lists).map(\.text)
    }

    @Test("A town's end, or a hyphened part with one, is hidden in a label; the everyday part stays")
    func townEnds() {
        #expect(hidden("Hollritz-Blog", .linkTitle) == ["Hollritz"])
        #expect(hidden("Rimbeck-Saal ist gebucht", .noteStart) == ["Rimbeck"])
        #expect(hidden("Sporthalle Quellnitz", .place) == ["Quellnitz"])
        #expect(LabelWords.names(in: "Drewnitz kommt mit", at: .noteStart).map(\.kind) == [.place])
    }

    @Test("Everyday words go as written, a town's end or not")
    func everyday() {
        for (text, position) in [("Bahnhof", LabelWords.Position.place), ("Friedhof", .place), ("Rechnung vom Amt", .linkTitle),
                                 ("Garten muss gemacht werden", .noteStart), ("AOK Formular", .linkTitle), ("Kundennummer", .detailLabel)] {
            #expect(hidden(text, position).isEmpty, "\(text)")
        }
    }

    @Test("A surname of the list outside the 30,000 commonest words is hidden; a common one goes as written")
    func surnames() {
        #expect(hidden("Grauvogel online", .linkTitle) == ["Grauvogel"])
        #expect(hidden("Keller ist feucht", .noteStart).isEmpty)
        #expect(hidden("Raum 204", .place).isEmpty)
    }

    @Test("A note is read by its first word only; an unknown word with no town's end and on no list goes as written")
    func clearCasesOnly() {
        #expect(hidden("Kommt Hollritz mit", .noteStart).isEmpty)
        #expect(hidden("Sturmgarn kommt mit", .noteStart).isEmpty)
    }

    @Test("A list that cannot be read hides")
    func unreadable() {
        let none = NameKnowledge(load: { _ in nil })
        #expect(hidden("Sturmgarn kommt mit", .noteStart, lists: none) == ["Sturmgarn"])
    }
}
