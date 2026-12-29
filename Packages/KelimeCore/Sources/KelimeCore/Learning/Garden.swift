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

/// One word in the garden.
public struct Plant: Sendable, Equatable, Identifiable {
    public var id: String { cardID }
    public let cardID: String
    public let word: String
    public let stage: PlantStage
    /// A learned word whose review day has come: drawn drooping, with a water drop.
    public let thirsty: Bool
    public let lastAnsweredOn: LocalDate?

    public init(cardID: String, word: String, stage: PlantStage, thirsty: Bool, lastAnsweredOn: LocalDate?) {
        self.cardID = cardID
        self.word = word
        self.stage = stage
        self.thirsty = thirsty
        self.lastAnsweredOn = lastAnsweredOn
    }
}

/// The garden's rules as pure functions: every card the learner has studied (`struggling` or
/// `learned`) is a plant; never-studied cards are not in the garden.
public enum Garden {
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
        let learning = try LearningLanguage.current(db: db)
        let rows = try Row.fetchAll(db, sql: """
            SELECT c.id, TRIM(COALESCE(c.article, '') || ' ' || c.word) AS word, s.state, s.correct_streak, s.last_answered_on
            FROM card_state s JOIN card c ON c.id = s.card_id
            WHERE s.state IN ('struggling', 'learned') AND c.lang IN (\(learning.codes.map { "'\($0)'" }.joined(separator: ",")))
            """)
        // The garden shows the learned language. A locked word keeps its plant; it just is not
        // asked for water.
        let locked = try LanguageDeck.lockedIDs(db: db)
        var plants: [Plant] = []
        plants.reserveCapacity(rows.count)
        for row in rows {
            let id: String = row["id"]
            let last = (row["last_answered_on"] as String?).flatMap(LocalDate.init(string:))
            let state = CardState(cardID: id, state: LearningState(rawValue: row["state"]) ?? .new,
                                  correctStreak: row["correct_streak"], lastAnsweredOn: last)
            guard let stage = stage(of: state) else { continue }
            plants.append(Plant(cardID: id, word: row["word"], stage: stage, thirsty: !locked.contains(id) && isThirsty(state, on: today), lastAnsweredOn: last))
        }
        return sorted(plants)
    }

    /// Plants per stage, for the counts on the garden screen.
    public static func stageCounts(_ plants: [Plant]) -> [PlantStage: Int] {
        Dictionary(grouping: plants, by: \.stage).mapValues(\.count)
    }

    /// The five plants of the main screen's card, from `plants` in garden order: one thirsty plant
    /// first (if any), then one plant of each other stage from the biggest down (the thirsty plant's stage is not taken twice), then, if fewer than five,
    /// the next plants in order (docs/V1_4_PLAN.md §5).
    public static func preview(_ plants: [Plant]) -> [Plant] {
        var picks: [Plant] = []
        func has(_ p: Plant) -> Bool { picks.contains { $0.cardID == p.cardID } }
        let thirstyStage = plants.first(where: \.thirsty)?.stage
        if let thirsty = plants.first(where: \.thirsty) { picks.append(thirsty) }
        for stage in PlantStage.allCases.reversed() where picks.count < previewCount && stage != thirstyStage {
            if let next = plants.first(where: { $0.stage == stage && !has($0) }) { picks.append(next) }
        }
        for plant in plants where picks.count < previewCount && !has(plant) { picks.append(plant) }
        return picks
    }

    /// How many plants are thirsty on each of the next `days` days (index 0 = today), counting
    /// every learned word whose review day is on or before that day: a thirsty plant stays
    /// thirsty until it is watered. Used for the daily reminder's text.
    public static func thirstyCounts(db: Database, from today: LocalDate, days: Int) throws -> [Int] {
        let rows = try Row.fetchAll(db, sql: """
            SELECT card_id, correct_streak, last_answered_on FROM card_state
            WHERE state = 'learned' AND last_answered_on IS NOT NULL
            """)
        let hidden = try HiddenWords.ids(db: db)
        let due: [LocalDate] = rows.compactMap { row in
            guard !hidden.contains(row["card_id"]), let last = (row["last_answered_on"] as String?).flatMap(LocalDate.init(string:)) else { return nil }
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

    public static func waterButton(_ thirsty: Int) -> String { "Sula (\(thirsty))" }
    public static let allWatered = "Bugün hepsi sulandı."
    public static let emptyLine = "İlk tohumun için bir kelime çalış."
    public static let emptyButton = "Hızlı Tekrar"
    public static let shareButton = "Bahçeni paylaş"
}
