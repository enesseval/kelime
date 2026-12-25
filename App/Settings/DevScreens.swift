import Foundation
import KelimeCore

/// `-devscreen NAME` (DevTools only): opens one screen on launch so it can be looked at in a
/// simulator: `campaign` (Bugün banner with sample metadata), `ydsplan` (the plan sheet), `goal`
/// (onboarding goal page with YDS), `mistakes` (Bugün with the Zorlandığın kelimeler card),
/// `widgetprompt` (forgets the widget reminder's record), `widgetreward` (earns the Kilit çiçeği again).
enum DevScreen {
    static var requested: String? {
        DevTools.isAvailable ? UserDefaults.standard.string(forKey: "devscreen") : nil
    }

    /// The App Store screenshot setups (`shots-today`, `shots-yds`, `shots-quiz`, `shots-mistakes`, `shots-invite`).
    static var isShots: Bool { requested?.hasPrefix("shots-") == true }
}

extension AppModel {
    func devOpenRequestedScreen() async {
        guard let name = DevScreen.requested else { return }
        switch name {
        case "campaign":
            purchases.devCampaignPreview = true
            dataVersion += 1
        case "widgetprompt":
            widgetPrompt = WidgetPrompt.State()
            WidgetStore.prompt = widgetPrompt
        case "widgetreward":
            lockFlower = LockFlower.State(earned: true)
            WidgetStore.lockFlower = lockFlower
        case "ydsplan":
            router.ydsPlan = AppRouter.YDSPlanRequest(source: "today")
        case "mistakes":
            let ids = await read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 5") } ?? []
            for id in ids { await record(.answered(correct: false), cardID: id, source: .quickReview) }
            dataVersion += 1
        case "shots-today", "shots-yds", "shots-quiz", "shots-mistakes", "shots-invite":
            await devSeedShots()
            switch name {
            case "shots-yds": router.ydsPlan = AppRouter.YDSPlanRequest(source: "today")
            case "shots-quiz": router.examQuizPresented = true
            case "shots-mistakes": router.startMistakes(source: "today")
            case "shots-invite": router.devInvite = true
            default: break
            }
        default:
            break
        }
    }

    /// A believable YDS learner a few weeks in (docs: App Store screenshots): about 150 words of the
    /// YDS list studied, 9 of them struggling, a 23-day streak, last week's widget words, the goal set,
    /// the trial over. Every count on screen comes from these rows.
    func devSeedShots() async {
        guard let database else { return }
        let today = clock.today
                try? await database.writer.write { db in
            func noon(_ day: LocalDate) -> Date { day.startDate(in: .current).addingTimeInterval(12 * 3600) }
            for table in ["card_state", "review_log", "streak_day", "shown_log", "mistake", "widget_queue"] {
                try db.execute(sql: "DELETE FROM \(table)")
            }
            try Settings.set(.onboardingDone, true, in: db)
            try Curriculum.switchLevel(to: .b1, db: db)
            try ExamGoal.apply(.exam(.yds, date: ExamGoal.ydsDate), db: db)
            let ids = try String.fetchAll(db, sql: """
                SELECT c.id FROM card c WHERE EXISTS (SELECT 1 FROM card_deck d WHERE d.card_id = c.id AND d.deck = 'yds') ORDER BY c.id
                """)
            let picked = ids.enumerated().filter { $0.offset % 7 == 3 }.map(\.element)
            for (i, id) in picked.enumerated() {
                let struggling = i % 17 == 5
                let day = today.adding(days: -(i % 38))
                let state = CardState(cardID: id, state: struggling ? .struggling : .learned, correctStreak: struggling ? 0 : 1 + i % 4,
                                      lastShownAt: noon(day.adding(days: -1)), lastAnsweredOn: day, timesShown: 2 + i % 3)
                try state.save(db)
                try db.execute(sql: "INSERT INTO review_log (card_id, answered_at, answered_on, correct, source) VALUES (?, ?, ?, ?, 'quickReview')",
                               arguments: [id, noon(day), day.string, !struggling])
                if i % 2 == 0 { try db.execute(sql: "INSERT OR IGNORE INTO shown_log (day, card_id) VALUES (?, ?)", arguments: [day.adding(days: -2).string, id]) }
            }
            for back in 0..<23 {
                try db.execute(sql: "INSERT OR IGNORE INTO streak_day (day, sources) VALUES (?, 'quickReview')", arguments: [today.adding(days: -back).string])
            }
        }
        DevTools.forcePro = UserDefaults.standard.bool(forKey: "shotsPro")
        await purchases.devEndTrialNow()
        await WidgetRefresher.rebuild(database)
        dataVersion += 1
    }
}
