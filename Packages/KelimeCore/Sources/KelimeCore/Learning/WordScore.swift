import Foundation

/// The word score (docs/V1_4_3_PLAN.md section 10): 0–10, kept next to the learning state and
/// never shown to the learner. It only decides which words a round picks.
public enum WordScore {
    public static let range = 0...10
    public static let newWord = 1
    /// A word at or above this score counts as "higher" for the 7/3 split.
    public static let highFrom = 4
    /// Most score one word gains in one day.
    public static let dailyGain = 2

    /// First score of a word that already has a state (the migration and fresh states).
    public static func initial(state: LearningState, streak: Int) -> Int {
        switch state {
        case .new: newWord
        case .struggling: min(10, max(0, streak))
        case .learned: min(10, 5 + max(0, streak))
        }
    }

    /// The card after `event` on `day`, with the score updated. State and streak are decided
    /// by `LearningRules`; this only changes `score`, `gainDay` and `gainCount`.
    static func apply(_ event: LearningEvent, to card: inout CardState, on day: LocalDate) {
        switch event {
        case .answered(correct: true):
            let gainedToday = card.gainDay == day ? card.gainCount : 0
            let gain = min(1, dailyGain - gainedToday)
            if gain > 0 {
                card.score = min(range.upperBound, card.score + gain)
                card.gainDay = day
                card.gainCount = gainedToday + gain
            }
        case .answered(correct: false), .hintUsed:
            card.score = card.score <= 3 ? 0 : max(1, card.score - 3)
        case .markedKnown:
            card.score = max(card.score, 7)
        case .markedStruggling:
            card.score = 0
        }
    }
}

/// One word as the round selection sees it.
public struct ScoredWord: Sendable, Equatable {
    public var id: String
    public var score: Int
    /// The last day the word was answered or shown, as "yyyy-MM-dd"; "" when never.
    public var lastSeen: String

    public init(id: String, score: Int, lastSeen: String = "") {
        self.id = id
        self.score = score
        self.lastSeen = lastSeen
    }
}

/// The 7/3 selection: of every 10 words, 7 are the lowest scores and 3 come from the higher
/// ones (score 4 and up, longest unseen first). Ties go to the longest unseen word, then random.
public enum RoundSelection {
    public static let highShare = 0.3

    /// How many of a round of `count` come from the higher scores (30%, rounded).
    public static func highCount(of count: Int) -> Int {
        Int((Double(count) * highShare).rounded())
    }

    /// Every word in the order a round (or a game) draws them: blocks of 10, each 7 from the
    /// lows and 3 from the highs. When one side runs out the other fills the block. For other
    /// round sizes the same share applies to that block size.
    public static func order(_ words: [ScoredWord], block: Int = 10, using rng: inout some RandomNumberGenerator) -> [String] {
        guard !words.isEmpty else { return [] }
        let shuffled = words.shuffled(using: &rng)
        // `sorted` is not stable, so ties keep the shuffled order through the index.
        let indexed = Array(shuffled.enumerated())
        let lows = indexed.sorted { ($0.element.score, $0.element.lastSeen, $0.offset) < ($1.element.score, $1.element.lastSeen, $1.offset) }.map(\.element)
        let highs = indexed.filter { $0.element.score >= WordScore.highFrom }
            .sorted { ($0.element.lastSeen, $0.offset) < ($1.element.lastSeen, $1.offset) }.map(\.element)

        let highPerBlock = highCount(of: block)
        var taken = Set<String>()
        var result: [String] = []
        var lowIndex = 0, highIndex = 0
        func nextLow() -> String? {
            while lowIndex < lows.count {
                defer { lowIndex += 1 }
                if taken.insert(lows[lowIndex].id).inserted { return lows[lowIndex].id }
            }
            return nil
        }
        func nextHigh() -> String? {
            while highIndex < highs.count {
                defer { highIndex += 1 }
                if taken.insert(highs[highIndex].id).inserted { return highs[highIndex].id }
            }
            return nil
        }
        while result.count < words.count {
            var added = 0
            for _ in 0..<(block - highPerBlock) { if let id = nextLow() { result.append(id); added += 1 } }
            for _ in 0..<highPerBlock { if let id = nextHigh() { result.append(id); added += 1 } }
            // One side ran out: the other fills the block.
            while added < block, let id = nextLow() ?? nextHigh() { result.append(id); added += 1 }
            if added == 0 { break }
        }
        return result
    }

    /// One round of `count` words.
    public static func pick(_ words: [ScoredWord], count: Int, using rng: inout some RandomNumberGenerator) -> [String] {
        Array(order(words, block: count, using: &rng).prefix(count))
    }
}
