package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.review.ShareCandidate
import com.enesseval.kilitkelime.core.review.ShareMoment
import com.enesseval.kilitkelime.core.review.ShareMomentPolicy
import com.enesseval.kilitkelime.core.review.ShareProgress
import com.enesseval.kilitkelime.core.review.ShareSnapshot
import com.enesseval.kilitkelime.core.review.ShareState
import com.enesseval.kilitkelime.core.review.ShareTexts
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** The share moments, docs/V1_4_3_PLAN.md §2.9 (same scenarios on both platforms). */
class ShareMomentTest {
    private val install = LocalDate.of(2026, 12, 1)
    private val today = LocalDate.of(2026, 12, 20)
    private val streak3 = ShareCandidate(ShareMoment.STREAK, 3)
    private val streak7 = ShareCandidate(ShareMoment.STREAK, 7)
    private val words100 = ShareCandidate(ShareMoment.WORDS, 100)
    private val round = ShareCandidate(ShareMoment.ROUND, 10)

    private fun decide(
        candidate: ShareCandidate, day: LocalDate = today, state: ShareState = ShareState(),
        enabled: Boolean = true, paywall: Boolean = false, rating: Boolean = false,
    ) = ShareMomentPolicy.decide(listOf(candidate), state, ShareMomentPolicy.Context(day, install, enabled, paywall, rating))

    @Test fun notOnTheInstallDayOrTheNext() {
        assertNull(decide(streak3, install).ask)
        assertNull(decide(streak3, install.plusDays(1)).ask)
        assertEquals(streak3, decide(streak3, install.plusDays(2)).ask)
    }

    @Test fun oneADayThreeAWeek() {
        val first = decide(streak3)
        assertNull(decide(words100, state = first.state).ask)
        var state = first.state
        state = decide(words100, today.plusDays(1), state).state
        state = decide(round, today.plusDays(2), state).state
        assertNull(decide(streak7, today.plusDays(3), state).ask)
        assertEquals(streak7, decide(streak7, today.plusDays(7), state).ask)
    }

    @Test fun paywallOrRatingToday() {
        assertNull(decide(streak3, paywall = true).ask)
        assertNull(decide(streak3, rating = true).ask)
        // The app holds the `moment` paywall and the rating request back on this.
        assertEquals(true, decide(streak3).state.askedOn(today))
    }

    @Test fun threeDeclinesQuietForAFortnight() {
        var state = ShareState()
        repeat(3) { state = ShareMomentPolicy.declined(state, today) }
        for (i in 1..14) assertNull(decide(round, today.plusDays(i.toLong()), state).ask)
        assertEquals(round, decide(round, today.plusDays(15), state).ask)
        var two = ShareMomentPolicy.declined(ShareMomentPolicy.declined(ShareState(), today), today)
        two = ShareMomentPolicy.completed(two)
        assertEquals(0, two.declines)
        assertNull(ShareMomentPolicy.declined(two, today).quietThrough)
    }

    @Test fun priorityAndAPassedThresholdStaysPassed() {
        val context = ShareMomentPolicy.Context(today, install)
        val both = ShareMomentPolicy.decide(listOf(words100, streak7), ShareState(), context)
        assertEquals(streak7, both.ask)
        assertNull(decide(words100, today.plusDays(10), both.state).ask)
        // Also used up when nothing may be asked.
        val blocked = decide(words100, paywall = true)
        assertNull(decide(words100, today.plusDays(1), blocked.state).ask)
    }

    @Test fun roundOnceAWeek() {
        val state = decide(round).state
        assertNull(decide(round, today.plusDays(6), state).ask)
        assertEquals(round, decide(round, today.plusDays(7), state).ask)
    }

    @Test fun switchedOff() {
        for (moment in ShareMoment.entries) assertNull(decide(ShareCandidate(moment, 100), enabled = false).ask)
    }

    @Test fun linkAndTexts() {
        assertEquals("https://enesseval.github.io/kelime/indir.html?k=listdone&p=android", ShareTexts.link("listDone"))
        assertEquals(
            "7 gündür her gün İngilizce çalışıyorum. Kilit Kelime ile kilit ekranında her gün İngilizce: " +
                "https://enesseval.github.io/kelime/indir.html?k=streak&p=android",
            ShareTexts.text(streak7),
        )
        assertEquals("İpucusuz çözdün · 3:12", ShareTexts.title(ShareCandidate(ShareMoment.PUZZLE, name = "3:12")))
        assertEquals("12/12, hepsi doğru", ShareTexts.title(ShareCandidate(ShareMoment.ROUND, 12)))
        val list = ShareCandidate(ShareMoment.LIST_DONE, 12, "Uzun mu uzun bir liste adı daha", "1")
        assertEquals("Uzun mu uzun bir liste a… tamam", ShareTexts.milestone(list)!!.line)
        assertEquals("YDS kelimesi öğrendim", ShareTexts.milestone(ShareCandidate(ShareMoment.EXAM, 50, "YDS"))!!.line)
    }

    @Test fun candidatesFromTwoSnapshots() {
        val before = ShareSnapshot(streak = 6, learned = 99, exam = "YDS", examLearned = 49)
        val after = ShareSnapshot(streak = 7, studiedToday = true, learned = 101, exam = "YDS", examLearned = 50, doneLists = mapOf("a" to ("İş" to 12)))
        assertEquals(
            listOf(ShareMoment.STREAK, ShareMoment.LIST_DONE, ShareMoment.EXAM, ShareMoment.WORDS),
            ShareProgress.candidates(before, after).map { it.moment },
        )
        assertEquals(emptyList<ShareCandidate>(), ShareProgress.candidates(after, after))
        assertEquals(10, ShareProgress.round(10, 10)?.value)
        assertNull(ShareProgress.round(9, 9))
        assertNull(ShareProgress.round(11, 12))
    }

    @Test fun targetsAndReferrer() {
        assertEquals("whatsapp", ShareTexts.target("com.whatsapp.w4b"))
        assertEquals("copy", ShareTexts.target("android", "com.android.internal.app.CopyToClipboardActivity"))
        assertEquals("other", ShareTexts.target("com.example"))
        assertEquals(mapOf("source" to "kilitkelime", "campaign" to "word"), ShareTexts.referrer("utm_source=kilitkelime&utm_medium=share&utm_campaign=word"))
        assertNull(ShareTexts.referrer("utm_source=google-play&utm_medium=organic"))
    }
}
