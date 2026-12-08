package com.enesseval.kilitkelime.ui.garden

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.garden.Plant
import com.enesseval.kilitkelime.core.garden.PlantStage
import com.enesseval.kilitkelime.core.model.CEFRLevel

/** Sky and ground are all a theme changes (docs/V1_4_PLAN.md §5). */
data class GardenColors(val skyTop: Int, val skyBottom: Int, val ground: Int, val soil: Int, val ink: Int, val ink2: Int)

fun GardenTheme.colors(): GardenColors = when (this) {
    GardenTheme.DAY -> GardenColors(0xFFBFE0F5.toInt(), 0xFFEFF7EE.toInt(), 0xFFD9E8C4.toInt(), 0xFF9A7350.toInt(), 0xFF1E2A22.toInt(), 0xFF4D5C50.toInt())
    GardenTheme.NIGHT -> GardenColors(0xFF080D24.toInt(), 0xFF1B2942.toInt(), 0xFF22334A.toInt(), 0xFF4A3B34.toInt(), 0xFFF2EEE7.toInt(), 0xFFB9C2D6.toInt())
    GardenTheme.AUTUMN -> GardenColors(0xFFF3C58B.toInt(), 0xFFF9E7CC.toInt(), 0xFFD9A86A.toInt(), 0xFF7A4A28.toInt(), 0xFF3A2412.toInt(), 0xFF6B4A30.toInt())
}

/**
 * The plants, drawn in code on an Android canvas so the screen and the share image use the same drawing.
 * Each is drawn into a square of side `size` whose top-left corner is (`left`, `top`).
 */
object PlantArt {
    private const val STEM = 0xFF4E8A4A.toInt()
    private const val LEAF = 0xFF6DAE5B.toInt()
    private const val TRUNK = 0xFF8A5E3B.toInt()
    private const val DROP = 0xFF3B8FE0.toInt()

    /** One tone per level; the learner's own words are neutral. */
    fun tone(level: CEFRLevel?): Int = when (level) {
        CEFRLevel.A1 -> 0xFF7CBF4E.toInt()
        CEFRLevel.A2 -> 0xFF2FA88F.toInt()
        CEFRLevel.B1 -> 0xFF4B8BE0.toInt()
        CEFRLevel.B2 -> 0xFF8B6BD9.toInt()
        CEFRLevel.C1 -> 0xFFE0629B.toInt()
        CEFRLevel.C2 -> 0xFFE8873A.toInt()
        null -> 0xFF93A090.toInt()
    }

    fun draw(canvas: Canvas, plant: Plant, left: Float, top: Float, size: Float, soil: Int) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        canvas.save()
        canvas.translate(left, top)
        canvas.scale(size / 100f, size / 100f) // everything below is on a 100 × 100 square
        paint.color = soil
        canvas.drawOval(RectF(22f, 82f, 78f, 96f), paint)
        canvas.save()
        if (plant.thirsty) canvas.rotate(13f, 50f, 88f)
        stage(canvas, paint, plant)
        canvas.restore()
        if (plant.thirsty) drop(canvas, paint)
        canvas.restore()
    }

    private fun stage(canvas: Canvas, paint: Paint, plant: Plant) {
        val tone = tone(plant.level)
        val v = plant.variant
        when (plant.stage) {
            PlantStage.SEED -> {
                paint.color = tone
                canvas.save()
                canvas.rotate(listOf(-28f, 0f, 30f)[v], 50f, 82f)
                canvas.drawOval(RectF(41f, 74f, 59f, 87f), paint)
                canvas.restore()
            }
            PlantStage.SPROUT -> {
                stem(canvas, paint, 62f)
                leaf(canvas, paint, 50f, 66f, -50f - v * 8, 22f, tone)
                leaf(canvas, paint, 50f, 64f, 50f + v * 8, 22f, tone)
            }
            PlantStage.SAPLING -> {
                stem(canvas, paint, 40f)
                leaf(canvas, paint, 50f, 72f, -65f, 24f - v * 2, LEAF)
                leaf(canvas, paint, 50f, 64f, 65f, 22f + v * 2, LEAF)
                leaf(canvas, paint, 50f, 48f, -40f, 20f, tone)
                leaf(canvas, paint, 50f, 44f, 40f, 20f, tone)
                if (v == 2) leaf(canvas, paint, 50f, 42f, 0f, 18f, tone)
            }
            PlantStage.FLOWER -> {
                stem(canvas, paint, 40f)
                leaf(canvas, paint, 50f, 72f, -62f, 24f, LEAF)
                leaf(canvas, paint, 50f, 66f, 62f, 24f, LEAF)
                val petals = listOf(5, 6, 8)[v]
                for (i in 0 until petals) leaf(canvas, paint, 50f, 34f, i * 360f / petals, 22f, tone)
                paint.color = 0xFFF6CF4A.toInt()
                canvas.drawCircle(50f, 34f, 8f, paint)
            }
            PlantStage.TREE, PlantStage.FRUIT -> {
                paint.color = TRUNK
                canvas.drawRoundRect(RectF(44f, 52f, 56f, 90f), 4f, 4f, paint)
                crown(canvas, paint, tone, v)
                if (plant.stage == PlantStage.FRUIT) {
                    paint.color = 0xFFE5483B.toInt()
                    for ((x, y) in listOf(36f to 38f, 58f to 26f, 65f to 46f, 46f to 50f)) canvas.drawCircle(x, y, 5f, paint)
                }
            }
        }
    }

    /** Round, tall or three-part. */
    private fun crown(canvas: Canvas, paint: Paint, tone: Int, variant: Int) {
        paint.color = tone
        when (variant) {
            0 -> canvas.drawCircle(50f, 38f, 28f, paint)
            1 -> canvas.drawOval(RectF(28f, 6f, 72f, 66f), paint)
            else -> {
                canvas.drawCircle(36f, 44f, 19f, paint)
                canvas.drawCircle(64f, 44f, 19f, paint)
                canvas.drawCircle(50f, 28f, 22f, paint)
            }
        }
    }

    private fun stem(canvas: Canvas, paint: Paint, topY: Float) {
        paint.color = STEM
        canvas.drawRoundRect(RectF(47.5f, topY, 52.5f, 88f), 2.5f, 2.5f, paint)
    }

    /** A pointed oval from (x, y), `length` long, turned `angle` degrees from straight up. */
    private fun leaf(canvas: Canvas, paint: Paint, x: Float, y: Float, angle: Float, length: Float, color: Int) {
        val half = length * 0.34f
        val path = Path().apply {
            moveTo(x, y)
            quadTo(x - half * 1.6f, y - length * 0.6f, x, y - length)
            quadTo(x + half * 1.6f, y - length * 0.6f, x, y)
            close()
        }
        canvas.save()
        canvas.rotate(angle, x, y)
        paint.color = color
        canvas.drawPath(path, paint)
        canvas.restore()
    }

    private fun drop(canvas: Canvas, paint: Paint) {
        paint.color = DROP
        val path = Path().apply {
            moveTo(18f, 40f)
            quadTo(29f, 55f, 25f, 60f)
            quadTo(18f, 68f, 11f, 60f)
            quadTo(7f, 55f, 18f, 40f)
            close()
        }
        canvas.drawPath(path, paint)
    }
}
