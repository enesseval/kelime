package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.learning.LearningLanguage
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.queries.DeckQueries
import com.enesseval.kilitkelime.core.queries.StatsQueries
import java.time.LocalDate

/** "Ne için öğreniyorsun?" (docs/V1_4_3_PLAN.md §4): the existing exam settings; null exam is "Günlük İngilizce". */
object Goal {
    const val TITLE = "İlerlemeni sana göre ayarlayalım"
    const val SUBTITLE = "Hedefini seç; kelime listeni, Bugün ekranını ve geri sayımını buna göre hazırlayalım."
    const val BUTTON = "Benim için hazırla"
    const val DATE_QUESTION = "Sınavın ne zaman?"
    /** The card for who finished onboarding before the page existed. */
    const val CARD_TITLE = "Seni daha iyi tanıyalım"
    const val CARD_SUBTITLE = "Hedefini seç, Bugün ekranını sana göre hazırlayalım."

    fun ready(exam: DeckID?): String = "Hazır! Bugün ekranın ${exam?.raw ?: "günlük İngilizce"} için ayarlandı."
    val options: List<DeckID?> = listOf<DeckID?>(null) + ExamCountdown.exams
    val YDS_DATE: LocalDate = LocalDate.of(2027, 3, 28)

    /** The line that replaces the date question while YDS sits on its own exam day (22.12). */
    fun ydsInfo(today: LocalDate): String =
        java.time.temporal.ChronoUnit.DAYS.between(today, YDS_DATE).let { days ->
            "YDS 2027/1 · 28 Mart 2027 · " + if (days <= 0) "sınav bugün" else "$days gün kaldı"
        }
    const val OTHER_DATE = "Farklı bir tarihe gireceğim"

    data class Selected(val exam: DeckID, val date: LocalDate?)

    fun label(exam: DeckID?): String = exam?.raw ?: "Günlük İngilizce"
    fun detail(exam: DeckID?): String = if (exam == null) "Kendi hızında, her gün biraz" else "Sınavına özel liste ve geri sayım"

    /** YDS comes with the next exam day; the others are picked. */
    fun defaultDate(exam: DeckID, today: LocalDate): LocalDate? = YDS_DATE.takeIf { exam == DeckID.YDS && it.isAfter(today) }

    /** The chosen exam, while it has no date or the date is not past. */
    fun current(db: SqlDb, today: LocalDate): Selected? {
        // Exams are English ones (docs/V1_5_PLAN.md §8).
        if (Learning.language(db) == LearningLanguage.DE) return null
        val exam = DeckID.fromRaw(Settings.string(db, SettingKey.EXAM))
        val date = Settings.date(db, SettingKey.EXAM_DATE)
        if (date != null && date.isBefore(today)) return null
        // A date without an exam is read as YDS (ExamCountdown.load).
        val chosen = exam ?: DeckID.YDS.takeIf { date != null } ?: return null
        return Selected(chosen, date)
    }

    fun save(exam: DeckID?, date: LocalDate?, db: SqlDb) {
        Settings.set(db, SettingKey.EXAM, exam?.raw)
        Settings.setDate(db, SettingKey.EXAM_DATE, date?.takeIf { exam != null })
    }

    /** `goal.selected`; [source] is onboarding, today or profile. */
    fun signal(exam: DeckID?, date: LocalDate?, source: String): Map<String, String> = mapOf(
        "goal" to when (exam) {
            null -> "daily"
            DeckID.YOKDIL -> "yokdil"
            else -> exam.raw.lowercase(java.util.Locale.ROOT)
        },
        "date" to if (exam != null && date != null) "set" else "none",
        "source" to source,
    )

    /** The one-time card on Bugün for who finished onboarding before the question existed. */
    fun askOnToday(db: SqlDb, today: LocalDate): Boolean =
        Settings.bool(db, SettingKey.ONBOARDING_DONE) && !Settings.bool(db, SettingKey.GOAL_ASKED) && current(db, today) == null &&
            Learning.language(db) != LearningLanguage.DE

    /** Answered or closed. */
    fun asked(db: SqlDb) = Settings.setBool(db, SettingKey.GOAL_ASKED, true)

    /** Bugün's exam card, for everyone with an exam goal. [plan] (the daily target) needs a date. */
    data class Today(val exam: DeckID, val daysLeft: Int?, val total: Int, val learned: Int, val plan: ExamPlanStatus?) {
        val title: String
            get() = when (daysLeft) {
                null -> "${exam.raw} listesi"
                0 -> "${exam.raw} bugün"
                else -> "${ExamCountdownLine.toExam(exam)} $daysLeft gün"
            }
        val line: String get() = "Listede $total kelime · öğrendiğin $learned"
    }

    fun today(db: SqlDb, clock: AppClock): Today? {
        val goal = current(db, clock.today) ?: return null
        val progress = DeckQueries.progress(db).firstOrNull { it.deck == goal.exam }
        return Today(
            goal.exam, StatsQueries.daysUntilExam(goal.date, clock), progress?.total ?: 0, progress?.learned ?: 0, ExamPlan.status(db, clock),
        )
    }
}
