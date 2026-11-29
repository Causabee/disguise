import Foundation

/// Fix CAU-336 (the review): the words of health and care that a source writes right after `mit`, `für`, `bei` or `von` —
/// medicines, illnesses, therapies, aids, and the words of care and health offices — on every source: what comes in (mail,
/// screenshots, photos, files and scans), notes, the chat, and tasks and dates added by hand. Many are on the shipped surname
/// list too (`Insulin`, `Parkinson`, `Valium`, `Röntgen`, `Gips`, `Rampe`), so the rule for a lone surname there
/// (`RuleFinder.surnamesAfterWord`) took them for one: `Rezept für Insulin morgen holen`, `lebt mit Parkinson`. Causabee holds
/// health and care matters, and only clear cases are hidden: there these words go as written. Chosen by hand from public
/// everyday vocabulary, German and English; no name. Folded as `Pseudonymizer.key` folds a word. Read by that rule only:
/// every other rule reads them as before. No word of the shipped first-name list: the rule never takes one (`Yoga`,
/// `Corona`, `Walker` are first names there). The same on every device.
enum HealthWords {
    static let words: Set<String> = [
        // Medicines and what they are given as.
        "insulin", "valium", "aspirin", "ibuprofen", "paracetamol", "novalgin", "metamizol", "diclofenac", "voltaren",
        "tilidin", "tramadol", "morphin", "morphium", "fentanyl", "oxycodon", "kortison", "cortison", "prednisolon",
        "antibiotikum", "antibiotika", "penicillin", "amoxicillin", "heparin", "marcumar", "eliquis", "xarelto", 
        "metformin", "levothyroxin", "thyroxin", "l-thyroxin", "ramipril", "bisoprolol", "metoprolol", "amlodipin",
        "simvastatin", "atorvastatin", "pantoprazol", "omeprazol", "lorazepam", "tavor", "diazepam", "ritalin", "methylphenidat",
        "melatonin", "baldrian", "johanniskraut", "lithium", "sertralin", "citalopram", "venlafaxin", "mirtazapin",
        "quetiapin", "risperidon", "haloperidol", "levodopa", "madopar", "donepezil", "memantin", "nitro", "nitrospray",
        "salbutamol", "cortisonspray", "adrenalin", "epipen", "glukagon", "vitamin", "vitamine", "magnesium", "kalium",
        "calcium", "kalzium", "eisen", "zink", "folsäure", "jod", "probiotika", "globuli", 
        "salbei", "fenchel", "pfefferminz", "tabletten", "tablette", "kapseln", "kapsel", "tropfen", "saft", "sirup",
        "salbe", "creme", "gel", "zäpfchen", "spritze", "spritzen", "pflaster", "inhalat", "spray", "infusion", "impfstoff",
        "placebo", "generikum", "medikament", "medikamente", "medizin", "arznei",
        // Illnesses and what is wrong.
        "parkinson", "alzheimer", "demenz", "diabetes", "asthma", "rheuma", "gicht", "migräne", "epilepsie", 
        "sklerose", "krebs", "tumor", "leukämie", "lymphom", "covid", "grippe", "influenza", "masern", "mumps",
        "röteln", "windpocken", "scharlach", "keuchhusten", "borreliose", "fsme", "herpes", "gürtelrose", "neurodermitis",
        "psoriasis", "schuppenflechte", "akne", "allergie", "heuschnupfen", "tinnitus", "schwindel", "glaukom", "katarakt",
        "makula", "inkontinenz", "osteoporose", "arthrose", "arthritis", "skoliose", "ischias", "hexenschuss",
        "bandscheibe", "thrombose", "embolie", "infarkt", "herzinfarkt", "schlaganfall", "insult", "aneurysma", "anämie",
        "angina", "bronchitis", "lungenentzündung", "pneumonie", "copd", "mukoviszidose", "zöliakie", "morbus", "crohn",
        "colitis", "reflux", "gastritis", "hepatitis", "zirrhose", "nierenstein", "nierenversagen", "depression", "burnout",
        "adhs", "autismus", "asperger", "trisomie", "spastik", "lähmung",
        "querschnitt", "polio", "fieber", "husten", "schnupfen", "durchfall", "erbrechen", "übelkeit", "kopfweh",
        "bruch", "fraktur", "prellung", "verstauchung", "zerrung", "wunde", "narbe", "entzündung", "infekt",
        "virus", "bakterien", "pilz", "läuse", "krätze", "würmer",
        // Therapies, examinations, treatments.
        "röntgen", "mrt", "ultraschall", "sono", "szintigrafie", "ekg", "eeg", "emg", "gips", "schiene",
        "verband", "naht", "fäden", "narkose", "dialyse", "chemo", "bestrahlung", "pilates", "qigong",
        "feldenkrais", "bobath", "kur", "physio", "logo", "osteo", "massage",
        "lymphdrainage", "fango", "wickel", "wickeln", "kneipp", "sauna", "rotlicht", "elektrotherapie", "tens",
        "akupunktur", "akupressur", "homöopathie", "osteopathie", "chiropraktik", "krankengymnastik",
        "wassergymnastik", "aquafitness", "rehasport", "funktionstraining", "hippotherapie", "musiktherapie",
        "kunsttherapie", "verhaltenstherapie", "psychotherapie", "gesprächstherapie", "hypnose", "biofeedback",
        "impfung", "auffrischung", "blutabnahme", "check-up", "vorsorge", "darmspiegelung", "magenspiegelung",
        "mammografie", "biopsie", "punktion", "katheter", "stent", "bypass", "schrittmacher", "prothese", "implantat",
        "transplantation", "blutspende", "plasma", "sauerstoff", "beatmung", "inhalation", "infusionen",
        // Aids.
        "rampe", "rollator", "rollstuhl", "rolli", "gehstock", "krücken", "lifter", "badelift",
        "treppenlift", "pflegebett", "toilettenstuhl", "duschstuhl", "haltegriff", "hörgerät", "brille", "kontaktlinsen",
        "einlagen", "windeln", "vorlagen", "katheterbeutel", "stomabeutel", "kompressionsstrümpfe", "orthese",
        "bandage", "korsett", "halskrause", "sauerstoffgerät", "inhalator", "vernebler", "blutdruckmessgerät",
        "blutzuckermessgerät", "pumpe", "insulinpumpe", "notruf", "hausnotruf", "pager", "tablettenbox",
        "dosette", 
        // Care and health offices.
        "pflegegrad", "pflegestufe", "pflegegeld", "pflegekasse", "krankenkasse", "beihilfe", "mdk", 
        "medicproof", "gutachten", "begutachtung", "versorgungsamt", "gesundheitsamt", "sozialamt", "jugendamt",
        "jobcenter", "rentenversicherung", "unfallkasse", "berufsgenossenschaft", "eingliederungshilfe", "teilhabe",
        "schwerbehinderung", "gdb", "merkzeichen", "zuzahlung", "befreiung", "rezept", "verordnung", "überweisung",
        "attest", "krankschreibung", "krankmeldung", "anschlussheilbehandlung", "ahb", "tagespflege",
        "kurzzeitpflege", "verhinderungspflege", "nachtpflege", "pflegeheim", "hospiz", "palliativ", "sapv", "pflegedienst",
        "sozialdienst", "entlassmanagement", "überleitung",
        // English.
        "parkinsons", "alzheimers", "dementia", "stroke", "cancer", "flu", 
        "antibiotics", "physiotherapy", "therapy", "x-ray",
        "xray", "scan", "plaster", "cast", "splint", "wheelchair", "ramp", "hoist", "commode",
        "prescription", "referral", "dialysis", "hearing", "glasses",
    ]

    static func contains(_ word: String) -> Bool { words.contains(Pseudonymizer.key(word)) }
}
