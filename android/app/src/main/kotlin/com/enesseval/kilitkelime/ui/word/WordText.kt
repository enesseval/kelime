package com.enesseval.kilitkelime.ui.word

import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.ParagraphStyle
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.ReadingLabel
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette

/** The word as it is shown: a German noun carries its article, in the accent colour (docs/V1_5_PLAN.md §4). */
@Composable
fun wordText(card: Card): AnnotatedString {
    val accent = Palette.current.accent
    val word = buildAnnotatedString {
        card.article?.takeIf { it.isNotEmpty() }?.let {
            withStyle(SpanStyle(color = accent)) { append(it) }
            append(card.articleLead.removePrefix(it))
        }
        append(card.word)
    }
    if (Languages.of(card.lang)?.rtl != true) return word
    return buildAnnotatedString { withStyle(ParagraphStyle(textDirection = TextDirection.Rtl)) { append(word) } }
}

/** For the card's sentence: right to left in a language written that way, nothing else changes. */
fun TextStyle.directed(card: Card): TextStyle =
    if (Languages.of(card.lang)?.rtl == true) copy(textDirection = TextDirection.Rtl) else this

/**
 * The reading under a word, small; nothing without one. Never on a quiz choice, nor before the answer when the
 * word is the answer. [short] is for a list row: "[privet]" instead of "Okunuşu: privet".
 */
@Composable
fun Reading(card: Card, short: Boolean = false) {
    val reading = card.reading?.takeIf { it.isNotEmpty() } ?: return
    val text = if (short) AnnotatedString(ReadingLabel.short(reading)) else buildAnnotatedString {
        append(ReadingLabel.PREFIX)
        withStyle(SpanStyle(fontWeight = FontWeight.SemiBold)) { append(reading) }
    }
    Text(
        text, style = KelimeType.ui(14.sp), color = Palette.current.ink2,
        modifier = Modifier.clearAndSetSemantics { contentDescription = ReadingLabel.spoken(reading) },
    )
}
