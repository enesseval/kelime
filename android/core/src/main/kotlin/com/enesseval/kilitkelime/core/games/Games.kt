package com.enesseval.kilitkelime.core.games

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.LearningEvent
import com.enesseval.kilitkelime.core.learning.OptionStyle
import com.enesseval.kilitkelime.core.learning.LearningStore
import com.enesseval.kilitkelime.core.learning.RandomSource
import com.enesseval.kilitkelime.core.learning.RoundPicker
import com.enesseval.kilitkelime.core.learning.intUntil
import com.enesseval.kilitkelime.core.learning.shuffledWith
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.ReviewSource
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.review.ReviewQuestion

/** The 1.1 games (docs/V1_1_PLAN.md §2). */
enum class Game(val raw: String, val title: String, val signal: String, val source: StreakSource) {
    WORD_HUNT("wordHunt", "Kelime Avı", "game.wordsearch.finished", StreakSource.WORD_SEARCH),
    MATCH("match", "Eşleştir", "game.match.finished", StreakSource.MATCH),
    /** 1.2 (docs/V1_2_PLAN.md §4). */
    SENTENCE("sentence", "Cümle Kur", "game.sentence.finished", StreakSource.SENTENCE),
    GAP_FILL("gapFill", "Boşluğu Doldur", "game.gapfill.finished", StreakSource.GAP_FILL);

    /** `game.<name>.started` (docs/V1_4_PLAN.md §1). */
    val startedSignal: String get() = signal.removeSuffix("finished") + "started"
}

/**
 * Words for a game round, from the learner's own sources (the lock screen's): struggling words
 * first, then new words the lock screen has shown, then learned words due for review; other words
 * of the sources fill up when those run short. No two picked words share a Turkish meaning.
 */
object GameWords {
    /** [pick] for a game that remembers its rounds: the cards of the last rounds come last (§9.1). */
    fun pickFresh(db: SqlDb, rng: RandomSource, count: Int, today: java.time.LocalDate?, key: SettingKey, filter: (Card) -> Boolean = { true }): List<Card> {
        // §10.2: the words of the last two rounds of this game come last.
        val avoid = RecentCards.rounds(db, key).takeLast(RoundPicker.AVOID_ROUNDS).flatten().toSet()
        return pickAvoiding(db, rng, count, today, avoid, filter)
    }

    fun pick(db: SqlDb, rng: RandomSource, count: Int, today: java.time.LocalDate? = null, filter: (Card) -> Boolean = { true }): List<Card> =
        pickAvoiding(db, rng, count, today, emptySet(), filter)

    fun pickAvoiding(db: SqlDb, rng: RandomSource, count: Int, today: java.time.LocalDate?, avoid: Set<String>, filter: (Card) -> Boolean): List<Card> {
        val prefs = Preferences.load(db)
        val candidates = CardQueries.candidates(prefs.entitledDecks, db, today, lang = Learning.gameLanguage(db))
        // §10.2: 70 % of the lowest scores, 30 % of the higher ones.
        val ordered = RoundPicker.ranked(RoundPicker.entries(db, candidates.map { it.cardID }), avoid, rng)
        val result = mutableListOf<Card>()
        val meanings = mutableSetOf<String>()
        val words = mutableSetOf<String>()
        for (chunk in ordered.chunked(60)) {
            val cards = CardQueries.cards(chunk, db).associateBy { it.id }
            for (id in chunk) {
                val card = cards[id] ?: continue
                if (!filter(card)) continue
                val norm = Card.normalizedMeanings(card.tr)
                if (norm.any { it in meanings } || card.word.lowercase() in words) continue
                result += card
                meanings += norm
                words += card.word.lowercase()
                if (result.size == count) return result
            }
        }
        return result
    }
}

/**
 * The cards shown in the last [KEPT] rounds of a game, kept in `settings` (docs/V1_4_PLAN.md §9.1). A new round
 * takes cards outside them first; short of cards, the oldest round's come first.
 */
object RecentCards {
    const val KEPT = 3

    fun rounds(db: SqlDb, key: SettingKey): List<List<String>> =
        Settings.string(db, key).orEmpty().split("|").filter { it.isNotEmpty() }.map { it.split(",").filter { id -> id.isNotEmpty() } }

    private fun save(db: SqlDb, key: SettingKey, rounds: List<List<String>>) =
        Settings.set(db, key, rounds.takeLast(KEPT).joinToString("|") { it.joinToString(",") })

    /** A new round starts: it is remembered at once, with the cards on screen, and fills as more are shown. */
    fun start(db: SqlDb, key: SettingKey, shown: List<String>) = save(db, key, rounds(db, key) + listOf(shown))

    /** The latest round's shown cards (all of them so far). */
    fun shown(db: SqlDb, key: SettingKey, shown: List<String>) {
        val rounds = rounds(db, key)
        save(db, key, if (rounds.isEmpty()) listOf(shown) else rounds.dropLast(1) + listOf(shown))
    }

    /** [pool] reordered: cards outside the kept rounds first (in their order), then the kept ones, oldest round first. */
    fun order(pool: List<Card>, db: SqlDb, key: SettingKey): List<Card> {
        val rounds = rounds(db, key)
        val rank = HashMap<String, Int>()
        rounds.forEachIndexed { i, ids -> for (id in ids) rank.putIfAbsent(id, i) }
        // A card in several rounds counts with its newest one: it comes back last.
        rounds.forEachIndexed { i, ids -> for (id in ids) rank[id] = i }
        return pool.sortedBy { rank[it.id] ?: -1 }
    }
}

/**
 * The free, unlimited games in the order the puzzle's result screen suggests them (docs/V1_2_PLAN.md §3):
 * Kelime Avı, Eşleştir, then the new ones. The next one is the first not played today.
 */
object FreeGames {
    val order = listOf(Game.WORD_HUNT, Game.MATCH, Game.SENTENCE, Game.GAP_FILL)

    fun next(db: SqlDb, clock: AppClock): Game =
        order.firstOrNull { GameResults.playedToday(it, clock, db) == 0 } ?: order.first()
}

/** Finished rounds (`game_result`); finishing a game counts the day for the streak. */
object GameResults {
    /** Records the round; returns true when it newly counted today for the streak. */
    fun record(game: Game, score: Int, total: Int, seconds: Int, clock: AppClock, db: SqlDb): Boolean {
        db.execute(
            "INSERT INTO game_result (game, day, score, total, seconds, finished_at) VALUES (?, ?, ?, ?, ?, ?)",
            listOf(game.raw, clock.today, score, total, seconds, clock.now),
        )
        FreeGameLimit.count(db, clock.today)
        return LearningStore.markStudied(clock.today, game.source, db)
    }

    fun playedToday(game: Game, clock: AppClock, db: SqlDb): Int =
        db.int("SELECT COUNT(*) FROM game_result WHERE game = ? AND day = ?", listOf(game.raw, clock.today))

    /** "Yeni rekor!" only for a score above the best so far; a tie is not one. */
    fun isNewBest(score: Int, best: Int): Boolean = score > best

    fun best(game: Game, db: SqlDb): Int = db.int("SELECT COALESCE(MAX(score), 0) FROM game_result WHERE game = ?", listOf(game.raw))
}

/**
 * Kelime Avı: a word search. A 10 × 10 grid (9 × 9 on small screens) hides 6 to 8 words of 3 to
 * (size − 1) plain letters in four directions: → ↓ ↘ ↗ (docs/V1_4_PLAN.md §7). The clues are the
 * Turkish meanings. Deterministic for a seeded [RandomSource].
 */
data class WordHunt(val size: Int, val letters: List<Char>, val words: List<Placed>) {
    data class Placed(val card: Card, val answer: String, val row: Int, val col: Int, val dRow: Int, val dCol: Int) {
        val cells: List<Pair<Int, Int>> get() = answer.indices.map { (row + dRow * it) to (col + dCol * it) }
        /** "İlk harfi göster" highlights this cell. */
        val firstCell: Pair<Int, Int> get() = row to col
    }

    fun letter(row: Int, col: Int): Char = letters[row * size + col]

    /** The word whose cells are exactly the line from [start] to [end], either way round. */
    fun match(start: Pair<Int, Int>, end: Pair<Int, Int>): Placed? = words.firstOrNull { w ->
        (w.cells.first() == start && w.cells.last() == end) || (w.cells.first() == end && w.cells.last() == start)
    }

    /**
     * The word a dragged line spells (as iOS `placement(spelledBy:)`): its own placement, or another
     * line that happens to spell a hidden word in either direction (filler letters can repeat one).
     * Words in [skip] (already found) are left out.
     */
    fun spelled(cells: List<Pair<Int, Int>>, skip: Set<String> = emptySet()): Placed? {
        if (cells.size < 2) return null
        match(cells.first(), cells.last())?.takeIf { it.card.id !in skip && it.cells.size == cells.size }?.let { return it }
        val forward = cells.joinToString("") { (r, c) -> letter(r, c).toString() }
        val backward = forward.reversed()
        return words.firstOrNull { it.card.id !in skip && (it.answer == forward || it.answer == backward) }
    }

    /** What a finished round teaches: hinted words were already recorded as hints. */
    fun record(found: Set<String>, hinted: Set<String>, seconds: Int, clock: AppClock, db: SqlDb): Boolean = db.transaction {
        for (w in words) if (w.card.id in found && w.card.id !in hinted) {
            LearningStore.record(LearningEvent.Answered(true), w.card.id, ReviewSource.WORD_HUNT, clock, db)
        }
        GameResults.record(Game.WORD_HUNT, found.size, words.size, seconds, clock, db)
    }

    companion object {
        const val SIZE = 10
        const val SMALL_SIZE = 9
        const val MIN_WORDS = 6
        const val MAX_WORDS = 8
        const val MIN_LENGTH = 3
        /** How many study-order cards a round draws from. */
        const val POOL = 24
        /** Rounds whose words are kept out of the next one. */
        const val REMEMBERED = 3
        /** Right, down, down-right and up-right, as (row step, column step); nothing is written backwards (§9.2). */
        val directions = listOf(0 to 1, 1 to 0, 1 to 1, -1 to 1)

        /** Words of 3 to (size − 1) letters: up to 9 on 10 × 10, 8 on 9 × 9. */
        fun maxLength(size: Int) = size - 1

        fun usable(card: Card, size: Int = SIZE) = card.word.length in MIN_LENGTH..maxLength(size) &&
            (if (card.isForeign) answer(card).all { it in 'A'..'Z' || it in Languages.of(card.lang)?.huntLetters.orEmpty() } else card.isSingleWord)

        /** Another language's own letters stay as they are written (Ä Ö Ü ß). */
        private fun answer(card: Card) =
            if (card.isForeign) String(CharArray(card.word.length) { card.word[it].uppercaseChar() }) else ReviewQuestion.asciiUpper(card.word)

        /**
         * A new round from the learner's words, avoiding the last [REMEMBERED] rounds. The words are
         * remembered as soon as the round is made, so a round given up counts too.
         */
        fun next(db: SqlDb, rng: RandomSource, size: Int = SIZE, today: java.time.LocalDate? = null): WordHunt? {
            val (hunt, recent) = round(recent(db), rng, size) { excluded ->
                GameWords.pick(db, rng, POOL, today) { usable(it, size) && it.id !in excluded }
            }
            if (hunt != null) {
                Settings.set(db, SettingKey.WORDSEARCH_RECENT, recent.joinToString("|") { it.joinToString(",") })
            }
            return hunt
        }

        /** Oldest round first. */
        fun recent(db: SqlDb): List<List<String>> =
            Settings.string(db, SettingKey.WORDSEARCH_RECENT).orEmpty().split("|").filter { it.isNotEmpty() }.map { it.split(",") }

        /**
         * One round and the memory after it. [pool] gives the cards to draw from without the excluded
         * ids; when that leaves too few, the oldest round's words are let back in first.
         */
        fun round(
            recent: List<List<String>>, rng: RandomSource, size: Int = SIZE, pool: (Set<String>) -> List<Card>,
        ): Pair<WordHunt?, List<List<String>>> {
            // The count is drawn first: the oldest rounds' words come back until the pool reaches it (a small
            // source would otherwise stay at 6 whatever the draw). Still short: the count drops to the pool, 6 at least.
            val target = MIN_WORDS + rng.intUntil(0, MAX_WORDS - MIN_WORDS + 1)
            var kept = recent.takeLast(REMEMBERED)
            var cards = pool(kept.flatten().toSet())
            while (cards.size < target && kept.isNotEmpty()) {
                kept = kept.drop(1)
                cards = pool(kept.flatten().toSet())
            }
            val hunt = make(cards, rng, size, wordCount = maxOf(MIN_WORDS, minOf(target, cards.size))) ?: return null to recent
            return hunt to (recent + listOf(hunt.words.map { it.card.id })).takeLast(REMEMBERED)
        }

        /** [wordCount] defaults to 6, 7 or 8, each as likely. The words are drawn from [cards] at random. */
        fun make(cards: List<Card>, rng: RandomSource, size: Int = SIZE, wordCount: Int? = null): WordHunt? {
            val target = wordCount ?: (MIN_WORDS + rng.intUntil(0, MAX_WORDS - MIN_WORDS + 1))
            val grid = arrayOfNulls<Char>(size * size)
            val placed = mutableListOf<Placed>()
            val shuffled = cards.filter { usable(it, size) }.shuffledWith(rng)
            // The drawn words go in longest first; whatever does not fit is replaced from the rest.
            val order = shuffled.take(target).sortedByDescending { it.word.length } + shuffled.drop(target)
            val used = IntArray(directions.size)
            var straight = 0
            for (card in order) {
                if (placed.size == target) break
                val answer = answer(card)
                val spots = directions.map { (dr, dc) ->
                    val found = mutableListOf<Placed>()
                    for (r in 0 until size) for (c in 0 until size) {
                        val endR = r + dr * (answer.length - 1)
                        val endC = c + dc * (answer.length - 1)
                        if (endR !in 0 until size || endC !in 0 until size) continue
                        val fits = answer.indices.all { i ->
                            val existing = grid[(r + dr * i) * size + (c + dc * i)]
                            existing == null || existing == answer[i]
                        }
                        if (fits) found += Placed(card, answer, r, c, dr, dc)
                    }
                    found
                }
                // The direction first: one of the least used that has room, then a place in it.
                val open = directions.indices.filter { spots[it].isNotEmpty() }
                if (open.isEmpty()) continue
                // Across and down together never pass half of the words placed so far, however many fit in the end.
                val straightAllowed = (straight + 1) * 2 <= placed.size + 1
                val allowed = open.filter { straightAllowed || !isStraight(directions[it]) }.ifEmpty { open }
                val least = allowed.minOf { used[it] }
                val choices = allowed.filter { used[it] == least }
                val direction = choices[rng.intUntil(0, choices.size)]
                val spot = spots[direction][rng.intUntil(0, spots[direction].size)]
                used[direction]++
                if (isStraight(directions[direction])) straight++
                spot.cells.forEachIndexed { i, (r, c) -> grid[r * size + c] = answer[i] }
                placed += spot
            }
            if (placed.size < 3) return null
            // All 26 letters: a missing one (Q, W, X) would give away any word that contains it.
            val alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" +
                placed.map { Languages.of(it.card.lang)?.huntLetters.orEmpty() }.distinct().joinToString("")
            return WordHunt(size, grid.map { it ?: alphabet[rng.intUntil(0, alphabet.length)] }, placed)
        }

        private fun isStraight(direction: Pair<Int, Int>) = direction.first == 0 || direction.second == 0
    }
}

/**
 * Eşleştir (docs/SYNC.md, 2026-11-02): a 60-second round. Five English words on the left, five
 * Turkish meanings on the right, the two columns shuffled apart so no card starts with both halves
 * on one row. A matched pair leaves its places empty; once three places per side are empty (or the
 * board is), the next three cards are dealt into them at random, again never with a card's halves
 * on one row. Port of `MatchGame.swift`.
 */
class MatchGame(cards: List<Card>, private val rng: RandomSource, val boardSize: Int = BOARD) {
    private val queue = ArrayDeque(cards.drop(boardSize))
    /** Left column: English words; right column: meanings. Null = an empty place. */
    val left: MutableList<Card?>
    val right: MutableList<Card?>
    private val matched = mutableListOf<String>()
    private val missed = mutableListOf<String>()
    private val firstTryIDs = mutableListOf<String>()

    init {
        val board = cards.take(boardSize)
        left = board.shuffledWith(rng).toMutableList<Card?>()
        right = board.shuffledWith(rng).toMutableList<Card?>()
        if (right.size > 1) {
            for (i in right.indices) if (right[i]?.id == left[i]?.id) swap(right, i, (i + 1) % right.size)
            for (i in right.indices) if (right[i]?.id == left[i]?.id) swap(right, i, (i + right.size - 1) % right.size)
        }
    }

    private fun swap(list: MutableList<Card?>, a: Int, b: Int) {
        val t = list[a]; list[a] = list[b]; list[b] = t
    }

    val score: Int get() = matched.size
    /** Distinct words the learner answered, right or wrong. */
    val answered: Int get() = (matched + missed).toSet().size
    /** Every card put on the board so far, the first board and each deal. */
    val shownIDs: List<String> get() = shown.toList()
    private val shown = cards.take(boardSize).map { it.id }.toMutableList()
    val matchedIDs: Set<String> get() = matched.toSet()
    val missedIDs: Set<String> get() = missed.toSet()
    /** Cards matched right on the first try, in order. */
    val firstTry: List<String> get() = firstTryIDs
    private val byID = cards.associateBy { it.id }

    // How each card is written on the board, decided once for the whole round (docs/SYNC.md, 2026-11-17):
    // the same ending punctuation and first-letter case on every card, so a "?" phrase does not pair by its look.
    private val englishShown: Map<String, String> =
        cards.map { it.id }.zip(
            if (cards.any { it.isForeign }) cards.map { it.display } else OptionStyle.display(cards.map { it.word }),
        ).toMap()
    private val turkishShown: Map<String, String> =
        cards.map { it.id }.zip(OptionStyle.display(cards.map { it.primaryMeaning }, turkish = true)).toMap()

    fun englishText(card: Card): String = englishShown[card.id] ?: card.word
    fun turkishText(card: Card): String = turkishShown[card.id] ?: card.primaryMeaning
    /** The words paired right on the first try, for the result and the share card (iOS `firstTry`). */
    val firstTryCards: List<Card> get() = firstTryIDs.mapNotNull { byID[it] }
    /** The words mixed up at least once (iOS `missed`). */
    val missedCards: List<Card> get() = missed.distinct().mapNotNull { byID[it] }
    val isEmpty: Boolean get() = left.all { it == null } && right.all { it == null }

    /** Whether the word at [leftIndex] and the meaning at [rightIndex] match, without playing them. */
    fun isMatch(leftIndex: Int, rightIndex: Int): Boolean {
        val en = left.getOrNull(leftIndex) ?: return false
        val tr = right.getOrNull(rightIndex) ?: return false
        return en.id == tr.id || Card.normalizedMeanings(en.tr) == Card.normalizedMeanings(tr.tr)
    }

    /**
     * Pairs the word at [leftIndex] with the meaning at [rightIndex]; true when right. Two cards
     * sharing a meaning count as a match too; their other halves then match each other.
     */
    fun pair(leftIndex: Int, rightIndex: Int): Boolean {
        val en = left.getOrNull(leftIndex) ?: return false
        if (right.getOrNull(rightIndex) == null) return false
        if (isMatch(leftIndex, rightIndex)) {
            matched += en.id
            if (en.id !in missed) firstTryIDs += en.id
            left[leftIndex] = null
            right[rightIndex] = null
            refill()
            return true
        }
        if (en.id !in missed) missed += en.id
        return false
    }

    /** Deals the next cards once [REFILL_AT] places per side (or the whole board) are empty. */
    private fun refill() {
        val emptyLeft = left.indices.filter { left[it] == null }
        val emptyRight = right.indices.filter { right[it] == null }
        val boardEmpty = emptyLeft.size == left.size
        if (!(emptyLeft.size >= REFILL_AT || boardEmpty) || queue.isEmpty()) return
        val count = minOf(emptyLeft.size, emptyRight.size, queue.size)
        val dealt = (0 until count).map { queue.removeFirst() }
        var leftSlots = emptyLeft.shuffledWith(rng)
        var rightSlots = emptyRight.shuffledWith(rng)
        var tries = 0
        while (tries < 20 && (0 until count).any { leftSlots[it] == rightSlots[it] }) {
            leftSlots = leftSlots.shuffledWith(rng)
            rightSlots = rightSlots.shuffledWith(rng)
            tries++
        }
        shown += dealt.map { it.id }
        dealt.forEachIndexed { i, card ->
            left[leftSlots[i]] = card
            right[rightSlots[i]] = card
        }
    }

    /** Missed words become struggling (once); first-try matches count as correct. */
    fun record(seconds: Int, clock: AppClock, db: SqlDb): Boolean = db.transaction {
        // A round with no answer at all leaves no trace: no study, no result, no streak day.
        if (answered == 0) return@transaction false
        for (id in missed) LearningStore.record(LearningEvent.Answered(false), id, ReviewSource.MATCH, clock, db)
        for (id in firstTryIDs) LearningStore.record(LearningEvent.Answered(true), id, ReviewSource.MATCH, clock, db)
        GameResults.record(Game.MATCH, score, (matched + missed).toSet().size, seconds, clock, db)
    }

    companion object {
        const val BOARD = 5
        /** Empty places per side that bring the next cards in. */
        const val REFILL_AT = 3
        const val SECONDS = 60
        /** Enough words for a fast player in 60 seconds. */
        const val POOL = 40
    }
}
