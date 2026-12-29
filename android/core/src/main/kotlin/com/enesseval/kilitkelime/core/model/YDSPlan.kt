package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.learning.LearningLanguage
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.dates.daysSince
import com.enesseval.kilitkelime.core.db.SqlDb
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.OffsetDateTime
import java.time.ZoneId

/**
 * YDS Hazırlık Planı (docs/V1_4_3_PLAN.md §8): a one-time purchase that is not Pro. It opens the YDS
 * daily plan, the YDS countdown, the whole of "Yanlışlarım" and the weekly mini exam, until the exam day.
 */
object YDSPlan {
    const val PRODUCT = "yds.plan.2027a"
    const val ENTITLEMENT = "yds_plan"
    const val OFFERING = "ydsplan"
    val EXAM_DAY: LocalDate = LocalDate.of(2027, 3, 28)
    private val ISTANBUL: ZoneId = ZoneId.of("Europe/Istanbul")
    private val DEFAULT_END: Instant = LocalDateTime.of(2027, 3, 28, 23, 59).atZone(ISTANBUL).toInstant()

    const val LOCKED_LINE = "Günlük plan ve mini deneme"
    fun paywallLink(price: String) = "Yalnız YDS'ye mi hazırlanıyorsun? YDS planına bak · $price"
    const val TITLE = "YDS'ye kadar senin planın"
    val ITEMS = listOf(
        "Sınav tarihine göre günlük kelime planı", "Kilit ekranında YDS geri sayımı",
        "Her hafta 20 soruluk mini deneme", "Zorlandığın kelimelerin hepsini tekrar",
    )
    const val BUTTON = "Planımı başlat"
    const val ALL_PRO = "Tüm Pro özelliklerini gör"
    const val LEGAL = "Tek seferlik ödemedir, abonelik değildir. Plan 28 Mart 2027 YDS gününde sona erer."
    const val BOUGHT_TOAST = "Planın hazır! YDS'ye kadar seninleyiz."
    const val PROFILE_ROW = "YDS Hazırlık Planı · 28 Mart 2027'ye kadar"
    const val AFTER_TITLE = "Emeğine sağlık!"
    const val AFTER_BUTTON = "Pro'ya bak"

    fun afterText(learned: Int) = "YDS bitti; öğrendiğin $learned kelime seninle. Kilit ekranında her gün İngilizce için Pro'ya göz at."
    fun priceLine(price: String) = "$price · tek seferlik · 28 Mart 2027'ye kadar"
    /** The sheet's big line: "YDS'ye 96 gün". */
    fun headline(today: LocalDate): String {
        val days = EXAM_DAY.daysSince(today)
        return if (days <= 0) "YDS bugün" else "YDS'ye $days gün"
    }

    fun subtitle(today: LocalDate): String {
        val days = EXAM_DAY.daysSince(today)
        return if (days <= 0) "Sınav bugün." else "Sınava $days gün var. Her gün ne çalışacağını senin için ayarlayalım."
    }

    /** The end of the plan; the offering's metadata `ends` wins when it is there. */
    fun ends(db: SqlDb): Instant = Settings.string(db, SettingKey.YDS_PLAN_ENDS)
        ?.let { runCatching { OffsetDateTime.parse(it).toInstant() }.getOrNull() } ?: DEFAULT_END

    fun running(db: SqlDb, now: Instant): Boolean = now.isBefore(ends(db))

    /** The plan is owned and the exam is still ahead. */
    fun active(db: SqlDb, now: Instant): Boolean = Settings.bool(db, SettingKey.YDS_PLAN_OWNED) && running(db, now)

    /** The exam plan, its countdown line included: Pro for every exam, the plan for YDS only. */
    fun opensExam(db: SqlDb, now: Instant, isPro: Boolean, exam: DeckID?): Boolean = isPro || (exam == DeckID.YDS && active(db, now))

    /** Offered only to who studies for YDS and has neither Pro (trial included) nor the plan. */
    fun sellable(db: SqlDb, now: Instant, isPro: Boolean, exam: DeckID?): Boolean =
        !isPro && exam == DeckID.YDS && running(db, now) && !Settings.bool(db, SettingKey.YDS_PLAN_OWNED)

    /** After the purchase the goal is YDS with the exam's date (§8.3). */
    fun adoptGoal(db: SqlDb, today: LocalDate) {
        val goal = Goal.current(db, today)
        if (goal?.exam != DeckID.YDS || goal.date == null) Goal.save(DeckID.YDS, EXAM_DAY, db)
        Goal.asked(db)
    }

    /** The one-time card after the exam, for a plan owner without Pro (§8.5). */
    fun afterExamDue(db: SqlDb, now: Instant, isPro: Boolean): Boolean =
        !isPro && Learning.language(db) != LearningLanguage.DE && Settings.bool(db, SettingKey.YDS_PLAN_OWNED) && !running(db, now) && !Settings.bool(db, SettingKey.YDS_PLAN_AFTER_SEEN)

    fun afterExamSeen(db: SqlDb) = Settings.setBool(db, SettingKey.YDS_PLAN_AFTER_SEEN, true)
}
