import Foundation

/// A card the widget may show, with just the fields selection needs.
public struct SchedulerCandidate: Sendable, Equatable {
    public var cardID: String
    public var state: LearningState
    public var lastShownAt: Date?
    /// A learned word whose review day has come (see `SpacedReview`).
    public var due: Bool
    /// The word score 0–10 (`WordScore`); the widget order follows it.
    public var score: Int

    public init(cardID: String, state: LearningState, lastShownAt: Date? = nil, due: Bool = false, score: Int? = nil) {
        self.cardID = cardID
        self.state = state
        self.lastShownAt = lastShownAt
        self.due = due
        self.score = score ?? WordScore.initial(state: state, streak: 0)
    }
}

/// Pure selection logic for the widget rotation (docs/V1_4_3_PLAN.md section 10.2).
///
/// 7 of every 10 slots take the lowest word score (equal scores: the longest unseen, then
/// random); 3 of 10 take a higher one (score 4 and up, the longest unseen first). With no
/// higher word the lowest is taken, and the other way round. A learned word rests 14 days
/// after it was shown (unless due). A card never repeats within the last 20 slots.
public enum WidgetScheduler {
    public static let recentWindow = 20
    /// A learned word that is not due rests this long after the widget showed it.
    public static let learnedCooldown: TimeInterval = 14 * 24 * 3600

    /// Whether the widget may show the card at all: struggling and new words always, a learned
    /// word when it is due or last shown more than 14 days ago.
    public static func isEligible(_ candidate: SchedulerCandidate, now: Date) -> Bool {
        guard candidate.state == .learned, !candidate.due, let shown = candidate.lastShownAt else { return true }
        return now.timeIntervalSince(shown) > learnedCooldown
    }

    /// Picks one card, skipping `recent` (the most recent slots, newest first).
    ///
    /// If every card is recent (a tiny pool), the least recently shown one is reused rather
    /// than leaving the slot empty. Returns nil only when there are no cards.
    public static func pick(
        from candidates: [SchedulerCandidate],
        recent: [String],
        now: Date,
        using rng: inout some RandomNumberGenerator
    ) -> String? {
        let window = Array(recent.prefix(recentWindow))
        let excluded = Set(window)
        let eligible = candidates.filter { isEligible($0, now: now) }
        let fresh = eligible.filter { !excluded.contains($0.cardID) }.shuffled(using: &rng)
        if !fresh.isEmpty {
            func unseen(_ c: SchedulerCandidate) -> Date { c.lastShownAt ?? .distantPast }
            let wantsHigh = Double.random(in: 0..<1, using: &rng) < RoundSelection.highShare
            if wantsHigh,
               let high = fresh.filter({ $0.score >= WordScore.highFrom }).min(by: { unseen($0) < unseen($1) }) {
                return high.cardID
            }
            let low = fresh.min { ($0.score, unseen($0)) < ($1.score, unseen($1)) }
            return low?.cardID
        }
        // Everything was shown recently: reuse the one shown longest ago.
        let available = Set(eligible.map(\.cardID))
        return window.reversed().first { available.contains($0) }
    }

    /// Start of the rotation slot containing `date`. Slots are aligned to the local day start,
    /// so a 3-hour rotation changes at 00:00, 03:00, 06:00… local time.
    public static func slotStart(containing date: Date, interval: RotationInterval, calendar: Calendar) -> Date {
        let dayStart = calendar.startOfDay(for: date)
        let elapsed = date.timeIntervalSince(dayStart)
        let index = (elapsed / interval.seconds).rounded(.down)
        return dayStart.addingTimeInterval(index * interval.seconds)
    }

    /// Slot starts from the slot containing `now` through `now + horizon`.
    /// Slots restart at each local midnight, so a DST change only shifts that one day's slots.
    public static func slots(from now: Date, interval: RotationInterval, calendar: Calendar, horizon: TimeInterval = 24 * 3600) -> [Date] {
        let end = now.addingTimeInterval(horizon)
        var result: [Date] = []
        var cursor = slotStart(containing: now, interval: interval, calendar: calendar)
        while cursor <= end {
            result.append(cursor)
            var next = cursor.addingTimeInterval(interval.seconds)
            let nextDay = calendar.startOfDay(for: cursor).addingTimeInterval(36 * 3600)
            let midnight = calendar.startOfDay(for: nextDay)
            if next > midnight { next = midnight }
            cursor = next
        }
        return result
    }
}
