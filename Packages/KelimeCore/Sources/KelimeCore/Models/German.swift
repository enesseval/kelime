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
