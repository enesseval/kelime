package com.enesseval.kilitkelime.core.garden

/**
 * Where the plants stand (docs/V1_4_PLAN.md §5, "Bahçe görselleri"). Everything is measured in the
 * width of the garden: a cell is a fifth of it, and the same card always gets the same spot.
 */
object GardenLayout {
    const val COLUMNS = 5
    /** A plant is drawn at its file size times cell / 570. */
    const val FILE_CELL = 570f
    private const val BACKGROUND_ASPECT = 2395f / 1290f
    private const val HORIZON = 0.375f

    /** [dy] is measured from the row's base line, downwards. */
    data class Spot(val row: Int, val centerX: Float, val dy: Float, val scale: Float, val flipped: Boolean)

    fun cell(width: Float): Float = width / COLUMNS

    fun backgroundHeight(width: Float): Float = width * BACKGROUND_ASPECT

    /** From the top of the picture, which is not cropped. */
    fun horizon(width: Float): Float = backgroundHeight(width) * HORIZON

    fun firstBaseline(width: Float): Float = horizon(width) + cell(width) * 0.95f

    /** The garden's slots in order; null is the Kilit çiçeği, which takes the first one and moves the rest along. */
    fun <T : Any> slots(plants: List<T>, lockFlower: Boolean): List<T?> = if (lockFlower) listOf<T?>(null) + plants else plants

    fun spot(cardID: String, index: Int, width: Float): Spot {
        val cell = cell(width)
        val row = index / COLUMNS
        val bits = hash(cardID)
        fun unit(shift: Int): Float = ((bits ushr shift) and 0xFFFF).toFloat() / 0xFFFF
        val middle = (index % COLUMNS + 0.5f) * cell + if (row % 2 == 1) cell / 4 else 0f
        val x = middle + (unit(0) * 2 - 1) * cell * 0.09f
        return Spot(
            row = row,
            centerX = x.coerceIn(cell * 0.45f, width - cell * 0.45f),
            dy = (unit(16) * 2 - 1) * cell * 0.08f,
            scale = 0.92f + unit(32) * 0.16f,
            flipped = (bits ushr 48) and 1L == 1L,
        )
    }

    /** FNV-1a with a final mix, so that ids which differ in one letter do not stand alike. */
    private fun hash(id: String): Long {
        var h = -3750763034362895579L
        for (byte in id.toByteArray()) h = (h xor (byte.toLong() and 0xFF)) * 1099511628211L
        h = (h xor (h ushr 30)) * -4658895280553007687L
        h = (h xor (h ushr 27)) * -7723592293110705685L
        return h xor (h ushr 31)
    }
}
