package com.enesseval.kilitkelime.ui.play

import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.CardLang
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.ui.components.snowCard
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Bolt
import androidx.compose.material.icons.automirrored.filled.CompareArrows
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.collectAsState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.automirrored.filled.Sort
import androidx.compose.material.icons.filled.Edit
import kotlinx.coroutines.launch
import com.enesseval.kilitkelime.core.model.ArchiveQuota
import com.enesseval.kilitkelime.core.model.FreeTrial
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.core.crossword.DailyPuzzleSummary
import com.enesseval.kilitkelime.core.crossword.PuzzleStore
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.FreeGameLimit
import com.enesseval.kilitkelime.core.games.Game
import com.enesseval.kilitkelime.core.games.GameResults
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Divider
import com.enesseval.kilitkelime.ui.components.EmptyText
import com.enesseval.kilitkelime.ui.components.ProBadge
import com.enesseval.kilitkelime.ui.components.PushedScreen
import com.enesseval.kilitkelime.ui.components.ScreenTitle
import com.enesseval.kilitkelime.ui.components.SettingsRow
import com.enesseval.kilitkelime.ui.components.SettingsSection
import com.enesseval.kilitkelime.ui.components.TurkishDate
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.enesseval.kilitkelime.ui.today.DailyPuzzleInfo
import com.enesseval.kilitkelime.ui.today.SAMPLE_GRID
import com.enesseval.kilitkelime.ui.today.dailyPuzzleInfo

private data class PlayData(
    val mistakes: Int, val struggling: Int, val puzzle: DailyPuzzleInfo?, val matchBest: Int, val archiveLeft: Int, val gapBest: Int,
    val languages: List<Language>, val gameLanguage: String,
    /** Free game rounds left today; null without a limit. */
    val gamesLeft: Int?,
)

/**
 * Oyna (docs/SYNC.md 2026-11-02): the four games as equal cards in a 2 × 2 grid, and below them one
 * card with the two Pro rows. Bugün has no games any more.
 */
@Composable
fun PlayScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val pro by app.model.isPro.collectAsState()
    val scope = androidx.compose.runtime.rememberCoroutineScope()
    val data by loadData(pro) { db ->
        PlayData(
            com.enesseval.kilitkelime.core.learning.Mistakes.all(db).size,
            db.int("SELECT COUNT(*) FROM card_state s JOIN card c ON c.id = s.card_id WHERE s.state = 'struggling' AND ${Learning.LANGUAGE_C}"),
            dailyPuzzleInfo(db, app.model.clock),
            GameResults.best(Game.MATCH, db),
            ArchiveQuota.left(db, app.model.clock.today, false),
            GameResults.best(Game.GAP_FILL, db),
            Learning.open(db),
            Learning.gameLanguage(db),
            FreeGameLimit.left(db, app.model.clock.today, pro),
        )
    }

    Column(
        Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp).padding(top = 6.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        ScreenTitle("Oyna")
        val d = data
        if (d != null && d.languages.size > 1) {
            LanguagePicker(d.languages, d.gameLanguage) { lang -> scope.launch { app.model.write("game-language") { db -> Learning.setGameLanguage(lang, db) } } }
        }
        // §11: how many free rounds are left; then the four cards carry the PRO mark.
        val gamesLeft = d?.gamesLeft
        if (gamesLeft != null) Text(FreeGameLimit.line(gamesLeft), style = KelimeType.ui(13.sp, FontWeight.SemiBold), color = c.ink2)
        // Nothing is said about "Sınırsız" before the data is there.
        val free = d != null && gamesLeft == null
        val spent = gamesLeft == 0
        // A language without puzzles, or a pool too small for a whole grid: no puzzle cards at all.
        val puzzles = d == null || d.gameLanguage == CardLang.EN || d.puzzle != null
        Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            GameCard(
                "Hızlı Tekrar",
                if ((d?.struggling ?: 0) > 0) "${d!!.struggling} zorlandığın kelime seni bekliyor" else "10 kelime · 2 dakika",
                strong = (d?.struggling ?: 0) > 0,
                modifier = Modifier.weight(1f),
                icon = { IconBox(Icons.Filled.Bolt) },
                unlimited = true,
            ) { router.startQuickReview() }
            if (puzzles) GameCard(
                "Günün Bulmacası",
                d?.puzzle?.let { if (it.completed) "Tamamlandı · yarın yenisi" else "${it.solved}/${it.total} kelime çözüldü" } ?: "İpuçları Türkçe",
                modifier = Modifier.weight(1f),
                icon = { PuzzleIcon(d?.puzzle?.thumbnail ?: SAMPLE_GRID) },
            ) { router.openPuzzle() }
        }
        // "Zorlandıkların", under Hızlı Tekrar (docs/V1_4_3_PLAN.md §6.2).
        val mistakes = d?.mistakes ?: 0
        Column(
            Modifier.snowCard(16.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.surface)
                .clickable(enabled = mistakes > 0) { router.startMistakes(mistakes, "play") }.padding(horizontal = 16.dp, vertical = 14.dp),
        ) {
            Text("Zorlandıkların · $mistakes", style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = if (mistakes > 0) c.ink else c.ink2)
            if (mistakes == 0) Text("Zorlandığın kelimeler burada toplanır", style = KelimeType.ui(13.sp), color = c.ink2)
        }
        Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            // Letter games need the Latin alphabet: the same languages that have no puzzles.
            val letters = d == null || com.enesseval.kilitkelime.core.model.Languages.of(d.gameLanguage)?.puzzles != false
            if (letters) GameCard("Kelime Avı", "Anlamından bul", modifier = Modifier.weight(1f), icon = { IconBox(Icons.Filled.Search) }, unlimited = free, pro = spent) { router.openWordHunt() }
            GameCard(
                "Eşleştir",
                if ((d?.matchBest ?: 0) > 0) "60 saniye · en iyi ${d!!.matchBest}" else "60 saniye",
                modifier = Modifier.weight(1f),
                icon = { IconBox(Icons.AutoMirrored.Filled.CompareArrows) },
                unlimited = free, pro = spent,
            ) { router.openMatch() }
        }
        Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            GameCard(
                "Cümle Kur", "Karışık kelimelerden cümle yap", modifier = Modifier.weight(1f),
                icon = { IconBox(Icons.AutoMirrored.Filled.Sort) }, unlimited = free, pro = spent,
            ) { router.openSentence() }
            GameCard(
                "Boşluğu Doldur",
                if ((d?.gapBest ?: 0) > 0) "60 saniye · en iyi ${d!!.gapBest}" else "60 saniye",
                modifier = Modifier.weight(1f),
                icon = { IconBox(Icons.Filled.Edit) }, unlimited = free, pro = spent,
            ) { router.openGapFill() }
        }
        if (puzzles) Column(
            Modifier.snowCard(22.dp).fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(c.surface).border(1.dp, c.line, RoundedCornerShape(22.dp)),
        ) {
            // Free learners get 2 archive puzzles a week (Monday renews); the archive page spends them.
            ProRow(
                "Bulmaca arşivi",
                if (pro) "Geçmiş günlerin bulmacaları" else (d?.archiveLeft ?: 2).let { "Haftada 2 bulmaca · bu hafta $it hakkın var" },
                true,
            ) { router.openArchive() }
            Divider()
            ProRow("Sana Özel Bulmaca", "Zorlandığın ve öğrendiğin kelimelerden", pro) {
                if (pro) {
                    scope.launch { app.model.write("trial-personal") { db -> FreeTrial.notePersonal(db, app.model.clock.now.toEpochMilli()) } }
                    router.openPersonalPuzzle()
                } else router.showPaywall(PaywallTrigger.PERSONAL_PUZZLE)
            }
        }
    }
}

/** "İngilizce | Almanca | …" over the games, with more than one language open; scrolls when they don't fit. */
@Composable
private fun LanguagePicker(languages: List<Language>, picked: String, onPick: (String) -> Unit) {
    val c = Palette.current
    val scrolls = languages.size > 3
    Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(c.surface2).padding(3.dp)
            .then(if (scrolls) Modifier.horizontalScroll(rememberScrollState()) else Modifier),
    ) {
        for (language in languages) {
            val on = language.code == picked
            Box(
                (if (scrolls) Modifier else Modifier.weight(1f)).clip(RoundedCornerShape(10.dp)).background(if (on) c.surface else androidx.compose.ui.graphics.Color.Transparent)
                    .clickable(role = Role.Tab) { onPick(language.code) }.heightIn(min = 38.dp).padding(horizontal = 14.dp),
                contentAlignment = Alignment.Center,
            ) { Text(language.name, style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = if (on) c.ink else c.ink2, maxLines = 1) }
        }
    }
}

/** One game: a 44 dp blue box with the icon, the title (serif 23) and up to two lines; at least 150 dp high. */
@Composable
private fun GameCard(title: String, subtitle: String, modifier: Modifier, strong: Boolean = false, unlimited: Boolean = false, pro: Boolean = false, icon: @Composable () -> Unit, onClick: () -> Unit) {
    val c = Palette.current
    Column(
        modifier.snowCard(22.dp, onTap = onClick).fillMaxHeight().heightIn(min = 150.dp).clip(RoundedCornerShape(22.dp)).background(c.surface)
            .border(1.dp, c.line, RoundedCornerShape(22.dp)).clickable(role = Role.Button, onClick = onClick).padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Top) {
            icon()
            Box(Modifier.weight(1f))
            if (pro) ProBadge()
            // Free and without a limit (docs/V1_2_PLAN.md §3).
            else if (unlimited) Text(
                "Sınırsız", style = KelimeType.ui(11.sp, FontWeight.SemiBold), color = c.greenInk,
                modifier = Modifier.clip(CircleShape).background(c.greenBackground).padding(horizontal = 8.dp, vertical = 3.dp),
            )
        }
        Box(Modifier.weight(1f))
        // With a large system font the title gets smaller instead of being cut.
        var titleSize by remember(title) { mutableFloatStateOf(23f) }
        Text(
            title, style = KelimeType.english(titleSize.sp), color = c.ink, maxLines = 1, softWrap = false, overflow = TextOverflow.Ellipsis,
            onTextLayout = { if (it.hasVisualOverflow && titleSize > 14f) titleSize -= 1f },
        )
        Text(
            subtitle, maxLines = 2, overflow = TextOverflow.Ellipsis,
            style = KelimeType.ui(13.sp, if (strong) FontWeight.SemiBold else FontWeight.Normal),
            color = if (strong) c.amberInk else c.ink2,
        )
    }
}

@Composable
private fun IconBox(icon: ImageVector) {
    val c = Palette.current
    Box(Modifier.size(44.dp).clip(RoundedCornerShape(12.dp)).background(c.accentSoft), contentAlignment = Alignment.Center) {
        Icon(icon, contentDescription = null, tint = c.accent)
    }
}

/** A small crossword grid in the blue box: unsolved cells blue, solved ones green. */
@Composable
private fun PuzzleIcon(cells: Map<Int, Boolean>) {
    val c = Palette.current
    Box(Modifier.size(44.dp).clip(RoundedCornerShape(12.dp)).background(c.accentSoft), contentAlignment = Alignment.Center) {
        // Only the letters' own box, longer side 28, so the shape sits centred in the square.
        val shape = DailyPuzzleSummary.trimmed(cells)
        val gap = 0.6f
        val cell = shape.cellSize(28f, gap)
        val width = (cell * shape.columns + gap * (shape.columns - 1)).coerceAtLeast(0f)
        val height = (cell * shape.rows + gap * (shape.rows - 1)).coerceAtLeast(0f)
        Canvas(Modifier.size(width = width.dp, height = height.dp)) {
            val s = cell.dp.toPx()
            val g = gap.dp.toPx()
            for ((index, solved) in shape.cells) {
                val at = Offset(index % shape.columns * (s + g), index / shape.columns * (s + g))
                drawRoundRect(if (solved) c.green else c.accent.copy(alpha = 0.55f), at, Size(s, s), CornerRadius(s * 0.22f))
            }
        }
    }
}

/** iOS proRow: title over a grey line, then a chevron (Pro) or the Pro badge. */
@Composable
private fun ProRow(title: String, detail: String, pro: Boolean, onClick: () -> Unit) {
    val c = Palette.current
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 20.dp, vertical = 16.dp), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            Text(title, style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = c.ink)
            Text(detail, style = KelimeType.ui(13.sp), color = c.ink2)
        }
        if (pro) Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = c.ink2) else ProBadge()
    }
}

private data class ArchiveRow(val day: java.time.LocalDate, val tag: String, val key: String, val solved: Int, val total: Int, val completed: Boolean)

/** Pro (iOS PuzzleArchiveView): the last 30 days' daily puzzles with their progress. */
@Composable
fun PuzzleArchiveScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val context = androidx.compose.ui.platform.LocalContext.current
    val c = Palette.current
    val pro by app.model.isPro.collectAsState()
    val scope = androidx.compose.runtime.rememberCoroutineScope()
    val left by loadData(pro) { db -> ArchiveQuota.left(db, app.model.clock.today, pro) }
    val rows by loadData { db ->
        val prefs = Preferences.load(db)
        (1..30).mapNotNull { offset ->
            val day = app.model.clock.today.minusDays(offset.toLong())
            val daily = com.enesseval.kilitkelime.ui.puzzle.PuzzleLibrary.today(context, prefs.level, day, db) ?: return@mapNotNull null
            val key = daily.key
            // A grid opened before is kept under "<key>-grid"; use it so the counts match what was played.
            val puzzle = com.enesseval.kilitkelime.core.model.PuzzleProgress.fetch(db, "$key-grid")?.let {
                runCatching { kotlinx.serialization.json.Json.decodeFromString(com.enesseval.kilitkelime.core.crossword.Crossword.serializer(), it.cells) }.getOrNull()
            } ?: daily.puzzle
            val saved = PuzzleStore.load(key, puzzle, db)
            ArchiveRow(day, daily.tag, key, saved.game.solvedCount, puzzle.entries.size, saved.completedAt != null)
        }
    }
    PushedScreen("Arşiv") {
        val list = rows ?: return@PushedScreen
        if (!pro) {
            Text(
                "Bu hafta ${left ?: 0} bulmaca hakkın var. Her pazartesi 2 hak yenilenir; başladığın bulmacaya tekrar girmek hak harcamaz.",
                style = KelimeType.ui(13.sp), color = c.ink2, modifier = Modifier.padding(bottom = 12.dp),
            )
        }
        Column(Modifier.snowCard(16.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.surface)) {
            list.forEachIndexed { i, row ->
                if (i > 0) Divider()
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 50.dp).clickable {
                        scope.launch {
                            val today = app.model.clock.today
                            val now = app.model.clock.now.toEpochMilli()
                            val allowed = app.model.write("archive") { db ->
                                val played = row.solved > 0 || row.completed
                                val ok = ArchiveQuota.canOpen(db, today, row.day, pro, played)
                                if (ok) {
                                    if (!played) ArchiveQuota.consume(db, today, row.day, pro)
                                    FreeTrial.noteArchive(db, row.day, now)
                                }
                                ok
                            }
                            if (allowed) router.openPuzzle(row.day.toString()) else router.showPaywall(PaywallTrigger.ARCHIVE)
                        }
                    }.padding(horizontal = 16.dp, vertical = 8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        Text(TurkishDate.header(row.day), style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = c.ink)
                        Text("${row.tag} · ${row.solved}/${row.total} kelime", style = KelimeType.ui(13.sp), color = c.ink2)
                    }
                    if (row.completed) Text("✓", style = KelimeType.ui(16.sp, FontWeight.Bold), color = c.greenInk)
                }
            }
        }
    }
}
