import Foundation
import GRDB

/// Keys of the key-value `settings` table.
public enum SettingKey: String, CaseIterable, Sendable {
    case level
    /// The exam of the optional countdown on Bugün (a DeckID raw value, e.g. "YDS").
    case exam
    case examDate = "exam_date"
    case enabledDecks = "enabled_decks"
    case rotationInterval = "rotation_interval"
    case defaultWidgetMode = "default_widget_mode"
    case theme
    /// Words, phrases or both on the widget (`WidgetContent`).
    case widgetContent = "widget_content"
    /// When the quiz widget was last answered, seconds since 1970; the result stays a minute.
    case quizAnsweredAt = "quiz_answered_at"
    case reminderTime = "reminder_time"
    case isPro = "is_pro"
    case onboardingDone = "onboarding_done"
    case contentVersion = "content_version"
    /// `LearningLanguage`, and the language picked in Oyna when several are learned.
    case learningLanguage = "learning_language"
    case playLanguage = "play_language"
    /// "İngilizce de kalsın mı?" was answered; the card after the free words was closed.
    /// "İngilizce de kalsın mı?" has been answered.
    case languageAsked = "german_asked"
    case widgetBannerDismissed = "widget_banner_dismissed"
    /// "YYYY-MM-DD|solved|total" for today's daily puzzle; the large widget shows it.
    case dailyPuzzleSummary = "daily_puzzle_summary"
    /// Speech rate multiplier for pronunciation, e.g. "0.9".
    case speechRate = "speech_rate"
    /// Developer measurement mode: the widget gets one entry at a time and asks again at the
    /// next slot, so WidgetLog shows how often iOS really reloads it.
    case widgetProbe = "widget_probe"
    /// Course units the learner has started, comma-separated ids. Core units count as
    /// started without being listed.
    case unitsStarted = "units_started"
    /// The unit the learner is on now (Bugün's "Şu anki bölüm").
    case currentUnit = "current_unit"
    /// When the app last asked GitHub Pages for new content, seconds since 1970.
    case contentCheckedAt = "content_checked_at"
    /// The longest study streak reached, in days.
    case longestStreak = "longest_streak"
    /// The Monday of the last weekly summary the learner opened.
    case weeklySummarySeen = "weekly_summary_seen"
    /// Best Eşleştir score.
    case matchBest = "match_best"
    /// Last one-time progress reset this install went through (`ProgressReset.epoch`).
    case progressEpoch = "progress_epoch"
    /// The Monday (`YYYY-MM-DD`) of the week the archive quota counts, and the archive days the
    /// free learner opened that week, comma-separated (`ArchiveQuota`).
    case archiveWeek = "archive_week"
    case archiveOpened = "archive_opened"
    /// The last known purchase (a paid plan, not the trial), so an offline launch keeps a buyer.
    case isPurchased = "is_purchased"
    /// When the free trial ends, seconds since 1970; widgets and gates compare it to now.
    case trialEnd = "trial_end"
    /// The exam countdown Live Activity is switched on (default off, `ExamCountdownLine`).
    case examCountdownOn = "exam_countdown_on"
    /// The `yds_plan` entitlement is active (cached for the Live Activity and gates), `"1"`/`"0"`.
    case ydsPlan = "yds_plan"
    /// When the plan ends if the offering metadata moved it, seconds since 1970.
    case ydsPlanEnds = "yds_plan_ends"
    /// The effective Pro state (bought or trial) the app last acted on, `"1"` or `"0"`.
    case lastEffectivePro = "last_effective_pro"
    /// Card ids of the last Quick Review round, comma separated (next round avoids them).
    case lastReviewRound = "last_review_round"
    /// Unused since 1.4.3 (the wrong ones of the last round); kept so old rows stay valid.
    case lastReviewWrong = "last_review_wrong"
    /// Card ids of the round before the last one, comma separated (1.4.3: the last 2 rounds stay out).
    case previousReviewRound = "previous_review_round"
    /// Card ids of the last 3 Kelime Avı rounds, rounds separated by `;`, oldest first (24 ids at most).
    case wordSearchRecent = "wordsearch_recent"
    /// Cards shown in the last 3 rounds of Eşleştir, Cümle Kur and Boşluğu Doldur, same format (`GameRecent`).
    /// The version whose Yenilikler screen was shown (or skipped because the install is new): `WhatsNew`.
    case whatsNewSeen = "whats_new_seen"
    case matchRecent = "match_recent"
    case sentenceRecent = "sentence_recent"
    case gapFillRecent = "gapfill_recent"
    /// The free game rounds (`GameQuota`): whether this install is limited (decided once at the
    /// first launch of 1.5), the developer switch, and the day and count of the finished rounds.
    case gameLimit = "game_limit"
    case gameLimitDev = "game_limit_dev"
    case gameRoundsDay = "game_rounds_day"
    case gameRounds = "game_rounds"
}

struct SettingRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "settings"
    var key: String
    var value: String
}

/// Typed access to the `settings` table. Values are stored as text.
public enum Settings {
    public static func string(_ key: SettingKey, in db: Database) throws -> String? {
        try SettingRow.fetchOne(db, key: key.rawValue)?.value
    }

    public static func set(_ key: SettingKey, _ value: String?, in db: Database) throws {
        try set(key: key.rawValue, value, in: db)
    }

    /// Keys made per language (`LanguageDeck`).
    public static func string(key: String, in db: Database) throws -> String? {
        try SettingRow.fetchOne(db, key: key)?.value
    }

    public static func set(key: String, _ value: String?, in db: Database) throws {
        if let value {
            try SettingRow(key: key, value: value).save(db)
        } else {
            _ = try SettingRow.deleteOne(db, key: key)
        }
    }

    public static func int(_ key: SettingKey, in db: Database) throws -> Int? {
        try string(key, in: db).flatMap { Int($0) }
    }

    public static func set(_ key: SettingKey, _ value: Int?, in db: Database) throws {
        try set(key, value.map(String.init), in: db)
    }

    public static func bool(_ key: SettingKey, in db: Database) throws -> Bool {
        try string(key, in: db) == "1"
    }

    public static func set(_ key: SettingKey, _ value: Bool, in db: Database) throws {
        try set(key, value ? "1" : "0", in: db)
    }

    public static func date(_ key: SettingKey, in db: Database) throws -> LocalDate? {
        try string(key, in: db).flatMap(LocalDate.init(string:))
    }

    public static func set(_ key: SettingKey, _ value: LocalDate?, in db: Database) throws {
        try set(key, value?.string, in: db)
    }
}
