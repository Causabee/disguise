import Foundation
@testable import Disguise

/// The words of CAU-337 and CAU-336 (29 Nov 2026), written before any rule was changed, on every source — what comes in
/// (mail, screenshots, photos, files and scans), notes, the chat, and tasks and dates added by hand. Every name is made
/// up, or a bare entry of the shipped lists (a surname), never a person.
enum CAU337Words {
    // MARK: CAU-337 · roles no list held

    /// Roles a note or a source writes before a surname, that 1.1.16's role list did not hold: medical, care, school, office
    /// and trade, German and English. The words the fix is made from.
    static let newRoles = [
        // Medical and care.
        "Chefarzt", "Chefärztin", "Oberarzt", "Oberärztin", "Assistenzarzt", "Assistenzärztin", "Stationsarzt", "Stationsärztin",
        "Notarzt", "Notärztin", "Amtsarzt", "Amtsärztin", "Betriebsarzt", "Betriebsärztin", "Hautarzt", "Hautärztin",
        "Internist", "Internistin", "Chirurg", "Chirurgin", "Urologe", "Urologin", "Kardiologe", "Kardiologin", "Gynäkologe",
        "Gynäkologin", "Radiologe", "Radiologin", "Anästhesist", "Anästhesistin", "Psychiater", "Psychiaterin", "Osteopath",
        "Osteopathin", "Podologe", "Podologin", "Masseur", "Masseurin", "Sanitäter", "Sanitäterin", "Optiker", "Optikerin",
        "Hörakustiker", "Hörakustikerin", "Pflegefachkraft", "Pflegedienstleiter", "Pflegedienstleiterin", "Pflegedienstleitung",
        "Stationsleitung", "Stationsleiter", "Stationsleiterin", "Pflegeberater", "Pflegeberaterin", "Fallmanager",
        "Fallmanagerin", "Haushaltshilfe", "Putzfrau", "Tagesmutter", "Tagesvater",
        // School and childcare.
        "Lehrerin", "Sportlehrer", "Sportlehrerin", "Musiklehrer", "Musiklehrerin", "Mathelehrer", "Mathelehrerin",
        "Deutschlehrer", "Deutschlehrerin", "Fachlehrer", "Fachlehrerin", "Rektor", "Rektorin", "Konrektor", "Konrektorin",
        "Schulleiter", "Schulleiterin", "Schulleitung", "Direktor", "Direktorin", "Referendar", "Referendarin", "Tutorin",
        "Schulsozialarbeiter", "Schulsozialarbeiterin", "Schulbegleiter", "Schulbegleiterin", "Integrationshelfer",
        "Integrationshelferin", "Kitaleitung", "Kitaleiter", "Kitaleiterin", "Trainerin", "Professorin", "Dozent", "Dozentin",
        "Fahrlehrer", "Fahrlehrerin", "Nachhilfelehrer", "Nachhilfelehrerin",
        // Office and offices.
        "Abteilungsleiter", "Abteilungsleiterin", "Teamleiter", "Teamleiterin", "Vorgesetzter", "Vorgesetzte",
        "Geschäftsführer", "Geschäftsführerin", "Sekretärin", "Personaler", "Personalerin", "Berater", "Beraterin",
        "Kundenberater", "Kundenberaterin", "Bankberater", "Bankberaterin", "Bürgermeisterin", "Pfarrerin", "Richterin",
        "Polizist", "Polizistin", "Kommissar", "Kommissarin", "Gerichtsvollzieher", "Gerichtsvollzieherin", "Mitarbeiter",
        "Mitarbeiterin", "Ausbilder", "Ausbilderin", "Assistent", "Assistentin",
        // Trade.
        "Elektriker", "Elektrikerin", "Installateur", "Installateurin", "Monteur", "Monteurin", "Dachdecker", "Fliesenleger",
        "Mechaniker", "Mechanikerin", "Friseur", "Friseurin", "Kosmetikerin", "Postbote", "Postbotin", "Handwerkerin", "Malerin",
        "Tischlerin", "Schreinerin",
        // English.
        "surgeon", "consultant", "physician", "paediatrician", "pediatrician", "psychiatrist", "optician", "pharmacist",
        "headteacher", "headmaster", "headmistress", "principal", "childminder", "landlady", "manager", "plumber",
        "electrician", "builder", "mechanic", "colleague", "secretary", "receptionist", "cleaner", "hairdresser", "coach",
    ]

    /// Held out: roles of the same kinds no rule of this fix is made from, read only to measure.
    static let heldOutRoles = ["Neurochirurg", "Kinderchirurgin", "Hausärzte", "Zahnärztinnen", "Logopäden", "Ergotherapeuten",
                               "Grundschullehrerin", "Klassenleiterin", "Schulpsychologin", "Erzieherinnen", "Pflegeleitung",
                               "Heimleiterin", "Bauleiter", "Filialleiterin", "Sachverständiger", "Hausmeisterin",
                               "Nachbarin", "Betreuerin", "midwife", "dentist", "nurse", "teacher"]

    /// Made-up surnames, and bare entries of the shipped surname list.
    static let madeUpSurnames = ["Sternwald", "Quellbach", "Torvak", "Brenning", "Hallweger", "Dellbrügge"]
    static let listSurnamesAfterRole = ["Kaiser", "Groß", "Wolf", "Hollenbach"]

    static let roleFrames = ["%@ %@ morgen", "Termin: %@ %@ am Montag"]

    /// A role word that is a surname of the list too stays a name where it is one: after a title, after a first name.
    static let roleAsNameFrames = ["Frau %@ hat angerufen", "Herr %@ kommt morgen", "Ilka %@ ruft an", "Gruß, %@"]

    // MARK: CAU-336 · a lone surname of the list after mit, für, bei, von

    static let preps = ["mit", "für", "bei", "von"]
    static let prepFrames = ["Es geht %@ %@ weiter.", "Termin %@ %@ morgen"]

    /// Bare entries of the shipped surname list, on no first-name list and not among the 50,000 words of the shipped word
    /// list, chosen at random: the set the rule is made from.
    static let buildSurnames = ["Riester", "Kalungi", "Wetzko", "Pardina", "Mambretti", "Bologa", "Vignolo", "Blary", "Gosal",
                                "Karsenti", "Robuchon", "Lachica"]

    /// Held out: other entries of the same kind, chosen at random (a third the Mac's German dictionary knows as a word, a
    /// third German-sounding), read only to measure.
    static let heldOutSurnames = [
        "Donose", "Hooff", "Haidin", "Rosberg", "Stinney", "Dominello", "Morijama", "Labreche", "Heidenblut", "Jungstedt",
        "Vollmecke", "Vasalis", "Pitteri", "Siukonen", "Padukone", "Godecki", "Nahmad", "Filliozat", "Lainfiesta", "Abalos",
        "Rodian", "Delvincourt", "Ableson", "Gomila", "Catalanotto", "Plinke", "Pigna", "Mellmann", "Schaaffhausen",
        "Bratkowski", "Lowhorn", "Lowenfeld", "Santolaria", "Vaesen", "Balourdet", "Jucker", "Kammel", "Agazarian", "Mrhar",
        "Kwitko", "Ovenden", "Dauge", "Chamas", "Donno", "Panteli", "Szarota", "Salviato", "Eliam", "Iosava", "Wolynow",
        "Chamblin", "Furuholmen", "Hauberg", "Oumlil", "Pulkka", "Vlaar", "Levinsky", "Parsch", "Kubal", "Forth",
        "Alcott", "Molle", "Hofheinz", "Krawczyk", "Kurdi", "Bernau", "Pullisaar", "Farre", "Seevers", "Wrigley", "Stills",
        "Llosa", "Deschner", "Dille", "Klopf", "Gradmann", "Tralla", "Parey", "Coughlin", "Neidhart",
        "Lamberg", "Velberg", "Buttmann", "Kurzbach", "Schadeberg", "Wippermann", "Rahner", "Torner", "Kageler", "Weisberg",
        "Albermann", "Schepke", "Stoppelmann", "Haarmann", "Schadebrodt", "Zehntner", "Houtsmuller", "Waenerberg", "Zeiler",
        "Miesner", "Rentschler", "Waldt", "Bieler", "Pettinger", "Hirschler", "Poschner", "Onwuzulike", "Mailler", "Lemann",
        "Grobschmidt",
    ]

    /// The commonest surnames of the hand-made list (`Ordinary.commonSurnames`), as a source writes them with a capital.
    static let commonSurnames = ["Müller", "Schmidt", "Weber", "Wagner", "Becker", "Hoffmann", "Krause", "Schuster", "Lehmann"]

    /// The ordinary words the lead named, that a plain list rule would hide.
    static let namedNouns = ["Insulin", "Klingel", "Rampe"]

    /// Held out: everyday nouns of what Causabee holds — care, health, home, money, school, offices — written before the rule
    /// and on no list of this fix; read only to measure what a rule after mit, für, bei, von would hide.
    static let heldOutNouns = [
        "Insulinpen", "Blutverdünner", "Schmerzmittel", "Antibiotikum", "Kortison", "Ibuprofen", "Paracetamol", "Novalgin",
        "Tropfen", "Salbe", "Zäpfchen", "Inhalationsspray", "Pflaster", "Verband", "Mullbinde", "Kompresse", "Spritze",
        "Kanüle", "Katheter", "Infusion", "Sonde", "Stoma", "Beutel", "Urinflasche", "Bettpfanne", "Lagerungskissen",
        "Wechseldruckmatratze", "Gehwagen", "Toilettenstuhl", "Haltegriff", "Duschsitz", "Badewanne", "Treppe", "Aufzug",
        "Fahrstuhl", "Lift", "Geländer", "Schwelle", "Türschwelle", "Klingelanlage", "Türöffner", "Notruf", "Funkfinger",
        "Pager", "Tablet", "Laptop", "Drucker", "Scanner", "Faxgerät", "Briefkasten", "Paket", "Einschreiben", "Rückschein",
        "Formular", "Vordruck", "Anlage", "Beilage", "Kopie", "Abschrift", "Ausdruck", "Durchschlag", "Stempel", "Unterschrift",
        "Vollmacht", "Betreuungsverfügung", "Patientenverfügung", "Vorsorgevollmacht", "Testament", "Erbschein", "Nachlass",
        "Grundbuch", "Kataster", "Flurstück", "Gemarkung", "Bebauungsplan", "Baugenehmigung", "Gerüst", "Kran", "Bagger",
        "Schubkarre", "Leiter", "Bohrmaschine", "Akkuschrauber", "Dübel", "Schraube", "Nagel", "Hammer", "Zange", "Säge",
        "Pinsel", "Farbe", "Tapete", "Kleister", "Fliese", "Fuge", "Parkett", "Laminat", "Teppich", "Gardine", "Rollo",
        "Jalousie", "Markise", "Balkon", "Terrasse", "Garten", "Rasen", "Hecke", "Zaun", "Tor", "Garage", "Carport",
        "Stellplatz", "Tiefgarage", "Keller", "Speicher", "Heizung", "Kessel", "Pumpe", "Ventil", "Rohr",
        "Wasserhahn", "Dusche", "Toilette", "Spülkasten", "Spiegel", "Schrank", "Regal", "Kommode", "Sofa", "Sessel",
        "Matratze", "Lattenrost", "Bettdecke", "Kopfkissen", "Handtuch", "Waschlappen", "Seife", "Zahnbürste", "Zahnpasta",
        "Shampoo", "Creme", "Lotion", "Deo", "Rasierer", "Föhn", "Kamm", "Bürste", "Schere", "Nagelfeile", "Pinzette",
        "Thermometer", "Waage", "Blutdruckmanschette", "Pulsoximeter", "Lupe", "Leselampe", "Taschenlampe", "Batterie",
        "Ladekabel", "Steckdose", "Verlängerungskabel", "Mehrfachstecker", "Glühbirne", "Sicherung", "Zähler", "Stromzähler",
        "Wasseruhr", "Ablesung", "Abschlag", "Gutschrift", "Lastschrift", "Dauerauftrag", "Kontoauszug", "Quittung", "Beleg",
        "Bon", "Kassenbon", "Gutschein", "Geschenkkarte", "Bargeld", "Münzen", "Scheine", "Geldbörse", "Portemonnaie",
        "Brieftasche", "Ausweis", "Reisepass", "Führerschein", "Fahrzeugschein", "Versichertenkarte", "Krankenkassenkarte",
        "Schwerbehindertenausweis", "Parkausweis", "Monatskarte", "Fahrkarte", "Ticket", "Taxi", "Krankenfahrt", "Rollstuhltaxi",
        "Fahrrad", "Roller", "Kinderwagen", "Buggy", "Babyschale", "Kindersitz", "Schulranzen", "Federmappe", "Heft", "Hefter",
        "Ordner", "Mappe", "Zeugnis", "Halbjahreszeugnis", "Klassenfahrt", "Wandertag", "Elternabend", "Elternbrief",
        "Hausaufgaben", "Klassenarbeit", "Vokabeltest", "Referat", "Nachhilfe", "Ganztag", "Mittagessen", "Brotdose",
        "Trinkflasche", "Turnbeutel", "Sportzeug", "Schwimmzeug", "Seepferdchen", "Musikschule", "Flöte", "Geige", "Klavier",
        "Gitarre", "Fußball", "Turnen", "Schwimmen", "Reiten", "Judo", "Karate", "Tanzen", "Ballett", "Chor", "Orchester",
    ]

    // MARK: The review of CAU-336 · words of health and care

    /// The words the review found hidden after mit, für, bei, von: on the shipped surname list, and words of health and care.
    static let reviewHealthWords = ["Insulin", "Parkinson", "Valium", "Röntgen", "Gips", "Pilates", "Wickel", "Rampe"]
    static let healthFrames = ["Rezept für %@ morgen holen", "Sie lebt mit %@ seit Jahren.", "Termin bei %@ am Montag",
                               "Antrag von %@ abgelehnt"]

    /// Held out: words of health and care written after `HealthWords` and on none of its lines (the test checks it); the
    /// measure of what the rule after mit, für, bei, von still takes there.
    static let heldOutHealthWords = [
        "Botox", "Opium", "Codein", "Cannabis", "Methadon", "Lyrica", "Pregabalin", "Gabapentin", "Valsartan", "Candesartan",
        "Torasemid", "Furosemid", "Lasix", "Spironolacton", "Digitalis", "Digoxin", "Tetanus", "Diphtherie", "Tuberkulose",
        "Malaria", "Typhus", "Cholera", "Meningitis", "Sepsis", "Lupus", "Fibromyalgie", "Sarkoidose", "Anorexie", "Bulimie",
        "Psychose", "Schizophrenie", "Legasthenie", "Dyskalkulie", "Stottern", "Kropf", "Warze", "Furunkel", "Abszess", "Fistel",
        "Hernie", "Leistenbruch", "Hämatom", "Ekzem", "Gelbsucht", "Karies", "Parodontose", "Zahnspange", "Inlay", "Füllung",
        "Plombe", "Zahnseide", "Mundspülung", "Reiki", "Shiatsu", "Ayurveda", "Klangschale", "Schröpfen", "Blutegel", "Moorbad",
        "Solebad", "Kinesiotape", "Stoßwelle", "Laser", "Kältekammer", "Eisbad", "Gehbock", "Greifzange", "Strumpfanzieher",
        "Sitzkissen", "Keilkissen", "Nackenrolle", "Urinal", "Steckbecken", "Badebrett", "Wannensitz", "Rutschbrett",
        "Drehscheibe", "Elektromobil", "Scooter", "Dreirad", "Treppensteiger", "Codeine", "Shingles", "Measles", "Gout",
        "Crutches", "Inhaler", "Nebuliser", "Brace", "Tinktur", "Lutschtabletten", "Hustensaft", "Nasenspray",
        "Augentropfen", "Ohrentropfen", "Wundsalbe", "Brandsalbe", "Kühlpack", "Wärmflasche", "Heizkissen", "Rotlichtlampe",
    ]

    // MARK: The review of CAU-337 · after an English role, measured only

    static let englishRoles = ["Manager", "Builder", "Coach", "Consultant", "Principal", "Secretary", "Cleaner", "Mechanic",
                               "Colleague", "Receptionist", "Plumber", "Electrician", "Surgeon", "Physician", "Pharmacist",
                               "Optician", "Headteacher", "Childminder", "Landlady", "Hairdresser"]
    static let englishFollowers = ["Excel", "Pattern", "Sprint", "Meeting", "Update", "Review", "Report", "Budget", "Release",
                                   "Dashboard", "Workshop", "Feedback", "Login", "Ticket", "Deadline", "Roadmap", "Backlog",
                                   "Training", "Office", "Account"]
    static let englishFrames = ["%@ %@ öffnen", "%@ %@ planning"]
    /// Held out: English words of work on no line of `Ordinary.workWords`, read only to measure.
    static let heldOutEnglishFollowers = ["Agenda", "Calendar", "Spreadsheet", "Inbox", "Client", "Customer", "Project", "Portal",
                                          "Server", "Laptop", "Printer", "Password", "Contract", "Proposal", "Strategy", "Session",
                                          "Survey", "Template", "Timeline", "Workflow"]

    // MARK: The probes

    static func roleLines() -> [String] {
        var lines: [String] = []
        for role in newRoles + heldOutRoles {
            for name in madeUpSurnames + listSurnamesAfterRole {
                for frame in roleFrames { lines.append(String(format: frame, role, name)) }
            }
            for frame in roleAsNameFrames { lines.append(String(format: frame, role)) }
        }
        return lines
    }

    static func prepLines() -> [String] {
        var lines: [String] = []
        for prep in preps {
            for word in buildSurnames + heldOutSurnames + commonSurnames + madeUpSurnames + namedNouns + heldOutNouns {
                for frame in prepFrames { lines.append(String(format: frame, prep, word)) }
            }
        }
        return lines
    }

    static var wrapper: String { CommonSurnameWords.wrapper }

    /// Each line alone; the first frame of each inside Causabee's English lines too.
    static func probes() -> [String] {
        (roleLines() + prepLines()).flatMap { line in
            line.hasSuffix(" morgen") || line.hasSuffix(" weiter.") ? [line, String(format: wrapper, line)] : [line]
        }
    }
}
