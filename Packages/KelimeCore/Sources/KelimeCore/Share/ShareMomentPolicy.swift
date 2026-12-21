import Foundation

/// A moment of pride where the app offers to share (docs/V1_4_3_PLAN.md §2). The order of the
/// cases is the priority order when more than one holds on the same screen.
public enum ShareMoment: String, Codable, CaseIterable, Sendable {
    case streak, listDone, exam, words, weekly, puzzle, round

    /// Moments that repeat: at most one per 7 days for the same kind.
    var isRepeating: Bool { self == .weekly || self == .puzzle || self == .round }
}

/// What the result screen that is opening knows. A nil field means "not this screen".
public struct ShareMomentFacts: Sendable, Equatable {
    /// Streak length, only on the day's first counted study.
    public var streakDays: Int?
    /// An own list (not imported) with its word count and how many are learned.
    public var list: (id: String, name: String, total: Int, learned: Int)?
    /// The selected exam list (YDS until the goal picker exists) and the words learned in it.
    public var exam: (name: String, learned: Int)?
    /// All words learned.
    public var totalLearned: Int?
    /// The weekly summary: study days and new words that week.
    public var weekly: (studyDays: Int, newWords: Int)?
    /// The daily puzzle was solved without hints.
    public var puzzleNoHints = false
    /// A round of this many words, all correct (Quick Review or a game).
    public var roundWords: Int?

    public init(streakDays: Int? = nil, list: (id: String, name: String, total: Int, learned: Int)? = nil,
                exam: (name: String, learned: Int)? = nil, totalLearned: Int? = nil,
                weekly: (studyDays: Int, newWords: Int)? = nil, puzzleNoHints: Bool = false, roundWords: Int? = nil) {
        self.streakDays = streakDays
        self.list = list
        self.exam = exam
        self.totalLearned = totalLearned
        self.weekly = weekly
        self.puzzleNoHints = puzzleNoHints
        self.roundWords = roundWords
    }

    public static func == (a: Self, b: Self) -> Bool {
        a.streakDays == b.streakDays && a.list?.id == b.list?.id && a.list?.total == b.list?.total
            && a.list?.learned == b.list?.learned && a.exam?.name == b.exam?.name && a.exam?.learned == b.exam?.learned
            && a.totalLearned == b.totalLearned && a.weekly?.studyDays == b.weekly?.studyDays
            && a.weekly?.newWords == b.weekly?.newWords && a.puzzleNoHints == b.puzzleNoHints && a.roundWords == b.roundWords
    }
}

/// The offer the policy picked: what to say and what to draw.
public struct ShareMomentOffer: Sendable, Equatable {
    public var moment: ShareMoment
    /// Once-ever key of a threshold or list; empty for repeating moments.
    public var key: String
    /// The number in the title: streak days, words, exam words, list words, new words, round words.
    public var number: Int
    /// List name or exam name.
    public var name: String?
    /// Puzzle time, e.g. "3:12", filled in by the screen.
    public var time: String?

    public init(moment: ShareMoment, key: String = "", number: Int = 0, name: String? = nil, time: String? = nil) {
        self.moment = moment
        self.key = key
        self.number = number
        self.name = name
        self.time = time
    }

    /// Card title (§2.4).
    public var title: String {
        switch moment {
        case .streak: "\(number) günlük seri!"
        case .listDone: "\(name ?? "") listesini bitirdin"
        case .exam: "\(name ?? "") listesinden \(number) kelime"
        case .words: "\(number) kelimeye ulaştın"
        case .weekly: "Bu hafta \(number) kelime öğrendin"
        case .puzzle: "İpucusuz çözdün · \(time ?? "")"
        case .round: "\(number)/\(number), hepsi doğru"
        }
    }

    /// Summary line of the share text (§2.4).
    public var summary: String {
        switch moment {
        case .streak: "\(number) gündür her gün İngilizce çalışıyorum."
        case .listDone: "\(name ?? "") listemdeki \(number) kelimenin hepsini öğrendim."
        case .exam: "\(name ?? "") listesinden \(number) kelime öğrendim."
        case .words: "\(number) İngilizce kelime öğrendim."
        case .weekly: "Bu hafta \(number) yeni İngilizce kelime öğrendim."
        case .puzzle: "Günün bulmacasını ipucusuz çözdüm."
        case .round: "\(number) kelimelik turu hatasız bitirdim."
        }
    }

    public static let subtitle = "Bir arkadaşına göster, o da kilit ekranında öğrensin."
}

/// Persisted counters and dates of the policy.
public struct ShareMomentState: Codable, Equatable, Sendable {
    /// Days a prompt was shown (kept for the last 7 days).
    public var promptDays: [LocalDate] = []
    /// "Şimdi değil" or cancelled share sheets in a row; a completed share resets it.
    public var dismissals = 0
    /// Last quiet day after 3 dismissals in a row (decline day + 14); asks resume the day after.
    public var silentUntil: LocalDate?
    /// Thresholds and lists already asked or passed.
    public var consumed: Set<String> = []
    /// The last day a repeating moment was shown.
    public var lastShown: [String: LocalDate] = [:]

    public init() {}

    public func promptedToday(_ today: LocalDate) -> Bool { promptDays.contains(today) }
}

/// Pure rules for when to offer sharing: dates, counters and the setting go in, a moment comes out.
public enum ShareMomentPolicy {
    public static let streakThresholds = [3, 7, 14, 30, 50, 100, 200, 365]
    public static let examThresholds = [50, 100, 250, 500, 750, 1000]
    public static let wordThresholds = [50, 100, 250, 500, 1000, 1500, 2000]
    public static let minListWords = 10
    public static let weeklyMinDays = 3
    public static let weeklyMinWords = 10
    public static let roundMinWords = 10
    public static let quietDays = 2
    public static let maxPerWeek = 3
    public static let windowDays = 7
    public static let repeatDays = 7
    public static let dismissalsToSilence = 3
    public static let silenceDays = 14

    public struct Context: Sendable {
        public var today: LocalDate
        public var installDay: LocalDate
        public var inOnboarding: Bool
        public var enabled: Bool
        public var paywallShownToday: Bool
        public var ratingShownToday: Bool

        public init(today: LocalDate, installDay: LocalDate, inOnboarding: Bool = false, enabled: Bool = true,
                    paywallShownToday: Bool = false, ratingShownToday: Bool = false) {
            self.today = today
            self.installDay = installDay
            self.inOnboarding = inOnboarding
            self.enabled = enabled
            self.paywallShownToday = paywallShownToday
            self.ratingShownToday = ratingShownToday
        }
    }

    /// The highest threshold that `value` has reached.
    static func reached(_ value: Int, in thresholds: [Int]) -> Int? { thresholds.last { $0 <= value } }

    /// The moments that hold for `facts`, in priority order, that have not been used up.
    static func candidates(_ facts: ShareMomentFacts, state: ShareMomentState, today: LocalDate) -> [ShareMomentOffer] {
        var found: [ShareMomentOffer] = []
        func threshold(_ moment: ShareMoment, _ prefix: String, _ value: Int?, _ list: [Int], name: String? = nil) {
            guard let value, let hit = reached(value, in: list) else { return }
            let key = "\(prefix).\(hit)"
            if !state.consumed.contains(key) { found.append(ShareMomentOffer(moment: moment, key: key, number: hit, name: name)) }
        }
        func repeating(_ moment: ShareMoment, number: Int) {
            if let last = state.lastShown[moment.rawValue], today.days(since: last) < repeatDays { return }
            found.append(ShareMomentOffer(moment: moment, number: number))
        }
        threshold(.streak, "streak", facts.streakDays, streakThresholds)
        if let list = facts.list, list.total >= minListWords, list.learned >= list.total {
            let key = "list.\(list.id)"
            if !state.consumed.contains(key) { found.append(ShareMomentOffer(moment: .listDone, key: key, number: list.total, name: list.name)) }
        }
        if let exam = facts.exam { threshold(.exam, "exam.\(exam.name)", exam.learned, examThresholds, name: exam.name) }
        threshold(.words, "words", facts.totalLearned, wordThresholds)
        if let weekly = facts.weekly, weekly.studyDays >= weeklyMinDays, weekly.newWords >= weeklyMinWords {
            repeating(.weekly, number: weekly.newWords)
        }
        if facts.puzzleNoHints { repeating(.puzzle, number: 0) }
        if let words = facts.roundWords, words >= roundMinWords { repeating(.round, number: words) }
        return found
    }

    /// Picks the moment to offer on the screen that is opening, or nil. A shown offer is written
    /// into `state`. Thresholds that held but were not shown because of a limit or a higher
    /// moment are used up too: they are not asked later. Nothing is used up on the install day
    /// and the next one, in onboarding or with the setting off.
    public static func evaluate(_ facts: ShareMomentFacts, context: Context, state: inout ShareMomentState) -> ShareMomentOffer? {
        guard context.enabled, !context.inOnboarding,
              context.today.days(since: context.installDay) >= quietDays else { return nil }
        let today = context.today
        let all = candidates(facts, state: state, today: today)
        guard let first = all.first else { return nil }
        for offer in all where !offer.key.isEmpty { state.consumed.insert(offer.key) }
        state.promptDays = state.promptDays.filter { today.days(since: $0) < windowDays }
        if state.promptedToday(today) || state.promptDays.count >= maxPerWeek
            || context.paywallShownToday || context.ratingShownToday { return nil }
        if let until = state.silentUntil, today <= until { return nil }
        state.promptDays.append(today)
        if first.moment.isRepeating { state.lastShown[first.moment.rawValue] = today }
        return first
    }

    /// "Şimdi değil" or a cancelled share sheet. Three in a row start the quiet period.
    public static func noteDismissed(_ state: inout ShareMomentState, today: LocalDate) {
        state.dismissals += 1
        if state.dismissals >= dismissalsToSilence { state.silentUntil = today.adding(days: silenceDays) }
    }

    /// A finished share resets the counter.
    public static func noteCompleted(_ state: inout ShareMomentState) {
        state.dismissals = 0
    }
}

/// The download link and share text (§2.4, §2.6).
public enum ShareLinkBuilder {
    public static let base = "https://enesseval.github.io/kelime/indir.html"
    public static let platform = "ios"
    public static let pitch = "Kilit Kelime ile kilit ekranında her gün İngilizce:"

    /// `source` is a moment name or a manual source (word, profile, list, weekly, puzzle, round);
    /// only `[a-z]`, 16 characters at most.
    /// `code` is the user's invite code; `r` is added only when there is one.
    public static func link(source: String, code: String? = nil, platform: String = platform) -> String {
        let clean = String(source.lowercased().filter { $0 >= "a" && $0 <= "z" }.prefix(16))
        let r = code.map(InviteCode.normalize).flatMap { InviteCode.isValid($0) ? "&r=\($0)" : nil } ?? ""
        return "\(base)?k=\(clean)\(r)&p=\(platform)"
    }

    /// Summary, a space, the pitch and the link.
    public static func text(summary: String, source: String, code: String? = nil) -> String {
        "\(summary) \(pitch) \(link(source: source, code: code))"
    }
}
