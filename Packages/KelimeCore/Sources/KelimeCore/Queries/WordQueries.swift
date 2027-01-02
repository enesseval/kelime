import Foundation
import GRDB

/// A card with the user's progress, for lists and the word detail screen.
public struct WordItem: Sendable, Equatable, Identifiable {
    public var card: Card
    public var state: LearningState
    public var favorite: Bool
    public var tags: [DeckTag]
    /// For a learned word, the day it comes back for review.
    public var nextReview: LocalDate?
    /// A German word that needs Pro: shown without its meaning.
    public var locked = false

    public var id: String { card.id }

    public init(card: Card, state: LearningState, favorite: Bool, tags: [DeckTag], nextReview: LocalDate? = nil, locked: Bool = false) {
        self.card = card
        self.state = state
        self.favorite = favorite
        self.tags = tags
        self.nextReview = nextReview
        self.locked = locked
    }

    /// Deck chip on the word detail screen: the first exam deck, else "Genel".
    public var deckLabel: String {
        if card.id.hasPrefix(UserLists.customPrefix) { return "Kendi kelimen" }
        if let language = card.language { return language.name }
        if tags.contains(.yds) { return DeckID.yds.rawValue }
        if tags.contains(.yokdil) { return DeckID.yokdil.rawValue }
        if tags.contains(.ielts) { return DeckID.ielts.rawValue }
        return "Genel"
    }
}

/// Segments of Kelimelerim.
public enum WordSegment: String, CaseIterable, Sendable {
    case struggling
    case learned
    case favorites
    case all

    public var label: String {
        switch self {
        case .struggling: "Zorlanılan"
        case .learned: "Öğrenildi"
        case .favorites: "Favoriler"
        case .all: "Tümü"
        }
    }

    /// Empty-state copy: with a search, or filters on "Tümü", nothing matched; otherwise the
    /// segment has no word yet.
    public func emptyText(search: String, filter: WordFilter) -> String {
        if !search.isEmpty || (self == .all && !filter.isEmpty) { return "Aramana ya da filtrelerine uyan kelime yok." }
        return emptyText
    }

    /// Empty-state copy for this segment.
    public var emptyText: String {
        switch self {
        case .struggling: "Zorlandığın kelime yok. Bir Hızlı Tekrar ile başla."
        case .learned: "Henüz öğrendiğin kelime yok. Bir Hızlı Tekrar ile başla."
        case .favorites: "Favori kelimen yok. Kelime detayında yıldıza dokun."
        case .all: "Çalıştığın kelimeler burada görünecek."
        }
    }
}

/// Orders of the Kelimelerim lists.
public enum WordSort: String, CaseIterable, Sendable {
    case alphabetical
    case reverseAlphabetical
    case level
    case recentlyStudied
    case mostMissed

    public var label: String {
        switch self {
        case .alphabetical: "A–Z"
        case .reverseAlphabetical: "Z–A"
        case .level: "Seviye"
        case .recentlyStudied: "Son çalışılan"
        case .mostMissed: "En çok zorlanılan"
        }
    }

    var orderBy: String {
        switch self {
        case .alphabetical: "c.word COLLATE NOCASE"
        case .reverseAlphabetical: "c.word COLLATE NOCASE DESC"
        case .level: "c.level, c.word COLLATE NOCASE"
        case .recentlyStudied: "last_studied IS NULL, last_studied DESC, c.word COLLATE NOCASE"
        case .mostMissed: "missed DESC, c.word COLLATE NOCASE"
        }
    }
}

/// Kinds of word for the Tümü filter, grouping the parts of speech.
public enum WordKind: String, CaseIterable, Sendable, Hashable {
    case noun, verb, adjective, adverb, phrase, other

    public var label: String {
        switch self {
        case .noun: "İsim"
        case .verb: "Fiil"
        case .adjective: "Sıfat"
        case .adverb: "Zarf"
        case .phrase: "Kalıp"
        case .other: "Diğer"
        }
    }

    var partsOfSpeech: [PartOfSpeech] {
        switch self {
        case .noun: [.noun]
        case .verb: [.verb]
        case .adjective: [.adjective]
        case .adverb: [.adverb]
        case .phrase: [.phrase]
        case .other: [.preposition, .conjunction, .pronoun]
        }
    }
}

/// Filters of the Tümü list. Empty sets filter nothing.
public struct WordFilter: Sendable, Equatable {
    public var levels: Set<CEFRLevel> = []
    public var states: Set<LearningState> = []
    public var kinds: Set<WordKind> = []
    /// Only the words in Yanlışlarım.
    public var mistakesOnly = false

    public init(levels: Set<CEFRLevel> = [], states: Set<LearningState> = [], kinds: Set<WordKind> = [], mistakesOnly: Bool = false) {
        self.levels = levels
        self.states = states
        self.kinds = kinds
        self.mistakesOnly = mistakesOnly
    }

    public var isEmpty: Bool { levels.isEmpty && states.isEmpty && kinds.isEmpty && !mistakesOnly }
    public var count: Int { levels.count + states.count + kinds.count + (mistakesOnly ? 1 : 0) }
}

public enum WordQueries {
    /// Whether the card's language is on: an old `kelime://word` link of a closed language's
    /// word opens nothing (docs/V1_5_PLAN.md §12).
    public static func isOfLearnedLanguage(id: String, db: Database) throws -> Bool {
        guard let card = try Card.fetchOne(db, key: id) else { return false }
        return try LearningLanguage.current(db: db).has(card.lang)
    }

    public static func item(id: String, db: Database) throws -> WordItem? {
        guard let card = try Card.fetchOne(db, key: id) else { return nil }
        let state = try CardState.fetchOne(db, key: id)
        // Language decks' tags are not `DeckTag`s.
        let tags = try String.fetchAll(db, sql: "SELECT deck FROM card_deck WHERE card_id = ? ORDER BY deck", arguments: [id])
            .compactMap(DeckTag.init(rawValue:))
        return WordItem(card: card, state: state?.state ?? .new, favorite: state?.favorite ?? false, tags: tags,
                        nextReview: state.flatMap(SpacedReview.dueDate),
                        locked: card.isEnglish ? false : try LanguageDeck.lockedIDs(db: db).contains(id))
    }

    /// Words for a Kelimelerim segment, filtered by `search` over the English word and the
    /// Turkish meaning (Turkish-aware, case- and diacritic-insensitive).
    ///
    /// Tümü holds the words the learner has met: the cards of started units (the core of the
    /// current level counts as started) and every card with progress or a star. Words of units
    /// not started yet and untouched exam cards stay out. `filter` applies to every segment.
    public static func list(
        segment: WordSegment,
        search: String = "",
        filter: WordFilter = WordFilter(),
        sort: WordSort = .alphabetical,
        db: Database
    ) throws -> [WordItem] {
        let learning = try LearningLanguage.current(db: db)
        var conditions: [String] = []
        var arguments: [any DatabaseValueConvertible] = []
        switch segment {
        case .struggling: conditions.append("(s.state = 'struggling' OR c.id IN (SELECT card_id FROM mistake))")
        case .learned: conditions.append("s.state = 'learned'")
        case .favorites: conditions.append("s.favorite = 1")
        case .all:
            let level = try Preferences.load(db).level
            let saved = (try Settings.string(.unitsStarted, in: db) ?? "").split(separator: ",").map(String.init)
            let units = saved + (try String.fetchAll(db, sql: "SELECT id FROM unit WHERE placement = ? AND level = ?", arguments: [UnitPlacement.first, level]))
            // A search also looks through the whole of the learned languages with their own file, met or not.
            let others = search.trimmingCharacters(in: .whitespaces).isEmpty
                ? "" : "OR c.lang IN (\(learning.extras.map { "'\($0.code)'" }.joined(separator: ",")))"
            let marks = units.isEmpty ? "NULL" : Array(repeating: "?", count: units.count).joined(separator: ",")
            conditions.append("""
                (EXISTS (SELECT 1 FROM unit_card uc WHERE uc.card_id = c.id AND uc.unit_id IN (\(marks)))
                 OR EXISTS (SELECT 1 FROM user_list_card ulc WHERE ulc.card_id = c.id)
                 OR s.state IN ('struggling', 'learned') OR s.favorite = 1 \(others))
                """)
            arguments += units
        }
        if !filter.levels.isEmpty {
            conditions.append("c.level IN (\(Array(repeating: "?", count: filter.levels.count).joined(separator: ",")))")
            arguments += filter.levels.sorted().map(\.rawValue)
        }
        if !filter.states.isEmpty {
            let inStates = "COALESCE(s.state, 'new') IN (\(Array(repeating: "?", count: filter.states.count).joined(separator: ",")))"
            // "Zorlanılan" is the merged list: struggling words and the ones that entered by a wrong answer.
            conditions.append(filter.states.contains(.struggling) ? "(\(inStates) OR c.id IN (SELECT card_id FROM mistake))" : inStates)
            arguments += filter.states.map(\.rawValue).sorted()
        }
        if !filter.kinds.isEmpty {
            let poses = filter.kinds.flatMap(\.partsOfSpeech).map(\.rawValue).sorted()
            conditions.append("c.pos IN (\(Array(repeating: "?", count: poses.count).joined(separator: ",")))")
            arguments += poses
        }
        if filter.mistakesOnly { conditions.append("c.id IN (SELECT card_id FROM mistake)") }
        // Only the learned languages, in every segment and in a search. A closed language keeps its
        // stars and progress; they show again when it is turned back on.
        conditions.append("c.lang IN (\(learning.codes.map { "'\($0)'" }.joined(separator: ",")))")
        let sql = """
            SELECT c.*, COALESCE(s.state, 'new') AS user_state, COALESCE(s.favorite, 0) AS user_favorite,
                (SELECT MAX(r.answered_at) FROM review_log r WHERE r.card_id = c.id) AS last_studied,
                (SELECT COUNT(*) FROM review_log r WHERE r.card_id = c.id AND r.correct = 0) AS missed
            FROM card c LEFT JOIN card_state s ON s.card_id = c.id
            \(conditions.isEmpty ? "" : "WHERE " + conditions.joined(separator: " AND "))
            ORDER BY \(sort.orderBy)
            """
        let rows = try Row.fetchAll(db, sql: sql, arguments: StatementArguments(arguments))
        let needle = normalize(search)
        let locked = try LanguageDeck.lockedIDs(db: db)
        return try rows.compactMap { row -> WordItem? in
            let card = try Card(row: row)
            let closed = locked.contains(card.id)
            if !needle.isEmpty, !matches(card, needle: needle, meaning: !closed) {
                return nil
            }
            return WordItem(
                card: card,
                state: LearningState(rawValue: row["user_state"]) ?? .new,
                favorite: row["user_favorite"],
                tags: [],
                locked: closed
            )
        }
    }

    /// Whether `card` matches a normalised search. Outside English a word is also found when its
    /// own letters are typed plain ("schlussel") or spelled out ("schluessel"), with or without
    /// the article. `meaning` is off for a locked word.
    static func matches(_ card: Card, needle: String, meaning: Bool = true) -> Bool {
        if meaning, normalize(card.meaning).contains(needle) { return true }
        // By its reading only in a script that cannot be typed: "tin" must not find "think".
        if card.language?.latinScript == false, let reading = card.reading, normalize(reading).contains(needle) { return true }
        guard let language = card.language else { return normalize(card.word).contains(needle) }
        func replaced(_ text: String, _ pairs: [(String, String)]) -> String {
            pairs.reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
        }
        let word = card.displayWord.lowercased()
        // Turkish lowercasing turns a typed "I" into "ı", which `normalize` folds back to "i".
        return [word, replaced(word, language.foldings), replaced(word, language.spellings)]
            .contains { normalize($0).contains(needle) }
            || normalize(word).contains(replaced(needle, language.foldings))
    }

    /// Arabic script as it is often typed: no harakat or tatweel, and the letter forms that are
    /// mixed up taken as one (أ إ آ ٱ = ا, ى = ي, ة = ه). Only for searching.
    private static func plainArabic(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x0640, 0x064B...0x065F, 0x0670, 0x06D6...0x06ED: continue
            case 0x0622, 0x0623, 0x0625, 0x0671: out.append("\u{0627}")
            case 0x0649, 0x0626: out.append("\u{064A}")
            case 0x0624: out.append("\u{0648}")
            case 0x0629: out.append("\u{0647}")
            default: out.append(scalar)
            }
        }
        return String(out)
    }

    /// Lowercases with Turkish rules and strips diacritics, so "IŞIK", "ışık" and "isik" match.
    static func normalize(_ text: String) -> String {
        plainArabic(text).trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(with: Locale(identifier: "tr_TR"))
            .folding(options: [.diacriticInsensitive], locale: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: "ı", with: "i")
    }
}

/// Progress of one deck card on the Desteler view.
public struct DeckProgress: Sendable, Equatable, Identifiable {
    public var deck: DeckID
    public var total: Int
    public var learned: Int
    public var enabled: Bool

    public var id: String { deck.rawValue }
    public var fraction: Double { total == 0 ? 0 : Double(learned) / Double(total) }
    public var isFinished: Bool { total > 0 && learned == total }

    public func with(enabled: Bool) -> DeckProgress {
        var copy = self
        copy.enabled = enabled
        return copy
    }
}

public enum DeckQueries {
    public static func progress(db: Database) throws -> [DeckProgress] {
        let prefs = try Preferences.load(db)
        // The other languages have their own rows in Kelimeler, not deck cards.
        return try DeckID.allCases.map { deck in
            guard let filter = CardQueries.deckFilter([deck]) else {
                return DeckProgress(deck: deck, total: 0, learned: 0, enabled: false)
            }
            let row = try Row.fetchOne(db, SQLRequest<Row>("""
                SELECT COUNT(*) AS total, SUM(CASE WHEN s.state = 'learned' THEN 1 ELSE 0 END) AS learned
                FROM card c LEFT JOIN card_state s ON s.card_id = c.id
                WHERE \(filter)
                """))
            return DeckProgress(
                deck: deck,
                total: row?["total"] ?? 0,
                learned: row?["learned"] ?? 0,
                enabled: prefs.enabledDecks.contains(deck)
            )
        }
    }

    /// Whether the course is on the widget: any level deck is on (earlier levels stay on after
    /// moving up, so their struggling words keep coming back).
    public static func courseEnabled(db: Database) throws -> Bool {
        try Preferences.load(db).enabledDecks.contains { $0.level != nil }
    }

    /// Turns the whole course on or off for the widget and Quick Review. Off takes every level
    /// deck out, so only exam lists and the learner's lists remain; on brings back the levels up
    /// to the current one that have units.
    public static func setCourse(_ enabled: Bool, db: Database) throws {
        var prefs = try Preferences.load(db)
        prefs.enabledDecks.removeAll { $0.level != nil }
        if enabled {
            let levels = try Curriculum.levels(db: db).filter { $0 <= prefs.level }
            let decks = DeckID.allCases.filter { deck in deck.level.map(levels.contains) ?? false }
            prefs.enabledDecks.append(contentsOf: decks.isEmpty ? DeckID.allCases.filter { $0.level == prefs.level } : decks)
        }
        try prefs.save(db)
    }

    /// Turns "widget'ta göster" on or off for a deck.
    public static func setEnabled(_ enabled: Bool, deck: DeckID, db: Database) throws {
        var prefs = try Preferences.load(db)
        if enabled {
            if !prefs.enabledDecks.contains(deck) { prefs.enabledDecks.append(deck) }
        } else {
            prefs.enabledDecks.removeAll { $0 == deck }
        }
        try prefs.save(db)
    }
}
