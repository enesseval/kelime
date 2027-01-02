import Foundation
import GRDB

public enum PartOfSpeech: String, Codable, Sendable, CaseIterable {
    case adjective = "adj"
    case noun = "n"
    case verb = "v"
    case adverb = "adv"
    case preposition = "prep"
    case conjunction = "conj"
    case pronoun = "pron"
    /// A phrase card ("How much is it?"), not a single word.
    case phrase

    /// The Turkish name shown on cards and widgets: "sıfat", "fiil", "kalıp"…
    public var label: String {
        switch self {
        case .adjective: "sıfat"
        case .noun: "isim"
        case .verb: "fiil"
        case .adverb: "zarf"
        case .preposition: "edat"
        case .conjunction: "bağlaç"
        case .pronoun: "zamir"
        case .phrase: "kalıp"
        }
    }
}

/// A further meaning of a card's word in another part of speech or sense, shown on the word
/// detail screen (the card's own fields hold the main sense).
public struct CardSense: Codable, Sendable, Hashable {
    public var pos: PartOfSpeech
    public var tr: [String]
    public var exampleEN: String
    public var exampleTR: String

    public init(pos: PartOfSpeech, tr: [String], exampleEN: String, exampleTR: String) {
        self.pos = pos
        self.tr = tr
        self.exampleEN = exampleEN
        self.exampleTR = exampleTR
    }

    public var meaning: String { tr.joined(separator: ", ") }

    enum CodingKeys: String, CodingKey {
        case pos, tr
        case exampleEN = "example_en"
        case exampleTR = "example_tr"
    }
}

public enum CEFRLevel: String, Codable, Sendable, CaseIterable, Comparable, DatabaseValueConvertible {
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"
    case c1 = "C1"
    case c2 = "C2"

    public static func < (lhs: CEFRLevel, rhs: CEFRLevel) -> Bool {
        allCases.firstIndex(of: lhs)! < allCases.firstIndex(of: rhs)!
    }
}

/// Tag decks a card can belong to. Level decks (A1…C1) come from `Card.level`, not from here.
public enum DeckTag: String, Codable, Sendable, CaseIterable, DatabaseValueConvertible {
    case general
    case yds
    case yokdil
    case ielts
}

/// One vocabulary card. Read-only content imported from `Content/cards.json`.
public struct Card: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var word: String
    public var pos: PartOfSpeech
    public var level: CEFRLevel
    /// Turkish meanings, 1–2 entries.
    public var tr: [String]
    public var exampleEN: String
    public var exampleTR: String
    /// A short Turkish tip about a trap (irregular plural, false friend), or nil.
    public var note: String?
    /// Other senses beyond the main one, or nil.
    public var senses: [CardSense]?
    /// "en" for every card of `cards.json` and the learner's own words, "de" for German ones.
    public var lang: String
    /// German nouns: "der", "die" or "das"; `word` is written without it.
    public var article: String?
    /// German nouns: the plural without its article.
    public var plural: String?
    /// German nouns that only exist in the plural.
    public var pluralOnly: Bool?
    /// The topic heading of a German word.
    public var topic: String?
    /// A German word's place in its file; the first ones are free.
    public var position: Int?
    /// How the word reads in Turkish letters, for a script without Latin ones.
    public var reading: String?

    public init(
        id: String, word: String, pos: PartOfSpeech, level: CEFRLevel, tr: [String],
        exampleEN: String, exampleTR: String, note: String? = nil, senses: [CardSense]? = nil,
        lang: String = "en", article: String? = nil, plural: String? = nil, pluralOnly: Bool? = nil,
        topic: String? = nil, position: Int? = nil, reading: String? = nil
    ) {
        self.id = id
        self.word = word
        self.pos = pos
        self.level = level
        self.tr = tr
        self.exampleEN = exampleEN
        self.exampleTR = exampleTR
        self.note = note
        self.senses = senses
        self.lang = lang
        self.article = article
        self.plural = plural
        self.pluralOnly = pluralOnly
        self.topic = topic
        self.position = position
        self.reading = reading
    }

    public var isEnglish: Bool { lang == Language.english.code }
    /// The row of a card that is not English.
    public var language: Language? { isEnglish ? nil : Languages.named(lang) }

    /// The word as it is shown, asked and spoken: a German noun with its article ("der Schlüssel").
    public var displayWord: String { article.map { Card.joined($0, word) } ?? word }

    /// An article ending in an apostrophe touches its word: "l'" + "eau".
    public static func joined(_ article: String, _ word: String) -> String {
        article + space(after: article) + word
    }

    public static func space(after article: String) -> String {
        article.hasSuffix("'") || article.hasSuffix("’") ? "" : " "
    }

    /// The reading as it is written (docs/V1_5_PLAN.md §12); nil without one.
    public var readingText: ReadingText? {
        reading.flatMap { $0.isEmpty ? nil : ReadingText($0) }
    }

    public var isRightToLeft: Bool { language?.rightToLeft == true }

    /// `text` of this card's language as it is drawn: isolated right to left where it reads so.
    public func directed(_ text: String) -> String { Card.directed(text, rightToLeft: isRightToLeft) }

    static func directed(_ text: String, rightToLeft: Bool) -> String {
        rightToLeft ? "\u{2067}\(text)\u{2069}" : text
    }

    public var shownWord: String { directed(displayWord) }
    public var shownExample: String { directed(exampleEN) }

    /// "die Schlüssel" for a German noun with a plural.
    public var displayPlural: String? {
        plural.map { plural in article.flatMap { language?.pluralArticles[$0] }.map { Card.joined($0, plural) } ?? plural }
    }

    /// Meanings joined for display: "isteksiz, gönülsüz".
    public var meaning: String { tr.joined(separator: ", ") }

    public var isPhrase: Bool { pos == .phrase }

    /// One word of plain A-Z letters, so it can go in a crossword or a letter-box answer
    /// (not a phrase, not "café").
    /// One word that can lie in Kelime Avı's grid: A-Z, and the other letters of its language.
    public var isGridWord: Bool {
        guard let extra = language?.gridLetters, !extra.isEmpty else { return isSingleWord }
        let letters = extra + extra.lowercased()
        return !isPhrase && !word.isEmpty && word.allSatisfy { ($0.isASCII && $0.isLetter) || letters.contains($0) }
    }

    /// The word as grid letters, one per character: "ß" stays itself (its upper case is "SS").
    public var gridLetters: [Character] {
        word.map {
            let upper = String($0).uppercased(with: Locale(identifier: "en_US_POSIX"))
            return upper.count == 1 ? Character(upper) : $0
        }
    }

    public var isSingleWord: Bool {
        !isPhrase && !word.isEmpty && word.allSatisfy { $0.isASCII && $0.isLetter }
    }

    enum CodingKeys: String, CodingKey {
        case id, word, pos, level, tr, note, senses, lang, article, plural, topic, position, reading
        case pluralOnly = "plural_only"
        case exampleEN = "example_en"
        case exampleTR = "example_tr"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        word = try c.decode(String.self, forKey: .word)
        pos = try c.decode(PartOfSpeech.self, forKey: .pos)
        level = try c.decode(CEFRLevel.self, forKey: .level)
        // The German file may write a single meaning as plain text.
        if let one = try? c.decode(String.self, forKey: .tr), !one.hasPrefix("[") {
            tr = [one]
        } else {
            tr = try c.decode([String].self, forKey: .tr)
        }
        exampleEN = try c.decode(String.self, forKey: .exampleEN)
        exampleTR = try c.decode(String.self, forKey: .exampleTR)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        senses = try c.decodeIfPresent([CardSense].self, forKey: .senses)
        lang = try c.decodeIfPresent(String.self, forKey: .lang) ?? "en"
        article = try c.decodeIfPresent(String.self, forKey: .article)
        plural = try c.decodeIfPresent(String.self, forKey: .plural)
        pluralOnly = try c.decodeIfPresent(Bool.self, forKey: .pluralOnly)
        topic = try c.decodeIfPresent(String.self, forKey: .topic)
        position = try c.decodeIfPresent(Int.self, forKey: .position)
        reading = try c.decodeIfPresent(String.self, forKey: .reading)
    }

    /// English cards are written as before: the German fields and "en" are left out, so shared
    /// lists and the account copy do not change.
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(word, forKey: .word)
        try c.encode(pos, forKey: .pos)
        try c.encode(level, forKey: .level)
        try c.encode(tr, forKey: .tr)
        try c.encode(exampleEN, forKey: .exampleEN)
        try c.encode(exampleTR, forKey: .exampleTR)
        try c.encodeIfPresent(note, forKey: .note)
        try c.encodeIfPresent(senses, forKey: .senses)
        if lang != "en" { try c.encode(lang, forKey: .lang) }
        try c.encodeIfPresent(article, forKey: .article)
        try c.encodeIfPresent(plural, forKey: .plural)
        try c.encodeIfPresent(pluralOnly, forKey: .pluralOnly)
        try c.encodeIfPresent(topic, forKey: .topic)
        try c.encodeIfPresent(position, forKey: .position)
        try c.encodeIfPresent(reading, forKey: .reading)
    }
}

/// A card's reading with its label: "Okunuşu: privet" on a card, "[privet]" where space is short.
public struct ReadingText: Equatable, Sendable {
    public static let label = "Okunuşu:"
    public let value: String

    public init(_ value: String) { self.value = value }

    public var short: String { "[\(value)]" }
    public var long: String { "\(ReadingText.label) \(value)" }
    /// What VoiceOver says everywhere.
    public var spoken: String { "Okunuşu, \(value)" }
}

extension Card: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "card"

    public enum Columns {
        public static let id = Column(CodingKeys.id)
        public static let word = Column(CodingKeys.word)
        public static let pos = Column(CodingKeys.pos)
        public static let level = Column(CodingKeys.level)
    }
}

/// Membership of a card in a tag deck.
public struct CardDeck: Codable, Sendable, Hashable, FetchableRecord, PersistableRecord {
    public static let databaseTableName = "card_deck"

    public var cardID: String
    public var deck: DeckTag

    public init(cardID: String, deck: DeckTag) {
        self.cardID = cardID
        self.deck = deck
    }

    enum CodingKeys: String, CodingKey {
        case cardID = "card_id"
        case deck
    }
}
