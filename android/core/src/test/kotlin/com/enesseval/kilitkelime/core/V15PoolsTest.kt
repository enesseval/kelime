package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.content.Curriculum
import com.enesseval.kilitkelime.core.crossword.PersonalPuzzle
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.ExamQuiz
import com.enesseval.kilitkelime.core.games.GameWords
import com.enesseval.kilitkelime.core.games.GapFill
import com.enesseval.kilitkelime.core.games.WordHunt
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.Mistakes
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.learning.WidgetQueue
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.FreeTrial
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.ProEntitlement
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.queries.StatsQueries
import com.enesseval.kilitkelime.core.review.PlacementTest
import com.enesseval.kilitkelime.core.review.QuickReview
import com.enesseval.kilitkelime.core.widgets.WidgetTimelineBuilder
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant
import java.time.ZoneOffset

/** docs/V1_5_PLAN.md §7: every pool with the bundled English content next to German words. All German here is made up. */
class V15PoolsTest {
    @org.junit.After fun englishAgain() { com.enesseval.kilitkelime.core.review.ShareTexts.language = com.enesseval.kilitkelime.core.model.Languages.english }

    private val now = Instant.ofEpochSecond(1_800_000_000)
    private val clock = AppClock.fixed(now, ZoneOffset.UTC)
    private val today = clock.today

    /** 40 verbs and 20 nouns at A1, each with an example that holds the word. */
    private val german = """{"contentVersion":1,"freeCount":20,"cards":[""" + (0 until 60).joinToString(",") { i ->
        val word = "${('b' + i / 20)}${('a' + i % 20)}zen"
        val noun = i % 3 == 0
        """{"id":"de-a1-$i","word":"$word","pos":"${if (noun) "n" else "v"}","level":"A1",""" +
            (if (noun) """"article":"${listOf("der", "die", "das")[i % 9 / 3]}",""" else "") +
            """"tr":["uydurma$i"],"example_en":"Wir $word heute sehr gern zusammen.","example_tr":"Cümle $i."}"""
    } + "]}"

    private fun db(codes: Set<String> = setOf("en")) = TestSupport.bundled(
        Preferences(level = CEFRLevel.A1, enabledDecks = listOf(DeckID.A1, DeckID.YDS)),
    ).also { db ->
        LanguageImporter.importIfNeeded(Languages.german, german, db)
        Learning.set(codes, db)
    }

    /** Every German word studied yesterday, got wrong, starred: the most tempting cards there can be. */
    private fun temptWithGerman(db: JdbcSqlDb) {
        for (i in 0 until 60) {
            db.execute("INSERT INTO card_state (card_id, state, favorite, times_shown, score, last_answered_on) VALUES (?, 'struggling', 1, 1, -5, ?)", listOf("de-a1-$i", today.minusDays(1).toString()))
            db.execute("INSERT INTO review_log (card_id, answered_on, answered_at, source, correct) VALUES (?, ?, ?, 'quickReview', 0)", listOf("de-a1-$i", today.minusDays(1).toString(), now.minusSeconds(86_400).toEpochMilli()))
        }
    }

    private fun assertNoGerman(pool: String, cards: Collection<Card>) = assertTrue("$pool: ${cards.filter { it.isForeign }.map { it.id }}", cards.none { it.isForeign })

    @Test fun noGermanCardInAnyEnglishPool() {
        val db = db()
        temptWithGerman(db)
        val rng = SeededGenerator(7uL)
        val germanShown = db.query("SELECT word FROM card WHERE lang = 'de'") { it.requireString("word") }.toSet()
        fun assertNoGermanText(pool: String, texts: List<String>) = assertTrue("$pool: $texts", texts.none { t -> t.split(' ').any { it in germanShown } })

        assertNoGerman("decks", CardQueries.cards(CardQueries.candidates(Preferences.load(db).entitledDecks, db).map { it.cardID }, db))
        val queue = WidgetQueue.refill(db, clock, rng)
        assertTrue(queue.isNotEmpty())
        assertNoGerman("widget queue", CardQueries.cards(queue.map { it.cardID }, db))
        val quiz = WidgetTimelineBuilder.quiz(db, clock, rng)
        assertNoGerman("widget quiz", quiz.mapNotNull { it.card })
        for (snapshot in quiz) assertNoGermanText("widget quiz choices", snapshot.quizOptions)

        val placement = PlacementTest.questions(db, rng).values.flatten()
        assertTrue(placement.isNotEmpty())
        assertNoGerman("placement", placement.map { it.card })
        for (q in placement) assertNoGermanText("placement choices", q.options)

        val units = Curriculum.units(CEFRLevel.A1, db)
        assertTrue(units.isNotEmpty())
        for (unit in units) assertNoGerman("course ${unit.id}", Curriculum.cards(unit.id, db))

        for (round in 0 until 5) {
            val questions = QuickReview.start(db, rng, null, today)
            assertTrue(questions.isNotEmpty())
            assertNoGerman("quick review", questions.map { it.card })
        }
        assertNoGerman("watering", QuickReview.startWatering(db, rng, today).map { it.card })
        assertTrue(Mistakes.all(db).none { it.cardID.startsWith("de-") })

        val words = GameWords.pick(db, rng, 40, today)
        assertEquals(40, words.size)
        assertNoGerman("games", words)
        WordHunt.next(db, rng, today = today)!!.let { hunt -> assertNoGerman("word search", hunt.words.map { it.card }) }
        val gaps = GapFill.questions(db, words.filter(GapFill::usable), rng)
        assertTrue(gaps.isNotEmpty())
        for (q in gaps) assertNoGermanText("gap fill choices", q.options)
        for (card in words.take(10)) assertNoGerman("gap fill pool", GapFill.distractorPool(card, db))

        val exam = ExamQuiz.questions(db, rng, DeckID.YDS)
        assertTrue(exam.isNotEmpty())
        assertNoGerman("mock exam", exam.map { it.card })
        for (q in exam) assertNoGermanText("mock exam choices", q.options)

        val puzzle = PersonalPuzzle.make(db, clock, 11uL)!!
        assertNoGerman("personal puzzle", CardQueries.cards(puzzle.entries.map { it.cardID }, db))

        val week = StatsQueries.weekly(db, clock, StatsQueries.weekStart(today), false)
        assertTrue(week.wordOfWeek?.isForeign != true)
        assertEquals(0, week.struggling)

        for (card in words.take(10)) assertNoGermanText("choices for ${card.word}", CardQueries.quizOptions(card, 4, db, rng))
    }

    @Test fun choicesStayInTheCardsLanguageWithBoth() {
        val db = db(setOf("en", "de"))
        val rng = SeededGenerator(9uL)
        val germanShown = db.query("SELECT word, article FROM card WHERE lang = 'de'") { listOfNotNull(it.string("article"), it.requireString("word")).joinToString(" ") }.toSet()
        for (round in 0 until 10) {
            for (question in QuickReview.start(db, rng, null, today)) {
                val options = CardQueries.quizOptions(question.card, 4, db, rng)
                assertTrue("${question.card.id}: $options", options.all { (it in germanShown) == question.card.isForeign })
            }
        }
    }

    /** The first [freeCount] words are free; Pro (the trial or a purchase) opens the rest; progress stays. */
    @Test fun theFreeLimitThroughTrialAndPro() {
        for (language in listOf(setOf("en"), setOf("de"), setOf("en", "de"))) {
            val db = db(language)
            fun germanDrawn() = CardQueries.candidates(Preferences.load(db).entitledDecks, db).count { it.cardID.startsWith("de-") }
            val free = if ("de" in language) 20 else 0
            val all = if ("de" in language) 60 else 0
            assertEquals("$language free", free, germanDrawn())

            // The trial.
            FreeTrial.startIfNeeded(db, now.toEpochMilli())
            ProEntitlement.cache(FreeTrial.isPro(db, now.toEpochMilli()), db)
            assertEquals("$language trial", all, germanDrawn())
            db.execute("INSERT INTO card_state (card_id, state, correct_streak) VALUES ('de-a1-55', 'learned', 2)")

            val kept = if ("de" in language) free + 1 else 0

            // It ends.
            val later = now.plusSeconds(30L * 86_400).toEpochMilli()
            FreeTrial.dropLapsedPro(db, later)
            assertEquals("$language after the trial", kept, germanDrawn())

            // Bought, then over.
            Settings.setBool(db, SettingKey.PURCHASED, true)
            ProEntitlement.cache(FreeTrial.isPro(db, later), db)
            assertEquals("$language pro", all, germanDrawn())
            Settings.setBool(db, SettingKey.PURCHASED, false)
            ProEntitlement.cache(false, db)
            assertEquals("$language pro over", kept, germanDrawn())
            assertEquals(2, db.int("SELECT correct_streak FROM card_state WHERE card_id = 'de-a1-55'"))
        }
    }
}
