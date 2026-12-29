package com.enesseval.kilitkelime.ui.puzzle

import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.crossword.LanguagePuzzle
import com.enesseval.kilitkelime.core.model.CardLang
import com.enesseval.kilitkelime.core.learning.Learning
import android.content.Context
import com.enesseval.kilitkelime.core.content.Curriculum
import com.enesseval.kilitkelime.core.crossword.CoursePuzzle
import com.enesseval.kilitkelime.core.crossword.Crossword
import com.enesseval.kilitkelime.core.crossword.DailyPuzzle
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.model.CEFRLevel
import java.time.LocalDate
import java.util.concurrent.ConcurrentHashMap

/**
 * Daily puzzles (port of `PuzzleLibrary`): a level with units makes its puzzle from the started
 * units (`CoursePuzzle`); other levels use the bundled puzzle files when they exist.
 */
object PuzzleLibrary {
    /** A day's puzzle of the language played: where its progress is kept and what the archive calls it. */
    data class Daily(val level: CEFRLevel, val key: String, val tag: String, val puzzle: Crossword)

    /** Null when there is none, e.g. too few open words in that language for a whole grid. */
    fun today(context: Context, preferred: CEFRLevel, day: LocalDate, db: SqlDb): Daily? {
        val code = Learning.gameLanguage(db)
        if (code != CardLang.EN) {
            val name = Languages.of(code)?.name.orEmpty()
            return LanguagePuzzle.daily(code, day, db)?.let { Daily(CEFRLevel.A1, LanguagePuzzle.key(code, day), name, it) }
        }
        val (level, puzzle) = daily(context, preferred, day, db) ?: return null
        return Daily(level, DailyPuzzle.key(level, day), level.raw, puzzle)
    }

    private val cache = ConcurrentHashMap<CEFRLevel, List<Crossword>>()

    fun availableLevels(context: Context): List<CEFRLevel> {
        val files = runCatching { context.assets.list("content/puzzles")?.toList() }.getOrNull().orEmpty()
        return CEFRLevel.entries.filter { "${it.raw}.json" in files }
    }

    private fun puzzles(context: Context, level: CEFRLevel): List<Crossword> = cache.getOrPut(level) {
        runCatching {
            context.assets.open("content/puzzles/${level.raw}.json").bufferedReader().use { DailyPuzzle.decode(it.readText()).puzzles }
        }.getOrDefault(emptyList())
    }

    fun daily(context: Context, preferred: CEFRLevel, day: LocalDate, db: SqlDb): Pair<CEFRLevel, Crossword>? {
        if (preferred in Curriculum.levels(db)) return CoursePuzzle.daily(preferred, day, db)?.let { preferred to it }
        val level = DailyPuzzle.level(preferred, availableLevels(context)) ?: return null
        return DailyPuzzle.pick(puzzles(context, level), day)?.let { level to it }
    }
}
