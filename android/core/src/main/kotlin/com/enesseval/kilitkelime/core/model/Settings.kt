package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.dates.LocalDates
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.stringOrNull
import java.time.LocalDate

/** Keys of the key-value `settings` table (same keys as iOS). */
enum class SettingKey(val key: String) {
    LEVEL("level"),
    EXAM("exam"),
    EXAM_DATE("exam_date"),
    ENABLED_DECKS("enabled_decks"),
    ROTATION_INTERVAL("rotation_interval"),
    DEFAULT_WIDGET_MODE("default_widget_mode"),
    THEME("theme"),
    WIDGET_CONTENT("widget_content"),
    /** When the quiz widget was last answered, seconds since 1970. */
    QUIZ_ANSWERED_AT("quiz_answered_at"),
    REMINDER_TIME("reminder_time"),
    IS_PRO("is_pro"),
    ONBOARDING_DONE("onboarding_done"),
    CONTENT_VERSION("content_version"),
    LEARNING_LANGUAGE("learningLanguage"), GAME_LANGUAGE("gameLanguage"),
    WIDGET_BANNER_DISMISSED("widget_banner_dismissed"),
    DAILY_PUZZLE_SUMMARY("daily_puzzle_summary"),
    SPEECH_RATE("speech_rate"),
    WIDGET_PROBE("widget_probe"),
    UNITS_STARTED("units_started"),
    CURRENT_UNIT("current_unit"),
    CONTENT_CHECKED_AT("content_checked_at"),
    PROGRESS_EPOCH("progress_epoch"),
    /** 1.1: the longest streak so far. */
    LONGEST_STREAK("longest_streak"),
    /** 1.1: best Eşleştir score. */
    MATCH_BEST("match_best"),
    /** 1.2: a store purchase (the entitlement). `IS_PRO` is purchase or running free trial. */
    PURCHASED("purchased"),
    /** 1.2: the free trial (docs/V1_2_PLAN.md §2): start and latest time seen, epoch ms; summary and end-signal flags. */
    TRIAL_START("trial_start"),
    TRIAL_SEEN("trial_seen"),
    /** 1.4: a new key. Up to 1.3.1 "trial_summary_shown" was set even when the page never opened. */
    TRIAL_SUMMARY_SHOWN("trial_summary_seen"),
    TRIAL_ENDED_SENT("trial_ended_sent"),
    /** 1.5: a new install's first launch, epoch ms. */
    FIRST_OPEN("first_open"),
    /** 1.2: what the trial used, for the summary page. */
    TRIAL_ARCHIVE_DAYS("trial_archive_days"),
    TRIAL_PERSONAL("trial_personal"),
    /** 1.2: free archive puzzles opened this week: "monday|day,day". */
    ARCHIVE_QUOTA("archive_quota"),
    /** The last Quick Review round's card ids (comma separated), and the ones answered wrong in it. */
    REVIEW_LAST_ROUND("review_last_round"),
    REVIEW_LAST_WRONG("review_last_wrong"),
    /** The round before the last one (§10.2: the last two rounds' words are not taken again). */
    REVIEW_PREV_ROUND("review_prev_round"),
    /** The automatic rating request: how often, when last, and whether the learner used the row (docs/SYNC.md, 2026-11-18). */
    REVIEW_PROMPT_COUNT("review_prompt_count"),
    REVIEW_PROMPT_LAST("review_prompt_last"),
    REVIEW_ROW_TAPPED("review_row_tapped"),
    /** 1.4: the garden's theme. */
    GARDEN_THEME("garden_theme"),
    /** 1.4: the words of the last Kelime Avı rounds. */
    WORDSEARCH_RECENT("wordsearch_recent"),
    /** 1.4 §9.1: the cards shown in the last rounds of Eşleştir, Cümle Kur and Boşluğu Doldur. */
    /** 1.4 §10: the version whose "Yenilikler" pages were shown (or skipped by a new install). */
    WHATS_NEW_SEEN("whats_new_seen"),
    WHATS_NEW_GERMAN_SEEN("whats_new_german_seen"),
    MATCH_RECENT("match_recent"),
    SENTENCE_RECENT("sentence_recent"),
    GAPFILL_RECENT("gapfill_recent"),
    /** 1.4.3: the "Paylaşım önerileri" switch ("0" = off) and what the share rules remember (JSON). */
    SHARE_SUGGESTIONS("share_suggestions"),
    SHARE_STATE("share_state"),
    /** 1.4.3 §4–5: the goal question was answered or closed, the day its card was last shown, and `heard_from`. */
    GOAL_ASKED("goal_asked"),
    GOAL_CARD_DAY("goal_card_day"),
    HEARD_FROM("heard_from"),
    /** 1.4.3 §6: from which day answers count, the crossword hints, and the free-limit line. */
    MISTAKES_SINCE("mistakes_since"),
    MISTAKE_HINTS("mistake_hints"),
    MISTAKES_CAP_SHOWN("mistakes_cap_shown"),
    /** 1.4.3 §7: a lifetime purchase, the day the banner was closed, "Kampanya bildirimleri" ("0" = off). */
    LIFETIME_OWNER("lifetime_owner"),
    CAMPAIGN_BANNER_DISMISSED("campaign_banner_dismissed"),
    CAMPAIGN_NOTIFICATIONS("campaign_notifications"),
    /** 1.4.3 §8: the YDS plan (owned, an `ends` from the store, the after-exam card) and the mini exam's results. */
    YDS_PLAN_OWNED("yds_plan_owned"),
    YDS_PLAN_ENDS("yds_plan_ends"),
    YDS_PLAN_AFTER_SEEN("yds_plan_after_seen"),
    EXAM_QUIZ_RESULTS("exam_quiz_results"),
    /** 1.5 §11: who the daily game limit is for, the day's finished rounds, and the day its signal went. */
    FREE_GAMES_RULE("free_games_rule"),
    FREE_GAMES_DAY("free_games_day"),
    FREE_GAMES_LIMIT_SENT("free_games_limit_sent"),
}

/** Typed access to the `settings` table. Values are stored as text. */
object Settings {
    fun string(db: SqlDb, key: SettingKey): String? = string(db, key.key)

    /** A key made from a language's code (`freeCount_de`). */
    fun string(db: SqlDb, key: String): String? =
        db.stringOrNull("SELECT value FROM settings WHERE key = ?", listOf(key))

    fun set(db: SqlDb, key: SettingKey, value: String?) = set(db, key.key, value)

    fun set(db: SqlDb, key: String, value: String?) {
        if (value != null) {
            db.execute("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)", listOf(key, value))
        } else {
            db.execute("DELETE FROM settings WHERE key = ?", listOf(key))
        }
    }

    fun int(db: SqlDb, key: SettingKey): Int? = string(db, key)?.toIntOrNull()
    fun setInt(db: SqlDb, key: SettingKey, value: Int?) = set(db, key, value?.toString())

    fun bool(db: SqlDb, key: SettingKey): Boolean = string(db, key) == "1"
    fun setBool(db: SqlDb, key: SettingKey, value: Boolean) = set(db, key, if (value) "1" else "0")

    fun date(db: SqlDb, key: SettingKey): LocalDate? = string(db, key)?.let(LocalDates::parse)
    fun setDate(db: SqlDb, key: SettingKey, value: LocalDate?) = set(db, key, value?.toString())
}
