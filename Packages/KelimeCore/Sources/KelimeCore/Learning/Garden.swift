import Foundation
import GRDB

/// How far a plant has grown (docs/V1_4_PLAN.md §5). Seed is a struggling word; a learned word
/// grows with its `correctStreak`.
public enum PlantStage: Int, Sendable, CaseIterable, Comparable {
    case seed, sprout, sapling, flower, tree, fruitTree

    public static func < (lhs: PlantStage, rhs: PlantStage) -> Bool { lhs.rawValue < rhs.rawValue }

    /// Turkish name: Tohum, Filiz, Fidan, Çiçek, Ağaç, Meyveli ağaç.
    public var title: String {
        switch self {
        case .seed: "Tohum"
        case .sprout: "Filiz"
        case .sapling: "Fidan"
        case .flower: "Çiçek"
        case .tree: "Ağaç"
        case .fruitTree: "Meyveli ağaç"
        }
    }
}

/// Six tints by CEFR level, and a neutral one for words without a level (the learner's own).
public enum PlantTint: String, Sendable, CaseIterable {
    case a1, a2, b1, b2, c1, c2, neutral
}

/// One word in the garden.
public struct Plant: Sendable, Equatable, Identifiable {
    public var id: String { cardID }
    public let cardID: String
    public let word: String
    public let stage: PlantStage
    /// A learned word whose review day has come: drawn drooping, with a water drop.
    public let thirsty: Bool
    public let tint: PlantTint
    /// 0, 1 or 2: one of three drawings per stage, stable for a card.
    public let variant: Int
    public let lastAnsweredOn: LocalDate?

    public init(cardID: String, word: String, stage: PlantStage, thirsty: Bool, tint: PlantTint, variant: Int, lastAnsweredOn: LocalDate?) {
        self.cardID = cardID
        self.word = word
        self.stage = stage
        self.thirsty = thirsty
        self.tint = tint
        self.variant = variant
        self.lastAnsweredOn = lastAnsweredOn
    }
}

/// The garden's rules as pure functions: every card the learner has studied (`struggling` or
/// `learned`) is a plant; never-studied cards are not in the garden.
public enum Garden {
    public static let variants = 3
    /// Small drawings on the main screen's card.
    public static let previewCount = 5

    /// The stage of a card in `state`, or nil for a card that was never studied.
    public static func stage(of state: CardState) -> PlantStage? {
        switch state.state {
        case .new: nil
        case .struggling: .seed
        case .learned:
            switch state.correctStreak {
            case ..<2: .sprout
            case 2: .sapling
            case 3: .flower
            case 4: .tree
            default: .fruitTree
            }
        }
    }

    /// Thirsty: learned and its review day has come (`SpacedReview.isDue`). A seed is never thirsty.
    public static func isThirsty(_ state: CardState, on day: LocalDate) -> Bool {
        state.state == .learned && SpacedReview.isDue(state, on: day)
    }

    /// The tint of a level; no level (a card of the learner's own) is neutral.
    public static func tint(level: CEFRLevel?) -> PlantTint {
        switch level {
        case .a1: .a1
        case .a2: .a2
        case .b1: .b1
        case .b2: .b2
        case .c1: .c1
        case .c2: .c2
        case nil: .neutral
        }
    }

    /// The tint of a card: its level, or neutral for the learner's own cards (`user-…` ids).
    public static func tint(cardID: String, level: CEFRLevel) -> PlantTint {
        cardID.hasPrefix(UserLists.customPrefix) ? .neutral : tint(level: level)
    }

    /// 0..<3 from a stable hash of the card id (FNV-1a over UTF-8). Swift's `hashValue` changes
    /// from launch to launch, so it must not be used here: the same card always looks the same.
    public static func variant(cardID: String) -> Int {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in cardID.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return Int(hash % UInt64(variants))
    }

    /// Thirsty first, then bigger stage first, then the most recent answer first; the card id
    /// breaks ties so the order never jumps around.
    public static func sorted(_ plants: [Plant]) -> [Plant] {
        plants.sorted { a, b in
            if a.thirsty != b.thirsty { return a.thirsty }
            if a.stage != b.stage { return a.stage > b.stage }
            if a.lastAnsweredOn != b.lastAnsweredOn {
                switch (a.lastAnsweredOn, b.lastAnsweredOn) {
                case let (x?, y?): return x > y
                case (_?, nil): return true
                default: return false
                }
            }
            return a.cardID < b.cardID
        }
    }

    /// The whole garden, in display order.
    public static func plants(db: Database, today: LocalDate) throws -> [Plant] {
        let rows = try Row.fetchAll(db, sql: """
            SELECT c.id, c.word, c.level, s.state, s.correct_streak, s.last_answered_on
            FROM card_state s JOIN card c ON c.id = s.card_id
            WHERE s.state IN ('struggling', 'learned')
            """)
        var plants: [Plant] = []
        plants.reserveCapacity(rows.count)
        for row in rows {
            let id: String = row["id"]
            let last = (row["last_answered_on"] as String?).flatMap(LocalDate.init(string:))
            let state = CardState(cardID: id, state: LearningState(rawValue: row["state"]) ?? .new,
                                  correctStreak: row["correct_streak"], lastAnsweredOn: last)
            guard let stage = stage(of: state) else { continue }
            let level = CEFRLevel(rawValue: row["level"] ?? "") ?? .a1
            plants.append(Plant(cardID: id, word: row["word"], stage: stage, thirsty: isThirsty(state, on: today),
                                tint: tint(cardID: id, level: level), variant: variant(cardID: id), lastAnsweredOn: last))
        }
        return sorted(plants)
    }

    /// Plants per stage, for the counts on the garden screen.
    public static func stageCounts(_ plants: [Plant]) -> [PlantStage: Int] {
        Dictionary(grouping: plants, by: \.stage).mapValues(\.count)
    }

    /// The biggest `previewCount` plants for the main screen's card (thirsty ones do not come
    /// first here: the card shows the garden at its best).
    public static func preview(_ plants: [Plant]) -> [Plant] {
        Array(plants.sorted { a, b in
            if a.stage != b.stage { return a.stage > b.stage }
            return a.cardID < b.cardID
        }.prefix(previewCount))
    }

    /// How many plants are thirsty on each of the next `days` days (index 0 = today), counting
    /// every learned word whose review day is on or before that day: a thirsty plant stays
    /// thirsty until it is watered. Used for the daily reminder's text.
    public static func thirstyCounts(db: Database, from today: LocalDate, days: Int) throws -> [Int] {
        let rows = try Row.fetchAll(db, sql: """
            SELECT correct_streak, last_answered_on FROM card_state
            WHERE state = 'learned' AND last_answered_on IS NOT NULL
            """)
        let due: [LocalDate] = rows.compactMap { row in
            guard let last = (row["last_answered_on"] as String?).flatMap(LocalDate.init(string:)) else { return nil }
            return last.adding(days: SpacedReview.interval(streak: row["correct_streak"]))
        }
        return (0..<days).map { offset in
            let day = today.adding(days: offset)
            return due.filter { $0 <= day }.count
        }
    }

    /// The card ids of thirsty plants in display order, for "Sula".
    public static func thirstyIDs(_ plants: [Plant]) -> [String] {
        plants.filter(\.thirsty).map(\.cardID)
    }

    // MARK: - Themes

    /// Garden backgrounds: Gündüz is free, the others are Pro.
    public enum Theme: String, Sendable, CaseIterable, Identifiable {
        case day, night, autumn
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .day: "Gündüz"
            case .night: "Gece"
            case .autumn: "Sonbahar"
            }
        }
        public var isPro: Bool { self != .day }
    }

    /// The theme in use: a Pro theme falls back to Gündüz when the learner is not Pro.
    public static func effectiveTheme(_ chosen: Theme, isPro: Bool) -> Theme {
        chosen.isPro && !isPro ? .day : chosen
    }

    // MARK: - Texts

    public static func summaryLine(plants: Int, thirsty: Int) -> String { "\(plants) bitki · \(thirsty) susamış" }
    public static func waterButton(_ thirsty: Int) -> String { "Sula (\(thirsty))" }
    public static let allWatered = "Bugün hepsi sulandı."
    public static let emptyLine = "İlk tohumun için bir kelime çalış."
    public static let emptyButton = "Hızlı Tekrar"
    public static let shareButton = "Bahçeni paylaş"
}
