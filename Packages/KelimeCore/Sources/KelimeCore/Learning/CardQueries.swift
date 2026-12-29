import Foundation
import GRDB

/// Narrow queries over cards. They fetch only the columns callers need, so they stay cheap
/// inside the widget extension's memory limit.
public enum CardQueries {
    /// SQL condition on `card c`: the card is in one of `codes` (see `LearningLanguage`).
    static func inLanguages(_ codes: [String]) -> SQL { "c.lang IN \(codes)" }

    /// The content that only exists in English: level and exam decks, course, placement test.
    static let englishOnly: SQL = inLanguages([Language.english.code])

    /// Cards in any of `decks`, with their learning state. A card without a `card_state` row is new.
    /// Course cards count only once their unit is started.
    /// `day` marks learned words due for review on that day. `content` keeps only words or
    /// only phrases.
    public static func candidates(
        in decks: [DeckID], on day: LocalDate? = nil, content: WidgetContent = .all,
        language: String? = nil, db: Database
    ) throws -> [SchedulerCandidate] {
        guard var filter = try sourceFilter(decks, language: language, db: db) else { return [] }
        if let condition = content.condition { filter = "\(filter) AND \(condition)" }
        let request: SQLRequest<Row> = """
            SELECT c.id, COALESCE(s.state, 'new') AS state, s.last_shown_at,
                   COALESCE(s.correct_streak, 0) AS streak, s.last_answered_on, COALESCE(s.score, 1) AS score
            FROM card c
            LEFT JOIN card_state s ON s.card_id = c.id
            WHERE \(filter)
            """
        return try request.fetchAll(db).map { row in
            let state = LearningState(rawValue: row["state"]) ?? .new
            var due = false
            if let day, state == .learned, let last = LocalDate(string: row["last_answered_on"] ?? "") {
                due = SpacedReview.isDue(CardState(cardID: row["id"], state: state, correctStreak: row["streak"], lastAnsweredOn: last), on: day)
            }
            return SchedulerCandidate(
                cardID: row["id"],
                state: state,
                lastShownAt: row["last_shown_at"],
                due: due,
                score: row["score"]
            )
        }
    }

    /// SQL condition for what the widget and Quick Review draw from: `decks` (course cards of
    /// started units only) and the learner's lists that are on. When every deck is off but a
    /// list is on, only the lists count (the basic-deck fallback would bring in other words).
    /// Lists are English, so they stay out while English is off. `language` narrows the source
    /// to one language (games and puzzles).
    public static func sourceFilter(_ decks: [DeckID], language: String? = nil, db: Database) throws -> SQL? {
        let prefs = try Preferences.load(db)
        let english = Language.english.code
        var lists = prefs.learningLanguage.hasEnglish && (language ?? english) == english
        if lists { lists = try UserLists.hasEnabledLists(db: db) }
        var decks = prefs.enabledDecks.isEmpty && lists ? decks.filter { $0.language != nil } : decks
        if language == english {
            decks.removeAll { $0.language != nil }
            if decks.isEmpty && !lists { decks = DeckID.english(prefs.enabledDecks) }
        } else if let language {
            decks = Languages.named(language).map { [.language($0)] } ?? []
        }
        let deckClause = deckFilter(decks, started: try Curriculum.startedFilter(db: db),
                                    openAll: decks.contains { $0.language != nil } ? try ProEntitlement.isPro(db: db) : false)
        switch (deckClause, lists) {
        case (let clause?, true): return "(\(clause) OR \(UserLists.enabledListsCondition))"
        case (let clause?, false): return clause
        case (nil, true): return UserLists.enabledListsCondition
        case (nil, false): return nil
        }
    }

    /// SQL condition matching cards that belong to any of `decks`. Nil when `decks` is empty.
    /// `started` limits level decks to started course units; exam decks take their words from
    /// every level, started or not.
    /// `openAll` opens every word of the other languages (Pro); otherwise only the free ones match.
    static func deckFilter(_ decks: [DeckID], started: SQL = "1", openAll: Bool = false) -> SQL? {
        let levels = decks.compactMap(\.level)
        let tags = decks.compactMap(\.tag)
        var clauses: [SQL] = []
        if !levels.isEmpty {
            clauses.append("(\(englishOnly) AND c.level IN \(levels) AND EXISTS (SELECT 1 FROM card_deck d WHERE d.card_id = c.id AND d.deck = \(DeckTag.general)) AND \(started))")
        }
        if !tags.isEmpty {
            clauses.append("(\(englishOnly) AND EXISTS (SELECT 1 FROM card_deck d WHERE d.card_id = c.id AND d.deck IN \(tags)))")
        }
        for language in decks.compactMap(\.language) {
            clauses.append(openAll ? "c.lang = \(language.code)" : "(c.lang = \(language.code) AND \(LanguageDeck.freeCondition(language)))")
        }
        return clauses.isEmpty ? nil : "(\(clauses.joined(separator: " OR ")))"
    }

    /// Up to `count` distinct words to use as wrong options for `card`, always in its language
    /// and as they are shown (`displayWord`). Outside English a noun only gets nouns, all with
    /// their article, and no other word gets a noun, so the article gives nothing away.
    /// Locked words are never offered.
    ///
    /// Prefers the same level and part of speech, then the same part of speech, then anything.
    /// Words that share a Turkish meaning with `card` are never offered: both would be right.
    /// Phrases are only compared with phrases, words only with words.
    public static func distractors(
        for card: Card,
        count: Int,
        db: Database,
        using rng: inout some RandomNumberGenerator
    ) throws -> [String] {
        // Same sentence type as the answer first (see OptionStyle); with fewer than `count`
        // such words, any type, and `quizOptions` strips the endings.
        for minimum in [2, 1] {
            let picked = try distractors(for: card, count: count, minimumLikeness: minimum, db: db, using: &rng)
            if picked.count >= count { return picked }
        }
        return try distractors(for: card, count: count, minimumLikeness: 0, db: db, using: &rng)
    }

    private static func distractors(
        for card: Card,
        count: Int,
        minimumLikeness: Int,
        db: Database,
        using rng: inout some RandomNumberGenerator
    ) throws -> [String] {
        var chosen: [String] = []
        var seen: Set<String> = [card.displayWord]
        let locked = card.isEnglish ? [] : try LanguageDeck.lockedIDs(db: db)
        let meanings = Card.normalizedMeanings(card.tr)
        let phrase = PartOfSpeech.phrase.rawValue
        let noun = PartOfSpeech.noun.rawValue
        let rest: SQL = if card.isPhrase {
            "pos = \(phrase)"
        } else if !card.isEnglish {
            card.pos == .noun ? "pos = \(noun)" : "pos <> \(phrase) AND pos <> \(noun)"
        } else {
            "pos <> \(phrase)"
        }
        let tiers: [SQL] = [
            "level = \(card.level) AND pos = \(card.pos.rawValue)",
            "pos = \(card.pos.rawValue)",
            rest,
        ]
        for tier in tiers where chosen.count < count {
            let cards = try Card.fetchAll(db, SQLRequest<Card>("SELECT * FROM card WHERE \(tier) AND lang = \(card.lang) AND id <> \(card.id) ORDER BY id"))
            for other in cards.shuffled(using: &rng) where chosen.count < count && !seen.contains(other.displayWord) {
                if locked.contains(other.id) { continue }
                if OptionStyle.likeness(of: other.displayWord, to: card.displayWord) < minimumLikeness { continue }
                guard Card.normalizedMeanings(other.tr).isDisjoint(with: meanings) else { continue }
                chosen.append(other.displayWord)
                seen.insert(other.displayWord)
            }
        }
        return chosen
    }

    /// The answer plus distractors, shuffled. The values are real words; screens show them
    /// through `OptionStyle.display`. Used by the medium quiz widget and Quick Review.
    public static func quizOptions(
        for card: Card,
        optionCount: Int,
        db: Database,
        using rng: inout some RandomNumberGenerator
    ) throws -> [String] {
        let wrong = try distractors(for: card, count: optionCount - 1, db: db, using: &rng)
        return ([card.displayWord] + wrong).shuffled(using: &rng)
    }
}
