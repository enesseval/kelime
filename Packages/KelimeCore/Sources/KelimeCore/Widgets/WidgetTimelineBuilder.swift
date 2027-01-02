import Foundation
import GRDB

/// Turns `widget_queue` into timeline snapshots for the next 24 hours.
public enum WidgetTimelineBuilder {
    /// Reviews per day shown as a full ring. One Quick Review session.
    public static let dailyTarget = 10
    /// Kendini sına repeats inside a slot: the question for 20 minutes, then the answer for 10,
    /// then the question again. A glance mostly lands on the question, and the answer is never
    /// more than 20 minutes away. (Showing the question once, for the first 30 minutes of a
    /// three-hour slot, meant the learner almost always saw only the answer.)
    public static let selfTestQuestion: TimeInterval = 20 * 60
    public static let selfTestAnswer: TimeInterval = 10 * 60
    /// Slots starting within this long get the full cycle; later ones a single question and
    /// answer, so a timeline stays near a hundred entries.
    public static let selfTestCycleHorizon: TimeInterval = 24 * 3600

    /// How long the first question of a slot stays (Apple Watch shows one question per slot).
    public static func revealDelay(for interval: RotationInterval) -> TimeInterval {
        min(interval.seconds * 2 / 3, selfTestQuestion)
    }

    /// Offsets from a slot's start at which each phase begins, for a slot `length` seconds long.
    public static func selfTestPhases(slot length: TimeInterval, cycling: Bool = true) -> [(offset: TimeInterval, phase: WidgetSnapshot.Phase)] {
        let cycle = selfTestQuestion + selfTestAnswer
        let cycles = cycling ? max(1, Int(length / cycle)) : 1
        return (0..<cycles).flatMap { k -> [(offset: TimeInterval, phase: WidgetSnapshot.Phase)] in
            [(Double(k) * cycle, .question), (Double(k) * cycle + min(selfTestQuestion, length * 2 / 3), .answer)]
        }
    }

    /// Snapshots from the current slot onward. Refills the queue first, so this writes.
    /// `mode` nil uses the app's default widget mode.
    public static func build(
        db: Database,
        clock: AppClock,
        mode: WidgetMode? = nil,
        using rng: inout some RandomNumberGenerator
    ) throws -> [WidgetSnapshot] {
        let now = clock.now
        let calendar = clock.calendar
        let prefs = try Preferences.load(db)
        let resolvedMode = mode ?? prefs.defaultWidgetMode
        let queue = try WidgetQueue.refill(db: db, clock: clock, using: &rng)
        guard !queue.isEmpty else { return [.empty(at: now)] }

        let ids = Array(Set(queue.map(\.cardID)))
        let cards = Dictionary(uniqueKeysWithValues: try Card.fetchAll(db, keys: ids).map { ($0.id, $0) })
        let states = Dictionary(uniqueKeysWithValues: try CardState.fetchAll(db, keys: ids).map { ($0.cardID, $0.state) })
        let struggling = try strugglingCards(db: db, limit: 3)
        let puzzle = try DailyPuzzleSummary.load(db: db)
        let hasPuzzle = try LearningLanguage.current(db: db).hasPuzzle
        var reviewsByDay: [LocalDate: Int] = [:]
        func reviews(on date: Date) throws -> Int {
            let day = LocalDate(date, calendar: calendar)
            if let cached = reviewsByDay[day] { return cached }
            let count = try reviewCount(on: day, db: db)
            reviewsByDay[day] = count
            return count
        }

        let slotLength = prefs.effectiveRotation.seconds
        var snapshots: [WidgetSnapshot] = []
        for entry in queue {
            guard let card = cards[entry.cardID] else { continue }
            // A word the learner typed without an example shows as a card in the sentence modes.
            let cardMode = card.exampleEN.isEmpty && (resolvedMode == .sentence || resolvedMode == .wordAndSentence) ? .card : resolvedMode
            let base = WidgetSnapshot(
                date: entry.slotStart,
                slotStart: entry.slotStart,
                card: card,
                state: states[card.id] ?? .new,
                mode: cardMode,
                phase: cardMode == .selfTest ? .question : .answer,
                quizOptions: entry.quizOptions,
                quizAnswer: entry.quizAnswer,
                reviewedToday: try reviews(on: entry.slotStart),
                struggling: struggling,
                puzzleProgress: puzzle.flatMap { summary in
                    summary.day == LocalDate(entry.slotStart, calendar: calendar)
                        ? WidgetSnapshot.PuzzleCount(solved: summary.solved, total: summary.total, cells: summary.cells) : nil
                },
                theme: prefs.effectiveTheme,
                hasPuzzle: hasPuzzle
            )
            guard resolvedMode == .selfTest else {
                snapshots.append(base)
                continue
            }
            let cycling = entry.slotStart.timeIntervalSince(now) < selfTestCycleHorizon
            for step in selfTestPhases(slot: slotLength, cycling: cycling) {
                var snapshot = base
                snapshot.date = entry.slotStart.addingTimeInterval(step.offset)
                snapshot.phase = step.phase
                snapshot.reviewedToday = try reviews(on: snapshot.date)
                snapshots.append(snapshot)
            }
        }
        return snapshots.isEmpty ? [.empty(at: now)] : snapshots
    }

    /// How long the quiz widget shows a result before the next question.
    public static let quizResultDuration: TimeInterval = 60

    /// The medium quiz widget: the first unanswered slot from now on. A fresh answer stays on
    /// screen for `quizResultDuration`, then the next question comes, ahead of its slot.
    public static func quiz(
        db: Database,
        clock: AppClock,
        using rng: inout some RandomNumberGenerator
    ) throws -> [WidgetSnapshot] {
        let all = try build(db: db, clock: clock, mode: .card, using: &rng)
        let now = clock.now
        guard let first = all.firstIndex(where: { $0.quizAnswer == nil && $0.card != nil }) else { return all }
        var result: [WidgetSnapshot] = []
        var start = now
        if first > 0,
           let seconds = try Settings.string(.quizAnsweredAt, in: db).flatMap(TimeInterval.init) {
            let until = Date(timeIntervalSince1970: seconds).addingTimeInterval(quizResultDuration)
            if until > now {
                var answered = all[first - 1]
                answered.date = now
                result.append(answered)
                start = until
            }
        }
        var next = all[first]
        next.date = max(start, min(next.date, now))
        result.append(next)
        result += all[(first + 1)...].filter { $0.date > next.date }
        return result
    }

    /// Answers logged on `day`.
    public static func reviewCount(on day: LocalDate, db: Database) throws -> Int {
        try ReviewLog.filter(Column("answered_on") == day).fetchCount(db)
    }

    /// Struggling cards, most recently answered first; only words of the learned language, or
    /// of `language`, and no locked ones.
    public static func strugglingCards(db: Database, limit: Int, language: String? = nil) throws -> [Card] {
        let hidden = try HiddenWords.ids(db: db)
        let cards = try Card.fetchAll(db, sql: """
            SELECT c.* FROM card c
            JOIN card_state s ON s.card_id = c.id
            WHERE s.state = ?
            ORDER BY s.last_answered_on DESC, c.word
            """, arguments: [LearningState.struggling])
        return Array(cards.filter { !hidden.contains($0.id) && (language == nil || $0.lang == language) }.prefix(limit))
    }

    /// Ring snapshots: today's count now, and a reset entry at the next local midnight.
    public static func ringSnapshots(db: Database, clock: AppClock) throws -> [WidgetSnapshot] {
        let now = clock.now
        let today = LocalDate(now, calendar: clock.calendar)
        let midnight = today.adding(days: 1).startDate(in: clock.calendar)
        // The ring shows counts; its card is only what a tap opens, so it is a learned language's.
        let codes = try LearningLanguage.current(db: db).codes
        let card = try Card.filter(codes.contains(Column("lang"))).fetchOne(db)
        return [
            WidgetSnapshot(date: now, card: card, reviewedToday: try reviewCount(on: today, db: db)),
            WidgetSnapshot(date: midnight, card: card, reviewedToday: 0),
        ]
    }
}

/// The logic behind the widget's interactive buttons. The App Intents in the widget extension
/// call these, then reload timelines.
public enum WidgetActions {
    public static func markKnown(cardID: String, db: Database, clock: AppClock) throws {
        try LearningStore.record(.markedKnown, cardID: cardID, source: .widget, clock: clock, db: db)
    }

    public static func markStruggling(cardID: String, db: Database, clock: AppClock) throws {
        try LearningStore.record(.markedStruggling, cardID: cardID, source: .widget, clock: clock, db: db)
    }

    /// Records a quiz answer once per slot: the current slot, or a later one the quiz widget
    /// brought forward. Returns whether it was correct, or nil when no unanswered slot from now
    /// on shows that card.
    @discardableResult
    public static func answerQuiz(cardID: String, option: String, db: Database, clock: AppClock) throws -> Bool? {
        guard let current = try WidgetQueue.current(db: db, clock: clock),
              let entry = try WidgetQueueEntry
                .filter(WidgetQueueEntry.Columns.slotStart >= current.slotStart)
                .filter(WidgetQueueEntry.Columns.cardID == cardID)
                .order(WidgetQueueEntry.Columns.slotStart)
                .fetchOne(db),
              entry.quizAnswer == nil,
              let card = try Card.fetchOne(db, key: cardID)
        else { return nil }
        let correct = option == card.displayWord
        try WidgetQueue.recordQuizAnswer(option, slotStart: entry.slotStart, db: db)
        try Settings.set(.quizAnsweredAt, String(clock.now.timeIntervalSince1970), in: db)
        try LearningStore.record(.answered(correct: correct), cardID: cardID, source: .widget, clock: clock, db: db)
        return correct
    }

    /// A quiz answer from the Apple Watch, for the slot it was shown in. Watch messages can
    /// arrive after that slot is over, so this matches the slot instead of the current one.
    /// The answer still counts for learning if the slot has already left the queue.
    @discardableResult
    public static func answerQuiz(cardID: String, option: String, slotStart: Date, db: Database, clock: AppClock) throws -> Bool? {
        guard let card = try Card.fetchOne(db, key: cardID) else { return nil }
        if let entry = try WidgetQueueEntry.fetchOne(db, key: slotStart) {
            guard entry.cardID == cardID, entry.quizAnswer == nil else { return nil }
            try WidgetQueue.recordQuizAnswer(option, slotStart: slotStart, db: db)
        }
        let correct = option == card.displayWord
        try LearningStore.record(.answered(correct: correct), cardID: cardID, source: .widget, clock: clock, db: db)
        return correct
    }
}
