import Foundation
import GRDB

/// What the learner studies for (docs/V1_4_3_PLAN.md §4). It is stored in the existing exam
/// settings (`exam`, `exam_date`); "daily" is no exam at all.
public enum GoalChoice: Equatable, Sendable {
    case daily
    case exam(DeckID, date: LocalDate?)

    /// `goal.selected` `goal`.
    public var signalGoal: String {
        switch self {
        case .daily: "daily"
        case .exam(let deck, _): deck == .yds ? "yds" : deck == .yokdil ? "yokdil" : "ielts"
        }
    }

    /// Toast after the Bugün goal card saves: "Hazır! Bugün ekranın YDS için ayarlandı."
    public var readyToast: String {
        let name: String
        switch self {
        case .daily: name = "günlük İngilizce"
        case .exam(let deck, _): name = deck == .yds ? "YDS" : deck == .yokdil ? "YÖKDİL" : "IELTS"
        }
        return "Hazır! Bugün ekranın \(name) için ayarlandı."
    }

    /// `goal.selected` `date`.
    public var signalDate: String {
        if case .exam(_, let date) = self, date != nil { return "set" }
        return "none"
    }
}

public struct ExamGoalCard: Equatable, Sendable {
    public var exam: DeckID
    /// Days to the exam; nil when the date is not known.
    public var daysLeft: Int?
    /// Words in the exam list and how many are learned.
    public var total: Int
    public var learned: Int
    /// The daily plan (needs a date).
    public var plan: ExamPlanStatus?

    public var title: String {
        daysLeft.map { $0 == 0 ? "\(exam.rawValue) bugün" : "\(ExamCountdownLine.toExam(exam)) \($0) gün" } ?? "\(exam.rawValue) listesi"
    }

    public var listLine: String { "Listede \(total) kelime · öğrendiğin \(learned)" }
}

public enum ExamGoal {
    /// The YDS date offered first (28 March 2027).
    public static let ydsDate = LocalDate(year: 2027, month: 3, day: 28)

    private static let monthNames = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    /// The line that replaces the YDS date question: "YDS 2027/1 · 28 Mart 2027 · 97 gün kaldı"
    /// (the first session carries its name; another date reads "YDS · 12 Nisan 2027 · ...").
    public static func ydsInfoLine(date: LocalDate, today: LocalDate) -> String {
        let name = date == ydsDate ? "YDS 2027/1" : "YDS"
        let left = date.days(since: today)
        let tail = left > 0 ? "\(left) gün kaldı" : left == 0 ? "sınav bugün" : "sınav günü geçti"
        return "\(name) · \(date.day) \(monthNames[date.month - 1]) \(date.year) · \(tail)"
    }

    public static let ydsOtherDateButton = "Farklı bir tarihe gireceğim"

    /// The default date of a goal card: YDS has one, the others ask.
    public static func defaultDate(for exam: DeckID) -> LocalDate? { exam == .yds ? ydsDate : nil }

    /// The chosen exam and its date, or nil for "Günlük İngilizce". A date without an exam is
    /// the old YDS countdown. Once the exam day is over the goal reads as daily; the settings are
    /// not deleted.
    public static func current(db: Database, clock: AppClock = .system) throws -> (exam: DeckID, date: LocalDate?)? {
        guard try LearningLanguage.current(db: db).hasEnglish else { return nil }
        let date = try Settings.date(.examDate, in: db)
        if let date, date < clock.today { return nil }
        let exam = try Settings.string(.exam, in: db).flatMap(DeckID.init(rawValue:)).flatMap { ExamCountdown.exams.contains($0) ? $0 : nil }
        if let exam { return (exam, date) }
        return date.map { (.yds, $0) }
    }

    public static func choice(db: Database, clock: AppClock = .system) throws -> GoalChoice {
        try current(db: db, clock: clock).map { .exam($0.exam, date: $0.date) } ?? .daily
    }

    /// Writes the goal into the exam settings. Daily clears them (and the lock-screen countdown).
    public static func apply(_ choice: GoalChoice, db: Database) throws {
        switch choice {
        case .daily:
            try ExamCountdown.clear(db: db)
        case .exam(let deck, let date):
            try Settings.set(.exam, deck.rawValue, in: db)
            try Settings.set(.examDate, date, in: db)
        }
    }

    /// Bugün's exam card: shown to everyone when the goal is an exam.
    public static func card(db: Database, clock: AppClock) throws -> ExamGoalCard? {
        guard let goal = try current(db: db, clock: clock), let filter = CardQueries.deckFilter([goal.exam]) else { return nil }
        let total = try Int.fetchOne(db, SQLRequest<Int>("SELECT COUNT(*) FROM card c WHERE \(filter)")) ?? 0
        let learned = try Int.fetchOne(db, SQLRequest<Int>("""
            SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id
            WHERE \(filter) AND s.state = 'learned'
            """)) ?? 0
        let plan = try ExamPlan.status(db: db, clock: clock)
        return ExamGoalCard(exam: goal.exam, daysLeft: goal.date.flatMap { StatsQueries.daysUntilExam($0, clock: clock) },
                            total: total, learned: learned, plan: plan)
    }
}

/// The one-time goal card on Bugün for learners who finished onboarding before 1.4.3.
public enum GoalCardRule {
    public static func shouldShow(onboardingDone: Bool, seen: Bool, examSet: Bool, sharePromptToday: Bool) -> Bool {
        onboardingDone && !seen && !examSet && !sharePromptToday
    }
}

/// "Kilit Kelime'yi nereden duydun?" (§5).
public enum HeardFrom: String, CaseIterable, Sendable {
    case instagram, tiktok, store, friend, teacher, youtube, other, skipped, invite

    /// The options in order, with the iOS label of `store`.
    public static let options: [(value: HeardFrom, label: String)] = [
        (.instagram, "Instagram"), (.tiktok, "TikTok"), (.store, "App Store'da arama"),
        (.friend, "Arkadaşım önerdi"), (.teacher, "Öğretmen ya da kurs"), (.youtube, "YouTube"), (.other, "Diğer"),
    ]

    /// Signals that carry `heardFrom`.
    public static let signals: Set<String> = ["onboarding.source", "Usage.purchase", "goal.selected", "share.completed", "invite.claim"]

    /// `parameters` plus `heardFrom` for the listed signals, once an answer is stored.
    public static func parameters(for name: String, _ parameters: [String: String], value: String?) -> [String: String] {
        guard signals.contains(name), let value, parameters["heardFrom"] == nil else { return parameters }
        var result = parameters
        result["heardFrom"] = value
        return result
    }

    public static let key = "heard_from"

    public static func load(_ defaults: UserDefaults = .standard) -> String? { defaults.string(forKey: key) }

    public static func save(_ value: HeardFrom, _ defaults: UserDefaults = .standard) { defaults.set(value.rawValue, forKey: key) }
}
