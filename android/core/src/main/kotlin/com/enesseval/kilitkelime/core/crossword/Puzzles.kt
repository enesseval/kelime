package com.enesseval.kilitkelime.core.crossword

import com.enesseval.kilitkelime.core.content.Curriculum
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.dates.LocalDates
import com.enesseval.kilitkelime.core.dates.dayIndex
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.db.strings
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.LearningEvent
import com.enesseval.kilitkelime.core.learning.LearningStore
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.CardLang
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.Json
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.model.PuzzleProgress
import com.enesseval.kilitkelime.core.model.ReviewSource
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.widgets.WidgetTimelineBuilder
import kotlinx.serialization.Serializable
import java.time.Instant
import java.time.LocalDate
import kotlin.math.abs

/** Shape of `Content/puzzles/<LEVEL>.json`. */
@Serializable
data class PuzzleFile(val level: String, val puzzles: List<Crossword>)

object DailyPuzzle {
    /** Today's bundled puzzle: `puzzles[dayIndex % count]`. */
    fun pick(puzzles: List<Crossword>, day: LocalDate): Crossword? {
        if (puzzles.isEmpty()) return null
        val n = puzzles.size
        return puzzles[((day.dayIndex % n) + n) % n]
    }

    fun decode(text: String): PuzzleFile = Json.decodeFromString(PuzzleFile.serializer(), text)

    /** The user's level, or the nearest one that has puzzles. */
    fun level(preferred: CEFRLevel, available: List<CEFRLevel>): CEFRLevel? {
        if (available.isEmpty()) return null
        if (preferred in available) return preferred
        return available.minByOrNull { abs(it.ordinal - preferred.ordinal) }
    }

    fun key(level: CEFRLevel, day: LocalDate) = "daily-${level.raw}-$day"

    /** Clue text: meaning plus letter count, e.g. "tereddüt etmek (8)". */
    fun clue(meaning: String, length: Int) = "$meaning ($length)"
}

/**
 * The daily puzzle for a level with units (port of `CoursePuzzle.swift`): made once a day from the
 * current unit, struggling words first, and kept under `<daily key>-grid`.
 */
object CoursePuzzle {
    internal fun gridKey(level: CEFRLevel, day: LocalDate) = DailyPuzzle.key(level, day) + "-grid"

    fun stored(level: CEFRLevel, day: LocalDate, db: SqlDb): Crossword? {
        val row = PuzzleProgress.fetch(db, gridKey(level, day)) ?: return null
        return runCatching { Json.decodeFromString(Crossword.serializer(), row.cells) }.getOrNull()
    }

    fun daily(level: CEFRLevel, day: LocalDate, db: SqlDb): Crossword? = stored(level, day, db) ?: make(level, day, db)

    /** Makes today's grid and keeps it, if the level has units. */
    fun keepToday(clock: AppClock, db: SqlDb) {
        val level = Preferences.load(db).level
        val day = clock.today
        if (db.int("SELECT COUNT(*) FROM unit WHERE level = ?", listOf(level)) == 0) return
        if (stored(level, day, db) != null) return
        val puzzle = make(level, day, db) ?: return
        PuzzleProgress(gridKey(level, day), Json.encodeToString(Crossword.serializer(), puzzle)).save(db)
    }

    /**
     * The words of the last [RecentGrids.KEPT] kept grids before [day] stay out (docs/V1_4_PLAN.md §9.1). Not
     * buildable: the other started units join first, then the oldest grid's words come back, one grid at a time.
     * A puzzle is never empty.
     */
    internal fun make(level: CEFRLevel, day: LocalDate, db: SqlDb): Crossword? {
        val started = Curriculum.started(db)
        val units = Curriculum.units(level, db)
        val current = Curriculum.state(db)?.currentID
        val recent = RecentGrids.before("daily-", day, db)
        val all = units.map { it.id }.filter { it in started || it == current }
        return RecentGrids.giveBack(recent) { excluded ->
            (if (current != null) make(level, day, listOf(current), db, excluded) else null) ?: make(level, day, all, db, excluded)
        }
    }

    internal fun make(level: CEFRLevel, day: LocalDate, units: List<String>, db: SqlDb, excluded: Set<String> = emptySet(), attempts: Int = RecentGrids.ATTEMPTS): Crossword? {
        val pool = mutableListOf<Card>()
        val seen = mutableSetOf<String>()
        for (unit in units) for (card in Curriculum.cards(unit, db)) {
            if (card.id !in excluded && seen.add(card.id) && card.isSingleWord && card.word.length in 3..CrosswordGenerator.MAX_SIZE) pool += card
        }
        val ids = pool.map { it.id }.toSet()
        val seeds = WidgetTimelineBuilder.strugglingCards(db, 200).filter { it.id in ids }.take(4)
        val seedIDs = seeds.map { it.id }.toSet()
        val seed = day.dayIndex.toLong().toULong() * 2654435761uL + 7uL
        return CrosswordGenerator.generate(
            "course-${level.raw}-$day",
            seeds.map(CrosswordGenerator::Word),
            pool.filter { it.id !in seedIDs }.map(CrosswordGenerator::Word),
            seed,
            attempts,
        )
    }
}

/** The Pro personal puzzle: struggling words as seeds, learned words (or the sources) as fillers. */
object PersonalPuzzle {
    /** The last kept personal grids stay out; short of words, the oldest grid's words come back first (§9.1). */
    fun make(db: SqlDb, clock: AppClock, seed: ULong): Crossword? {
        val recent = RecentGrids.before("personal-", clock.today, db)
        return RecentGrids.giveBack(recent) { excluded -> make(db, clock, seed, excluded) }
    }

    internal fun make(db: SqlDb, clock: AppClock, seed: ULong, excluded: Set<String>): Crossword? {
        val prefs = Preferences.load(db)
        val usableLength = 3..CrosswordGenerator.MAX_SIZE
        val struggling = WidgetTimelineBuilder.strugglingCards(db, 12).filter { it.isSingleWord && it.word.length in usableLength && it.id !in excluded }
        val seeds = struggling.take(4).map(CrosswordGenerator::Word)
        val decks = prefs.entitledDecks + DeckID.forLevel(prefs.level)
        val ids = CardQueries.candidates(decks, db, lang = CardLang.EN).map { it.cardID }
        val usable = CardQueries.cards(ids, db).filter { it.isSingleWord && it.word.length in usableLength && it.id !in excluded }
        val learnedIDs = db.strings("SELECT card_id FROM card_state WHERE state = 'learned'").toSet()
        val learned = usable.filter { it.id in learnedIDs }
        val fillers = (if (learned.size >= 12) learned else usable).map(CrosswordGenerator::Word)
        return CrosswordGenerator.generate("personal-${clock.today}-$seed", seeds, fillers, seed, RecentGrids.ATTEMPTS)
    }
}

/**
 * The German puzzles (docs/V1_5_PLAN.md §8): made on the device from the words open to the learner that
 * are written with A-Z only, without their article; clues are the Turkish meanings. Kept under their own
 * keys (`de-daily-…`, `de-personal-…`), apart from the English ones.
 */
object GermanPuzzle {
    const val DAILY = "de-daily-"
    const val PERSONAL = "de-personal-"

    fun key(day: LocalDate) = "$DAILY$day"

    fun usable(card: Card): Boolean =
        card.isGerman && card.word.length in 3..CrosswordGenerator.MAX_SIZE && card.word.all { it in 'a'..'z' || it in 'A'..'Z' }

    private fun pool(db: SqlDb): List<Card> =
        CardQueries.cards(CardQueries.candidates(listOf(DeckID.ALMANCA), db, lang = CardLang.DE).map { it.cardID }, db)
            .filter(::usable).sortedBy { it.id }

    fun stored(day: LocalDate, db: SqlDb): Crossword? {
        val row = PuzzleProgress.fetch(db, key(day) + "-grid") ?: return null
        return runCatching { Json.decodeFromString(Crossword.serializer(), row.cells) }.getOrNull()
    }

    /** That day's puzzle, made once and kept; null when the words do not make a whole one. */
    fun daily(day: LocalDate, db: SqlDb): Crossword? {
        stored(day, db)?.let { return it }
        val cards = pool(db)
        val struggling = WidgetTimelineBuilder.strugglingCards(db, 200).map { it.id }.toSet()
        val seed = day.dayIndex.toLong().toULong() * 2654435761uL + 7uL
        val puzzle = RecentGrids.giveBack(RecentGrids.before(DAILY, day, db)) { excluded ->
            val left = cards.filter { it.id !in excluded }
            CrosswordGenerator.generate(
                "german-$day", left.filter { it.id in struggling }.take(4).map(CrosswordGenerator::Word),
                left.filter { it.id !in struggling }.map(CrosswordGenerator::Word), seed, RecentGrids.ATTEMPTS,
            )
        } ?: return null
        PuzzleProgress(key(day) + "-grid", Json.encodeToString(Crossword.serializer(), puzzle)).save(db)
        return puzzle
    }

    fun personal(db: SqlDb, clock: AppClock, seed: ULong): Crossword? {
        val cards = pool(db)
        val struggling = WidgetTimelineBuilder.strugglingCards(db, 12).map { it.id }.toSet()
        return RecentGrids.giveBack(RecentGrids.before(PERSONAL, clock.today, db)) { excluded ->
            val left = cards.filter { it.id !in excluded }
            CrosswordGenerator.generate(
                "de-personal-${clock.today}-$seed", left.filter { it.id in struggling }.take(4).map(CrosswordGenerator::Word),
                left.filter { it.id !in struggling }.map(CrosswordGenerator::Word), seed, RecentGrids.ATTEMPTS,
            )
        }
    }

    /** Completed German daily puzzles, newest first (the archive). */
    fun completedDays(db: SqlDb): List<LocalDate> =
        db.strings(
            "SELECT puzzle_key FROM puzzle_progress WHERE puzzle_key LIKE ? AND puzzle_key NOT LIKE '%-grid' AND completed_at IS NOT NULL",
            listOf("$DAILY%"),
        ).mapNotNull { LocalDates.parse(it.removePrefix(DAILY)) }.sortedDescending()
}

/** Card ids of the kept grids (`daily-…-grid`, `personal-…-grid`) before a day, newest first. */
object RecentGrids {
    const val KEPT = 3
    /** Tries per grid before any word comes back (docs/V1_4_PLAN.md §9.1, 12.12). */
    const val ATTEMPTS = 400

    /**
     * Builds with every word of the kept grids out; if that fails, the oldest grid's words come back two by two
     * (then the next grid's) and it is tried again at each step, stopping at the first grid that builds.
     */
    fun giveBack(recent: List<Set<String>>, build: (Set<String>) -> Crossword?): Crossword? {
        val everything = recent.flatten().toSet()
        val oldestFirst = recent.reversed().flatMap { it }.distinct()
        for (returned in 0..oldestFirst.size step 2) {
            build(everything - oldestFirst.take(returned).toSet())?.let { return it }
        }
        return build(emptySet())
    }

    fun before(prefix: String, day: LocalDate, db: SqlDb): List<Set<String>> {
        val keys = db.strings("SELECT puzzle_key FROM puzzle_progress WHERE puzzle_key LIKE ?", listOf("$prefix%-grid"))
        return keys.mapNotNull { key ->
            val date = LocalDates.parse(key.removeSuffix("-grid").takeLast(10)) ?: return@mapNotNull null
            if (date < day) date to key else null
        }.sortedByDescending { it.first }.take(KEPT).mapNotNull { (_, key) ->
            val row = PuzzleProgress.fetch(db, key) ?: return@mapNotNull null
            runCatching { Json.decodeFromString(Crossword.serializer(), row.cells) }.getOrNull()?.entries?.map { it.cardID }?.toSet()
        }
    }
}

/** Saves and restores crossword progress; hints and solved words become learning events. */
object PuzzleStore {
    data class Saved(val game: CrosswordGame, val seconds: Int, val completedAt: Instant?)

    fun load(key: String, puzzle: Crossword, db: SqlDb): Saved {
        val row = PuzzleProgress.fetch(db, key)
        val snapshot = row?.let { runCatching { CrosswordGame.decodeSnapshot(it.cells) }.getOrNull() }
        if (row == null || snapshot == null || snapshot.grid != puzzle.fingerprint) return Saved(CrosswordGame(puzzle), 0, null)
        return Saved(CrosswordGame.restore(puzzle, snapshot), row.seconds, row.completedAt)
    }

    fun reset(key: String, db: SqlDb) {
        db.execute("DELETE FROM puzzle_progress WHERE puzzle_key IN (?, ?)", listOf(key, "$key-grid"))
    }

    fun save(key: String, game: CrosswordGame, seconds: Int, completedAt: Instant?, db: SqlDb) {
        PuzzleProgress(key, game.encodedSnapshot(), game.hintsUsed, completedAt, seconds).save(db)
    }

    /** A solved word in today's daily puzzle counts the day for the streak. Returns true when newly counted. */
    fun markStudiedIfSolved(game: CrosswordGame, daily: Boolean, day: LocalDate, clock: AppClock, db: SqlDb): Boolean =
        daily && day == clock.today && game.solvedCount > 0 &&
            LearningStore.markStudied(day, com.enesseval.kilitkelime.core.games.StreakSource.PUZZLE, db)

    fun recordHint(entry: CrosswordEntry, clock: AppClock, db: SqlDb) {
        LearningStore.record(LearningEvent.HintUsed, entry.cardID, ReviewSource.PUZZLE, clock, db)
        com.enesseval.kilitkelime.core.learning.Mistakes.hint(entry.cardID, clock, db)
    }

    /** Words solved without help count as correct answers. */
    fun recordCompletion(game: CrosswordGame, clock: AppClock, db: SqlDb) {
        for (entry in game.unaidedEntries) {
            LearningStore.record(LearningEvent.Answered(true), entry.cardID, ReviewSource.PUZZLE, clock, db)
        }
    }

    /** Completed daily puzzles, newest first (the archive). */
    fun completedDays(level: CEFRLevel, db: SqlDb): List<LocalDate> =
        db.strings(
            "SELECT puzzle_key FROM puzzle_progress WHERE puzzle_key LIKE ? AND puzzle_key NOT LIKE '%-grid' AND completed_at IS NOT NULL",
            listOf("daily-${level.raw}-%"),
        ).mapNotNull { LocalDates.parse(it.removePrefix("daily-${level.raw}-")) }.sortedDescending()
}

/** Today's puzzle progress, readable by widgets without the grid. */
data class DailyPuzzleSummary(val day: LocalDate, val solved: Int, val total: Int, val cells: Map<Int, Boolean> = emptyMap()) {
    /** The English and the German daily puzzle are kept apart, as their grids are. */
    fun save(db: SqlDb, german: Boolean = false) {
        val grid = cells.keys.sorted().joinToString(",") { "$it:${if (cells[it] == true) 1 else 0}" }
        Settings.set(db, key(german), "$day|$solved|$total|$grid")
    }

    companion object {
        fun of(day: LocalDate, game: CrosswordGame) = DailyPuzzleSummary(day, game.solvedCount, game.puzzle.entries.size, thumbnail(game))

        /** The top-left 8 × 10 of the grid: letter cells, true once their word is solved. */
        fun thumbnail(game: CrosswordGame): Map<Int, Boolean> {
            val cells = HashMap<Int, Boolean>()
            for (entry in game.puzzle.entries) {
                val solved = game.isSolved(entry)
                for (cell in entry.cells) if (cell.col < 8 && cell.row < 10) {
                    val index = cell.row * 8 + cell.col
                    cells[index] = (cells[index] ?: false) || solved
                }
            }
            return cells
        }

        private fun key(german: Boolean) = if (german) SettingKey.DAILY_PUZZLE_SUMMARY_DE else SettingKey.DAILY_PUZZLE_SUMMARY

        /** The summary of the puzzle in the language the puzzles are played in now. */
        fun load(db: SqlDb): DailyPuzzleSummary? {
            val german = Learning.gameLanguage(db) == CardLang.DE
            val raw = Settings.string(db, key(german)) ?: return null
            val parts = raw.split("|")
            if (parts.size < 3) return null
            val day = LocalDates.parse(parts[0]) ?: return null
            val solved = parts[1].toIntOrNull() ?: return null
            val total = parts[2].toIntOrNull() ?: return null
            val cells = HashMap<Int, Boolean>()
            if (parts.size > 3) for (item in parts[3].split(",")) {
                val pair = item.split(":")
                val index = pair.getOrNull(0)?.toIntOrNull()
                if (pair.size == 2 && index != null) cells[index] = pair[1] == "1"
            }
            return DailyPuzzleSummary(day, solved, total, cells)
        }
    }
}
