package com.enesseval.kilitkelime.ui.components

import android.util.Size
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.WidgetMode
import com.enesseval.kilitkelime.data.WallpaperBackground
import com.enesseval.kilitkelime.lock.WallpaperRenderer
import com.enesseval.kilitkelime.ui.LocalApp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext

private fun english(word: String, pos: PartOfSpeech, tr: String) = Card("sample-$word", word, pos, CEFRLevel.B1, listOf(tr), "", "")

private val thrive = english("thrive", PartOfSpeech.VERB, "gelişmek")
private val eager = english("eager", PartOfSpeech.ADJECTIVE, "istekli")
private val vivid = english("vivid", PartOfSpeech.ADJECTIVE, "canlı")

/** A language's sample words as cards, in its registry order. */
private fun samples(language: Language): List<Card> = language.samples.map { (article, word, meaning) ->
    Card("sample-$word", word, PartOfSpeech.NOUN, CEFRLevel.A1, listOf(meaning), "", "", lang = language.code, article = article.ifEmpty { null })
}

/** The words a preview shows in turn: [languages] are the ones beside English it speaks of. */
fun lockSamples(languages: List<Language>, english: Boolean): List<Card> {
    // One from each language before any second one.
    val lists = languages.map(::samples)
    val others = (0 until (lists.maxOfOrNull { it.size } ?: 0)).flatMap { i -> lists.mapNotNull { it.getOrNull(i) } }
    if (!english && others.isNotEmpty()) return others.take(maxOf(3, languages.size))
    if (others.isEmpty()) return listOf(thrive, eager, vivid)
    val own = listOf(thrive, eager, vivid)
    return (0 until maxOf(2, minOf(languages.size, own.size))).flatMap { listOfNotNull(own[it], others.getOrNull(it)) }
}

private const val SCREEN_W = 720
private const val SCREEN_H = 1600
/** The part of the screen shown, from the top. */
private const val SHOWN = 0.46f
/** Under the clock: one of the places the word can be set to in "Kilit ekranı kelimesi". */
private const val WORD_AT = 0.3f

/**
 * The upper half of a locked phone as Android really shows the word (docs/V1_5_PLAN.md §8): written on the
 * wallpaper by the app's own renderer, under the clock. One word at a time.
 */
@Composable
fun LockPreview(cards: List<Card>, width: Dp, modifier: Modifier = Modifier) {
    val app = LocalApp.current
    var index by remember(cards) { mutableStateOf(0) }
    val still = rememberReduceMotion()
    LaunchedEffect(cards, still) {
        while (!still) {
            delay(2500)
            index = (index + 1) % cards.size
        }
    }
    val pictures by produceState(emptyList<androidx.compose.ui.graphics.ImageBitmap>(), cards) {
        value = withContext(Dispatchers.Default) {
            cards.map { card ->
                val full = app.lockScreen.renderer.render(
                    WallpaperRenderer.Spec(card, null, WidgetMode.CARD, WallpaperBackground.DUSK, WORD_AT), Size(SCREEN_W, SCREEN_H),
                )
                android.graphics.Bitmap.createBitmap(full, 0, 0, SCREEN_W, (SCREEN_H * SHOWN).toInt()).asImageBitmap()
            }
        }
    }
    val card = cards[index % cards.size]
    val frame = RoundedCornerShape(topStart = 34.dp, topEnd = 34.dp)
    Box(
        modifier.width(width + 14.dp).clip(frame).background(Color(0xFF0B0B0D)).padding(start = 7.dp, end = 7.dp, top = 7.dp)
            .clearAndSetSemantics { contentDescription = "Kilit ekranında ${card.display}, ${card.meaning}" },
    ) {
        Box(
            Modifier.width(width).aspectRatio(SCREEN_W / (SCREEN_H * SHOWN)).clip(RoundedCornerShape(topStart = 27.dp, topEnd = 27.dp))
                .background(Color(WallpaperBackground.DUSK.top)),
        ) {
            pictures.getOrNull(index % cards.size)?.let { Image(it, null, Modifier.fillMaxSize(), contentScale = ContentScale.FillBounds) }
            Box(Modifier.align(Alignment.TopCenter).padding(top = 9.dp).size(9.dp).clip(CircleShape).background(Color(0xFF0B0B0D)))
            // The system's clock, sized with the picture rather than with the text setting.
            val clock = with(LocalDensity.current) { (width * 0.2f).toSp() }
            Text(
                "09:41", fontFamily = FontFamily.SansSerif, fontWeight = FontWeight.Light, fontSize = clock, color = Color(0xFFF2EEE7),
                modifier = Modifier.align(Alignment.TopCenter).padding(top = width * 0.16f),
            )
        }
    }
}
