# The rules of the disguise

How a word is found to be a name, a place or a number, before any text leaves the device. Causabee's own promises — what is hidden, what goes as written, the check before a send, the way back — are in its manifesto; this file holds the word-level rules the disguise keeps, each with the test that holds it. Every example here is made up.

The rules read every source the same way: mail, screenshots of chats, photos, files and scans, notes, what is said in the chat, and tasks and dates added by hand. The shipped lists decide where the Mac and the iPhone could differ, never the device's tagger or dictionary, so every device sends the same text.

## 1.2.0 · The stance: hide the person, not the world

The app turns the stance on for a device once its owner has confirmed the one-time sort of the old list (`Stance`). Off, the package hides exactly as 1.1.18 did. On:

- **What the rules are sure of is placed** (`Entity.placed`, `Entry.placed`): an organisation from a legal form (GmbH, AG, e. V. …), a word that says what a business is (Kanzlei, Praxis, Sanitätshaus …), a trade word, a sender's company, or an insurer's or public body's word or short name; never from the tagger alone, and never with a title or a first name of the list in it. A place, whoever found it, unless a word of it is a first name of the shipped list. A firm's own number: 0800, 0180x, 0900, or a line number beside a placed organisation with no person or title in that line — never a mobile number (015x, 016x, 017x, +49 15/16/17, the UK's 07). Tested by `StanceTests` "organisationsAsWritten", "numbers", "mobileForms", "taggerAloneIsNotPlaced", "practiceWithATitle".
- **A placed entry goes as written** unless the owner kept it private (an explicit `on` in the list's switches). Everything else is hidden as before: every person, every other number, every private address, and every name the rules are not sure of. Tested by `StanceTests` "firstSight", "keptPrivateStaysHidden", "oldListPlacedOnRead".
- **A firm named after a person** (decision 2): a trade word (Tischlerei, Schreinerei, Dachdeckerei, Malerbetrieb, Sanitär, Elektro, Bäckerei, Autohaus, Fahrschule, Praxis, Physiopraxis, Physio, Ergo, Logopädie, Kanzlei, Zimmerei, Metzgerei, Gärtnerei, Optik) then one to three capitalised words that are no title, day, first name or everyday noun is one firm: „Tischlerei Quellbach“, „Physio Sternwald“. So is a name with „& Sohn“, „& Söhne“ or „& Partner“. A title or a first name after the trade word keeps the person's path („Physio Dr. Sternwald“); an everyday noun makes no firm („Physio Termin“, „Kita Antrag“). A person with the firm's surname in the same text is still a person, and the surname is hidden inside the firm's name there too: the send hides more, never less. This replaces, for this case, 1.1.9's „Ergo Frau [Person A]“ rule below. Tested by `StanceTests` "firmNamedAfterAPerson", "tradeWordGuards", "andSon".
- **An insurer and a public body** (AC-11): a word that makes the phrase around it an organisation — Krankenkasse, Krankenversicherung, Pflegekasse, Rentenversicherung, Berufsgenossenschaft, Versicherung, Finanzamt, Jobcenter, Agentur für Arbeit, Bürgeramt, Standesamt, Landratsamt, Amtsgericht, Landgericht, Stadtwerke, Klinikum, Krankenhaus, Universitätsklinikum, Sparkasse, Volksbank — and the well-known short names and brands alone: hkk, AOK, BKK, IKK, DAK, KKH, TK, Barmer, Knappschaft, DRV, GKV, Allianz, HUK, Ergo, Debeka. Tested by `StanceTests` "insurersAndOffices".
- **A place goes as written**, whoever found it, except a word of the shipped first-name list: „Gruß aus Mina“ keeps „Mina“ hidden, in `learn`, in `learnAdmitted` and in `Placing.of`. A town's ending hides nothing any more, and a word in a label that is a place goes as written. Of a private address, the street, the house number and the postcode stay hidden and the town goes as written. Tested by `StanceTests` "places", "firstNameNeverPlace", "privateAddress".
- **A register number** (HRB 44120) is found by no rule: it goes as written, with the stance on or off. Tested by `StanceTests` "registerNumber".
- **The second pass** leaves a name the owner marked public that the list does not hold. Tested by `StanceTests` "secondPassLeavesPublic".
- **The list's file** gains `placed` on an entry, and `level` 2; an older version ignores both. Tested by `StanceTests` "listFile".
- With the stance off, none of this reads: `F024GoldenTests` and every record test below give the bytes they gave. Tested by `StanceTests` "dormant".

## Small words and ordinary words

- A small word — an article, a preposition, a pronoun („der“) — is never hidden as a place, even when a scan took it for one; a town that is a noun stays a place. Tested in Causabee by `NameRestoreTests` "Fix · a place that is a small word …".
- A word is hidden only when it clearly is a name: a role before a name stays readable and only the name is hidden; an ordinary word, written small or not, goes as written. With the stance off, where the rules cannot tell whether a word in a sentence is a place, they hide it only when it ends like a town (-heim, -stadt, -hausen …), and always in an address (CAU-258, CAU-278). Tested by `TitleRolePOBoxTownRulesTests` "overHidingHeldOut" and the made-up towns tests, and in Causabee by `RoleBeforeNameTests`.
- Ordinary words written small are no names (1.1.4). Tested by `OrdinaryWordsWrittenSmallTests`.

## Care words and aids

- A word of care and an aid go as written — „Physio“, „Ergo“, „Reha“, „Kita“, „Rollator“, „Hörgerät“ — on every device; after a title they are a name („Herr Reha“), and before a title or a name a short role stays readable while the name is hidden („Ergo Frau [Person A]“; with the stance on, see the firm named after a person above). A lone first name right after von, mit, für, an, bei or zu is hidden when the shipped first-name list holds it and it is no common word (CAU-279, CAU-286). Tested by `CareWordsFirstNameRulesTests`, and in Causabee by `CareWordsGoAsWrittenTests`.

## Holidays, days, capitals

- A holiday (Weihnachten, Pfingsten, Christmas) is no person or place alone, a day right after a role is no name („Notar Mo“), and a word of care in capitals („REHA“) goes as written; a word that is also a first name (Silvester, Nikolaus) stays hidden (CAU-264, CAU-301, CAU-304, 1.1.12). Tested by `NounsDaysCapitalsTyposRulesTests`.

## Surnames

- A common surname written small is a name wherever it stands, and so is a surname right after a title; the shipped lists decide (CAU-317, 1.1.13). Tested by `CommonSurnamesSmallRulesTests`.
- A surname of the shipped list right after mit, für, bei or von is a name on every device; a word of health or care never is („Rezept für Insulin“) (CAU-336, 1.1.17). Tested by `RolesSurnameAfterWordRulesTests`.

## Labels

- With a fresh list, a word in a label — a note's first word, a link's title, an appointment's place, a file's name, a detail's label — is hidden only in clear cases: a surname of the shipped list that is not among the 30,000 commonest words, or (stance off) a word that ends like a town; an everyday word goes as written (CAU-324). With the stance on, a label word that is a place goes as written. Tested by `LabelWordsCAU324Tests`.

## Roles

- After a role that is a title too (Notar, Steuerberater, Kollegin, Nachbar, Pfleger), after Kita and after a word of care, only an everyday noun of the shipped list goes as written („Notar Termin“, „Kita Antrag“); every other capitalised word there stays hidden. The kind of a stand-in comes from the shipped lists before the tagger, so the Mac and the iPhone send the same kind (CAU-318, CAU-306, 1.1.15). Tested by `RoleNounsSameKindRulesTests`.
- After every role, only a word the shipped lists call everyday goes as written; a noun's ending alone never lets a word out. A first name of the list right after in, aus or nach is a place for its stand-in's kind („Gruß aus Mina“) — with the stance on it is never a place that goes as written. A word of care written small after a title is a name (CAU-333, CAU-334, 1.1.16). Tested by `ChefNounEndSameDeviceRulesTests`.
- Every role a source writes before a name guards it — Chefarzt, Lehrerin, Elektriker as much as Arzt; after an English role (Manager, Coach) only a word a shipped name list holds is a name (CAU-337, 1.1.17). Tested by `RolesSurnameAfterWordRulesTests`.
- A role in another form — a plural, a case, a joined word — guards the name after it only where it leads that name, and a joined word is a role only with a known front (CAU-341, 1.1.18). Tested by `RoleFormsRulesTests`.

## One person, one stand-in

- One person is one row and one stand-in, however it is written; unclear names stay apart; a title stays in front of the stand-in (1.1.0). Tested by `OneIdentityTests`, `IdentityRowsTests`, `IdentityUpgradeTests`.
- A stand-in comes back as the words it replaced in its own send (1.1.0). Tested by `SendRecordTests`.
