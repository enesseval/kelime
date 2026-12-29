package com.enesseval.kilitkelime.ui.paywall

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.core.model.PriceLoad
import com.enesseval.kilitkelime.ui.theme.DarkColors
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette

/**
 * The buy button of the Pro page and of the page after the trial: it looks disabled when it is, and
 * offers to load again when the prices did not come. Above it the line about that; the button itself
 * keeps its place and size.
 */
@Composable
fun PriceButton(kind: PriceLoad.Button, title: String, working: Boolean, onBuy: () -> Unit, onRetry: () -> Unit, noteColor: androidx.compose.ui.graphics.Color = DarkColors.ink2) {
    val c = Palette.current
    if (kind == PriceLoad.Button.RETRY) {
        Text(
            "Fiyatlar yüklenemedi. İnternetini kontrol et.", // The default suits the night sky of the trial page; the paywall passes its own theme colour.
            style = KelimeType.ui(13.sp), color = noteColor,
            textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth(),
        )
    }
    val off = kind == PriceLoad.Button.LOADING || kind == PriceLoad.Button.MISSING
    val ink = if (off) c.ink2 else c.onAccent
    Row(
        Modifier.fillMaxWidth().heightIn(min = 56.dp).clip(RoundedCornerShape(14.dp)).background(if (off) c.surface2 else c.accent)
            .clickable(enabled = !off && !working, role = Role.Button, onClick = if (kind == PriceLoad.Button.RETRY) onRetry else onBuy)
            .padding(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically,
    ) {
        if (working || kind == PriceLoad.Button.LOADING) CircularProgressIndicator(color = ink, strokeWidth = 2.dp, modifier = Modifier.size(22.dp))
        if (!working) Text(
            when (kind) {
                PriceLoad.Button.LOADING -> "Fiyatlar yükleniyor"
                PriceLoad.Button.RETRY -> "Tekrar dene"
                else -> title
            },
            style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = ink, textAlign = TextAlign.Center,
        )
    }
}
