import Foundation
import GRDB
import KelimeCore
import Observation
import UIKit

/// App-wide state. Owns startup: the database opens and content imports off the main actor,
/// while the launch screen shows progress. A failure surfaces the step name instead of freezing.
@MainActor
@Observable
final class AppModel {
    /// Profil › "Kış teması", on unless switched off (app defaults).
    static let winterThemeKey = "winter.theme"
    static let winterOfferKey = "winter.offerClosed"
    /// The learner's own choice; nil follows the phone.
    var winterChoice = UserDefaults.standard.object(forKey: winterThemeKey) as? Bool
    var winterOfferClosed = UserDefaults.standard.bool(forKey: winterOfferKey)
    /// The phone's appearance, whatever the app is drawn in.
    var systemDark = UIScreen.main.traitCollection.userInterfaceStyle == .dark

    enum Phase {
        case launching(step: StartupStep, progress: Double)
        case failed(StartupError)
        case ready(AppDatabase)
    }

    private(set) var phase: Phase = .launching(step: .openDatabase, progress: 0)

    /// Bumped after every write, so screens reload what they show.
    var dataVersion = 0 {
        didSet { Task { await refreshGoal() } }
    }
    /// The exam of the current goal (nil: daily), for the YDS plan's entry points.
    private(set) var goalExam: DeckID?
    /// The languages studied; `en` without words of another language in the build.
    private(set) var learning: LearningLanguage = .en {
        didSet { LearnedWording.learning = learning }
    }
    /// The other languages the build has words of; empty keeps everything about them hidden.
    private(set) var languages: [LanguageCount] = []
    /// A message for the main screen's toast, set by sheets that close right after an action.
    var pendingToast: String?
    /// True until the user finishes onboarding.
    private(set) var showOnboarding = false

    /// Whether a Kelime widget is on the lock or home screen; nil until WidgetKit has answered.
    var widgetPresent: Bool?
    /// The Bugün reminder card's record and the Kilit çiçeği (both kept on the device).
    var widgetPrompt = WidgetStore.prompt
    var lockFlower = WidgetStore.lockFlower
    /// Notification taps have somewhere to go; a tap that launched the app has been routed.
    var tapsRouted = false
    /// A notification tap is waiting to be routed (set up by the app).
    @ObservationIgnored var hasPendingTap: () -> Bool = { false }
    /// "Kar yağdı" is due or was shown in this launch: the widget reminder and the flower's
    /// celebration do not open by themselves.
    var welcomeThisLaunch = false
    @ObservationIgnored var presentingWelcome = false
    /// The button of the new-language page: where to go once that screen is gone.
    var languageAfterWelcome: WhatsNew.Announcement?

    /// This launch came from a widget, a link or a notification: Yenilikler waits for a normal one.
    var openedByLink = false
    /// This time in the foreground began with a link: the third day's page waits for the next.
    @ObservationIgnored private var offerHeld = false

    let router = AppRouter()
    let purchases = PurchaseManager()
    let invite = InviteManager()
    let account = AccountManager()
    let clock = AppClock.system

    var database: AppDatabase? {
        if case .ready(let db) = phase { db } else { nil }
    }

    /// Called when the app comes to the foreground.
    func becameActive() async {
        guard let database else { return }
        offerHeld = false
        await purchases.refreshEntitlement()
        await purchases.refreshCampaign()
        await invite.refreshIfDue()
        await WidgetRefresher.refresh(database)
        dataVersion += 1
        await account.sync()
        await updateContent()
        await rescheduleReminder()
        await presentTrialSummaryIfDue()
        await presentWhatsNewIfDue()
        await ReminderPermissionSignal.sendOncePerDay(today: clock.today)
    }

    /// The third day (docs/V1_5_PLAN.md §10; also where a trial from 1.4 ends): once, on a normal
    /// launch with no other full-screen page up, a page of what was studied and what Pro opens
    /// (source `day3`). Nothing studied in those days: it never shows.
    func presentTrialSummaryIfDue() async {
        func free() -> Bool {
            purchases.trialSummaryDue && !showOnboarding && !offerHeld
                && router.trialSummary == nil && !router.sheetShown && !router.roundOpen
        }
        guard database != nil, free() else { return }
        // A link or notification tap arrives a moment after the app turns active.
        try? await Task.sleep(for: .seconds(1.5))
        if openedByLink || hasPendingTap() { offerHeld = true }
        guard free() else { return }
        let request = await makeTrialSummaryRequest()
        // The read took time: something else may have come up, or the learner bought Pro.
        guard free() else { return }
        purchases.markTrialSummaryShown()
        guard request.wordsStudied > 0 else { return }
        UsageCounter.count(.paywallShown, signal: UsageSignal.paywallShown(.day3))
        PaywallMoment.noteShown(.day3)
        router.trialSummary = request
    }

    /// The new-language screen, once, after the home screen has loaded. A launch by widget, link or
    /// notification, a pending end-of-trial summary and any other full-screen page push it to a later launch.
    func presentWhatsNewIfDue() async {
        guard database != nil, !showOnboarding, !DevScreen.isShots, !presentingWelcome else { return }
        presentingWelcome = true
        defer { presentingWelcome = false }
        // A link or notification tap arrives a moment after the app turns active.
        try? await Task.sleep(for: .seconds(1.5))
        let byLink = openedByLink || hasPendingTap()
        openedByLink = false
        let pending = purchases.trialSummaryDue
        let up = router.whatsNew != nil || router.trialSummary != nil || router.sheetShown || router.roundOpen
        let today = clock.today
        let due = await read { db in
            try WhatsNew.isDue(db: db, today: today, trialSummaryPending: pending, otherScreenUp: up, openedByLink: byLink)
        } ?? false
        // The read took time: something may have come up meanwhile.
        guard due, router.whatsNew == nil, !router.sheetShown, !router.roundOpen, !openedByLink, !hasPendingTap(), !showOnboarding else {
            // Not this time, so the widget reminder is free to come.
            if router.whatsNew == nil, !due || byLink { welcomeThisLaunch = false }
            return
        }
        try? await database?.writer.write { db in try WhatsNew.markSeen(db: db) }
        welcomeThisLaunch = true
        router.whatsNew = WhatsNewRequest(plants: [], languagePage: true)
    }

    /// Geliştirici: the new-language page or the 1.4.0 pages for a look; writes nothing, sends no signal.
    func devShowWhatsNew(languagePage: Bool = false) async {
        guard DevTools.isAvailable, router.whatsNew == nil else { return }
        let clock = clock
        let plants = await read { db in try Garden.plants(db: db, today: clock.today) } ?? []
        router.whatsNew = WhatsNewRequest(plants: plants, preview: true, languagePage: languagePage)
    }

    /// After the new-language page has closed: one language opens its page, several open Profil.
    func welcomeClosed() {
        guard let chosen = languageAfterWelcome else { return }
        languageAfterWelcome = nil
        if chosen.opensSettings {
            router.tab = .settings
        } else if let language = languages.first?.language {
            Analytics.signal("lang.opened", ["source": "whatsnew", "language": language.code])
            router.openLanguage(language.code)
        }
    }

    /// "Bahçeme git": the Bahçe screen on Bugün.
    func openGarden() {
        router.tab = .today
        router.todayPath = [.garden]
    }

    /// The summary's numbers and tiles from the learner's data.
    func makeTrialSummaryRequest() async -> TrialSummaryRequest {
        let clock = clock
        let usage = purchases.trial.trial?.usage ?? [:]
        let end = purchases.trial.trial?.endsAt ?? clock.now
        let (own, exam, words, streak, plants) = await read { db -> (Int, Int?, Int, Int, Int) in
            (try UserList.filter(Column("imported") == false).fetchCount(db),
             try ExamPlan.percentLearned(db: db, clock: clock),
             try TrialSummary.studiedWords(before: end, db: db),
             try Streak.status(db: db, clock: clock).current,
             try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card_state WHERE state IN ('struggling', 'learned')") ?? 0)
        } ?? (0, nil, 0, 0, 0)
        return TrialSummaryRequest(
            wordsStudied: words,
            tiles: TrialSummary.tiles(wordsStudied: words, streakDays: streak, plants: plants, usage: usage, ownLists: own, examPercent: exam))
    }

    /// Opens an archive puzzle. Free learners spend one of the week's two, unless the puzzle
    /// was opened this week or played before; with none left the archive paywall opens.
    func openArchivePuzzle(_ day: LocalDate, played: Bool) async {
        guard let database else { return }
        let pro = isPro, today = clock.today
        let allowed = (try? await database.writer.write { db in
            try ArchiveQuota.open(day, today: today, isPro: pro, played: played, db: db)
        }) ?? false
        guard allowed else { router.showPaywall(.archive); return }
        if pro { purchases.noteTrialUse(.archive, key: day.string) }
        dataVersion += 1
        router.openPuzzle(day: day)
    }

    /// Rebuilds the planned daily reminders from the saved time and today's streak. Does nothing
    /// without a saved time or without notification permission.
    func rescheduleReminder() async {
        let clock = clock
        guard let (minutes, streak, thirsty) = await read({ db -> (Int?, StreakStatus, [Int]) in
            (try Settings.int(.reminderTime, in: db), try Streak.status(db: db, clock: clock),
             try Garden.thirstyCounts(db: db, from: clock.today, days: ReminderPlan.daysAhead))
        }), let minutes, await Reminder.isAuthorized() else { return }
        await Reminder.schedule(minutes: minutes, streak: streak, thirsty: thirsty, now: clock.now, calendar: clock.calendar)
    }

    /// The account sync changed lists: screens and the widget pick them up.
    func reloadAfterSync() async {
        guard let database else { return }
        dataVersion += 1
        await WidgetRefresher.rebuild(database)
    }

    func start() async {
        if case .ready = phase { return }
        // The day skip exists only where developer tools do; a stale offset never reaches a store build.
        if !DevTools.isAvailable { DevClock.dayOffset = 0 }
        phase = .launching(step: .openDatabase, progress: 0)
        let contentURL = Bundle.main.url(forResource: "cards", withExtension: "json", subdirectory: "Content")
        // Not in the repository: a build without a language's file has none of that language.
        let languageURLs = Dictionary(uniqueKeysWithValues: Languages.extras.compactMap { language in
            language.file.flatMap { Bundle.main.url(forResource: $0, withExtension: "json", subdirectory: "Content") }.map { (language.code, $0) }
        })
        do {
            let downloaded = (try? AppConfig.sharedContainerURL()).map(ContentUpdater.downloadedURL(in:))
            let db = try await AppBootstrap.run(contentURL: contentURL, downloadedURL: downloaded, languageURLs: languageURLs, progress: { step, progress in
                Task { @MainActor [weak self] in
                    guard let self, case .launching = self.phase else { return }
                    self.phase = .launching(step: step, progress: progress)
                }
            })
            // An update that changes the content model starts everyone over once.
            _ = try? await db.writer.write { db in try ProgressReset.resetIfNeeded(db: db) }
            router.gamesLocked = { [weak self] in self?.gamesLocked ?? false }
            router.learns = { [weak self] code in self?.learning.has(code) ?? true }
            router.opensWord = { [weak self] id in
                (try? self?.database?.reader.read { db in try WordQueries.isOfLearnedLanguage(id: id, db: db) }) ?? true
            }
            learning = (try? await db.reader.read { db in try LearningLanguage.current(db: db) }) ?? .en
            languages = (try? await db.reader.read { db in try LanguageDeck.summaries(db: db) }) ?? []
            showOnboarding = !((try? await db.reader.read { db in try Settings.bool(.onboardingDone, in: db) }) ?? false)
            let earliest = try? await db.reader.read { db in try ShareMomentQueries.earliestDay(db: db) }
            ShareMoments.noteLaunch(today: clock.today, earliest: earliest ?? nil)
            // Decided before Bugün is drawn, so the widget reminder does not count this launch.
            let day = clock.today
            welcomeThisLaunch = (try? await db.reader.read { db in
                try WhatsNew.isDue(db: db, today: day, trialSummaryPending: false, otherScreenUp: false, openedByLink: false)
            }) ?? false
            // `.ready` lets `becameActive` and the paywalls run at the next suspension point, and they use
            // the purchase SDK: it is set up before, and nothing may `await` between here and `start`.
            PurchaseManager.configure()
            phase = .ready(db)
            purchases.start(app: self)
            account.start(app: self)
            // The first `becameActive` usually comes before the database is there.
            Task {
                await purchases.refreshEntitlement()
                await presentWhatsNewIfDue()
            }
            #if DEBUG
            // `-showWhatsNew 1` opens the 1.4.0 pages (preview, nothing recorded); `-whatsNewPage 2` starts on that page.
            if UserDefaults.standard.bool(forKey: "showTrialSummary") {
                Task { try? await Task.sleep(for: .seconds(3)); await devShowTrialSummary() }
            }
            if UserDefaults.standard.bool(forKey: "showWelcome") {
                Task { try? await Task.sleep(for: .seconds(3)); await devShowWhatsNew(languagePage: true) }
            }
            if UserDefaults.standard.object(forKey: "showWhatsNew") != nil {
                Task { try? await Task.sleep(for: .seconds(3)); await devShowWhatsNew() }
            }
            if let name = UserDefaults.standard.string(forKey: "openGame"), let kind = GameKind(rawValue: name) {
                Task { try? await Task.sleep(for: .seconds(4)); router.tab = .play; router.openGame(kind) }
            }
            // Screenshots of the paywall: launch with `-showPaywall lists` (Debug only).
            if let name = UserDefaults.standard.string(forKey: "showPaywall"), let trigger = PaywallTrigger(rawValue: name) {
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    router.showPaywall(trigger)
                }
            }
            // `-seedGarden 60` fills the garden with that many studied words (Debug only).
            if UserDefaults.standard.object(forKey: "seedGarden") != nil, case let count = UserDefaults.standard.integer(forKey: "seedGarden"), count >= 0 {
                let today = clock.today
                try? await db.writer.write { db in
                    try Settings.set(.onboardingDone, true, in: db)
                    try db.execute(sql: "DELETE FROM card_state")
                    let ids = try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT ?", arguments: [count])
                    for (index, id) in ids.enumerated() {
                        let state = index % 7 == 0 ? "struggling" : "learned"
                        let streak = state == "learned" ? 1 + index % 6 : 0
                        let last = today.adding(days: -(index % 5 == 0 ? 60 : index % 4))
                        try db.execute(sql: "INSERT INTO card_state (card_id, state, correct_streak, last_answered_on, times_shown, favorite) VALUES (?, ?, ?, ?, 1, 0)",
                                       arguments: [id, state, streak, last.string])
                    }
                }
                showOnboarding = false
                dataVersion += 1
            }
            if UserDefaults.standard.bool(forKey: "openGarden") { router.todayPath = [.garden] }
            // `-tab words` (today, play, words, discover, settings) opens that tab.
            if let name = UserDefaults.standard.string(forKey: "tab") {
                let tabs: [String: AppTab] = ["today": .today, "play": .play, "words": .words, "discover": .discover, "settings": .settings]
                if let tab = tabs[name] { router.tab = tab }
            }
            if let name = UserDefaults.standard.string(forKey: "paywallDesign"), let design = PaywallDesign(rawValue: name) {
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    router.designPreview = design
                }
            }
            #endif
            // A swipe on the Live Activity turns the switch off behind the views' back.
            ExamLiveActivity.onSwitchedOff = { [weak self] in self?.dataVersion += 1 }
            PhoneWatchSync.shared.start(database: db)
            await applySpeechRate()
            await WidgetRefresher.refresh(db)
            // The refresh may have moved the learner to the next unit.
            dataVersion += 1
            await updateContent()
            await purchases.refreshEntitlement()
            await presentTrialSummaryIfDue()
        } catch {
            phase = .failed(error)
        }
    }

    /// Fetches newer content from GitHub Pages in the background. Offline or on any failure the
    /// app keeps what it has.
    func updateContent() async {
        guard let database, let directory = try? AppConfig.sharedContainerURL() else { return }
        guard case .updated = try? await ContentUpdater.update(database: database, directory: directory) else { return }
        await WidgetRefresher.rebuild(database)
        dataVersion += 1
    }

    // MARK: - Reads

    func read<T: Sendable>(_ body: @escaping @Sendable (Database) throws -> T) async -> T? {
        guard let database else { return nil }
        return try? await database.reader.read(body)
    }

    /// Writes the cards a game round shows to the no-repeat memory (`GameRecent`): `begin` opens
    /// the round, then cards are added as they appear. A plain settings write.
    func rememberGame(_ game: GameRecent.Game, begin: Bool = false, shown: [String]) async {
        guard let database else { return }
        try? await database.writer.write { db in
            if begin { try GameRecent.begin(game, db: db) }
            try GameRecent.shown(shown, game, db: db)
        }
    }

    /// Remembers the Quick Review round (ids, and the ones answered wrong) so the next round
    /// avoids it. A plain settings write: no screen or widget reload.
    func rememberReviewRound(ids: [String], wrong: Set<String>) async {
        guard let database else { return }
        try? await database.writer.write { db in try QuickReview.rememberRound(db: db, ids: ids, wrong: wrong) }
    }

    /// Starts a Quick Review, or shows the paywall when today's free session is used.
    func startQuickReview() async {
        router.startQuickReview()
    }

    // MARK: - Writes (each one refreshes widgets)

    func record(_ event: LearningEvent, cardID: String, source: ReviewSource) async {
        let clock = clock
        await write(rebuildQueue: false) { db in
            try LearningStore.record(event, cardID: cardID, source: source, clock: clock, db: db)
        }
    }

    /// Marks today as studied (Quick Review finished, a crossword word solved, a game finished).
    /// Sends `streak.day` once a day and `streak.freezeUsed` when today saved a missed day.
    /// `roundWords` is the size of a finished Quick Review or game round and `puzzleTime` the
    /// time of a daily puzzle solved without hints; both feed the share moments.
    func recordStudy(_ source: StreakSource, accuracy: Double? = nil, atResult: Bool = true,
                     roundWords: Int? = nil, puzzleTime: String? = nil) async {
        let clock = clock
        let before = await read { db in try Streak.status(db: db, clock: clock) }
        await write(rebuildQueue: false) { db in try Streak.record(source, on: clock.today, db: db) }
        // Only the day's first study can add the day or spend a freeze.
        var streakMoment = false
        var streakDays: Int?
        if before?.studiedToday == false {
            // Today counts now: drop today's reminder and warn about tomorrow instead.
            await rescheduleReminder()
            Analytics.signal("streak.day", ["source": source.rawValue])
            let after = await read { db in try Streak.status(db: db, clock: clock) }
            if let after, after.frozenDays.count > before?.frozenDays.count ?? 0 { Analytics.signal("streak.freezeUsed") }
            streakMoment = after.map { ReviewAskRule.isStreakMoment(days: $0.current) } ?? false
            streakDays = after?.current
        }
        // The reminder card comes first, over the result screen of the round that is still open;
        // a round that already closed asks nothing (the next round asks). Pro waits for the round to close.
        if let days = await read({ db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM streak_day") ?? 0 }) {
            if atResult, router.roundOpen, !router.reminderAskPresented, await ReminderAsk.nextAsk(studyDays: days) != nil {
                router.reminderAskStudyDays = days
                presentReminderAskOverResult()
            } else if atResult, router.roundOpen, router.shareOffer == nil,
                      await offerShareMoment(streakDays: streakDays, roundWords: accuracy == 1 ? roundWords : nil, puzzleTime: puzzleTime) {
                // The share card sits on the result screen; no Pro offer or rating prompt that day.
            } else if atResult, router.roundOpen, !isPro, !router.paywallMomentPending, PaywallMoment.shouldOffer(isPro: isPro, studyDays: days) {
                router.paywallMomentPending = true
            }
        }
        // The rating rule is tried at the end of a good round or finished puzzle (`accuracy`)
        // and on streak day 3 and 7 (no round accuracy then: the day itself is the moment).
        if let accuracy { await askForReviewIfGood(accuracy: accuracy) } else if streakMoment { await askForReviewIfGood(accuracy: 1) }
    }

    /// Saves the learner's goal into the exam settings and tells the widgets and Bugün.
    func setGoal(_ choice: GoalChoice, source: String) async {
        let clock = clock
        let before = await read { db in try ExamGoal.current(db: db, clock: clock) } ?? nil
        await write(rebuildQueue: false) { db in try ExamGoal.apply(choice, db: db) }
        GoalCardState.markSeen()
        if before == nil, case .exam = choice { UsageCounter.count(.examCountdown) }
        Analytics.signal("goal.selected", ["goal": choice.signalGoal, "date": choice.signalDate, "source": source])
        dataVersion += 1
    }

    /// Asks `ShareMomentPolicy` for the result screen that just opened and shows its card.
    /// Returns whether a card is up.
    func offerShareMoment(streakDays: Int? = nil, roundWords: Int? = nil, puzzleTime: String? = nil,
                          weekly: (studyDays: Int, newWords: Int)? = nil) async -> Bool {
        let facts: ShareMomentFacts? = await read { db in
            var facts = ShareMomentFacts(streakDays: streakDays, weekly: weekly, puzzleNoHints: puzzleTime != nil, roundWords: roundWords)
            if weekly == nil {
                facts.totalLearned = try ShareMomentQueries.totalLearned(db: db)
                facts.exam = try ShareMomentQueries.exam(db: db)
                let asked = ShareMoments.load().consumed
                facts.list = try ShareMomentQueries.finishedOwnLists(db: db).first { !asked.contains("list.\($0.id)") }
            }
            return facts
        }
        guard let facts, var offer = ShareMoments.evaluate(facts, today: clock.today, inOnboarding: showOnboarding) else { return false }
        offer.time = puzzleTime
        router.shareOffer = offer
        return true
    }

    /// Opens the reminder card on top of the result screen, a moment after it appeared. If the
    /// round closes first, nothing is shown.
    private func presentReminderAskOverResult() {
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            guard router.roundOpen, !router.sheetShown else { return }
            router.reminderAskPresented = true
        }
    }

    /// After a good round result: the system rating prompt, about a second after the result
    /// screen opened (`ReviewAskRule`). `reviewAskToken` is what the main view answers to.
    private func askForReviewIfGood(accuracy: Double) async {
        guard router.roundOpen, !showOnboarding,
              let days = await read({ db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM streak_day") ?? 0 }),
              ReviewAsk.shouldAsk(studyDays: days, accuracy: accuracy) else { return }
        try? await Task.sleep(for: .seconds(1))
        guard router.roundOpen, !router.sheetShown else { return }
        ReviewAsk.noteAsked()
        router.reviewAskToken += 1
        Analytics.signal("review.prompted")
    }

    /// Records a Quick Review answer and returns the card's state before and after it.
    func answerReview(cardID: String, correct: Bool, sessionID: String) async -> (before: LearningState, after: LearningState)? {
        guard let database else { return nil }
        let clock = clock
        let result = try? await database.writer.write { db in
            let before = try LearningStore.state(of: cardID, db: db).state
            let after = try LearningStore.record(.answered(correct: correct), cardID: cardID, source: .quickReview, clock: clock, sessionID: sessionID, db: db).state
            return (before, after)
        }
        guard let result else { return nil }
        dataVersion += 1
        await WidgetRefresher.refresh(database)
        return result
    }

    func setFavorite(_ favorite: Bool, cardID: String) async {
        await write(rebuildQueue: false) { db in
            try LearningStore.setFavorite(favorite, cardID: cardID, db: db)
        }
    }

    /// Kelimelerim › Listeler › kurs: the whole course on or off for the widget.
    func setCourse(enabled: Bool) async {
        await write(rebuildQueue: true, replaceCurrent: true) { db in try DeckQueries.setCourse(enabled, db: db) }
    }

    func setDeck(_ deck: DeckID, enabled: Bool) async {
        await write(rebuildQueue: true, replaceCurrent: true) { db in
            try DeckQueries.setEnabled(enabled, deck: deck, db: db)
        }
    }

    // MARK: - Languages

    /// A language page's "Widget'ımda göster" switch.
    func setShown(_ language: Language, _ shown: Bool, onlyThis: Bool = false) async {
        await write(rebuildQueue: true, replaceCurrent: true) { db in
            try LanguageDeck.setShown(language, shown, onlyThis: onlyThis, db: db)
        }
        if shown {
            Analytics.signal("lang.enabled", ["language": language.code, "mode": onlyThis ? "only" : "both"])
        } else {
            Analytics.signal("lang.disabled", ["language": language.code])
        }
    }

    /// Profil › "Öğrendiğim diller" and the onboarding question. Nothing is deleted: a language's
    /// decks, lists and progress come back with it.
    func setLearningLanguage(_ languages: LearningLanguage, signal: Bool = true) async {
        await write(rebuildQueue: true, replaceCurrent: true) { db in
            try LearningLanguage.set(languages, db: db)
            if !languages.extras.isEmpty { try Settings.set(.languageAsked, true, in: db) }
        }
        learning = languages
        if signal { Analytics.signal("language.changed", ["to": languages.stored]) }
    }

    /// Oyna's language picker for someone learning several.
    func setPlayLanguage(_ code: String) async {
        await write(rebuildQueue: false) { db in
            try LearningLanguage.setPlayCode(code, db: db)
            try LanguagePuzzle.keepToday(clock: .system, db: db)
        }
    }

    // MARK: - Own lists

    /// Pro, as the purchase manager knows it (false while Pro is not on sale).
    var isPro: Bool { purchases.isPro }

    func refreshGoal() async {
        learning = await read { db in try LearningLanguage.current(db: db) } ?? .en
        // Keşfet is other people's English lists.
        if !learning.hasEnglish && router.tab == .discover { router.tab = .today }
        let clock = clock
        goalExam = (await read { db in try ExamGoal.current(db: db, clock: clock)?.exam }) ?? nil
    }

    /// Yanlışlarım without the 10-word limit: Pro or the YDS plan.
    var mistakesUnlimited: Bool { YDSPlan.unlocksMistakes(isPro: isPro, planActive: purchases.ydsPlanActive) }
    /// The exam plan line and the lock-screen countdown are open for `exam`.
    func unlocksExamPlan(for exam: DeckID?) -> Bool {
        YDSPlan.unlocksExamPlan(isPro: isPro, planActive: purchases.ydsPlanActive, exam: exam)
    }
    /// The plan is offered here: the goal is YDS, no Pro, not owned, before the exam, product exists.
    var ydsOfferVisible: Bool {
        purchases.ydsPlanAvailable
            && YDSPlan.offerVisible(isPro: isPro, owned: purchases.ydsPlanOwned, goal: goalExam, now: AppClock.system.now, ends: purchases.ydsPlanEnds)
    }
    /// Opens the YDS plan page when it is offered, else the normal paywall.
    func offerYDSPlan(source: String, fallback: PaywallTrigger) {
        if ydsOfferVisible { router.ydsPlan = AppRouter.YDSPlanRequest(source: source) } else { router.showPaywall(fallback) }
    }

    /// Creates a list; free users with a list of their own get the paywall instead.
    func createList(title: String) async -> UserList? {
        guard let database else { return nil }
        let pro = isPro
        do {
            let list = try await database.writer.write { db in try UserLists.create(title: title, isPro: pro, db: db) }
            dataVersion += 1
            UsageCounter.count(.listCreated)
            Task { await account.sync() }
            return list
        } catch UserListError.limitReached {
            router.showPaywall(.lists)
        } catch {}
        return nil
    }

    /// Runs a list change; the widget rebuilds because its pool may have changed. `replaceCurrent`
    /// (a list switched off, deleted or a word removed) also swaps the word on screen now.
    func editList(replaceCurrent: Bool = false, _ body: @escaping @Sendable (Database) throws -> Void) async throws {
        guard let database else { return }
        try await database.writer.write(body)
        dataVersion += 1
        await WidgetRefresher.rebuild(database, includingCurrent: replaceCurrent)
        Task { await account.sync() }
    }

    /// Geliştirici › Örnek listeler: three own lists of app words and one own word, to try lists,
    /// the widget sources, swipe-to-delete and sharing without typing.
    func createSampleLists() async -> String {
        let samples: [(String, [String])] = [
            ("Örnek · Seyahat", ["a1-airport", "a2-passport", "a1-ticket", "a2-luggage", "a1-hotel", "a2-journey", "a2-flight", "a2-delay"]),
            ("Örnek · İş", ["a2-meeting", "a2-deadline", "a2-colleague", "b1-budget", "b1-contract", "b1-decision"]),
            ("Örnek · Duygular", ["b2-anxious", "b2-grateful", "b1-jealous", "b1-proud", "b1-lonely", "b1-nervous", "b1-curious"]),
        ]
        do {
            try await editList { db in
                for (title, ids) in samples {
                    let list = try UserLists.create(title: title, isPro: true, db: db)
                    for id in ids { try? UserLists.add(cardID: id, to: list.id, db: db) }
                    if title.hasSuffix("Seyahat") {
                        try UserLists.addCustom(word: "boarding pass", meaning: "biniş kartı", pos: .phrase, level: .a2, to: list.id, db: db)
                    }
                }
            }
            return "3 örnek liste eklendi"
        } catch {
            return "Örnek listeler eklenemedi"
        }
    }

    /// Saves a Keşfet or link list as the learner's; returns its local id.
    func importShared(_ shared: SharedList, sourceID: String) async -> String? {
        guard let database else { return nil }
        guard let id = try? await database.writer.write({ db in try UserLists.import(shared, sourceID: sourceID, db: db).id }) else { return nil }
        dataVersion += 1
        await WidgetRefresher.rebuild(database)
        UsageCounter.count(.listImported, signal: .listImported(source: "discover"))
        return id
    }

    /// "Liste içe aktar": makes the learner's own list from pasted or file text. Opens the list
    /// and asks for a message; a full free quota opens the paywall instead.
    enum TextImportResult { case done(listID: String, message: String), limit, failed }

    func importWords(title: String, text: String, source: String) async -> TextImportResult {
        guard let database else { return .failed }
        let pro = isPro
        do {
            let (list, plan) = try await database.writer.write { db -> (UserList, ListImport.Plan) in
                let level = try Preferences.load(db).level
                let plan = try ListImport.plan(ListImport.parse(text), level: level, db: db)
                return (try ListImport.create(title: title, plan: plan, isPro: pro, level: level, db: db), plan)
            }
            dataVersion += 1
            await WidgetRefresher.rebuild(database)
            Task { await account.sync() }
            UsageCounter.count(.listImported, signal: .listImported(count: plan.count, matched: plan.matched.count, custom: plan.custom.count, source: source))
            let skipped = plan.skippedCount > 0 ? " · \(plan.skippedCount) atlandı" : ""
            return .done(listID: list.id, message: "\(list.title) eklendi · \(plan.count) kelime\(skipped)")
        } catch UserListError.limitReached {
            return .limit
        } catch {
            return .failed
        }
    }

    /// Writes the list to a temporary `.kelimelist` file to share.
    func exportList(_ id: String) async -> URL? {
        let pro = isPro
        guard let shared = await read({ db in try UserLists.canExport(id, isPro: pro, db: db) ? try UserLists.export(id, db: db) : nil }) ?? nil,
              let data = try? shared.encoded() else { return nil }
        let name = shared.title.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).\(SharedList.fileExtension)")
        do {
            try data.write(to: url, options: .atomic)
            UsageCounter.count(.listShared)
            return url
        } catch {
            return nil
        }
    }

    /// Opens a shared `.kelimelist` file: the list is added and Listeler opens. Returns a message.
    func importList(from url: URL) async -> String {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if !learning.hasEnglish { return LearningLanguage.englishListMessage }
        guard let data = try? Data(contentsOf: url), let shared = try? SharedList.decode(data) else {
            return "Bu dosya bir kelime listesi değil"
        }
        do {
            try await editList { db in try UserLists.import(shared, db: db) }
        } catch {
            return "Liste eklenemedi"
        }
        router.openLists()
        UsageCounter.count(.listImported, signal: .listImported(source: "file"))
        return "\(shared.title) eklendi · \(shared.cards.count) kelime"
    }

    func completeOnboarding(_ choices: OnboardingChoices) async {
        guard let database else { return }
        try? await database.writer.write { db in try choices.save(db: db) }
        // The level may have changed: the word on the widget now must come from the new course too.
        await WidgetRefresher.rebuild(database, includingCurrent: true)
        dataVersion += 1
        UsageCounter.count(.onboardingDone, parameters: ["language": learning.stored])
        if choices.reminderMinutes != nil { await rescheduleReminder() }
        showOnboarding = false
    }

    /// Logs a widget tap (`kelime://word/<id>?src=…&slot=…`) for Geliştirici › Widget günlüğü.
    func logWidgetOpen(_ url: URL) async {
        guard url.scheme == "kelime", url.host() == "word" else { return }
        let id = url.lastPathComponent
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let source = items.first { $0.name == "src" }?.value ?? "eski link"
        let slot = items.first { $0.name == "slot" }?.value.flatMap(TimeInterval.init).map(Date.init(timeIntervalSince1970:))
        let clock = clock
        // Written directly: a tap must not reload the widget, or the log would record our own reload.
        try? await database?.writer.write { db in
            try WidgetLog.recordTap(source: source, cardID: id, slot: slot, db: db, clock: clock)
        }
    }

    /// Ayarlar › Seviye: the widget, Quick Review, puzzle and current unit all move to `level`.
    func changeLevel(to level: CEFRLevel) async {
        guard let database else { return }
        try? await database.writer.write { db in try Curriculum.switchLevel(to: level, db: db) }
        await WidgetRefresher.rebuild(database, includingCurrent: true)
        dataVersion += 1
    }

    /// Ayarlar › İlerlemeyi sıfırla: forgets progress and choices, then shows onboarding.
    func resetProgress() async {
        Reminder.cancel()
        await write(rebuildQueue: true) { db in try ProgressReset.reset(db: db) }
        router.tab = .today
        showOnboarding = true
    }

    /// Developer tool: shows onboarding again (choices are kept until it is completed).
    func restartOnboarding() async {
        await write(rebuildQueue: false) { db in try Settings.set(.onboardingDone, false, in: db) }
        showOnboarding = true
    }

    /// Updates preferences that change the widget's card pool, rhythm, mode or theme.
    func updatePreferences(_ change: @escaping @Sendable (inout Preferences) -> Void) async {
        await write(rebuildQueue: true) { db in
            var prefs = try Preferences.load(db)
            change(&prefs)
            try prefs.save(db)
        }
    }

    /// Words, phrases or both on the widget. The word on screen changes at once.
    func setWidgetContent(_ content: WidgetContent) async {
        guard let database else { return }
        try? await database.writer.write { db in
            var prefs = try Preferences.load(db)
            prefs.widgetContent = content
            try prefs.save(db)
        }
        dataVersion += 1
        await WidgetRefresher.rebuild(database, includingCurrent: true)
    }

    func setSetting(_ key: SettingKey, _ value: String?) async {
        await write(rebuildQueue: false) { db in try Settings.set(key, value, in: db) }
        if key == .speechRate { await applySpeechRate() }
    }

    func applySpeechRate() async {
        let raw = await read { db in try Settings.string(.speechRate, in: db) } ?? nil
        Speaker.shared.rateMultiplier = raw.flatMap(Float.init) ?? 0.9
        Speaker.shared.prepare()
    }

    /// Runs `body` in a write transaction, then reloads screens and widgets. Settings that change
    /// the card pool or slot grid pass `rebuildQueue` so upcoming widget slots are re-picked;
    /// `replaceCurrent` also swaps the word on screen now (a source switched on or off).
    func write(rebuildQueue: Bool, replaceCurrent: Bool = false, _ body: @escaping @Sendable (Database) throws -> Void) async {
        guard let database else { return }
        do {
            try await database.writer.write(body)
        } catch {
            return
        }
        dataVersion += 1
        if rebuildQueue {
            await WidgetRefresher.rebuild(database, includingCurrent: replaceCurrent)
        } else {
            await WidgetRefresher.refresh(database)
        }
    }
}
