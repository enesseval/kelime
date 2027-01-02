import Foundation
import GRDB

/// One language the app teaches (docs/V1_5_PLAN.md §9). This file is the only place a language
/// is described: a new one is one more row in `Languages` plus its `Content/<file>.json`.
/// Code elsewhere reads these fields and never compares against a particular language.
public struct Language: Sendable, Hashable {
    public var code: String
    /// "Almanca", and the forms used inside sentences.
    public var name: String
    /// "Almancayla", "Almancası", "Almancaya", "Almanca da".
    public var withForm: String
    public var possessive: String
    public var dative: String
    public var also: String
    /// "A1 ve A2".
    public var levels: String
    /// `Content/<file>.json`; nil for English, which comes with `cards.json`.
    public var file: String?
    /// The deck's id and its cards' tag in the database.
    public var deck: String
    public var tag: String
    /// The voice of `AVSpeechSynthesizer`.
    public var speech: String
    public var articles: [String]
    /// The article a noun's plural takes, by its singular one; empty where none is shown.
    public var pluralArticles: [String: String] = [:]
    /// How a letter is spelled out on a keyboard without it (ü → ue); search finds both.
    public var spellings: [(String, String)] = []
    /// Letters accent folding leaves alone (ß → ss).
    public var foldings: [(String, String)] = []
    /// Letters of the language beyond A-Z, for Kelime Avı's grid.
    public var gridLetters: String = ""
    /// Whether crosswords and the letter games are made from its words; not for a script
    /// without Latin letters.
    public var hasPuzzle: Bool = true
    /// Written in Latin letters. Otherwise a search may also go by the card's reading (§12).
    public var latinScript: Bool = true
    /// Its words and examples are written right to left; the rest of the screen is not.
    public var rightToLeft: Bool = false
    /// Its nouns are capitalised anywhere (German), so only `sentenceStarters` lose the capital at a
    /// sentence's start; elsewhere every first word does, except `names`.
    public var keepsCapitals: Bool = false
    public var sentenceStarters: Set<String> = []
    /// Proper names in its sentences: they keep their capital at a sentence's start too.
    public var names: Set<String> = []
    /// Words of this language for previews. Every row must have some (tested): without them the
    /// Pro page shows English words.
    public var samples: [Card] = []
    /// The start of its settings keys (free count, the "first words done" card).
    public var settingsKey: String

    public static func == (a: Language, b: Language) -> Bool { a.code == b.code }
    public func hash(into hasher: inout Hasher) { hasher.combine(code) }

    public static let english = Language(
        code: "en", name: "İngilizce", withForm: "İngilizceyle", possessive: "İngilizcesi", dative: "İngilizceye",
        also: "İngilizce de", levels: "A1–C2", file: nil, deck: "", tag: "", speech: "en-US", articles: [], settingsKey: "en"
    )

    public static let german = Language(
        code: "de", name: "Almanca", withForm: "Almancayla", possessive: "Almancası", dative: "Almancaya",
        also: "Almanca da", levels: "A1 ve A2", file: "almanca", deck: "ALMANCA", tag: "almanca", speech: "de-DE",
        articles: ["der", "die", "das"], pluralArticles: ["der": "die", "die": "die", "das": "die"],
        spellings: [("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss")], foldings: [("ß", "ss")], gridLetters: "ÄÖÜß",
        keepsCapitals: true,
        sentenceStarters: [
            "Am", "Das", "Der", "Die", "Du", "Ein", "Eine", "Er", "Es", "Heute", "Ich", "Im", "Mein", "Meine", "Morgen",
            "Wann", "Warum", "Was", "Wie", "Wir", "Wo", "Wer",
        ],
        samples: [
            Card(id: "de-sample-schluessel", word: "Schlüssel", pos: .noun, level: .a1, tr: ["anahtar"], exampleEN: "Wo ist mein Schlüssel?", exampleTR: "Anahtarım nerede?", lang: "de", article: "der"),
            Card(id: "de-sample-reise", word: "Reise", pos: .noun, level: .a1, tr: ["yolculuk"], exampleEN: "Die Reise war schön.", exampleTR: "Yolculuk güzeldi.", lang: "de", article: "die"),
            Card(id: "de-sample-geschenk", word: "Geschenk", pos: .noun, level: .a1, tr: ["hediye"], exampleEN: "Das Geschenk ist für dich.", exampleTR: "Hediye senin için.", lang: "de", article: "das"),
        ],
        settingsKey: "german"
    )

    public static let spanish = Language(
        code: "es", name: "İspanyolca", withForm: "İspanyolcayla", possessive: "İspanyolcası", dative: "İspanyolcaya",
        also: "İspanyolca da", levels: "A1 ve A2", file: "ispanyolca", deck: "ISPANYOLCA", tag: "ispanyolca", speech: "es-ES",
        articles: ["el", "la", "los", "las"], pluralArticles: ["el": "los", "la": "las", "los": "los", "las": "las"],
        gridLetters: "ÑÁÉÍÓÚ",
        names: ["Alemania", "Ana", "Ankara", "Deniz", "Elena", "España", "García", "Izmir", "López", "Luna", "Madrid", "Marta", "Pablo", "Pedro", "Sevilla", "Turquía", "Valencia"],
        samples: [
            Card(id: "es-sample-llave", word: "llave", pos: .noun, level: .a1, tr: ["anahtar"], exampleEN: "¿Dónde está mi llave?", exampleTR: "Anahtarım nerede?", lang: "es", article: "la"),
            Card(id: "es-sample-viaje", word: "viaje", pos: .noun, level: .a1, tr: ["yolculuk"], exampleEN: "El viaje fue bonito.", exampleTR: "Yolculuk güzeldi.", lang: "es", article: "el"),
            Card(id: "es-sample-regalo", word: "regalo", pos: .noun, level: .a1, tr: ["hediye"], exampleEN: "El regalo es para ti.", exampleTR: "Hediye senin için.", lang: "es", article: "el"),
        ],
        settingsKey: "spanish"
    )

    public static let french = Language(
        code: "fr", name: "Fransızca", withForm: "Fransızcayla", possessive: "Fransızcası", dative: "Fransızcaya",
        also: "Fransızca da", levels: "A1 ve A2", file: "fransizca", deck: "FRANSIZCA", tag: "fransizca", speech: "fr-FR",
        articles: ["le", "la", "les", "l'"], pluralArticles: ["le": "les", "la": "les", "les": "les", "l'": "les"],
        foldings: [("œ", "oe"), ("æ", "ae")], gridLetters: "ÉÈÊÀÇ",
        names: ["Allemagne", "Ankara", "Anne", "Claire", "Durand", "Izmir", "Lyon", "Minou", "Paris", "Paul", "Petit", "Turquie"],
        samples: [
            Card(id: "fr-sample-cle", word: "clé", pos: .noun, level: .a1, tr: ["anahtar"], exampleEN: "Où est ma clé ?", exampleTR: "Anahtarım nerede?", lang: "fr", article: "la"),
            Card(id: "fr-sample-voyage", word: "voyage", pos: .noun, level: .a1, tr: ["yolculuk"], exampleEN: "Le voyage était beau.", exampleTR: "Yolculuk güzeldi.", lang: "fr", article: "le"),
            Card(id: "fr-sample-cadeau", word: "cadeau", pos: .noun, level: .a1, tr: ["hediye"], exampleEN: "Le cadeau est pour toi.", exampleTR: "Hediye senin için.", lang: "fr", article: "le"),
        ],
        settingsKey: "french"
    )

    public static let russian = Language(
        code: "ru", name: "Rusça", withForm: "Rusçayla", possessive: "Rusçası", dative: "Rusçaya",
        also: "Rusça da", levels: "A1 ve A2", file: "rusca", deck: "RUSCA", tag: "rusca", speech: "ru-RU",
        articles: [], foldings: [("ё", "е")], hasPuzzle: false, latinScript: false,
        names: ["Анкаре", "Анна", "Байкал", "Волга", "Германии", "Дениз", "Иван", "Измире", "Казань", "Лена", "Москве", "Москвы", "Мурка", "Петровна", "России", "Стамбул"],
        samples: [
            Card(id: "ru-sample-klyuch", word: "ключ", pos: .noun, level: .a1, tr: ["anahtar"], exampleEN: "Где мой ключ?", exampleTR: "Anahtarım nerede?", lang: "ru"),
            Card(id: "ru-sample-puteshestvie", word: "путешествие", pos: .noun, level: .a1, tr: ["yolculuk"], exampleEN: "Путешествие было хорошим.", exampleTR: "Yolculuk güzeldi.", lang: "ru"),
            Card(id: "ru-sample-podarok", word: "подарок", pos: .noun, level: .a1, tr: ["hediye"], exampleEN: "Этот подарок для тебя.", exampleTR: "Bu hediye senin için.", lang: "ru"),
        ],
        settingsKey: "russian"
    )

    public static let arabic = Language(
        code: "ar", name: "Arapça", withForm: "Arapçayla", possessive: "Arapçası", dative: "Arapçaya",
        also: "Arapça da", levels: "A1 ve A2", file: "arapca", deck: "ARAPCA", tag: "arapca", speech: "ar-SA",
        articles: [], hasPuzzle: false, latinScript: false, rightToLeft: true,
        samples: [
            Card(id: "ar-sample-miftah", word: "مِفْتَاح", pos: .noun, level: .a1, tr: ["anahtar"], exampleEN: "أَيْنَ مِفْتَاحِي؟", exampleTR: "Anahtarım nerede?", lang: "ar"),
            Card(id: "ar-sample-rihla", word: "رِحْلَة", pos: .noun, level: .a1, tr: ["gezi"], exampleEN: "الرِّحْلَةُ جَمِيلَةٌ.", exampleTR: "Gezi güzel.", lang: "ar"),
            Card(id: "ar-sample-hadiya", word: "هَدِيَّة", pos: .noun, level: .a1, tr: ["hediye"], exampleEN: "هَذِهِ هَدِيَّةٌ لَكَ.", exampleTR: "Bu hediye senin için.", lang: "ar"),
        ],
        settingsKey: "arabic"
    )
}

/// The registry: English first, then the languages with their own file, in the order every
/// list of languages is shown in.
public enum Languages {
    private static let lock = NSLock()
    /// The rows the app ships with; tests add theirs on top.
    static let builtIn: [Language] = [.german, .spanish, .french, .russian, .arabic]
    nonisolated(unsafe) private static var rows = builtIn

    /// Every language beyond English, whether or not this build has its file.
    public static var extras: [Language] { lock.withLock { rows } }
    public static var all: [Language] { [.english] + extras }

    public static func named(_ code: String) -> Language? { all.first { $0.code == code } }

    /// Tests add made-up languages. Safe to repeat; a language shows only where its words are.
    static func register(_ language: Language) {
        lock.withLock {
            if !rows.contains(language) { rows.append(language) }
        }
    }
}
