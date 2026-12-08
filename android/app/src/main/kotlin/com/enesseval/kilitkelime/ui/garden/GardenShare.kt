package com.enesseval.kilitkelime.ui.garden

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Shader
import android.graphics.Typeface
import androidx.core.content.FileProvider
import androidx.core.content.res.ResourcesCompat
import androidx.core.graphics.createBitmap
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.garden.Plant
import java.io.File

/** "Bahçeni paylaş": a 1080 × 1920 image with the garden, "N bitki" and the app's name. */
object GardenShare {
    private const val WIDTH = 1080
    private const val HEIGHT = 1920
    private const val COLUMNS = 5
    private const val ROWS = 6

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
        val bitmap = createBitmap(WIDTH, HEIGHT)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.shader = LinearGradient(0f, 0f, 0f, 760f, colors.skyTop, colors.skyBottom, Shader.TileMode.CLAMP)
        canvas.drawRect(0f, 0f, WIDTH.toFloat(), HEIGHT.toFloat(), paint)
        paint.shader = null
        paint.color = colors.ground
        canvas.drawRect(0f, 460f, WIDTH.toFloat(), HEIGHT.toFloat(), paint)

        paint.textAlign = Paint.Align.CENTER
        paint.typeface = ResourcesCompat.getFont(context, R.font.newsreader) ?: Typeface.SERIF
        paint.color = colors.ink
        paint.textSize = 120f
        canvas.drawText("${plants.size} bitki", WIDTH / 2f, 330f, paint)

        // The biggest plants first, centred rows of five.
        val cell = 200f
        plants.sortedByDescending { it.stage }.take(COLUMNS * ROWS).chunked(COLUMNS).forEachIndexed { row, line ->
            val left = (WIDTH - line.size * cell) / 2f
            line.forEachIndexed { column, plant -> PlantArt.draw(canvas, plant, left + column * cell, 520f + row * cell, cell, colors.soil) }
        }

        paint.typeface = ResourcesCompat.getFont(context, R.font.hankengrotesk) ?: Typeface.SANS_SERIF
        paint.color = colors.ink
        paint.textSize = 52f
        paint.isFakeBoldText = true
        canvas.drawText("Kilit Kelime", WIDTH / 2f, HEIGHT - 90f, paint)
        return bitmap
    }
}
