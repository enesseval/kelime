import Foundation
import GRDB

/// One Quick Review question.
public struct ReviewQuestion: Sendable, Equatable, Identifiable {
    public enum Kind: Sendable, Equatable {
        /// Turkish meaning → pick the English word from 4 options.
        case meaning(options: [String])
        /// Turkish meaning + sentence with a blank → type the word; the first letter is given.
        case write
    }

    public var card: Card
    public var kind: Kind
    public var id: String { card.id }

    public var kicker: String {
        switch kind {
        case .meaning: "BU KELİMENİN \((card.language ?? .english).possessive.uppercased(with: Locale(identifier: "tr_TR")))"
        case .write: "KELİMEYİ YAZ"
        }
    }

    /// The example sentence with the word replaced by a blank: "She was ________ to leave."
    public var blankedSentence: String {
        let sentence = card.exampleEN
        guard let range = sentence.range(of: card.word, options: [.caseInsensitive]) else { return sentence }
        return sentence.replacingCharacters(in: range, with: String(repeating: "_", count: 8))
    }

    /// Whether `answer` is correct. Letters compare with ASCII uppercasing, never the device
    /// locale (Turkish would turn "i" into "İ").
    public func isCorrect(_ answer: String) -> Bool {
        Self.asciiUpper(answer.trimmingCharacters(in: .whitespaces)) == Self.asciiUpper(card.displayWord)
    }

    /// What went wrong in a typed answer, in Turkish, when it was close: one letter off, two
    /// letters swapped, a few letters off. Nil when it was right, empty or not close.
    public func mistakeHint(_ answer: String) -> String? {
        // Other languages are only asked with choices: letter-by-letter advice would compare two different words.
        guard card.isEnglish else { return nil }
        let typed = Array(Self.asciiUpper(answer.trimmingCharacters(in: .whitespaces)))
        let word = Array(Self.asciiUpper(card.word))
        guard !typed.isEmpty, typed != word, typed.count == word.count else { return nil }
        let wrong = Self.wrongPositions(answer, card.word)
        if wrong.count == 2, wrong[1] == wrong[0] + 1, typed[wrong[0]] == word[wrong[1]], typed[wrong[1]] == word[wrong[0]] {
            return "Çok yakındın: \(wrong[0] + 1). ve \(wrong[1] + 1). harfin yeri karışmış."
        }
        if wrong.count == 1, let index = wrong.first {
            let got = String(typed[index]).lowercased(), want = String(word[index]).lowercased()
            return "Çok yakındın: yalnızca \(index + 1). harf yanlış, \"\(got)\" değil \"\(want)\"."
        }
        if wrong.count * 2 <= word.count {
            return "Yakındın: \(wrong.count) harf yanlış."
        }
        return nil
    }

    /// Indexes where `answer` and `word` differ, compared letter by letter (ASCII uppercased).
    public static func wrongPositions(_ answer: String, _ word: String) -> [Int] {
        let typed = Array(asciiUpper(answer.trimmingCharacters(in: .whitespaces)))
        let target = Array(asciiUpper(word))
        return target.indices.filter { $0 >= typed.count || typed[$0] != target[$0] }
    }

    public static func asciiUpper(_ text: String) -> String {
        text.uppercased(with: Locale(identifier: "en_US_POSIX"))
    }
}

/// Builds and scores Quick Review sessions.
public enum QuickReview {
    public static let questionCount = 10
    public static let optionCount = 4
    /// Longest word asked as a write question; longer words would not fit the letter boxes.
    public static let maxWriteLength = 9

    /// Every word of the source with its score and when it was last seen.
    static func scoredWords(db: Database, deck: DeckID? = nil, language: String? = nil) throws -> [ScoredWord] {
        let prefs = try Preferences.load(db)
        let source: SQL?
        if let deck {
            source = CardQueries.deckFilter([deck])
        } else {
            source = try CardQueries.sourceFilter(prefs.entitledDecks, language: language, db: db)
        }
        guard let filter = source else { return [] }
        return try Row.fetchAll(db, SQLRequest<Row>("""
            SELECT c.id, COALESCE(s.score, 1) AS score,
                   MAX(COALESCE(s.last_answered_on, ''), COALESCE(substr(s.last_shown_at, 1, 10), '')) AS seen
            FROM card c LEFT JOIN card_state s ON s.card_id = c.id
            WHERE \(filter) AND \(CardQueries.inLanguages(language.map { [$0] } ?? (try LearningLanguage.current(db: db).codes)))
            """)).map { ScoredWord(id: $0["id"], score: $0["score"], lastSeen: $0["seen"] ?? "") }
    }

    /// Card ids in study order by word score (docs/V1_4_3_PLAN.md section 10.2): 7 of every 10
    /// from the lowest scores, 3 from the higher ones. The games draw from this, in the language being played; Quick Review
    /// uses `makeQuestions`, which also keeps the last two rounds out. `today` is kept for
    /// callers; the score already carries what was due.
    public static func orderedCardIDs(
        db: Database,
        deck: DeckID? = nil,
        today: LocalDate? = nil,
        excluding: Set<String> = [],
        using rng: inout some RandomNumberGenerator
    ) throws -> [String] {
        let words = try scoredWords(db: db, deck: deck, language: try LearningLanguage.playCode(db: db)).filter { !excluding.contains($0.id) }
        return RoundSelection.order(words, using: &rng)
    }

    /// The last two rounds: their card ids. Both stay out of the next round.
    public struct RoundMemory: Sendable, Equatable {
        public var ids: [String]
        public var previous: [String]
        public init(ids: [String] = [], previous: [String] = []) {
            self.ids = ids
            self.previous = previous
        }
    }

    public static func lastRound(db: Database) throws -> RoundMemory {
        func split(_ raw: String?) -> [String] { (raw ?? "").split(separator: ",").map(String.init) }
        return RoundMemory(ids: split(try Settings.string(.lastReviewRound, in: db)),
                           previous: split(try Settings.string(.previousReviewRound, in: db)))
    }

    /// Stores the round just built so the next two rounds avoid it. Survives relaunch. The same
    /// round stored again (at its end) changes nothing. `wrong` is kept for callers; since 1.4.3
    /// no word of the last two rounds comes back.
    public static func rememberRound(db: Database, ids: [String], wrong: Set<String> = []) throws {
        let memory = try lastRound(db: db)
        guard memory.ids != ids else { return }
        try Settings.set(.previousReviewRound, memory.ids.joined(separator: ","), in: db)
        try Settings.set(.lastReviewRound, ids.joined(separator: ","), in: db)
    }

    /// Chooses and orders one round: 7 of 10 from the lowest scores, 3 from the higher ones,
    /// none from the last two rounds (a pool too small for a full round takes them back, the
    /// older round first). The round is shuffled so low and high words mix.
    static func pickRound(from words: [ScoredWord], memory: RoundMemory, using rng: inout some RandomNumberGenerator) -> [String] {
        let last = Set(memory.ids), earlier = Set(memory.previous).subtracting(last)
        var pool = words.filter { !last.contains($0.id) && !earlier.contains($0.id) }
        if pool.count < questionCount { pool += words.filter { earlier.contains($0.id) } }
        if pool.count < questionCount { pool += words.filter { last.contains($0.id) } }
        return RoundSelection.pick(pool, count: questionCount, using: &rng).shuffled(using: &rng)
    }

    /// Picks up to 10 cards by score (see `pickRound`).
    /// `deck` limits the round to one deck (the exam plan's review); nil uses the widget's sources.
    public static func makeQuestions(
        db: Database,
        deck: DeckID? = nil,
        today: LocalDate? = nil,
        using rng: inout some RandomNumberGenerator
    ) throws -> [ReviewQuestion] {
        let words = try scoredWords(db: db, deck: deck)
        let ids = pickRound(from: words, memory: try lastRound(db: db), using: &rng)
        return try questions(for: ids, db: db, using: &rng)
    }

    /// A round of exactly these cards (the garden's "Sula": thirsty plants, in the given order,
    /// at most `questionCount`).
    public static func makeQuestions(
        cardIDs: [String], db: Database, using rng: inout some RandomNumberGenerator
    ) throws -> [ReviewQuestion] {
        try questions(for: Array(cardIDs.prefix(questionCount)), db: db, using: &rng)
    }

    /// "Çalış" on a language's topic: its open words, struggling and new ones first.
    public static func makeQuestions(
        topic: String, language: Language, db: Database, using rng: inout some RandomNumberGenerator
    ) throws -> [ReviewQuestion] {
        let locked = try LanguageDeck.lockedIDs(db: db)
        let rows = try Row.fetchAll(db, sql: """
            SELECT c.id, COALESCE(s.state, 'new') AS user_state FROM card c LEFT JOIN card_state s ON s.card_id = c.id
            WHERE c.lang = ? AND c.topic = ? ORDER BY c.position
            """, arguments: [language.code, topic])
        let ids = rows.map { (id: $0["id"] as String, state: $0["user_state"] as String) }
            .filter { !locked.contains($0.id) }.shuffled(using: &rng)
        func rank(_ state: String) -> Int {
            switch LearningState(rawValue: state) { case .struggling: 0; case .learned: 2; default: 1 }
        }
        let ordered = ids.enumerated().sorted { (rank($0.element.state), $0.offset) < (rank($1.element.state), $1.offset) }
        return try makeQuestions(cardIDs: ordered.map(\.element.id), db: db, using: &rng)
    }

    private static func questions(for ids: [String], db: Database, using rng: inout some RandomNumberGenerator) throws -> [ReviewQuestion] {
        let cards = Dictionary(uniqueKeysWithValues: try Card.fetchAll(db, keys: ids).map { ($0.id, $0) })

        var questions: [ReviewQuestion] = []
        for (index, id) in ids.enumerated() {
            guard let card = cards[id] else { continue }
            // Other languages are always asked with options: the typed question is for English spelling.
            if index % 3 == 1 && card.isEnglish && card.isSingleWord && card.word.count <= maxWriteLength {
                questions.append(ReviewQuestion(card: card, kind: .write))
            } else {
                let options = try CardQueries.quizOptions(for: card, optionCount: optionCount, db: db, using: &rng)
                questions.append(ReviewQuestion(card: card, kind: .meaning(options: options)))
            }
        }
        return questions
    }
}

/// The running state of one session. Pure: the app records answers through `LearningStore`
/// and feeds the resulting states back in.
public extension ReviewSession {
    /// The line under the score on the share image: "hepsi doğru" only when every answer was right.
    static func shareDetail(score: Int, total: Int) -> String {
        score == total ? "hepsi doğru" : "\(score)/\(total) doğru"
    }
}

public struct ReviewSession: Sendable {
    public struct Result: Sendable, Equatable {
        public var card: Card
        public var correct: Bool
        public var before: LearningState
        public var after: LearningState
    }

    public let id: String
    public let questions: [ReviewQuestion]
    public private(set) var index = 0
    public private(set) var results: [Result] = []

    public init(id: String = UUID().uuidString, questions: [ReviewQuestion]) {
        self.id = id
        self.questions = questions
    }

    public var current: ReviewQuestion? { questions.indices.contains(index) ? questions[index] : nil }
    public var isFinished: Bool { index >= questions.count }
    /// Answered the current question but not yet moved on.
    public var awaitingContinue: Bool { results.count > index }
    public var progress: Double { questions.isEmpty ? 1 : Double(results.count) / Double(questions.count) }

    public mutating func record(correct: Bool, before: LearningState, after: LearningState) {
        guard let question = current, !awaitingContinue else { return }
        results.append(Result(card: question.card, correct: correct, before: before, after: after))
    }

    public mutating func advance() {
        guard awaitingContinue else { return }
        index += 1
    }

    public var score: Int { results.filter(\.correct).count }

    /// Words that moved to Öğrenildi during this session.
    public var newlyLearned: [Card] {
        results.filter { $0.after == .learned && $0.before != .learned }.map(\.card)
    }

    /// Words that moved to (or stayed in) Zorlanılan because of a wrong answer.
    public var newlyStruggling: [Card] {
        results.filter { !$0.correct && $0.after == .struggling }.map(\.card)
    }
}
