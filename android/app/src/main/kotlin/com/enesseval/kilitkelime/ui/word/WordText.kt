package com.enesseval.kilitkelime.ui.word

import androidx.compose.runtime.Composable
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.withStyle
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.ui.theme.Palette

/** The word as it is shown: a German noun carries its article, in the accent colour (docs/V1_5_PLAN.md §4). */
@Composable
fun wordText(card: Card): AnnotatedString {
    val accent = Palette.current.accent
    val article = card.article
    if (article.isNullOrEmpty()) return AnnotatedString(card.word)
    return buildAnnotatedString {
        withStyle(SpanStyle(color = accent)) { append(article) }
        append(" ")
        append(card.word)
    }
}
