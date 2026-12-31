package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.crossword.DailyPuzzleSummary
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class PuzzleThumbnailShapeTest {
    /** Cells given as (row, column) on the 8-wide thumbnail. */
    private fun cells(vararg places: Pair<Int, Int>) = places.associate { (row, col) -> row * 8 + col to false }

    private fun longerSide(columns: Int, rows: Int, cell: Float) = maxOf(columns, rows).let { cell * it + 0.6f * (it - 1) }

    @Test
    fun wideShapeAtTheTop() {
        val shape = DailyPuzzleSummary.trimmed(cells(0 to 0, 0 to 7, 1 to 3))
        assertEquals(8 to 2, shape.columns to shape.rows)
        assertEquals(setOf(0, 7, 11), shape.cells.keys)
        assertEquals(28f, longerSide(shape.columns, shape.rows, shape.cellSize(28f, 0.6f)), 0.001f)
    }

    @Test
    fun tallShape() {
        val shape = DailyPuzzleSummary.trimmed(cells(0 to 2, 9 to 2, 4 to 3))
        assertEquals(2 to 10, shape.columns to shape.rows)
        assertEquals(setOf(0, 18, 9), shape.cells.keys)
        assertEquals(28f, longerSide(shape.columns, shape.rows, shape.cellSize(28f, 0.6f)), 0.001f)
    }

    @Test
    fun smallShapeAwayFromTheCornerKeepsSmallSquares() {
        val shape = DailyPuzzleSummary.trimmed(mapOf(2 * 8 + 5 to true, 3 * 8 + 5 to false))
        assertEquals(1 to 2, shape.columns to shape.rows)
        assertEquals(mapOf(0 to true, 1 to false), shape.cells)
        assertEquals(5f, shape.cellSize(28f, 0.6f), 0f)
    }

    @Test
    fun insetsCentreTheShapeInTheFullArea() {
        // 8 wide and 2 tall: full width, four rows of space above.
        assertEquals(0f to 24f, DailyPuzzleSummary.trimmed(cells(0 to 0, 0 to 7, 1 to 3)).insets(6f))
        // An odd difference lands on half a square.
        assertEquals(21f to 21f, DailyPuzzleSummary.trimmed(cells(0 to 0, 2 to 0)).insets(6f))
        // A full area gets none.
        assertEquals(0f to 0f, DailyPuzzleSummary.trimmed(cells(0 to 0, 9 to 7)).insets(6f))
    }

    @Test
    fun noCells() {
        val shape = DailyPuzzleSummary.trimmed(emptyMap())
        assertEquals(0 to 0, shape.columns to shape.rows)
        assertTrue(shape.cells.isEmpty())
    }
}
