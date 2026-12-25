package com.enesseval.kilitkelime.ui.garden

import com.enesseval.kilitkelime.core.review.ShareTexts
import com.enesseval.kilitkelime.store.ShareSheetLauncher
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import androidx.core.content.res.ResourcesCompat
import androidx.core.graphics.createBitmap
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.garden.GardenLayout
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.garden.Plant
import com.enesseval.kilitkelime.core.model.LockFlower
import java.io.File

/** "Bahçeni paylaş": a 1080 × 1920 image with the garden, "N bitki" and the app's name. */
object GardenShare {
    private const val WIDTH = 1080
    private const val HEIGHT = 1920
    private const val ROWS = 5

    fun share(context: Context, plants: List<Plant>, flower: Boolean, theme: GardenTheme) {
        val dir = File(context.cacheDir, "share").apply { mkdirs() }
        val file = File(dir, "kilit-kelime-bahce.png")
        val bitmap = render(context, plants, flower, theme)
        file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        bitmap.recycle()
        Analytics.signal(Analytics.Signal.SHARE_CARD, mapOf("kind" to "Bahçe", "moment" to ShareSheetLauncher.MANUAL))
        Analytics.signal(Analytics.Signal.GARDEN_SHARED)
        ShareSheetLauncher.image(context, file, ShareTexts.invite("garden"), "Bahçe", ShareSheetLauncher.MANUAL)
    }

    private fun render(context: Context, plants: List<Plant>, flower: Boolean, theme: GardenTheme): Bitmap {
        val colors = theme.colors()
        val width = WIDTH.toFloat()
        val bitmap = createBitmap(WIDTH, HEIGHT)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.drawColor(colors.ground)
        canvas.drawBitmap(PlantArt.bitmap(context, colors.background), null, RectF(0f, 0f, width, GardenLayout.backgroundHeight(width)), paint)

        paint.textAlign = Paint.Align.CENTER
        paint.typeface = ResourcesCompat.getFont(context, R.font.newsreader) ?: Typeface.SERIF
        paint.color = colors.ink
        paint.textSize = 120f
        canvas.drawText("${plants.size} bitki", width / 2, 330f, paint)

        // The name sits in the sky too: five rows of plants reach the bottom edge.
        paint.typeface = ResourcesCompat.getFont(context, R.font.hankengrotesk) ?: Typeface.SANS_SERIF
        paint.textSize = 52f
        paint.isFakeBoldText = true
        canvas.drawText("Kilit Kelime", width / 2, 430f, paint)
        paint.isFakeBoldText = false
        paint.textSize = 36f
        canvas.drawText(ShareTexts.CARD_LINE, width / 2, 490f, paint)

        // The screen's own layout and order; a big garden shows its first five rows.
        val cell = GardenLayout.cell(width)
        val shown = GardenLayout.slots(plants, flower).take(GardenLayout.COLUMNS * ROWS)
        shown.mapIndexed { i, plant -> plant to GardenLayout.spot(plant?.cardID ?: LockFlower.ID, i, width) }
            .sortedWith(compareBy({ it.second.row }, { it.second.dy }))
            .forEach { (plant, spot) ->
                val picture = if (plant != null) PlantArt.picture(context, plant) else PlantArt.bitmap(context, R.drawable.garden_plant_lock)
                val scale = cell / GardenLayout.FILE_CELL * spot.scale
                PlantArt.draw(
                    canvas, picture, plant?.thirsty == true, spot.centerX, GardenLayout.firstBaseline(width) + spot.row * cell + spot.dy,
                    picture.width * scale, picture.height * scale, cell, plant != null && spot.flipped, colors.shadow,
                )
            }
        return bitmap
    }
}
