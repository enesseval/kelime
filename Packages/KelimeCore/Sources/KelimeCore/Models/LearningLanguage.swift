import Foundation
import GRDB

/// Which language the learner studies (docs/V1_5_PLAN.md §8). Everything that puts words in
/// front of them takes the active languages from here; nothing about progress is deleted when
/// it changes. Without a German file it is always `en`.
public enum LearningLanguage: String, CaseIterable, Sendable, Codable {
    case en, de, both

    /// The languages whose words show.
    public var codes: [String] {
        switch self {
        case .en: ["en"]
        case .de: [German.language]
        case .both: ["en", German.language]
        }
    }

    public var hasEnglish: Bool { self != .de }
    public var hasGerman: Bool { self != .en }

    // MARK: Texts (docs/V1_5_PLAN.md §8)

    public var title: String {
        switch self {
        case .en: "İngilizce"
        case .de: "Almanca"
        case .both: "İkisi de"
        }
    }

    /// Under the choice.
    public var subtitle: String? { self == .de ? "A1 ve A2" : nil }

    public static let question = "Hangi dili öğrenmek istiyorsun?"
    public static let questionHint = "Sonra Profil'den değiştirebilirsin."
    public static let settingsSection = "DİL"
    public static let settingsRow = "Öğrendiğim dil"
    /// A shared list link opened while only German is learned.
    public static let englishListMessage = "Bu liste İngilizce. Açmak için Profil'den İngilizceyi de aç."
    public static let germanAccountLine = "Pro üyeliğin hesabına bağlanır; cihazlarında da açılır."
    public static let germanProLine = "Almanca kelimelerin tamamı, sana özel bulmaca ve daha fazlası"

    /// "İngilizce" in a text about the learner becomes "Almanca" when only German is learned.
    public func wording(_ text: String) -> String {
        // With a suffix the vowels change too: "İngilizceyle" is "Almancayla".
        guard self == .de else { return text }
        return text.replacingOccurrences(of: "İngilizceyle", with: "Almancayla")
            .replacingOccurrences(of: "İngilizcesi", with: "Almancası")
            .replacingOccurrences(of: "İngilizce", with: "Almanca")
    }

    /// The one language of counters and share texts ("İngilizce kelime" / "Almanca kelime").
    public var countCode: String { self == .de ? German.language : "en" }

    public static func current(db: Database) throws -> LearningLanguage {
        guard let stored = try Settings.string(.learningLanguage, in: db).flatMap(LearningLanguage.init(rawValue:)),
              stored != .en, try German.isAvailable(db: db) else { return .en }
        return stored
    }

    public static func set(_ language: LearningLanguage, db: Database) throws {
        try Settings.set(.learningLanguage, language.rawValue, in: db)
    }

    /// The language of the games and puzzles: with both, the one last picked in Oyna.
    public static func playCode(db: Database) throws -> String {
        let learning = try current(db: db)
        guard learning == .both else { return learning.countCode }
        return try Settings.string(.playLanguage, in: db) == German.language ? German.language : "en"
    }

    public static func setPlayCode(_ code: String, db: Database) throws {
        try Settings.set(.playLanguage, code, in: db)
    }

    /// The decks the widget and reviews draw from in this language: German takes the place of
    /// the English decks or joins them, and the enabled English decks are kept as they are.
    public func decks(enabled: [DeckID]) -> [DeckID] {
        switch self {
        case .en: DeckID.english(enabled)
        case .de: [.almanca]
        case .both: DeckID.english(enabled) + [.almanca]
        }
    }
}

/// The words that must not be put in front of the learner right now.
public enum HiddenWords {
    /// Ids of cards in another language than the learned one, and of locked German words.
    public static func ids(db: Database, now: Date = AppClock.system.now) throws -> Set<String> {
        let language = try LearningLanguage.current(db: db)
        var hidden = try Set(String.fetchAll(db, SQLRequest<String>("SELECT id FROM card WHERE lang NOT IN \(language.codes)")))
        if language.hasGerman { hidden.formUnion(try German.lockedIDs(db: db, now: now)) }
        return hidden
    }
}
