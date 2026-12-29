import Foundation
import GRDB

/// The German deck (docs/V1_5_PLAN.md). German is a deck like YDS, not a mode of the app.
///
/// Its words come from `Content/almanca.json`, which is not in the repository. Without the file
/// there are no German cards, and nothing German shows anywhere.
public enum German {
    public static let language = "de"
    /// The first words of the file that everyone gets, when the file does not say.
    public static let defaultFreeCount = 100

    /// Whether this install has German words.
    public static func isAvailable(db: Database) throws -> Bool { try count(db: db) > 0 }

    public static func count(db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card WHERE lang = 'de'") ?? 0
    }

    public static func freeCount(db: Database) throws -> Int {
        try Settings.int(.germanFreeCount, in: db) ?? defaultFreeCount
    }

    /// SQL condition on `card c`: the word is open to someone without Pro.
    static let freeCondition: SQL = """
        c.position < COALESCE((SELECT CAST(value AS INTEGER) FROM settings WHERE key = \(SettingKey.germanFreeCount.rawValue)), \(defaultFreeCount))
        """

    /// One word of the German page.
    public struct Item: Sendable, Equatable, Identifiable {
        public var card: Card
        public var state: LearningState
        public var locked: Bool
        public var id: String { card.id }
    }

    /// A topic heading with its words.
    public struct Topic: Sendable, Equatable, Identifiable {
        public var name: String
        public var items: [Item]
        public var id: String { name }
        public var learned: Int { items.filter { $0.state == .learned }.count }
    }

    public static let topicsTitle = "Konular"
    public static let study = "Çalış"

    public static func topicsLine(_ topics: [Topic]) -> String {
        "\(topics.count) konu · \(topics.reduce(0) { $0 + $1.learned })/\(topics.reduce(0) { $0 + $1.items.count }) kelime öğrenildi"
    }

    /// The whole list under its topics: topics in the order they first appear in the file, the
    /// words inside in file order.
    public static func topics(db: Database) throws -> [Topic] {
        let locked = try lockedIDs(db: db)
        let rows = try Row.fetchAll(db, sql: """
            SELECT c.*, COALESCE(s.state, 'new') AS user_state FROM card c
            LEFT JOIN card_state s ON s.card_id = c.id WHERE c.lang = 'de' ORDER BY c.position
            """)
        var names: [String] = []
        var items: [String: [Item]] = [:]
        for row in rows {
            let card = try Card(row: row)
            let name = card.topic ?? ""
            if items[name] == nil { names.append(name) }
            items[name, default: []].append(Item(card: card, state: LearningState(rawValue: row["user_state"]) ?? .new,
                                                 locked: locked.contains(card.id)))
        }
        return names.map { Topic(name: $0, items: items[$0] ?? []) }
    }

    // MARK: The page's switch

    /// "İngilizce de kalsın mı?" is asked the first time the switch turns German on.
    public static func shouldAsk(db: Database) throws -> Bool {
        try !Settings.bool(.germanAsked, in: db) && LearningLanguage.current(db: db) == .en
    }

    /// The switch "Widget'ımda göster": on adds German to what is learned (or takes English's
    /// place), off goes back to English. The English decks and lists are never changed.
    public static func setShown(_ shown: Bool, onlyGerman: Bool = false, db: Database) throws {
        try LearningLanguage.set(shown ? (onlyGerman ? .de : .both) : .en, db: db)
        if shown { try Settings.set(.germanAsked, true, in: db) }
    }

    // MARK: The card after the free words

    /// How many words are still behind Pro, once every free one has been seen or answered;
    /// nil when the card is not for this learner (Pro, closed once, or not there yet).
    public static func limitCard(db: Database) throws -> Int? {
        if try ProEntitlement.isPro(db: db) { return nil }
        if try Settings.bool(.germanLimitDismissed, in: db) { return nil }
        let free = try freeCount(db: db)
        let rest = try count(db: db) - free
        guard rest > 0 else { return nil }
        let seen = try Int.fetchOne(db, sql: """
            SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id
            WHERE c.lang = 'de' AND c.position < ? AND (s.last_shown_at IS NOT NULL OR s.last_answered_on IS NOT NULL)
            """, arguments: [free]) ?? 0
        return seen >= min(free, try count(db: db)) ? rest : nil
    }

    public static func dismissLimitCard(db: Database) throws {
        try Settings.set(.germanLimitDismissed, true, in: db)
    }

    // MARK: Texts

    public static let deckName = "Almanca"
    public static func rowSubtitle(_ count: Int) -> String { "A1 ve A2 · \(count) kelime" }
    /// The "Yeni" label stays until this day.
    public static let newUntil = LocalDate(year: 2027, month: 2, day: 28)
    public static let widgetSwitch = "Widget'ımda göster"
    public static let keepEnglishTitle = "İngilizce de kalsın mı?"
    public static let keepBoth = "İkisi birlikte"
    public static let onlyGermanButton = "Yalnız Almanca"
    public static let limitTitle = "İlk 100 kelime tamam"
    public static func limitText(_ rest: Int) -> String { "Kalan \(rest) kelime Pro'da." }
    public static let lockedText = "Bu kelime Pro'da."
    public static let proButton = "Pro'ya bak"
    public static func pluralLine(_ plural: String) -> String { "Çoğulu: \(plural)" }
    public static let pluralOnlyLine = "Yalnız çoğul"

    /// Ids of the German words that are locked at `now`: past the free ones, without Pro.
    /// A locked word keeps its progress and its plant; it only leaves the widget, the tests
    /// and the reviews.
    public static func lockedIDs(db: Database, now: Date = AppClock.system.now) throws -> Set<String> {
        if try ProEntitlement.isPro(db: db, now: now) { return [] }
        return try paidIDs(db: db)
    }

    /// Ids of the German words past the free ones, whether or not they are open now.
    static func paidIDs(db: Database) throws -> Set<String> {
        try Set(String.fetchAll(db, sql: "SELECT id FROM card WHERE lang = 'de' AND position >= ?", arguments: [freeCount(db: db)]))
    }
}
