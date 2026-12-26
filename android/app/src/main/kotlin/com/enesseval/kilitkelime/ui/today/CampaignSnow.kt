package com.enesseval.kilitkelime.ui.today

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.unit.dp
import com.enesseval.kilitkelime.ui.components.edgeSnow
import com.enesseval.kilitkelime.ui.components.rememberSnow
import com.enesseval.kilitkelime.ui.theme.Palette

/**
 * The snow on top of the campaign card (6 to 10 dp) and of its button (4 to 6), where [button] is inside the
 * card. It is there whatever the winter switch says: the card is dark itself.
 */
@Composable
fun rememberCampaignSnow(button: () -> Rect, onOpen: () -> Unit, onSwept: () -> Unit): Modifier {
    val rect by rememberUpdatedState(button)
    val above = 12.dp
    val light = !Palette.current.isDark
    return rememberSnow(
        // The card's own snow stands against the page; the button's lies on the card's green.
        onLight = { light && it == 0 },
        above = above,
        regions = { size ->
            val top = above.toPx()
            val at = rect()
            listOf(
                edgeSnow(0f, size.width, top, 16.dp.toPx(), 10.dp.toPx(), 0f),
                if (at.isEmpty) emptyList() else edgeSnow(at.left, at.right, top + at.top, 14.dp.toPx(), 6.dp.toPx(), 7f),
            )
        },
        reach = { true },
        onSwept = onSwept,
        // A tap on the button's snow is a tap on the button.
        tap = {
            val at = rect()
            val top = above.toPx() + at.top
            if (!at.isEmpty && it.x in at.left..at.right && it.y in (top - 8.dp.toPx())..top) onOpen()
        },
    )
}
