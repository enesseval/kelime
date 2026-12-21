package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.Game
import com.enesseval.kilitkelime.core.games.GameResults
import com.enesseval.kilitkelime.core.games.GameWords
import com.enesseval.kilitkelime.core.games.RecentCards
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.db.strings
import com.enesseval.kilitkelime.core.games.MatchGame
import com.enesseval.kilitkelime.core.games.WordHunt
import com.enesseval.kilitkelime.core.learning.LearningStore
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.CardState
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.queries.StatsQueries
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

class GamesTest {
    private val clock = AppClock.fixed(Instant.parse("2026-10-14T09:00:00Z"), ZoneId.of("Europe/Istanbul"))

    @Test fun gameWordsFollowThePlanOrder() {
        val db = TestSupport.bundled()
        val today = clock.today
        CardState("b1-avoid", LearningState.STRUGGLING, score = 0).save(db)
        CardState("b1-quite", LearningState.NEW, lastShownAt = clock.now.minusSeconds(3600), timesShown = 1, score = 2).save(db)
        CardState("b1-nearly", LearningState.LEARNED, 1, lastAnsweredOn = today.minusDays(5), score = 6).save(db)
        val words = GameWords.pick(db, SeededGenerator(1u), 6, today)
        // The lowest score comes first (§10.2).
        assertEquals("b1-avoid", words.first().id)
        assertEquals(6, words.size)
        val meanings = words.map { Card.normalizedMeanings(it.tr) }
        assertEquals(meanings.sumOf { it.size }, meanings.flatten().toSet().size)
    }

    @Test fun wordHuntHidesWordsUpToSizeMinusOne() {
        val db = TestSupport.bundled()
        for (size in listOf(WordHunt.SIZE, WordHunt.SMALL_SIZE)) for (seed in 0uL until 40uL) {
            val rng = SeededGenerator(seed)
            val hunt = WordHunt.make(GameWords.pick(db, rng, 24) { WordHunt.usable(it, size) }, rng, size)
            assertNotNull(hunt)
            hunt!!
            assertEquals(size * size, hunt.letters.size)
            assertTrue(hunt.words.size in 3..WordHunt.MAX_WORDS)
            for (w in hunt.words) {
                assertTrue(w.answer.length in 3..size - 1)
                assertEquals(w, hunt.spelled(w.cells))
                assertEquals(w, hunt.spelled(w.cells.reversed()))
                assertNull(hunt.spelled(w.cells, skip = setOf(w.card.id)))
                assertEquals(w.answer, w.cells.joinToString("") { (r, c) -> hunt.letter(r, c).toString() })
                assertEquals(w, hunt.match(w.cells.last(), w.cells.first()))
                assertEquals(w.cells.first(), w.firstCell)
            }
            assertTrue(hunt.letters.all { it in 'A'..'Z' })
        }
        assertEquals(10, WordHunt.SIZE)
        assertEquals(9, WordHunt.SMALL_SIZE)
        assertTrue(WordHunt.usable(TestSupport.card("abcdefghi"), 10))
        assertFalse(WordHunt.usable(TestSupport.card("abcdefghi"), 9))
        assertFalse(WordHunt.usable(TestSupport.card("abcdefghij"), 10))
    }

    @Test fun wordHuntIsDeterministicForASeed() {
        val db = TestSupport.bundled()
        fun make(seed: ULong): WordHunt? {
            val rng = SeededGenerator(seed)
            return WordHunt.make(GameWords.pick(db, rng, 24) { WordHunt.usable(it) }, rng)
        }
        assertEquals(make(9u), make(9u))
    }

    @Test fun wordHuntRecordsUnhintedWordsAndTheStreak() {
        val db = TestSupport.bundled()
        val rng = SeededGenerator(4u)
        val hunt = WordHunt.make(GameWords.pick(db, rng, 24) { WordHunt.usable(it) }, rng)!!
        val (a, b) = hunt.words.take(2).map { it.card.id }
        assertTrue(hunt.record(setOf(a, b), hinted = setOf(b), seconds = 50, clock = clock, db = db))
        assertEquals(LearningState.LEARNED, LearningStore.state(a, db).state)
        assertEquals(LearningState.NEW, LearningStore.state(b, db).state) // the hint itself is recorded when used
        assertEquals(1, StatsQueries.streak(db, clock))
        assertEquals(2, GameResults.best(Game.WORD_HUNT, db))
        // Same source value as iOS (docs/SYNC.md).
        assertEquals(1, db.int("SELECT COUNT(*) FROM streak_day WHERE source = 'wordSearch'"))
        assertNull(WordHunt.make(listOf(TestSupport.card("cat")), SeededGenerator(1u)))
    }

    /** Distinct made-up words of [lengths] letters, each its own card. */
    private fun huntCards(count: Int, lengths: IntRange = 3..9): List<Card> {
        val random = kotlin.random.Random(7)
        return (0 until count).map { i ->
            val word = String(CharArray(lengths.first + i % (lengths.last - lengths.first + 1)) { 'a' + random.nextInt(26) })
            Card("h$i", word, PartOfSpeech.NOUN, CEFRLevel.A1, listOf("anlam$i"), "", "")
        }
    }

    private fun grids(count: Int = 30): List<WordHunt> {
        val cards = huntCards(60)
        return (1..count).map { WordHunt.make(cards, SeededGenerator(it.toULong()))!! }
    }

    // docs/V1_4_PLAN.md §7, tests (a) to (f).
    @Test fun wordHuntHasSixToEightWords() {
        assertEquals(setOf(6, 7, 8), grids().map { it.words.size }.toSet())
    }

    // 11.12: iOS showed 6 words in all five test rounds. The real path: bundled pool, memory and all.
    @Test fun realPoolGivesSixSevenAndEightWords() {
        val db = TestSupport.bundled()
        val rng = SeededGenerator(5u)
        val counts = (1..30).map { WordHunt.next(db, rng, WordHunt.SIZE, clock.today)!!.words.size }
        for (n in 6..8) assertTrue("$n words came ${counts.count { it == n }} times in $counts", counts.count { it == n } >= 5)
    }

    // 11.12 (madde 12 ek): a small source (one started unit, a short list) must still give 7 and 8 words.
    @Test fun smallSourcesStillGiveSevenAndEightWords() {
        for (source in listOf(14, 20)) {
            val cards = huntCards(source, 3..6)
            val rng = SeededGenerator(3u)
            var recent = emptyList<List<String>>()
            val counts = (1..30).map {
                val (hunt, after) = WordHunt.round(recent, rng) { excluded -> cards.filter { it.id !in excluded }.take(WordHunt.POOL) }
                recent = after
                hunt!!.words.size
            }
            for (n in 7..8) assertTrue("$source words: $n came ${counts.count { it == n }} times in $counts", counts.any { it == n })
            assertTrue(counts.all { it >= 6 })
        }
    }

    @Test fun wordsRunInTheFourForwardDirectionsOnly() {
        for (seed in 1..20) {
            val hunt = WordHunt.make(huntCards(8, 3..6), SeededGenerator(seed.toULong()), wordCount = 8)!!
            val used = hunt.words.map { it.dRow to it.dCol }.toSet()
            assertTrue(used.all { it in WordHunt.directions })
            assertEquals(4, used.size)
        }
        for (hunt in grids()) assertTrue(hunt.words.all { it.dCol >= 0 && (it.dCol > 0 || it.dRow > 0) })
    }

    @Test fun acrossAndDownAreAtMostHalf() {
        for (hunt in grids()) assertTrue(hunt.words.count { it.dRow == 0 || it.dCol == 0 } * 2 <= hunt.words.size)
    }

    private fun rounds(cards: List<Card>, count: Int): List<Set<String>> {
        val rng = SeededGenerator(11u)
        var recent = emptyList<List<String>>()
        return (1..count).map {
            val (hunt, after) = WordHunt.round(recent, rng) { excluded -> cards.filter { it.id !in excluded }.take(WordHunt.POOL) }
            recent = after
            hunt!!.words.map { it.card.id }.toSet()
        }
    }

    @Test fun aRoundSharesNoWordWithTheThreeBefore() {
        val played = rounds(huntCards(60), 5)
        played.forEachIndexed { i, words ->
            for (earlier in played.subList(maxOf(0, i - 3), i)) assertTrue(words.none { it in earlier })
        }
    }

    @Test fun aSmallPoolStillFillsEveryRound() {
        for (words in rounds(huntCards(8, 3..6), 6)) assertTrue(words.size >= 6)
    }

    @Test fun anUpwardWordIsFoundBothWaysAndHintsItsFirstLetter() {
        val word = grids().flatMap { hunt -> hunt.words.map { hunt to it } }.first { (_, w) -> w.dRow == -1 && w.dCol == 1 }
        val (hunt, placed) = word
        assertEquals(placed, hunt.match(placed.cells.first(), placed.cells.last()))
        assertEquals(placed, hunt.match(placed.cells.last(), placed.cells.first()))
        assertEquals(placed.answer.first(), hunt.letter(placed.firstCell.first, placed.firstCell.second))
        assertTrue(placed.firstCell.first > placed.cells.last().first)
    }

    @Test fun theRememberedRoundsAreSaved() {
        val db = TestSupport.bundled()
        val rng = SeededGenerator(3u)
        val played = (1..4).map { WordHunt.next(db, rng)!!.words.map { it.card.id } }
        assertEquals(played.takeLast(3), WordHunt.recent(db))
    }

    private fun matchCard(i: Int) = Card("c$i", "word$i", PartOfSpeech.NOUN, CEFRLevel.A1, listOf("anlam$i"), "", "")

    @Test fun matchGameScoresAndMisses() {
        val game = MatchGame((0 until 7).map(::matchCard), SeededGenerator(1u))
        val en1 = game.left.indexOfFirst { it?.id == "c1" }
        val tr0 = game.right.indexOfFirst { it?.id == "c0" }
        val en0 = game.left.indexOfFirst { it?.id == "c0" }
        assertFalse(game.isMatch(en1, tr0))
        assertTrue(game.isMatch(en0, tr0))
        assertEquals(0, game.score) // isMatch does not play the pair
        assertFalse(game.pair(en1, tr0))
        assertTrue(game.pair(en0, tr0))
        assertEquals(1, game.score)
        assertEquals(listOf("c0"), game.firstTry)
        assertEquals(setOf("c1"), game.missedIDs)
        // The matched places stay empty until three are gone.
        assertNull(game.left[en0])
        assertNull(game.right[tr0])
    }

    @Test fun noPairStartsOnTheSameRow() {
        for (seed in 0uL until 200uL) {
            val game = MatchGame((0 until 10).map(::matchCard), SeededGenerator(seed))
            for (i in game.left.indices) assertTrue("seed $seed", game.left[i]?.id != game.right[i]?.id)
        }
    }

    /** iOS build 29 bug: a matched place refilled at once, so the newest cards were easy to spot. */
    @Test fun matchedSlotsRefillInBatches() {
        for (seed in 0uL until 50uL) {
            val game = MatchGame((0 until 30).map(::matchCard), SeededGenerator(seed))
            var rounds = 0
            while (!game.isEmpty && rounds < 200) {
                rounds++
                val i = game.left.indexOfFirst { en -> en != null && game.right.any { it?.id == en.id } }
                if (i < 0) break
                val card = game.left[i]!!
                val j = game.right.indexOfFirst { it?.id == card.id }
                val before = game.left.mapNotNull { it?.id }.toSet()
                assertTrue(game.pair(i, j))
                val empty = game.left.count { it == null }
                assertTrue("seed $seed round $rounds", empty < MatchGame.REFILL_AT || game.score > 25)
                for (k in game.left.indices) {
                    val c = game.left[k] ?: continue
                    if (c.id in before) continue
                    assertTrue("seed $seed round $rounds", game.right[k]?.id != c.id)
                }
            }
            assertEquals("seed $seed", 30, game.score)
            assertTrue(game.isEmpty)
        }
    }

    @Test fun matchRecordsLearningAndTheBestScore() {
        val db = TestSupport.bundled()
        val pool = GameWords.pick(db, SeededGenerator(2u), 8)
        val game = MatchGame(pool, SeededGenerator(3u))
        val word = game.left[0]!!
        assertFalse(game.pair(0, game.right.indexOfFirst { it != null && it.id != word.id }))
        assertTrue(game.pair(0, game.right.indexOf(word)))
        while (!game.isEmpty) {
            val i = game.left.indexOfFirst { en -> en != null && game.right.any { it?.id == en.id } }
            if (i < 0) break
            game.pair(i, game.right.indexOf(game.left[i]))
        }
        assertEquals(8, game.score)
        assertTrue(game.record(55, clock, db))
        assertEquals(LearningState.STRUGGLING, LearningStore.state(word.id, db).state)
        assertEquals(LearningState.LEARNED, LearningStore.state(game.firstTry.first(), db).state)
        assertEquals(8, GameResults.best(Game.MATCH, db))
        assertEquals(1, db.int("SELECT COUNT(*) FROM streak_day WHERE source = 'match'"))
    }

    @Test fun roundsOfTheOtherGamesStartWithCardsNotSeenLately() {
        val db = TestSupport.bundled()
        for (key in listOf(com.enesseval.kilitkelime.core.model.SettingKey.MATCH_RECENT, com.enesseval.kilitkelime.core.model.SettingKey.SENTENCE_RECENT)) {
            var previous = emptySet<String>()
            repeat(5) { round ->
                val rng = SeededGenerator((round + 1).toULong())
                val cards = GameWords.pickFresh(db, rng, 24, null, key)
                val first = cards.take(10).map { it.id }.toSet()
                assertTrue("round $round shares ${first intersect previous}", (first intersect previous).isEmpty())
                RecentCards.start(db, key, first.toList())
                previous = first
            }
            assertTrue(RecentCards.rounds(db, key).size <= RecentCards.KEPT)
        }
    }

    @Test fun anEmptyPoolOfFreshCardsFallsBackToTheOldestRound() {
        val db = TestSupport.seeded(*(1..6).map { TestSupport.card("word$it") }.toTypedArray())
        val key = com.enesseval.kilitkelime.core.model.SettingKey.GAPFILL_RECENT
        val all = db.strings("SELECT id FROM card ORDER BY id")
        RecentCards.start(db, key, all.take(3))
        RecentCards.start(db, key, all.drop(3))
        val ordered = RecentCards.order(CardQueries.cards(all, db), db, key).map { it.id }
        assertEquals(all.take(3).toSet(), ordered.take(3).toSet())
    }
}
