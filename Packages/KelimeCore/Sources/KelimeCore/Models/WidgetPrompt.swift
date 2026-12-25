import Foundation

/// The "Kelimeler kilit ekranına gelmiyor" card on Bugün (docs/SYNC.md, 1.4.4 ekleri): for learners
/// without a widget, on at most two separate days.
public enum WidgetPrompt {
    /// What the device remembers about the card. The old `widget_banner_dismissed` setting is not read.
    public struct State: Codable, Equatable, Sendable {
        /// The days the card was on screen, two at most.
        public var shownDays: [LocalDate]
        /// The day of the last ×; the card is away for that day.
        public var dismissedOn: LocalDate?
        /// "Ekledim" was tapped: never again, even when no widget is found.
        public var added: Bool

        public init(shownDays: [LocalDate] = [], dismissedOn: LocalDate? = nil, added: Bool = false) {
            self.shownDays = shownDays
            self.dismissedOn = dismissedOn
            self.added = added
        }
    }

    public static let maxDays = 2
    /// The second day is at least this many days after the first.
    public static let gapDays = 2

    /// `widgetPresent` nil (WidgetKit has not answered) draws nothing.
    public static func isVisible(widgetPresent: Bool?, onboardingDone: Bool, state: State, today: LocalDate) -> Bool {
        guard widgetPresent == false, onboardingDone, !state.added, state.dismissedOn != today else { return false }
        if state.shownDays.contains(today) { return true }
        guard state.shownDays.count < maxDays, let first = state.shownDays.first else { return state.shownDays.isEmpty }
        return today.days(since: first) >= gapDays
    }

    /// The state after the card was on screen `today`; unchanged when the day is already counted.
    public static func noteShown(_ state: State, on today: LocalDate) -> State {
        guard !state.shownDays.contains(today), state.shownDays.count < maxDays else { return state }
        var next = state
        next.shownDays.append(today)
        return next
    }

    // MARK: Texts

    public static let title = "Kelimeler kilit ekranına gelmiyor"
    public static let text = "Uygulamadan tam verim almak için widget'ı ekle. 30 saniye sürer, bahçene de özel bir çiçek gelir."
    public static let button = "Ekle"
    public static let installed = "Ekli"
    public static let notInstalled = "Ekli değil"
}

/// Kilit çiçeği: the garden's reward for adding the widget. Earned once, kept when the widget is removed.
public enum LockFlower {
    public struct State: Codable, Equatable, Sendable {
        public var earned: Bool
        /// The celebration sheet was on screen.
        public var celebrated: Bool

        public init(earned: Bool = false, celebrated: Bool = false) {
            self.earned = earned
            self.celebrated = celebrated
        }
    }

    /// The new state when this answer earns the flower (the first time a widget is found), else nil.
    public static func earning(_ state: State, widgetPresent: Bool?) -> State? {
        guard widgetPresent == true, !state.earned else { return nil }
        var next = state
        next.earned = true
        return next
    }

    /// The celebration is still to be shown, and nothing else is on screen.
    public static func celebrationDue(_ state: State, screenFree: Bool) -> Bool {
        state.earned && !state.celebrated && screenFree
    }

    /// Stands in for a card id in the garden's layout.
    public static let spotID = "lock-flower"
    public static let assetName = "garden_plant_lock"
    public static let name = "Kilit çiçeği"
    public static let sheetTitle = "Bahçene Kilit çiçeği geldi"
    public static let sheetText = "Widget'ı eklediğin için. Bu çiçek hiç susamaz."
    public static let gardenButton = "Bahçeme git"
    public static let closeButton = "Kapat"
    public static let tapLine = "Kilit çiçeği · Widget'ı eklediğin için"
}

/// One place in the garden: the reward flower or a word's plant.
public enum GardenSpot: Equatable, Sendable, Identifiable {
    case lockFlower
    case plant(Plant)

    public var id: String {
        switch self {
        case .lockFlower: LockFlower.spotID
        case .plant(let plant): plant.cardID
        }
    }
}

extension Garden {
    /// What the garden draws, in slot order: the Kilit çiçeği takes the first slot and the plants move
    /// one along. `limit` (the share image) counts the flower too. Counts and watering use `plants` only.
    public static func spots(_ plants: [Plant], lockFlower: Bool, limit: Int? = nil) -> [GardenSpot] {
        let all = (lockFlower ? [GardenSpot.lockFlower] : []) + plants.map(GardenSpot.plant)
        return limit.map { Array(all.prefix($0)) } ?? all
    }
}
