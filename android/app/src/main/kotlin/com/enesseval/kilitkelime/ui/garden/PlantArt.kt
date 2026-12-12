package com.enesseval.kilitkelime.ui.garden

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.garden.Plant
import com.enesseval.kilitkelime.core.garden.PlantStage

/** What a theme changes besides its picture: the flat ground below it, the text and the shadows. */
data class GardenColors(val ground: Int, val ink: Int, val shadow: Int, val background: Int)

fun GardenTheme.colors(): GardenColors = when (this) {
    GardenTheme.DAY -> GardenColors(0xFFC3D59D.toInt(), 0xFF233C2D.toInt(), 0x3D28461E, R.drawable.garden_bg_day)
    GardenTheme.NIGHT -> GardenColors(0xFF415847.toInt(), 0xFFEBEEE1.toInt(), 0x59050F14, R.drawable.garden_bg_night)
    GardenTheme.AUTUMN -> GardenColors(0xFFCEBB73.toInt(), 0xFF503723.toInt(), 0x3D5A5014, R.drawable.garden_bg_autumn)
}

/**
 * The plant pictures, drawn on an Android canvas so that the screen, the home card and the share image
 * use the same drawing.
 */
object PlantArt {
    private const val DROP = 0xFF4AA3DF.toInt()
    private val cache = HashMap<Int, Bitmap>()

    fun bitmap(context: Context, resource: Int): Bitmap = synchronized(cache) {
        cache.getOrPut(resource) { BitmapFactory.decodeResource(context.resources, resource, BitmapFactory.Options().apply { inScaled = false }) }
    }

    /** A seed is never thirsty, so it has no second picture. */
    fun picture(context: Context, plant: Plant): Bitmap = bitmap(
        context,
        when (plant.stage) {
            PlantStage.SEED -> R.drawable.garden_plant_1
            PlantStage.SPROUT -> if (plant.thirsty) R.drawable.garden_plant_2_thirsty else R.drawable.garden_plant_2
            PlantStage.SAPLING -> if (plant.thirsty) R.drawable.garden_plant_3_thirsty else R.drawable.garden_plant_3
            PlantStage.FLOWER -> if (plant.thirsty) R.drawable.garden_plant_4_thirsty else R.drawable.garden_plant_4
            PlantStage.TREE -> if (plant.thirsty) R.drawable.garden_plant_5_thirsty else R.drawable.garden_plant_5
            PlantStage.FRUIT -> if (plant.thirsty) R.drawable.garden_plant_6_thirsty else R.drawable.garden_plant_6
        },
    )

    /**
     * Shadow, plant and water drop. The plant stands on ([centerX], [baseline]), [width] × [height];
     * [cell] sizes the shadow and the drop.
     */
    fun draw(
        canvas: Canvas, picture: Bitmap, thirsty: Boolean, centerX: Float, baseline: Float,
        width: Float, height: Float, cell: Float, flipped: Boolean, shadow: Int,
    ) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        // A circle with a soft edge, squeezed into the oval.
        val radius = width / 2
        canvas.save()
        canvas.translate(centerX, baseline)
        canvas.scale(1f, cell * 0.13f / width)
        paint.shader = RadialGradient(0f, 0f, radius, intArrayOf(shadow, shadow, shadow and 0x00FFFFFF), floatArrayOf(0f, 0.6f, 1f), Shader.TileMode.CLAMP)
        canvas.drawCircle(0f, 0f, radius, paint)
        canvas.restore()
        paint.shader = null

        canvas.save()
        if (flipped) canvas.scale(-1f, 1f, centerX, 0f)
        canvas.drawBitmap(picture, null, RectF(centerX - width / 2, baseline - height, centerX + width / 2, baseline), paint)
        canvas.restore()
        if (thirsty) drop(canvas, paint, centerX + width * 0.36f, baseline - height, cell * 0.20f)
    }

    /** The water drop alone, for the "Yenilikler" page where it falls onto the tree. */
    fun drop(canvas: Canvas, paint: Paint, x: Float, top: Float, height: Float) {
        val half = height * 0.34f
        val bottom = top + height
        val path = Path().apply {
            moveTo(x, top)
            cubicTo(x + half * 0.35f, top + height * 0.3f, x + half, top + height * 0.46f, x + half, bottom - half)
            arcTo(RectF(x - half, bottom - half * 2, x + half, bottom), 0f, 180f)
            cubicTo(x - half, top + height * 0.46f, x - half * 0.35f, top + height * 0.3f, x, top)
            close()
        }
        paint.color = DROP
        canvas.drawPath(path, paint)
    }
}
