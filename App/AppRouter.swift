import Foundation
import KelimeCore
import Observation
import SwiftUI

enum AppTab: Hashable {
    case today, play, words, discover, settings
}

/// One topic of one language.
struct TopicRef: Hashable {
    var language: String
    var name: String
}

/// Screens pushed onto a tab's navigation stack.
enum Route: Hashable {
    case word(String)
    /// A language's page.
    case language(String)
    /// A language's topics, and one of them.
    case topics(String)
    case topic(TopicRef)
    case puzzleArchive
    case widgetMode
    case rotation
    case widgetLog
    case usageCounters
    case autoTest
    case unit(String)
    case userList(String)
    case story(String, String)
    case sharedList(String)
    case paywallGallery
    case streak
    case garden

    /// A name without ids for the crash report's last-screen field.
    var screenName: String {
        switch self {
        case .word: "word"
        case .language: "language"
        case .topics: "topics"
        case .topic: "topic"
        case .puzzleArchive: "puzzleArchive"
        case .widgetMode: "widgetMode"
        case .rotation: "rotation"
        case .widgetLog: "widgetLog"
        case .usageCounters: "usageCounters"
        case .autoTest: "autoTest"
        case .unit: "unit"
        case .userList: "userList"
        case .story: "story"
        case .sharedList: "sharedList"
        case .paywallGallery: "paywallGallery"
        case .streak: "streak"
        case .garden: "garden"
        }
    }
}

/// The games that open full screen from Oyna.
enum GameKind: String, Identifiable {
    case wordSearch, match, sentence, gapFill
    var id: String { rawValue }

    /// `FreeGame` and `GameKind` share their raw values.
    init(free: FreeGame) { self = GameKind(rawValue: free.rawValue) ?? .wordSearch }

    var title: String {
        switch self {
        case .wordSearch: "Kelime Avı"
        case .match: "Eşleştir"
        case .sentence: "Cümle Kur"
        case .gapFill: "Boşluğu Doldur"
        }
    }

    fileprivate var playedKey: String { "game.playedOn." + rawValue }
}

struct TrialSummaryRequest: Identifiable {
    let wordsStudied: Int
    let tiles: [TrialTile]
    var id: String { "trialSummary" }
}

struct PuzzleRequest: Identifiable {
    let source: PuzzleSource
    var id: String {
        switch source {
        case .daily(let day): "daily-\(day.string)"
        case .personal: "personal"
        }
    }
}

/// Tab selection, per-tab navigation paths, sheets and deep links.
@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .today
    var todayPath: [Route] = []
    var playPath: [Route] = []
    var wordsPath: [Route] = []
    var discoverPath: [Route] = []
    var settingsPath: [Route] = []
    var paywall: PaywallRequest?
    /// The YDS Hazırlık Planı page.
    var ydsPlan: YDSPlanRequest?
    /// The weekly mini exam.
    var examQuizPresented = false
    /// Debug screenshots of a paywall design (`-paywallDesign wordCard`).
    var designPreview: PaywallDesign?
    /// Presents a Quick Review session full screen.
    var reviewPresented = false
    /// The deck of the presented Quick Review, for the exam plan; nil uses the widget's sources.
    var reviewDeck: DeckID?
    /// The topic the presented Quick Review is limited to.
    var reviewTopic: TopicRef?
    /// The presented Quick Review waters the garden: only thirsty plants, `garden.watered` at the end.
    var waterMode = false
    /// A Yanlışlarım round (Quick Review on the learner's weak words).
    var mistakesMode = false
    /// Presents a crossword full screen.
    var puzzle: PuzzleRequest?
    /// Presents a game full screen.
    var game: GameKind?
    /// The day's free game rounds are used up (`AppModel.gamesLocked`).
    var gamesLocked: @MainActor () -> Bool = { false }
    /// Whether a language is on (`AppModel.learning`).
    var learns: @MainActor (String) -> Bool = { _ in true }
    /// Whether a word's language is on, for links from outside.
    var opensWord: @MainActor (String) -> Bool = { _ in true }
    /// The end-of-trial summary, shown once.
    var trialSummary: TrialSummaryRequest?
    /// The 1.4.0 Yenilikler screen, full screen.
    var whatsNew: WhatsNewRequest?
    /// Presents last week's summary.
    var weeklySummaryPresented = false
    /// The Kilit çiçeği celebration over Bugün.
    var lockFlowerPresented = false
    /// The reminder card is up, over the result screen of the open round (or from Geliştirici).
    var reminderAskPresented = false
    /// Geliştirici: the reminder card shown from Ayarlar for a look; it counts nothing.
    var devReminderAsk = false
    /// `-devscreen shots-invite` (DevTools only): opens the invite sheet.
    var devInvite = false
    /// Geliştirici: a paywall opened for a look; sends no `paywall.*` signal of its own.
    var devPaywall: PaywallRequest?
    /// Study days at the moment the pending reminder ask came up (for `ReminderAsk.noteAsked`).
    var reminderAskStudyDays = 1
    /// The learner has studied on enough days; offer Pro once the round closes.
    var paywallMomentPending = false
    /// Bumped when the system rating prompt should appear (`ReviewAsk`).
    var reviewAskToken = 0
    /// The share moment offered on the result screen that is open (`ShareMomentPolicy`).
    var shareOffer: ShareMomentOffer?

    /// A full-screen round (Quick Review, crossword or game) is on screen.
    var roundOpen: Bool { reviewPresented || examQuizPresented || puzzle != nil || game != nil }

    /// Another sheet is up; a new one would be refused.
    var sheetShown: Bool { paywall != nil || ydsPlan != nil || devPaywall != nil || trialSummary != nil || whatsNew != nil || weeklySummaryPresented || lockFlowerPresented || reminderAskPresented || devReminderAsk }
    /// The screen on top, as a short name (crash report's `screen`).
    var currentScreen: String {
        if let paywall { return "paywall." + paywall.trigger.rawValue }
        if trialSummary != nil { return "trialSummary" }
        if whatsNew != nil { return "whatsNew" }
        if weeklySummaryPresented { return "weeklySummary" }
        if lockFlowerPresented { return "lockFlower" }
        if reminderAskPresented { return "reminderAsk" }
        if puzzle != nil { return "puzzle" }
        if let game { return "game." + game.rawValue }
        if reviewPresented { return "quickReview" }
        let path: [Route] = switch tab {
        case .today: todayPath
        case .play: playPath
        case .words: wordsPath
        case .discover: discoverPath
        case .settings: settingsPath
        }
        return "\(tab)" + (path.last.map { "." + $0.screenName } ?? "")
    }

    /// Set by `openLists`; Kelimelerim shows Listeler and clears it.
    var listsRequested = false

    struct YDSPlanRequest: Identifiable {
        /// today / mistakes / countdown / paywall
        let source: String
        var id: String { source }
    }

    struct PaywallRequest: Identifiable {
        let trigger: PaywallTrigger
        var deck: DeckID?
        var id: String { trigger.rawValue + (deck?.rawValue ?? "") }
    }

    /// Kelimelerim › Listeler, e.g. from Bugün's "Widget'ında" line.
    func openLists() {
        tab = .words
        wordsPath = []
        listsRequested = true
    }

    /// Profil, where "Öğrendiğim diller" is.
    func openLanguageSettings() {
        tab = .settings
        settingsPath = []
    }

    /// A language's page, in Kelimeler. A language that is off has none: its switch instead.
    func openLanguage(_ code: String) {
        guard learns(code) else { return openLanguageSettings() }
        tab = .words
        wordsPath = [.language(code)]
    }

    func openWord(_ id: String) {
        UsageCounter.count(.wordDetail)
        switch tab {
        case .words: wordsPath.append(.word(id))
        case .play: playPath.append(.word(id))
        case .discover: discoverPath.append(.word(id))
        default:
            tab = .today
            todayPath.append(.word(id))
        }
    }

    /// Opens a Quick Review session. Quick Review is unlimited.
    func startQuickReview(deck: DeckID? = nil) {
        UsageCounter.count(.quickReview)
        waterMode = false
        mistakesMode = false
        reviewDeck = deck
        reviewTopic = nil
        lockFlowerPresented = false
        reviewPresented = true
    }

    /// "Çalış" on a topic.
    func startTopic(_ topic: TopicRef) {
        startQuickReview()
        reviewTopic = topic
    }

    /// The garden's "Sula": a Quick Review of the thirsty plants (words whose review day has come).
    func startWatering() {
        startQuickReview()
        waterMode = true
    }

    /// Yanlışlarım: a Quick Review of the weak words, `source` is today / play / words.
    func startMistakes(source: String) {
        startQuickReview()
        mistakesMode = true
    }

    /// Opens a daily crossword (today by default).
    func openPuzzle(day: LocalDate = AppClock.system.today) {
        UsageCounter.count(.puzzle)
        puzzle = PuzzleRequest(source: .daily(day))
    }

    /// The personal puzzle. Not shown for now: it returns with Pro.
    func openPersonalPuzzle() {
        puzzle = PuzzleRequest(source: .personal)
    }

    /// The puzzle archive. Not shown for now: it returns with Pro.
    func openArchive() {
        tab = .play
        playPath.append(.puzzleArchive)
    }

    /// Opens a free game and remembers that it was played today (for the next suggestion).
    /// With the day's free rounds used up, the Pro page opens instead; `afterClosing` waits for
    /// the screen that was up to go away first.
    func openGame(_ kind: GameKind, today: LocalDate = AppClock.system.today, afterClosing: Bool = false) {
        guard !gamesLocked() else {
            game = nil
            guard afterClosing else { return showPaywall(.games) }
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                showPaywall(.games)
            }
            return
        }
        UserDefaults.standard.set(today.string, forKey: kind.playedKey)
        game = kind
    }

    /// The free game after Günün Bulmacası: the first not played today, else the first.
    func nextFreeGame(today: LocalDate = AppClock.system.today) -> GameKind {
        let played = Set(FreeGame.allCases.filter { UserDefaults.standard.string(forKey: GameKind(free: $0).playedKey) == today.string })
        return GameKind(free: FreeGame.next(playedToday: played))
    }

    func showPaywall(_ trigger: PaywallTrigger, deck: DeckID? = nil) {
        lockFlowerPresented = false
        paywall = paywallRequest(trigger, deck: deck)
    }

    /// Counts a Pro page about to open; a screen that presents its own uses this too.
    func paywallRequest(_ trigger: PaywallTrigger, deck: DeckID? = nil) -> PaywallRequest {
        UsageCounter.count(.paywallShown, signal: UsageSignal.paywallShown(trigger))
        PaywallMoment.noteShown(trigger)
        CampaignStore.paywallOpened()
        return PaywallRequest(trigger: trigger, deck: deck)
    }

    /// A shared list from Keşfet or a link.
    func openSharedList(_ id: String) {
        tab = .discover
        discoverPath = [.sharedList(id)]
    }

    /// Handles `kelime://word/<id>`, `kelime://puzzle` and `kelime://play` from widgets, `kelime://list/<id>` and
    /// the web link `…/liste.html?id=<id>` for shared lists.
    /// A link to somebody's shared word list (all of them are English).
    static func isListLink(_ url: URL) -> Bool {
        (url.scheme == "https" && url.path().hasSuffix("liste.html")) || (url.scheme == "kelime" && url.host() == "list")
    }

    /// `hasPuzzle` false (no learned language has crosswords): a puzzle link stays on Oyna.
    func handle(_ url: URL, hasPuzzle: Bool) {
        if url.scheme == "https", url.path().hasSuffix("liste.html"),
           let id = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "id" })?.value {
            openSharedList(id.lowercased())
            return
        }
        guard url.scheme == "kelime" else { return }
        let covered = roundOpen || paywall != nil
        paywall = nil
        reviewPresented = false
        lockFlowerPresented = false
        puzzle = nil
        switch url.host() {
        case "word":
            let id = url.lastPathComponent
            guard !id.isEmpty, id != "/" else { return }
            tab = .today
            guard opensWord(id) else { return }
            todayPath = [.word(id)]
        case "list":
            let id = url.lastPathComponent
            guard UUID(uuidString: id) != nil else { return }
            openSharedList(id.lowercased())
        case "puzzle", "play":
            tab = .play
            playPath = []
            if url.host() == "puzzle" && hasPuzzle { openPuzzle() }
        case "review":
            // Control Center and widget buttons: straight into a Quick Review round.
            if url.query?.contains("from=control") == true { Analytics.signal("control.quickReview") }
            tab = .today
            startQuickReview()
        case "game":
            tab = .play
            playPath = []
            if let kind = GameKind(rawValue: url.lastPathComponent) { openGame(kind, afterClosing: covered) }
        default:
            break
        }
    }
}
