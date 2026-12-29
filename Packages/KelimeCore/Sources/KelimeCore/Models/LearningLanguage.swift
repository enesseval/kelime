import Foundation
import GRDB

/// Which languages the learner studies (docs/V1_5_PLAN.md §8 and §9): at least one. Everything
/// that puts words in front of them takes the active languages from here; nothing about
/// progress is deleted when it changes. A language without words in the build does not count.
public struct LearningLanguage: Sendable, Equatable {
    /// In registry order, never empty.
    public let codes: [String]

    public static let en = LearningLanguage([Language.english.code])

    public init(_ codes: some Sequence<String>) {
        let wanted = Set(codes)
        let known = Languages.all.map(\.code).filter(wanted.contains)
        self.codes = known.isEmpty ? [Language.english.code] : known
    }

    /// The stored text: "en,de". Before §9 it was one of `en`, `de`, `both`.
    public init(stored: String) {
        self.init(stored == "both" ? [Language.english.code, Language.german.code] : stored.split(separator: ",").map(String.init))
    }

    public var stored: String { codes.joined(separator: ",") }

    public func has(_ code: String) -> Bool { codes.contains(code) }
    public var hasEnglish: Bool { has(Language.english.code) }
    /// The learned languages other than English.
    public var extras: [Language] { Languages.extras.filter { has($0.code) } }

    /// The set with `code` turned on or off; turning the last one off falls back to English.
    public func with(_ code: String, on: Bool) -> LearningLanguage {
        LearningLanguage(on ? codes + [code] : codes.filter { $0 != code })
    }

    /// The language a text about the learner names, and counters count: English when it is on,
    /// otherwise the first learned one.
    public var main: Language { hasEnglish ? .english : extras.first ?? .english }
    public var countCode: String { main.code }

    /// False when no learned language has crosswords (Russian, Arabic): no text promises one then.
    public var hasPuzzle: Bool { hasEnglish || extras.contains(where: \.hasPuzzle) }

    // MARK: Texts

    public static let question = "Hangi dili öğrenmek istiyorsun?"
    public static let questionHint = "Birden fazla seçebilirsin."
    public static let settingsSection = "ÖĞRENDİĞİM DİLLER"
    /// A shared list link opened while English is off.
    public static let englishListMessage = "Bu liste İngilizce. Açmak için Profil'den İngilizceyi de aç."
    public static let accountLineWithoutEnglish = "Pro üyeliğin hesabına bağlanır; cihazlarında da açılır."
    public var proLineWithoutEnglish: String {
        "\(codes.count > 1 ? "Dillerindeki" : main.name) kelimelerin tamamı\(hasPuzzle ? ", sana özel bulmaca" : "") ve daha fazlası"
    }

    /// "İngilizce" in a text about the learner becomes the learned language when English is off.
    public func wording(_ text: String) -> String {
        guard !hasEnglish else { return text }
        // With a suffix the vowels change too: "İngilizceyle" is "Almancayla".
        let language = main, english = Language.english
        return text.replacingOccurrences(of: english.withForm, with: language.withForm)
            .replacingOccurrences(of: english.possessive, with: language.possessive)
            .replacingOccurrences(of: english.dative, with: language.dative)
            .replacingOccurrences(of: english.name, with: language.name)
    }

    public static func current(db: Database) throws -> LearningLanguage {
        guard let stored = try Settings.string(.learningLanguage, in: db) else { return .en }
        let wanted = LearningLanguage(stored: stored)
        if wanted == .en { return .en }
        let available = Set([Language.english.code] + (try LanguageDeck.available(db: db).map(\.code)))
        return LearningLanguage(wanted.codes.filter(available.contains))
    }

    public static func set(_ language: LearningLanguage, db: Database) throws {
        try Settings.set(.learningLanguage, language.stored, in: db)
    }

    /// The language of the games and puzzles: with several, the one last picked in Oyna.
    public static func playCode(db: Database) throws -> String {
        let learning = try current(db: db)
        guard learning.codes.count > 1 else { return learning.codes[0] }
        let picked = try Settings.string(.playLanguage, in: db)
        return picked.flatMap { learning.has($0) ? $0 : nil } ?? learning.codes[0]
    }

    public static func setPlayCode(_ code: String, db: Database) throws {
        try Settings.set(.playLanguage, code, in: db)
    }

    /// The decks the widget and reviews draw from: the enabled English decks while English is
    /// on, and each other learned language's deck. The enabled decks are kept as they are.
    public func decks(enabled: [DeckID]) -> [DeckID] {
        (hasEnglish ? DeckID.english(enabled) : []) + extras.map(DeckID.language)
    }
}

/// The words that must not be put in front of the learner right now.
public enum HiddenWords {
    /// Ids of cards in a language that is not learned, and of locked words.
    public static func ids(db: Database, now: Date = AppClock.system.now) throws -> Set<String> {
        let learning = try LearningLanguage.current(db: db)
        var hidden = try Set(String.fetchAll(db, SQLRequest<String>("SELECT id FROM card WHERE lang NOT IN \(learning.codes)")))
        if !learning.extras.isEmpty { hidden.formUnion(try LanguageDeck.lockedIDs(db: db, now: now)) }
        return hidden
    }
}
