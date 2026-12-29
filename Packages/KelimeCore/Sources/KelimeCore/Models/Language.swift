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
    /// The article of every plural ("die Schlüssel"), if the language has a single one.
    public var pluralArticle: String?
    /// How a letter is spelled out on a keyboard without it (ü → ue); search finds both.
    public var spellings: [(String, String)] = []
    /// Letters accent folding leaves alone (ß → ss).
    public var foldings: [(String, String)] = []
    /// Letters of the language beyond A-Z, for Kelime Avı's grid.
    public var gridLetters: String = ""
    /// Whether crosswords and the letter games are made from its words; not for a script
    /// without Latin letters.
    public var hasPuzzle: Bool = true
    /// Its words and examples are written right to left; the rest of the screen is not.
    public var rightToLeft: Bool = false
    /// Sentence starts that are written small inside a sentence; other first words keep their capital.
    public var sentenceStarters: Set<String> = []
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
        articles: ["der", "die", "das"], pluralArticle: "die",
        spellings: [("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss")], foldings: [("ß", "ss")], gridLetters: "ÄÖÜß",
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
}

/// The registry: English first, then the languages with their own file, in the order every
/// list of languages is shown in.
public enum Languages {
    private static let lock = NSLock()
    /// The rows the app ships with; tests add theirs on top.
    static let builtIn: [Language] = [.german]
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
