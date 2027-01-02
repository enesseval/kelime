import Foundation
import GRDB

/// The words of a language beyond English (docs/V1_5_PLAN.md): a deck like YDS, not a mode of
/// the app.
///
/// They come from that language's `Content/<file>.json`, which is not in the repository. Without
/// the file there are no cards of it, and nothing of the language shows anywhere.
public enum LanguageDeck {
    /// The first words of a file that everyone gets, when the file does not say.
    public static let defaultFreeCount = 100

    /// The languages beyond English this install has words of, in registry order.
    public static func available(db: Database) throws -> [Language] {
        let codes = try Set(String.fetchAll(db, sql: "SELECT DISTINCT lang FROM card"))
        return Languages.extras.filter { codes.contains($0.code) }
    }

    public static func isAvailable(_ language: Language, db: Database) throws -> Bool { try count(language, db: db) > 0 }

    public static func count(_ language: Language, db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card WHERE lang = ?", arguments: [language.code]) ?? 0
    }

    static func freeCountKey(_ language: Language) -> String { "\(language.settingsKey)_free_count" }
    static func versionKey(_ language: Language) -> String { "content_version_\(language.code)" }
    private static func limitKey(_ language: Language) -> String { "\(language.settingsKey)_limit_dismissed" }

    public static func freeCount(_ language: Language, db: Database) throws -> Int {
        try Settings.string(key: freeCountKey(language), in: db).flatMap { Int($0) } ?? defaultFreeCount
    }

    /// The available languages with their word counts, for the texts that name them.
    public static func summaries(db: Database) throws -> [LanguageCount] {
        try available(db: db).map {
            LanguageCount(language: $0, count: try count($0, db: db), free: try freeCount($0, db: db))
        }
    }

    /// SQL condition on `card c`: the word of `language` is open to someone without Pro. A word
    /// seen before (it has a `card_state` row) stays open: what was learned is not taken back.
    static func freeCondition(_ language: Language) -> SQL {
        "(c.position < COALESCE((SELECT CAST(value AS INTEGER) FROM settings WHERE key = \(freeCountKey(language))), \(defaultFreeCount)) OR EXISTS (SELECT 1 FROM card_state seen WHERE seen.card_id = c.id))"
    }

    /// One word of a language's page.
    public struct Item: Sendable, Equatable, Identifiable {
        public var card: Card
        public var state: LearningState
        public var locked: Bool
        public var id: String { card.id }
    }

    /// A topic heading with its words.
    public struct Topic: Sendable, Equatable, Identifiable {
        public var language: Language
        public var name: String
        public var items: [Item]
        public var id: String { "\(language.code)-\(name)" }
        public var learned: Int { items.filter { $0.state == .learned }.count }
    }

    public static let topicsTitle = "Konular"
    /// "Konular · Almanca" where other languages or the English course are beside it.
    public static func topicsTitle(_ language: Language, named: Bool) -> String {
        named ? "\(topicsTitle) · \(language.name)" : topicsTitle
    }
    public static let study = "Çalış"

    public static func topicsLine(_ topics: [Topic]) -> String {
        "\(topics.count) konu · \(topics.reduce(0) { $0 + $1.learned })/\(topics.reduce(0) { $0 + $1.items.count }) kelime öğrenildi"
    }

    /// The whole list under its topics: topics in the order they first appear in the file, the
    /// words inside in file order.
    public static func topics(_ language: Language, db: Database) throws -> [Topic] {
        let locked = try lockedIDs(db: db)
        let rows = try Row.fetchAll(db, sql: """
            SELECT c.*, COALESCE(s.state, 'new') AS user_state FROM card c
            LEFT JOIN card_state s ON s.card_id = c.id WHERE c.lang = ? ORDER BY c.position
            """, arguments: [language.code])
        var names: [String] = []
        var items: [String: [Item]] = [:]
        for row in rows {
            let card = try Card(row: row)
            let name = card.topic ?? ""
            if items[name] == nil { names.append(name) }
            items[name, default: []].append(Item(card: card, state: LearningState(rawValue: row["user_state"]) ?? .new,
                                                 locked: locked.contains(card.id)))
        }
        return names.map { Topic(language: language, name: $0, items: items[$0] ?? []) }
    }

    // MARK: The page's switch

    /// "İngilizce de kalsın mı?" is asked once, the first time a switch turns a language on
    /// while English is learned.
    public static func shouldAsk(db: Database) throws -> Bool {
        try !Settings.bool(.languageAsked, in: db) && LearningLanguage.current(db: db).hasEnglish
    }

    /// The switch "Widget'ımda göster": on adds the language to what is learned (and with
    /// `onlyThis` takes English out), off takes it out; with nothing left English comes back.
    /// The English decks and lists are never changed.
    public static func setShown(_ language: Language, _ shown: Bool, onlyThis: Bool = false, db: Database) throws {
        var learning = try LearningLanguage.current(db: db).with(language.code, on: shown)
        if shown && onlyThis { learning = learning.with(Language.english.code, on: false) }
        try LearningLanguage.set(learning, db: db)
        if shown { try Settings.set(.languageAsked, true, in: db) }
    }

    // MARK: The card after the free words

    /// How many words are still behind Pro, once every free one has been seen or answered;
    /// nil when the card is not for this learner (Pro, closed once, or not there yet).
    public static func limitCard(_ language: Language, db: Database) throws -> Int? {
        if try ProEntitlement.isPro(db: db) { return nil }
        if try Settings.string(key: limitKey(language), in: db) == "1" { return nil }
        let free = try freeCount(language, db: db), total = try count(language, db: db)
        // What Pro would still open: not the words already seen past the free ones.
        let kept = try Int.fetchOne(db, sql: """
            SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id WHERE c.lang = ? AND c.position >= ?
            """, arguments: [language.code, free]) ?? 0
        let rest = total - free - kept
        guard rest > 0 else { return nil }
        let seen = try Int.fetchOne(db, sql: """
            SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id
            WHERE c.lang = ? AND c.position < ? AND (s.last_shown_at IS NOT NULL OR s.last_answered_on IS NOT NULL)
            """, arguments: [language.code, free]) ?? 0
        return seen >= min(free, total) ? rest : nil
    }

    public static func dismissLimitCard(_ language: Language, db: Database) throws {
        try Settings.set(key: limitKey(language), "1", in: db)
    }

    // MARK: Texts

    public static func rowSubtitle(_ language: Language, count: Int) -> String { "\(language.levels) · \(count) kelime" }
    /// A topic heading's count (§12).
    public static func wordCount(_ count: Int) -> String { "\(count) kelime" }

    /// The row under Listeler for the languages that are off (§12): their names, in registry
    /// order; nil when every language is on.
    public static let addLanguage = "Başka dil ekle"
    public static func closedNames(_ learning: LearningLanguage, available: [Language]) -> String? {
        let names = ([Language.english] + available).filter { !learning.has($0.code) }.map(\.name)
        return names.isEmpty ? nil : names.joined(separator: ", ")
    }
    /// The "Yeni" label stays until this day.
    public static let newUntil = LocalDate(year: 2027, month: 2, day: 28)
    public static let widgetSwitch = "Widget'ımda göster"
    public static let keepEnglishTitle = "İngilizce de kalsın mı?"
    public static let keepEnglish = "Evet, kalsın"
    public static func onlyButton(_ language: Language) -> String { "Yalnız \(language.name)" }
    public static func limitTitle(free: Int) -> String { "İlk \(free) kelime tamam" }
    public static func limitText(_ rest: Int) -> String { "Kalan \(rest) kelime Pro'da." }
    public static let lockedText = "Bu kelime Pro'da."
    public static let proButton = "Pro'ya bak"
    public static func pluralLine(_ plural: String) -> String { "Çoğulu: \(plural)" }
    public static let pluralOnlyLine = "Yalnız çoğul"

    /// Ids of the words that are locked at `now`: past the free ones, without Pro. A locked
    /// word keeps its progress and its plant; it only leaves the widget, the tests and the
    /// reviews.
    public static func lockedIDs(db: Database, now: Date = AppClock.system.now) throws -> Set<String> {
        if try ProEntitlement.isPro(db: db, now: now) { return [] }
        return try paidIDs(db: db)
    }

    /// Ids of the words past the free ones that were never seen, whether or not they are open now.
    static func paidIDs(db: Database) throws -> Set<String> {
        var ids = Set<String>()
        for language in try available(db: db) {
            ids.formUnion(try String.fetchAll(db, sql: "SELECT id FROM card WHERE lang = ? AND position >= ? AND id NOT IN (SELECT card_id FROM card_state)",
                                              arguments: [language.code, try freeCount(language, db: db)]))
        }
        return ids
    }
}

/// An available language and how many words it has, `free` of them for everyone.
public struct LanguageCount: Sendable, Equatable {
    public var language: Language
    public var count: Int
    public var free: Int

    public init(language: Language, count: Int, free: Int = LanguageDeck.defaultFreeCount) {
        self.language = language
        self.count = count
        self.free = free
    }
}
