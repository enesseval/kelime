package com.enesseval.kilitkelime.ui.garden

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import androidx.core.content.FileProvider
import androidx.core.content.res.ResourcesCompat
import androidx.core.graphics.createBitmap
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.garden.GardenLayout
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.garden.Plant
import java.io.File

/** "Bahçeni paylaş": a 1080 × 1920 image with the garden, "N bitki" and the app's name. */
object GardenShare {
    private const val WIDTH = 1080
    private const val HEIGHT = 1920
    private const val ROWS = 5

    fun share(context: Context, plants: List<Plant>, theme: GardenTheme) {
        val dir = File(context.cacheDir, "share").apply { mkdirs() }
        val file = File(dir, "kilit-kelime-bahce.png")
        val bitmap = render(context, plants, theme)
        file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        bitmap.recycle()
        Analytics.signal(Analytics.Signal.SHARE_CARD, mapOf("kind" to "Bahçe"))
        Analytics.signal(Analytics.Signal.GARDEN_SHARED)
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.files", file)
        val send = Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM, uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        context.startActivity(Intent.createChooser(send, "Paylaş").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    private fun render(context: Context, plants: List<Plant>, theme: GardenTheme): Bitmap {
        val colors = theme.colors()
        val width = WIDTH.toFloat()
        val bitmap = createBitmap(WIDTH, HEIGHT)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.drawColor(colors.ground)
        val top = -GardenLayout.cropped(width)
        canvas.drawBitmap(PlantArt.bitmap(context, colors.background), null, RectF(0f, top, width, top + GardenLayout.backgroundHeight(width)), paint)

        paint.textAlign = Paint.Align.CENTER
        paint.typeface = ResourcesCompat.getFont(context, R.font.newsreader) ?: Typeface.SERIF
        paint.color = colors.ink
        paint.textSize = 120f
        canvas.drawText("${plants.size} bitki", width / 2, 300f, paint)

        // The screen's own layout; a big garden shows its biggest plants, as many as fit above the name.
        val cell = GardenLayout.cell(width)
        val shown = Garden.order(Garden.biggest(plants, GardenLayout.COLUMNS * ROWS))
        shown.mapIndexed { i, plant -> plant to GardenLayout.spot(plant.cardID, i, width) }
            .sortedWith(compareBy({ it.second.row }, { it.second.dy }))
            .forEach { (plant, spot) ->
                val picture = PlantArt.picture(context, plant)
                val scale = cell / GardenLayout.FILE_CELL * spot.scale
                PlantArt.draw(
                    canvas, picture, plant.thirsty, spot.centerX, GardenLayout.firstBaseline(width) + spot.row * cell + spot.dy,
                    picture.width * scale, picture.height * scale, cell, spot.flipped, colors.shadow,
                )
            }

        paint.typeface = ResourcesCompat.getFont(context, R.font.hankengrotesk) ?: Typeface.SANS_SERIF
        paint.color = colors.ink
        paint.textSize = 52f
        paint.isFakeBoldText = true
        canvas.drawText("Kilit Kelime", width / 2, HEIGHT - 70f, paint)
        return bitmap
    }
}
