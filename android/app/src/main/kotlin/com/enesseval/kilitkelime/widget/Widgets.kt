package com.enesseval.kilitkelime.widget

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionParametersOf
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.ContentScale
import androidx.glance.layout.Row
import androidx.glance.layout.RowScope
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.text.FontFamily
import androidx.glance.text.FontStyle
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.enesseval.kilitkelime.core.crossword.DailyPuzzleSummary
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.MainActivity
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.core.learning.SystemRandom
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.model.ReadingLabel
import com.enesseval.kilitkelime.core.model.WidgetMode
import com.enesseval.kilitkelime.core.model.WidgetThemeID
import com.enesseval.kilitkelime.core.widgets.WidgetActions
import com.enesseval.kilitkelime.core.widgets.WidgetLog
import com.enesseval.kilitkelime.core.widgets.WidgetLogEntry
import com.enesseval.kilitkelime.core.widgets.WidgetSnapshot
import com.enesseval.kilitkelime.core.widgets.WidgetTimelineBuilder
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.update

/** Updates every Glance widget; called by LockScreenUpdater after each change and slot. */
object Widgets {
    /** Goes up before every update: a widget whose Glance session is still alive reads its data again. */
    internal val revision = MutableStateFlow(0)

    suspend fun updateAll(context: Context) {
        revision.update { it + 1 }
        runCatching { CardWidget().updateAll(context) }
        runCatching { QuizWidget().updateAll(context) }
        runCatching { LargeWidget().updateAll(context) }
    }

    suspend fun updateQuiz(context: Context) {
        revision.update { it + 1 }
        QuizWidget().updateAll(context)
    }
}

/** Widget colours per theme (WidgetThemes.swift), light and dark. */
internal class WidgetColors(val background: ColorProvider, val ink: ColorProvider, val ink2: ColorProvider, val chip: ColorProvider, val word: ColorProvider)

internal fun colors(theme: WidgetThemeID): WidgetColors {
    fun c(light: Long, dark: Long) = ColorProvider(day = Color(light), night = Color(dark))
    return when (theme) {
        WidgetThemeID.PAPER -> WidgetColors(c(0xFFFBF9F5, 0xFF1C1B19), c(0xFF1B1916, 0xFFF2EEE7), c(0xFF6A6359, 0xFFA39C91), c(0xFFEAE6DE, 0xFF2A2825), c(0xFF1B1916, 0xFFF2EEE7))
        WidgetThemeID.INK -> WidgetColors(c(0xFF000000, 0xFF000000), c(0xFFFFFFFF, 0xFFFFFFFF), c(0xFF9B958C, 0xFF9B958C), c(0xFF1F1E1C, 0xFF1F1E1C), c(0xFFFFFFFF, 0xFFFFFFFF))
        WidgetThemeID.GLASS -> WidgetColors(c(0xFFDCE4EC, 0xFF27303A), c(0xFF13202D, 0xFFEEF3F8), c(0xFF5A6A7B, 0xFFA8B5C3), c(0xFFC9D3DE, 0xFF36414D), c(0xFF13202D, 0xFFEEF3F8))
        WidgetThemeID.EMBER -> WidgetColors(c(0xFF2B1B15, 0xFF2B1B15), c(0xFFF7EBE2, 0xFFF7EBE2), c(0xFFC6A999, 0xFFC6A999), c(0xFF3E2A21, 0xFF3E2A21), c(0xFFF29155, 0xFFF29155))
        WidgetThemeID.MONO -> WidgetColors(c(0xFFFFFFFF, 0xFF0B0B0B), c(0xFF0B0B0B, 0xFFFFFFFF), c(0xFF6B6B6B, 0xFF9A9A9A), c(0xFFEDEDED, 0xFF222222), c(0xFF0B0B0B, 0xFFFFFFFF))
    }
}

private val amber = ColorProvider(day = Color(0xFFE49839), night = Color(0xFFEEAC53))
private val amberBg = ColorProvider(day = Color(0xFFFFECCD), night = Color(0xFF442A08))
private val amberInk = ColorProvider(day = Color(0xFF915114), night = Color(0xFFFBC77C))
private val green = ColorProvider(day = Color(0xFF50986B), night = Color(0xFF75BE8F))
private val greenBg = ColorProvider(day = Color(0xFFE0F5E6), night = Color(0xFF1A3123))
private val greenInk = ColorProvider(day = Color(0xFF285F3F), night = Color(0xFFA1DBB4))

internal fun openWord(context: Context, card: Card, snapshot: WidgetSnapshot, source: String) = actionStartActivity(
    Intent(Intent.ACTION_VIEW, Uri.parse("kelime://word/${card.id}?src=$source&slot=${snapshot.slotStart.epochSecond}"), context, MainActivity::class.java),
)

internal fun openPuzzle(context: Context) =
    actionStartActivity(Intent(Intent.ACTION_VIEW, Uri.parse("kelime://puzzle"), context, MainActivity::class.java))

/** The Play tab, for someone whose languages have no crossword. */
internal fun openPlay(context: Context) =
    actionStartActivity(Intent(Intent.ACTION_VIEW, Uri.parse("kelime://play"), context, MainActivity::class.java))

internal fun openApp(context: Context) = actionStartActivity(Intent(context, MainActivity::class.java))

private suspend fun load(context: Context, mode: WidgetMode? = null): WidgetSnapshot? {
    val app = context.applicationContext as KilitKelimeApp
    return runCatching { app.model.read { db -> WidgetTimelineBuilder.current(db, app.model.clock, SystemRandom(), mode) } }.getOrNull()
}

/**
 * The data on screen. `updateAll` does not run `provideGlance` again while the widget's session is
 * alive (about a minute), so what was read there would stay: an answer or a mark showed up late or
 * never. [loadedAt] is [Widgets.revision] from before [initial] was read.
 */
@Composable
private fun live(initial: WidgetSnapshot?, loadedAt: Int, load: suspend () -> WidgetSnapshot?): WidgetSnapshot? {
    val revision by Widgets.revision.collectAsState()
    var snapshot by remember { mutableStateOf(initial) }
    LaunchedEffect(revision) { if (revision != loadedAt) load()?.let { snapshot = it } }
    return snapshot
}

@Composable
private fun Empty(context: Context, c: WidgetColors) {
    Column(
        modifier = GlanceModifier.fillMaxSize().background(c.background).padding(14.dp).clickable(openApp(context)),
        verticalAlignment = Alignment.Bottom,
    ) {
        Text("Kelimelerini görmek için uygulamayı bir kez aç", style = TextStyle(color = c.ink, fontSize = 14.sp))
    }
}

@Composable
private fun StateDot(state: LearningState) {
    // A drawable, not cornerRadius: that only works from Android 12, and the dot was a square below it.
    val dot = when (state) {
        LearningState.NEW -> R.drawable.widget_dot_new
        LearningState.STRUGGLING -> R.drawable.widget_dot_struggling
        LearningState.LEARNED -> R.drawable.widget_dot_learned
    }
    Image(provider = ImageProvider(dot), contentDescription = null, modifier = GlanceModifier.size(10.dp))
}

/** "[privet]" under the word; a screen reader says "Okunuşu, privet". */
@Composable
private fun ReadingLine(reading: String, color: ColorProvider) {
    Text(
        ReadingLabel.short(reading), maxLines = 1, style = TextStyle(color = color, fontSize = 12.sp),
        modifier = GlanceModifier.semantics { contentDescription = ReadingLabel.spoken(reading) },
    )
}

/** Rounded corners on every Android: cornerRadius from 12 on, a tinted shape below it (colours must be opaque). */
private fun GlanceModifier.rounded(color: ColorProvider, radius: Dp): GlanceModifier =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        cornerRadius(radius).background(color)
    } else {
        val shape = if (radius >= 22.dp) R.drawable.widget_round_22 else R.drawable.widget_round_12
        background(ImageProvider(shape), ContentScale.FillBounds, ColorFilter.tint(color))
    }

private val serif = FontFamily.Serif

// ---------------------------------------------------------------------------------------------
// Kart (small and medium)

class CardWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val loadedAt = Widgets.revision.value
        val snapshot = load(context, WidgetMode.CARD)
        provideContent { CardContent(context, live(snapshot, loadedAt) { load(context, WidgetMode.CARD) }) }
    }

    @Composable
    private fun CardContent(context: Context, snapshot: WidgetSnapshot?) {
        val c = colors(snapshot?.theme ?: WidgetThemeID.PAPER)
        val card = snapshot?.card ?: return Empty(context, c)
        val size = androidx.glance.LocalSize.current
        val medium = size.width >= 220.dp
        Column(
            modifier = GlanceModifier.fillMaxSize().rounded(c.background, 22.dp).padding(16.dp)
                .clickable(openWord(context, card, snapshot, "card")),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically, modifier = GlanceModifier.fillMaxWidth()) {
                Text(card.level.raw, style = TextStyle(color = c.ink2, fontSize = 11.sp, fontWeight = FontWeight.Bold))
                Spacer(GlanceModifier.defaultWeight())
                StateDot(snapshot.state)
            }
            Spacer(GlanceModifier.defaultWeight())
            Text(
                card.closed(card.display),
                maxLines = if (card.isPhrase || card.isForeign) 2 else 1,
                style = TextStyle(color = c.word, fontSize = (if (card.isForeign) foreignSize(card, size.width.value - 32, 32) else wordSize(card)).sp, fontFamily = serif),
            )
            val reading = card.reading?.takeIf { it.isNotEmpty() }
            if (medium && reading != null) ReadingLine(reading, c.ink2)
            Text(
                if (medium) "${card.pos.label}  ${card.meaning}" else card.meaning,
                maxLines = 2,
                style = TextStyle(color = c.ink, fontSize = 14.sp),
            )
            if (medium) {
                Spacer(GlanceModifier.height(10.dp))
                Row(modifier = GlanceModifier.fillMaxWidth()) {
                    ActionButton("Biliyorum", greenBg, greenInk, actionRunCallback<MarkAction>(actionParametersOf(MarkAction.card to card.id, MarkAction.kind to "known")))
                    Spacer(GlanceModifier.width(8.dp))
                    ActionButton("Zorlanıyorum", amberBg, amberInk, actionRunCallback<MarkAction>(actionParametersOf(MarkAction.card to card.id, MarkAction.kind to "struggling")))
                }
            }
        }
    }

    private fun wordSize(card: Card): Int = when {
        card.isPhrase -> 21
        card.word.length <= 9 -> 32
        card.word.length <= 12 -> 26
        else -> 21
    }
}

/** Arabic has no italic, and a slanted line clips the marks over its first letter. */
private fun slant(card: Card) = if (Languages.of(card.lang)?.rtl == true) FontStyle.Normal else FontStyle.Italic

/**
 * A long German word gets smaller instead of being cut (docs/V1_5_PLAN.md §4): sized by its longest part
 * (the article may take its own line) against [width] dp. The text is in sp, so the system font size is
 * divided out. English cards keep [base].
 */
@Composable
private fun foreignSize(card: Card, width: Float, base: Int): Int {
    if (!card.isForeign) return base
    val longest = card.display.split(' ').maxOf { it.length }
    return fitSize(longest, width, base)
}

/** The sp size at which [letters] serif letters fit in [width] dp, never above [base]. */
@Composable
private fun fitSize(letters: Int, width: Float, base: Int): Int {
    val fontScale = androidx.glance.LocalContext.current.resources.configuration.fontScale
    return (width / (letters * 0.56f * fontScale)).toInt().coerceIn(9, base)
}

@Composable
private fun RowScope.ActionButton(title: String, background: ColorProvider, ink: ColorProvider, action: androidx.glance.action.Action) {
    Box(
        modifier = GlanceModifier.defaultWeight().height(40.dp).rounded(background, 12.dp).clickable(action),
        contentAlignment = Alignment.Center,
    ) {
        Text(title, style = TextStyle(color = ink, fontSize = 14.sp, fontWeight = FontWeight.Medium))
    }
}

class CardWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = CardWidget()

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        com.enesseval.kilitkelime.analytics.WidgetUsage.check(context)
        com.enesseval.kilitkelime.lock.WidgetPresence.refresh(context)
    }
}

class MarkAction : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        val cardID = parameters[card] ?: return
        val known = parameters[kind] == "known"
        val app = context.applicationContext as KilitKelimeApp
        app.model.write("widget-${parameters[kind]}") { db ->
            if (known) WidgetActions.markKnown(cardID, db, app.model.clock) else WidgetActions.markStruggling(cardID, db, app.model.clock)
            WidgetLog.recordTap("card", cardID, null, db, app.model.clock, WidgetLogEntry.Kind.BUTTON, if (known) "Biliyorum" else "Zorlanıyorum")
        }
    }

    companion object {
        val card = ActionParameters.Key<String>("card")
        val kind = ActionParameters.Key<String>("kind")
    }
}

// ---------------------------------------------------------------------------------------------
// Hangisi? (medium quiz). A result stays for a minute, then the next question comes.

class QuizWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val loadedAt = Widgets.revision.value
        val snapshot = loadQuiz(context)
        provideContent { QuizContent(context, live(snapshot, loadedAt) { loadQuiz(context) }) }
    }

    private suspend fun loadQuiz(context: Context): WidgetSnapshot? {
        val app = context.applicationContext as KilitKelimeApp
        return runCatching {
            app.model.read { db ->
                val all = WidgetTimelineBuilder.quiz(db, app.model.clock, SystemRandom())
                all.lastOrNull { it.date <= app.model.clock.now } ?: all.firstOrNull()
            }
        }.getOrNull()
    }

    @Composable
    private fun QuizContent(context: Context, snapshot: WidgetSnapshot?) {
        val c = colors(snapshot?.theme ?: WidgetThemeID.PAPER)
        val card = snapshot?.card ?: return Empty(context, c)
        val answer = snapshot.quizAnswer
        Column(modifier = GlanceModifier.fillMaxSize().rounded(c.background, 22.dp).padding(16.dp)) {
            if (answer == null) {
                Text("HANGİSİ?", style = TextStyle(color = c.ink2, fontSize = 12.sp, fontWeight = FontWeight.Bold))
                Text(card.meaning, maxLines = 2, style = TextStyle(color = c.ink, fontSize = 22.sp, fontWeight = FontWeight.Medium))
                Spacer(GlanceModifier.defaultWeight())
                Row(modifier = GlanceModifier.fillMaxWidth()) {
                    val shownOptions = com.enesseval.kilitkelime.core.learning.OptionStyle.display(snapshot.quizOptions, changeCase = !card.isForeign)
                    snapshot.quizOptions.forEachIndexed { i, option ->
                        if (i > 0) Spacer(GlanceModifier.width(8.dp))
                        Box(
                            modifier = GlanceModifier.defaultWeight().height(48.dp).rounded(c.chip, 12.dp)
                                .clickable(actionRunCallback<QuizAnswerAction>(actionParametersOf(QuizAnswerAction.card to card.id, QuizAnswerAction.option to option))),
                            contentAlignment = Alignment.Center,
                        ) {
                            // A German option keeps its article on the one line, so the whole of it has to fit half the widget.
                            val optionWidth = (androidx.glance.LocalSize.current.width.value - 40) / 2 - 8
                            val optionSize = if (card.isForeign) fitSize(shownOptions[i].length, optionWidth, 19) else 19
                            Text(card.closed(shownOptions[i]), maxLines = 1, style = TextStyle(color = c.ink, fontSize = optionSize.sp, fontFamily = serif))
                        }
                    }
                }
            } else if (answer == card.display) {
                Row(modifier = GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                    Text(card.closed(card.display), style = TextStyle(color = c.word, fontSize = foreignSize(card, 200f, 30).sp, fontFamily = serif))
                    Spacer(GlanceModifier.defaultWeight())
                    Text("✓ Doğru", style = TextStyle(color = greenInk, fontSize = 13.sp, fontWeight = FontWeight.Bold))
                }
                Text(card.meaning, style = TextStyle(color = c.ink2, fontSize = 14.sp))
                Spacer(GlanceModifier.defaultWeight())
                Text(card.closed(card.exampleEN), maxLines = 2, style = TextStyle(color = c.ink, fontSize = 15.sp, fontFamily = serif, fontStyle = slant(card)))
                Text(card.exampleTR, maxLines = 1, style = TextStyle(color = c.ink2, fontSize = 12.sp))
            } else {
                Text("Doğru cevap", style = TextStyle(color = amberInk, fontSize = 13.sp, fontWeight = FontWeight.Medium))
                Text(card.closed(card.display), style = TextStyle(color = c.word, fontSize = foreignSize(card, 260f, 30).sp, fontFamily = serif))
                Text("${card.meaning} · $answer", maxLines = 1, style = TextStyle(color = c.ink2, fontSize = 14.sp))
                Spacer(GlanceModifier.defaultWeight())
                Text("Bu kelime sık gelecek", style = TextStyle(color = amberInk, fontSize = 14.sp, fontWeight = FontWeight.Medium))
            }
        }
    }
}

class QuizWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = QuizWidget()

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        com.enesseval.kilitkelime.analytics.WidgetUsage.check(context)
        com.enesseval.kilitkelime.lock.WidgetPresence.refresh(context)
    }
}

class QuizAnswerAction : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        val cardID = parameters[card] ?: return
        val choice = parameters[option] ?: return
        val app = context.applicationContext as KilitKelimeApp
        app.model.write("widget-quiz") { db ->
            WidgetActions.answerQuiz(cardID, choice, db, app.model.clock)
            WidgetLog.recordTap("quiz", cardID, null, db, app.model.clock, WidgetLogEntry.Kind.BUTTON, choice)
        }
        // Next question after the result has been on screen for a minute.
        val request = OneTimeWorkRequestBuilder<QuizNextWorker>()
            .setInitialDelay(WidgetTimelineBuilder.quizResultDuration.seconds + 1, TimeUnit.SECONDS).build()
        WorkManager.getInstance(context).enqueueUniqueWork("quiz-next", ExistingWorkPolicy.REPLACE, request)
    }

    companion object {
        val card = ActionParameters.Key<String>("card")
        val option = ActionParameters.Key<String>("option")
    }
}

class QuizNextWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        Widgets.updateQuiz(applicationContext)
        return Result.success()
    }
}

// ---------------------------------------------------------------------------------------------
// Büyük: current word, today's struggling words, crossword thumbnail.

class LargeWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val loadedAt = Widgets.revision.value
        val snapshot = load(context, WidgetMode.CARD)
        provideContent { LargeContent(context, live(snapshot, loadedAt) { load(context, WidgetMode.CARD) }) }
    }

    @Composable
    private fun LargeContent(context: Context, snapshot: WidgetSnapshot?) {
        val c = colors(snapshot?.theme ?: WidgetThemeID.PAPER)
        val card = snapshot?.card ?: return Empty(context, c)
        Column(modifier = GlanceModifier.fillMaxSize().rounded(c.background, 22.dp).padding(16.dp)) {
            Column(modifier = GlanceModifier.fillMaxWidth().clickable(openWord(context, card, snapshot, "large"))) {
                Row(verticalAlignment = Alignment.CenterVertically, modifier = GlanceModifier.fillMaxWidth()) {
                    Text(card.closed(card.display), maxLines = if (card.isForeign) 2 else 1, style = TextStyle(color = c.word, fontSize = foreignSize(card, 260f, 30).sp, fontFamily = serif))
                    Spacer(GlanceModifier.defaultWeight())
                    Text(card.level.raw, style = TextStyle(color = c.ink2, fontSize = 11.sp, fontWeight = FontWeight.Bold))
                    Spacer(GlanceModifier.width(8.dp))
                    StateDot(snapshot.state)
                }
                card.reading?.takeIf { it.isNotEmpty() }?.let { ReadingLine(it, c.ink2) }
                Text("${card.pos.label}  ${card.meaning}", maxLines = 2, style = TextStyle(color = c.ink, fontSize = 14.sp))
                Text(card.closed(card.exampleEN), maxLines = 2, style = TextStyle(color = c.ink, fontSize = 14.sp, fontFamily = serif, fontStyle = slant(card)))
            }
            Spacer(GlanceModifier.height(12.dp))
            Text("BUGÜN ZORLANDIKLARIN", style = TextStyle(color = c.ink2, fontSize = 11.sp, fontWeight = FontWeight.Bold))
            Spacer(GlanceModifier.height(4.dp))
            if (snapshot.struggling.isEmpty()) {
                Text("Zorlandığın kelime yok. Bir Hızlı Tekrar ile başla.", style = TextStyle(color = c.ink2, fontSize = 14.sp))
            } else {
                for (word in snapshot.struggling.take(3)) {
                    Row(
                        modifier = GlanceModifier.fillMaxWidth().padding(vertical = 3.dp).clickable(openWord(context, word, snapshot, "large-struggling")),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        StateDot(LearningState.STRUGGLING)
                        Spacer(GlanceModifier.width(8.dp))
                        Text(word.closed(word.display), maxLines = 1, style = TextStyle(color = c.ink, fontSize = 17.sp, fontFamily = serif))
                        Spacer(GlanceModifier.width(8.dp))
                        Text(word.primaryMeaning, maxLines = 1, style = TextStyle(color = c.ink2, fontSize = 14.sp))
                    }
                }
            }
            Spacer(GlanceModifier.defaultWeight())
            if (!snapshot.hasPuzzle) {
                Column(modifier = GlanceModifier.fillMaxWidth().clickable(openPlay(context))) {
                    Text("Oyunlar", style = TextStyle(color = c.ink, fontSize = 14.sp, fontWeight = FontWeight.Medium))
                    Text("öğrendiğin kelimelerle", style = TextStyle(color = c.ink2, fontSize = 13.sp))
                }
            } else Row(modifier = GlanceModifier.fillMaxWidth().clickable(openPuzzle(context)), verticalAlignment = Alignment.CenterVertically) {
                MiniGrid(snapshot.puzzleProgress?.cells ?: sampleCells, c)
                Spacer(GlanceModifier.width(12.dp))
                val p = snapshot.puzzleProgress
                Column {
                    Text("Günün Bulmacası", style = TextStyle(color = c.ink, fontSize = 14.sp, fontWeight = FontWeight.Medium))
                    Text(if (p == null) "ipuçları Türkçe" else "${p.solved}/${p.total} kelime", style = TextStyle(color = c.ink2, fontSize = 13.sp))
                }
            }
        }
    }

    /** The letters' own box, centred in the 8 × 10 area (47 × 59 dp), so a short puzzle stays level with its text. */
    @Composable
    private fun MiniGrid(cells: Map<Int, Boolean>, c: WidgetColors) {
        val shape = DailyPuzzleSummary.trimmed(cells)
        val (left, top) = shape.insets(6f)
        Box(modifier = GlanceModifier.width(47.dp).height(59.dp).padding(start = left.dp, top = top.dp)) {
            Column {
                for (row in 0 until shape.rows) {
                    Row {
                        for (col in 0 until shape.columns) {
                            val color = when (shape.cells[row * shape.columns + col]) {
                                null -> ColorProvider(Color.Transparent)
                                false -> c.chip
                                true -> green
                            }
                            // The gap is part of the cell: Glance draws at most 10 children of a Row or Column.
                            Box(modifier = GlanceModifier.padding(end = if (col < shape.columns - 1) 1.dp else 0.dp, bottom = if (row < shape.rows - 1) 1.dp else 0.dp)) {
                                Box(modifier = GlanceModifier.size(5.dp).background(color)) {}
                            }
                        }
                    }
                }
            }
        }
    }

    private val sampleCells: Map<Int, Boolean> = buildMap {
        fun word(r: Int, c: Int, length: Int, across: Boolean) {
            for (i in 0 until length) put((if (across) r else r + i) * 8 + (if (across) c + i else c), false)
        }
        word(0, 2, 6, true); word(0, 3, 7, false); word(3, 0, 8, true); word(3, 5, 7, false); word(9, 1, 7, true)
    }
}

class LargeWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = LargeWidget()

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        com.enesseval.kilitkelime.analytics.WidgetUsage.check(context)
        com.enesseval.kilitkelime.lock.WidgetPresence.refresh(context)
    }
}
