import KelimeCore
import WidgetKit

/// Keeps widgets in step with the app. Call after every state, settings, purchase or content change.
enum WidgetRefresher {
    /// Tops up the 24-hour queue and asks WidgetKit to rebuild every timeline.
    static func refresh(_ database: AppDatabase) async {
        do {
            try await database.writer.write { db in
                // A nearly learned unit hands over to the next one; the slots ahead are picked
                // again so its words show up now rather than in three days.
                if try Curriculum.advance(db: db) != nil {
                    try WidgetQueue.clearFuture(db: db, clock: .system)
                }
                try CoursePuzzle.keepToday(clock: .system, db: db)
                try LanguagePuzzle.keepToday(clock: .system, db: db)
                var rng = SystemRandomNumberGenerator()
                try WidgetQueue.refill(db: db, clock: .system, using: &rng)
                try WidgetLog.recordAppReload(reason: "Uygulamada değişiklik", db: db, clock: .system)
            }
        } catch {
            // The widget refills on its own next reload; nothing to surface here.
        }
        WidgetCenter.shared.reloadAllTimelines()
        await ExamLiveActivity.sync(database)
        await PhoneWatchSync.shared.push()
    }

    /// After a settings change that alters the slot grid or the card pool. `includingCurrent`
    /// also replaces the word on screen now (a level change).
    static func rebuild(_ database: AppDatabase, includingCurrent: Bool = false) async {
        try? await database.writer.write { db in
            if includingCurrent {
                try WidgetQueue.clearCurrentAndFuture(db: db, clock: .system)
            } else {
                try WidgetQueue.clearFuture(db: db, clock: .system)
            }
        }
        await refresh(database)
    }
}
