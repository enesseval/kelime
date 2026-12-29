package com.enesseval.kilitkelime.ui.today

import com.enesseval.kilitkelime.ui.word.directed
import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.learning.Learning
import androidx.compose.foundation.isSystemInDarkTheme
import com.enesseval.kilitkelime.core.model.WhatsNew
import com.enesseval.kilitkelime.core.model.WinterTheme
import com.enesseval.kilitkelime.ui.components.snowCard
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.onGloballyPositioned
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.core.model.LockFlower
import com.enesseval.kilitkelime.core.model.WidgetPrompt
import com.enesseval.kilitkelime.data.widgetPromptState
import com.enesseval.kilitkelime.data.withWidgetPrompt
import com.enesseval.kilitkelime.lock.WidgetPresence
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import com.enesseval.kilitkelime.core.games.ExamQuiz
import com.enesseval.kilitkelime.core.model.YDSPlan
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.ui.plan.isPlanExam
import com.enesseval.kilitkelime.ui.plan.planOrPaywall
import com.enesseval.kilitkelime.ui.plan.rememberPlanOffer
import com.enesseval.kilitkelime.core.learning.Mistakes
import com.enesseval.kilitkelime.core.model.Campaign
import com.enesseval.kilitkelime.store.campaignPrice
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.ui.components.GoalChips
import androidx.compose.material.icons.filled.Lock
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.core.content.CourseState
import com.enesseval.kilitkelime.core.content.Curriculum
import com.enesseval.kilitkelime.core.crossword.DailyPuzzleSummary
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.UserLists
import com.enesseval.kilitkelime.core.learning.WidgetQueue
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.ExamCountdown
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.WidgetMode
import com.enesseval.kilitkelime.core.queries.DeckQueries
import com.enesseval.kilitkelime.core.queries.StatsQueries
import com.enesseval.kilitkelime.core.queries.WeekStats
import com.enesseval.kilitkelime.core.queries.WeeklySummary
import com.enesseval.kilitkelime.core.queries.WordItem
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.Kicker
import com.enesseval.kilitkelime.ui.components.LevelChip
import com.enesseval.kilitkelime.ui.components.OutlineButton
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.ScreenTitle
import com.enesseval.kilitkelime.ui.components.StateDot
import com.enesseval.kilitkelime.ui.components.SurfaceCard
import com.enesseval.kilitkelime.ui.components.ThinProgressBar
import com.enesseval.kilitkelime.ui.components.TintedButton
import com.enesseval.kilitkelime.ui.components.TurkishDate
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import kotlinx.coroutines.launch

/** Today's crossword progress, for cards and thumbnails. */
data class DailyPuzzleInfo(val level: CEFRLevel, val solved: Int, val total: Int, val completed: Boolean, val thumbnail: Map<Int, Boolean>)

fun dailyPuzzleInfo(db: com.enesseval.kilitkelime.core.db.SqlDb, clock: com.enesseval.kilitkelime.core.dates.AppClock): DailyPuzzleInfo? {
    val context = com.enesseval.kilitkelime.KilitKelimeApp.instance
    val daily = com.enesseval.kilitkelime.ui.puzzle.PuzzleLibrary.today(context, Preferences.load(db).level, clock.today, db) ?: return null
    val saved = com.enesseval.kilitkelime.core.crossword.PuzzleStore.load(daily.key, daily.puzzle, db)
    return DailyPuzzleInfo(daily.level, saved.game.solvedCount, daily.puzzle.entries.size, saved.completedAt != null, DailyPuzzleSummary.thumbnail(saved.game))
}

/** Everything Bugün shows, read in one go (TodayData). */
data class TodayData(
    val hero: WordItem?,
    val previous: Card?,
    val mode: WidgetMode,
    val strugglingCount: Int,
    val stats: WeekStats,
    val examCountdown: String?,
    val widgetSources: String,
    val level: CEFRLevel,
    val puzzle: DailyPuzzleInfo?,
    val course: CourseState?,
    val goal: Goal.Today?,
    /** The one-time "Ne için öğreniyorsun?" card. */
    val askGoal: Boolean,
    /** Words in "Yanlışlarım". */
    val mistakes: Int,
    /** This week's and the last mini exam results, and the after-exam card. */
    val quizWeek: Int?,
    val quizPrevious: Int?,
    val afterExam: Boolean,
    val learnedWords: Int,
    val lastWeek: WeeklySummary,
    val streak: com.enesseval.kilitkelime.core.games.StreakStatus,
    /** The topics of each open language beside English, in file order, learned of all. */
    val topics: List<TodayTopics> = emptyList(),
)

data class TodayTopics(val code: String, val title: String, val progress: List<Pair<Int, Int>>)

private fun loadToday(db: com.enesseval.kilitkelime.core.db.SqlDb, clock: com.enesseval.kilitkelime.core.dates.AppClock, pro: Boolean): TodayData {
    val prefs = Preferences.load(db)
    val current = WidgetQueue.current(db, clock)
    val heroID = current?.cardID ?: CardQueries.candidates(prefs.entitledDecks, db).firstOrNull()?.cardID
    val stats = StatsQueries.week(db, clock, pro)
    val exam = ExamCountdown.daysLeft(db, clock)
    val courses = Curriculum.levels(db)
    val lists = UserLists.summaries(db).filter { it.list.enabled && it.total > 0 }.map { it.list.title }
    val decks = if (prefs.enabledDecks.isEmpty() && lists.isNotEmpty()) emptyList() else prefs.entitledDecks
    val english = Learning.english(db)
    val extras = Learning.extras(db)
    val sources = (if (!english) emptyList() else decks.map { d -> d.level?.let { if (it in courses) "${it.raw} kursu" else it.raw } ?: d.title }) +
        extras.map { it.name } + if (english) lists else emptyList()
    return TodayData(
        hero = heroID?.let { WordQueries.item(it, db) },
        previous = current?.let { WidgetQueue.previous(it.slotStart, db) }?.let { CardQueries.card(it.cardID, db) },
        mode = prefs.defaultWidgetMode,
        strugglingCount = stats.strugglingNow,
        stats = stats,
        examCountdown = exam?.let { (e, days) -> "${e.raw}${if (e == DeckID.YDS) "'ye" else "'e"} $days gün" },
        widgetSources = sources.joinToString(" · "),
        level = prefs.level,
        puzzle = dailyPuzzleInfo(db, clock),
        course = if (english) Curriculum.state(db) else null,
        topics = extras.map { language ->
            TodayTopics(
                language.code, if (english || extras.size > 1) "Konular · ${language.name}" else "Konular",
                Extra.page(db, language.code).topics.map { (_, words) -> words.count { it.state == LearningState.LEARNED } to words.size },
            )
        },
        goal = Goal.today(db, clock),
        // Not on a day that already had a share suggestion (docs/V1_4_3_PLAN.md §4.2).
        mistakes = Mistakes.all(db).size,
        quizWeek = Goal.current(db, clock.today)?.let { ExamQuiz.thisWeek(db, it.exam, clock.today) },
        quizPrevious = Goal.current(db, clock.today)?.let { ExamQuiz.previous(db, it.exam, clock.today) },
        afterExam = YDSPlan.afterExamDue(db, clock.now, pro),
        learnedWords = db.int("SELECT COUNT(*) FROM card_state s JOIN card c ON c.id = s.card_id WHERE s.state = 'learned' AND ${Learning.LANGUAGE_C}"),
        askGoal = Goal.askOnToday(db, clock.today) && !com.enesseval.kilitkelime.core.review.ShareProgress.load(db).askedOn(clock.today),
        lastWeek = StatsQueries.lastWeek(db, clock, pro),
        streak = com.enesseval.kilitkelime.core.games.Streak.status(db, clock, pro),
    )
}

@Composable
fun TodayScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val pro by app.model.isPro.collectAsState()
    val data by loadData(pro) { db -> loadToday(db, app.model.clock, pro) }
    val garden by loadData { db -> com.enesseval.kilitkelime.core.garden.Garden.plants(db, app.model.clock.today) }
    val lock by app.model.prefs.flow.collectAsState(initial = null)
    val scope = rememberCoroutineScope()
    val monday = StatsQueries.weekStart(app.model.clock.today) == app.model.clock.today

    // Every Monday the weekly summary opens once, on the first visit (docs/V1_1_PLAN.md §1).
    LaunchedEffect(data?.lastWeek?.weekStart, lock?.lastWeeklySummary) {
        val week = data?.lastWeek ?: return@LaunchedEffect
        val seen = lock?.lastWeeklySummary ?: return@LaunchedEffect
        if (monday && seen != week.weekStart.toString() && week.hasContent) {
            app.model.prefs.update { it.copy(lastWeeklySummary = week.weekStart.toString()) }
            router.openWeekly()
        }
    }

    Column(
        Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState(), enabled = !(com.enesseval.kilitkelime.BuildConfig.DEBUG && app.model.devShot))
            .padding(horizontal = 20.dp).padding(top = 6.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Row(verticalAlignment = Alignment.Bottom) {
            Box(Modifier.weight(1f)) { ScreenTitle("Bugün", TurkishDate.header(app.model.clock.today)) }
            data?.streak?.takeIf { it.current > 0 || it.longest > 0 }?.let { streak ->
                Box(Modifier.padding(bottom = 4.dp, end = 6.dp)) { StreakBadge(streak, onClick = router::openStreak) }
            }
            data?.examCountdown?.let {
                Text(
                    it, style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = c.ink2,
                    modifier = Modifier.padding(bottom = 4.dp).clip(CircleShape).border(1.dp, c.line, CircleShape).padding(vertical = 7.dp, horizontal = 11.dp),
                )
            }
        }
        val shot = com.enesseval.kilitkelime.BuildConfig.DEBUG && app.model.devShot
        if (!shot) CampaignBanner()
        if (!shot) WidgetPromptCard()
        if (!shot) WinterOfferCard()
        InviteRewardStrip()
        val d = data ?: return@Column
        if (shot) {
            // Store screenshots: the goal and mistakes cards right under the title, then the widget word; no banners, no scrolling.
            d.goal?.let { ExamGoalCard(it, d.quizWeek, d.quizPrevious) }
            if (d.mistakes >= Mistakes.CARD_MIN) MistakesCard(d.mistakes) { }
            d.hero?.let { hero -> HeroCard(hero, null) { } }
            WeekStatsRow(d.stats)
            return@Column
        }
        if (d.askGoal) GoalAskCard()
        if (monday && d.lastWeek.hasContent) WeeklySummaryCard(d.lastWeek) { router.openWeekly() }
        d.hero?.let { hero -> HeroCard(hero, d.previous.takeIf { d.mode == WidgetMode.SELF_TEST }) { router.openWord(hero.id) } }
        garden?.let { com.enesseval.kilitkelime.ui.garden.GardenCard(it, router::openGarden) }
        Row(
            Modifier.fillMaxWidth().heightIn(min = 32.dp).clickable { router.openLists() }.padding(horizontal = 4.dp)
                .semantics { contentDescription = "Widget'ında ${d.widgetSources}. Listeleri değiştir" },
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                buildAnnotatedString {
                    withStyle(SpanStyle(color = c.ink2)) { append("Widget'ında: ") }
                    withStyle(SpanStyle(color = c.ink, fontWeight = FontWeight.SemiBold)) { append(d.widgetSources) }
                },
                style = KelimeType.ui(13.sp), maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f),
            )
            Text("Değiştir", style = KelimeType.ui(13.sp, FontWeight.SemiBold), color = c.accent)
        }
        d.course?.let { CurrentUnitCard(it) }
        for (topics in d.topics) com.enesseval.kilitkelime.ui.language.TopicsRow(topics.title, topics.progress) { router.openTopics(topics.code) }
        if (d.afterExam) AfterExamCard(d.learnedWords)
        d.goal?.let { ExamGoalCard(it, d.quizWeek, d.quizPrevious) }
        if (d.mistakes >= Mistakes.CARD_MIN) MistakesCard(d.mistakes) { router.startMistakes(d.mistakes, "today") }
        WeekStatsRow(d.stats)
    }
    if (!(com.enesseval.kilitkelime.BuildConfig.DEBUG && app.model.devShot)) LockFlowerCelebration()
}

/** "N arkadaşın katıldı": shown once, then gone with the screen (docs/V1_4_3_PLAN.md §3.2). */
@Composable
private fun InviteRewardStrip() {
    val app = LocalApp.current
    val c = Palette.current
    val reward by app.invites.reward.collectAsState()
    var shown by remember { mutableStateOf<Int?>(null) }
    LaunchedEffect(reward) {
        val count = reward ?: return@LaunchedEffect
        shown = count
        app.invites.rewardSeen(count)
    }
    val count = shown ?: return
    Text(
        com.enesseval.kilitkelime.core.review.InviteRules.rewardLine(count), style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.greenInk,
        modifier = Modifier.snowCard(14.dp).fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(c.greenBackground).padding(14.dp),
    )
}

/** "Almanca geldi" goes before them: still to be shown, or shown in this launch. */
@Composable
private fun languagesWelcomeFirst(): Boolean {
    val app = LocalApp.current
    val due by loadData(Unit) { db -> WhatsNew.languagesDue(db, app.model.clock.today) }
    return app.model.languagesWelcomeShown || due != false
}

/** "ŞU AN WIDGET'INDA": the current word, large. */
@Composable
fun HeroCard(item: WordItem, previous: Card?, onClick: () -> Unit) {
    val c = Palette.current
    val card = item.card
    SurfaceCard(radius = 26.dp, padding = 21.dp, onClick = onClick) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.weight(1f)) { Kicker("ŞU AN WIDGET'INDA") }
            LevelChip(card.level)
            Spacer(Modifier.width(8.dp))
            StateDot(item.state)
        }
        Gap(12.dp)
        // iOS: 58 pt, one line, scaled down to half for long words and phrases.
        val wordSize = when {
            card.display.length > 16 -> 30.sp
            card.display.length > 11 -> 40.sp
            else -> 58.sp
        }
        // A long German word goes to a second line rather than being cut.
        Text(com.enesseval.kilitkelime.ui.word.wordText(card), style = KelimeType.english(wordSize).copy(letterSpacing = (-1.4).sp), color = c.ink, maxLines = if (card.isForeign) 2 else 1, overflow = TextOverflow.Ellipsis)
        com.enesseval.kilitkelime.ui.word.Reading(card)
        Text(
            buildAnnotatedString {
                withStyle(SpanStyle(fontFamily = com.enesseval.kilitkelime.ui.theme.KelimeFonts.english, fontStyle = androidx.compose.ui.text.font.FontStyle.Italic, color = c.ink2)) { append(card.pos.label) }
                append("  ")
                append(card.meaning)
            },
            style = KelimeType.ui(17.sp), color = c.ink,
        )
        Gap(12.dp)
        Box(Modifier.fillMaxWidth().height(1.dp).background(c.line))
        Gap(12.dp)
        if (card.exampleEN.isNotEmpty()) {
            Text(card.exampleEN, style = KelimeType.english(19.sp, italic = true).directed(card), color = c.ink)
            Text(card.exampleTR, style = KelimeType.ui(14.sp), color = c.ink2)
        }
        previous?.let {
            Gap(10.dp)
            Text("Önceki kelimenin cevabı: ${it.display} · ${it.meaning}", style = KelimeType.ui(13.sp), color = c.ink2)
        }
    }
}

/** "ŞU ANKİ BÖLÜM" (iOS CurrentUnitCard): the unit, its progress, a story once half is learned. */
@Composable
private fun CurrentUnitCard(course: CourseState) {
    val c = Palette.current
    val router = LocalRouter.current
    val app = LocalApp.current
    val scope = rememberCoroutineScope()
    val current = course.current
    fun moveOn(next: CEFRLevel) {
        scope.launch { app.model.writeAndRequeue("move-on") { db -> Curriculum.moveOn(next, db) } }
    }
    if (current != null) {
        SurfaceCard(padding = 20.dp) {
            Column(Modifier.fillMaxWidth().clickable { router.openUnit(current.id) }, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("ŞU ANKİ BÖLÜM", style = KelimeType.ui(12.sp, FontWeight.SemiBold).copy(letterSpacing = 0.7.sp), color = c.ink2, modifier = Modifier.weight(1f))
                    Text("${course.level.raw} · ${course.units.indexOfFirst { it.id == current.id } + 1}/${course.units.size}", style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = c.ink2)
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(current.unit.title, style = KelimeType.english(28.sp), color = c.ink, modifier = Modifier.weight(1f))
                    Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = c.ink2)
                }
                Text(current.unit.goal, style = KelimeType.ui(14.sp), color = c.ink2, maxLines = 2, overflow = TextOverflow.Ellipsis)
                Box(Modifier.padding(top = 2.dp)) { ThinProgressBar(current.fraction) }
                Text("${current.learned}/${current.total} kart öğrenildi", style = KelimeType.ui(12.sp), color = c.ink2)
            }
            // Near the end of the unit the words are known well enough to read a story.
            if (current.fraction >= 0.5 && current.unit.stories.isNotEmpty()) {
                val story = current.unit.stories[current.learned % current.unit.stories.size]
                Gap(10.dp)
                TintedButton("Hikâye oku: ${story.title}") { router.openStory(current.id, story.id) }
            }
            course.nextLevel?.let { next ->
                Gap(10.dp)
                PrimaryButton("${next.raw} seviyesine geç", height = 48.dp) { moveOn(next) }
            }
        }
    } else if (course.isComplete) {
        SurfaceCard(padding = 20.dp) {
            Text("${course.level.raw} bitti 🎉", style = KelimeType.english(28.sp), color = c.ink)
            Gap(6.dp)
            Text(
                course.nextLevel?.let { "${it.raw} bölümleri hazır." } ?: "Sonraki seviyenin bölümleri hazırlanıyor. Zorlandığın kartlar widget'ında kalır.",
                style = KelimeType.ui(14.sp), color = c.ink2,
            )
            course.nextLevel?.let { next ->
                Gap(12.dp)
                PrimaryButton("${next.raw} seviyesine geç", height = 48.dp) { moveOn(next) }
            }
        }
    }
}

/** "Yılbaşına özel" at the top of Bugün: when and to whom as in 1.4.3 (§7.3), the look of 1.4.4. */
@Composable
private fun CampaignBanner() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val scope = rememberCoroutineScope()
    val store by app.purchases.state.collectAsState()
    val seen by loadData(store.campaign) { db ->
        Settings.bool(db, SettingKey.LIFETIME_OWNER) to Settings.date(db, SettingKey.CAMPAIGN_BANNER_DISMISSED)
    }
    val campaign = store.campaign ?: return
    val product = store.lifetime?.product?.price ?: return
    val (lifetime, dismissed) = seen ?: return
    val today = app.model.clock.today
    if (!campaign.bannerVisible(today, dismissed, lifetime)) return
    LaunchedEffect(Unit) { Analytics.signal(Analytics.Signal.CAMPAIGN_BANNER_SHOWN) }
    CampaignCard(
        price = campaignPrice(product),
        was = campaign.was(product.amountMicros, product.currencyCode),
        daysLeft = campaign.daysLeftLine(today),
        until = campaign.until,
        onOpen = {
            Analytics.signal(Analytics.Signal.CAMPAIGN_BANNER_TAPPED)
            router.showPaywall(PaywallTrigger.NEWYEAR)
        },
        onClose = {
            Analytics.signal(Analytics.Signal.CAMPAIGN_BANNER_DISMISSED)
            scope.launch { app.model.write("campaign-banner") { db -> Settings.setDate(db, SettingKey.CAMPAIGN_BANNER_DISMISSED, today) } }
        },
    )
}

private val CampaignGold = Color(0xFFF2C14E)
private val CampaignCream = Color(0xFFFBF7EC)
private val CampaignSage = Color(0xFFC9D8C8)

/** Snow on the right half: x and y as fractions of the card, size in dp, opacity. */
private val SNOW = listOf(
    floatArrayOf(0.55f, 0.12f, 3f, 0.12f), floatArrayOf(0.62f, 0.38f, 2f, 0.16f), floatArrayOf(0.71f, 0.08f, 4f, 0.09f),
    floatArrayOf(0.78f, 0.29f, 5f, 0.08f), floatArrayOf(0.86f, 0.47f, 3f, 0.14f), floatArrayOf(0.93f, 0.24f, 2f, 0.16f),
    floatArrayOf(0.58f, 0.63f, 4f, 0.10f), floatArrayOf(0.69f, 0.52f, 2f, 0.13f), floatArrayOf(0.82f, 0.66f, 3f, 0.11f),
    floatArrayOf(0.95f, 0.58f, 4f, 0.08f), floatArrayOf(0.75f, 0.78f, 2f, 0.15f), floatArrayOf(0.90f, 0.74f, 5f, 0.08f),
)

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CampaignCard(price: String, was: String?, daysLeft: String, until: String, onOpen: () -> Unit, onClose: () -> Unit) {
    val app = LocalApp.current
    val scope = rememberCoroutineScope()
    // Where the button is inside the card, for the snow on it.
    var card by remember { mutableStateOf<LayoutCoordinates?>(null) }
    var button by remember { mutableStateOf(Rect.Zero) }
    val snow = rememberCampaignSnow(
        button = { button },
        onOpen = onOpen,
        onSwept = {
            val today = app.model.clock.today.toString()
            scope.launch {
                var first = false
                app.model.prefs.update { first = it.snowSweptDay != today; it.copy(snowSweptDay = today) }
                if (first) Analytics.signal(Analytics.Signal.CAMPAIGN_SNOW_SWEPT)
            }
        },
    )
    Box(
        Modifier.then(snow).fillMaxWidth().clip(RoundedCornerShape(16.dp))
            .background(Brush.linearGradient(listOf(Color(0xFF123524), Color(0xFF1C4A33))))
            .onGloballyPositioned { card = it },
    ) {
        Canvas(Modifier.matchParentSize()) {
            for ((x, y, size, alpha) in SNOW.map { Snow(it[0], it[1], it[2], it[3]) }) {
                drawCircle(Color.White.copy(alpha = alpha), radius = size.dp.toPx() / 2, center = Offset(this.size.width * x, this.size.height * y))
            }
        }
        Column(Modifier.fillMaxWidth().padding(16.dp)) {
            FlowRow(
                Modifier.fillMaxWidth().padding(end = 36.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                Text(Campaign.TITLE, style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = CampaignGold, modifier = Modifier.align(Alignment.CenterVertically))
                Text(
                    daysLeft, style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = CampaignGold,
                    modifier = Modifier.align(Alignment.CenterVertically).border(1.dp, CampaignGold, CircleShape).padding(horizontal = 9.dp, vertical = 3.dp),
                )
            }
            Gap(10.dp)
            Text("Ömür boyu Pro", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = CampaignCream)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(price, style = KelimeType.ui(30.sp, FontWeight.Bold), color = CampaignCream, modifier = Modifier.alignByBaseline())
                if (was != null) {
                    Text(
                        was, style = KelimeType.ui(16.sp).copy(textDecoration = TextDecoration.LineThrough), color = CampaignSage,
                        modifier = Modifier.alignByBaseline().semantics { contentDescription = "eski fiyat $was" },
                    )
                }
            }
            Text(until, style = KelimeType.ui(13.sp), color = CampaignSage)
            Gap(12.dp)
            Box(
                Modifier.fillMaxWidth().heightIn(min = 48.dp).onGloballyPositioned { inner -> card?.takeIf { it.isAttached }?.let { button = it.localBoundingBoxOf(inner) } }.clip(RoundedCornerShape(14.dp)).background(CampaignGold)
                    // Room above the word for the snow, at large text sizes too.
                    .clickable(role = Role.Button, onClick = onOpen).padding(horizontal = 16.dp, vertical = 12.dp),
                contentAlignment = Alignment.Center,
            ) { Text("İncele", style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = Color(0xFF1B1916)) }
        }
        IconButton(onClick = onClose, modifier = Modifier.align(Alignment.TopEnd).padding(top = 8.dp, end = 8.dp).size(32.dp)) {
            Icon(Icons.Default.Close, contentDescription = "Kapat", tint = CampaignSage)
        }
    }
}

private data class Snow(val x: Float, val y: Float, val size: Float, val alpha: Float)

/** Once, on a light phone in winter: whether to have the snow, which shows the app dark (docs/SYNC.md §6). */
@Composable
private fun WinterOfferCard() {
    val app = LocalApp.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val lock by app.model.prefs.flow.collectAsState(initial = null)
    val present by remember { WidgetPresence.flow(app) }.collectAsState(initial = null)
    val onboarded by app.model.onboardingDone.collectAsState()
    val settings = lock ?: return
    val hasWidget = present ?: return
    val today = app.model.clock.today
    val prompt = settings.widgetPromptState()
    // The widget reminder goes first: not on a day it is, or was, on screen.
    val promptToday = prompt.first == today || prompt.second == today ||
        WidgetPrompt.visible(today, prompt, onboarded == true, hasWidget)
    if (languagesWelcomeFirst()) return
    if (!WinterTheme.offers(today, settings.winterTheme, isSystemInDarkTheme(), settings.winterOfferClosed, promptToday)) return
    LaunchedEffect(Unit) {
        if (!settings.winterOfferShown) {
            Analytics.signal(Analytics.Signal.WINTER_OFFER, mapOf("action" to "shown"))
            app.model.prefs.update { it.copy(winterOfferShown = true) }
        }
    }
    fun answer(on: Boolean) {
        Analytics.signal(Analytics.Signal.WINTER_OFFER, mapOf("action" to if (on) "on" else "dismissed"))
        scope.launch {
            app.model.prefs.update { it.copy(winterOfferClosed = true, winterTheme = if (on) true else it.winterTheme) }
        }
    }
    SurfaceCard {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(WinterTheme.OFFER_TITLE, style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink, modifier = Modifier.weight(1f))
            IconButton(onClick = { answer(false) }) { Icon(Icons.Default.Close, contentDescription = "Kapat", tint = c.ink2) }
        }
        Text(WinterTheme.OFFER_TEXT, style = KelimeType.ui(14.sp), color = c.ink2)
        Gap(12.dp)
        PrimaryButton(WinterTheme.OFFER_BUTTON, height = 44.dp) { answer(true) }
    }
}

/** "Add the widget", on at most two days (docs/SYNC.md, 2026-12-25 §2). */
@Composable
private fun WidgetPromptCard() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val lock by app.model.prefs.flow.collectAsState(initial = null)
    val present by remember { WidgetPresence.flow(app) }.collectAsState(initial = null)
    val onboarded by app.model.onboardingDone.collectAsState()
    val settings = lock ?: return
    val hasWidget = present ?: return
    val today = app.model.clock.today
    if (languagesWelcomeFirst()) return
    if (!WidgetPrompt.visible(today, settings.widgetPromptState(), onboarded == true, hasWidget)) return
    LaunchedEffect(today) {
        Analytics.signal(Analytics.Signal.WIDGET_PROMPT_SHOWN, mapOf("source" to "today"))
        app.model.prefs.update { it.withWidgetPrompt(WidgetPrompt.shown(today, it.widgetPromptState())) }
    }
    Box(Modifier.snowCard(16.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.amberBackground)) {
        Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(Modifier.padding(end = 36.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Box(Modifier.size(24.dp).clip(CircleShape).background(c.amber), contentAlignment = Alignment.Center) {
                    // A mark inside a fixed circle: it does not grow with the text size.
                    Text("!", style = KelimeType.ui(with(LocalDensity.current) { 15.dp.toSp() }, FontWeight.Bold), color = Color(0xFF1B1916))
                }
                Text(WidgetPrompt.TITLE, style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = c.amberInk, modifier = Modifier.weight(1f))
            }
            Text(WidgetPrompt.BODY, style = KelimeType.ui(14.sp), color = c.amberInk)
            Box(
                Modifier.fillMaxWidth().heightIn(min = 44.dp).clip(RoundedCornerShape(14.dp)).background(c.amberInk)
                    .clickable(role = Role.Button) {
                        Analytics.signal(Analytics.Signal.WIDGET_PROMPT_TAPPED, mapOf("source" to "today"))
                        router.openLockSetup()
                    },
                contentAlignment = Alignment.Center,
            ) { Text(WidgetPrompt.BUTTON, style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = c.amberBackground) }
        }
        IconButton(
            onClick = {
                Analytics.signal(Analytics.Signal.WIDGET_PROMPT_DISMISSED, mapOf("source" to "today"))
                scope.launch { app.model.prefs.update { it.copy(widgetPromptDismissed = today.toString()) } }
            },
            modifier = Modifier.align(Alignment.TopEnd).padding(top = 8.dp, end = 8.dp).size(32.dp),
        ) { Icon(Icons.Default.Close, contentDescription = "Kapat", tint = c.amberInk) }
    }
}

/** The one-time sheet for the Kilit çiçeği, never on top of another page or sheet (§3). */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun LockFlowerCelebration() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val lock by app.model.prefs.flow.collectAsState(initial = null)
    val summaryPending by app.model.trialSummaryPending.collectAsState()
    var open by rememberSaveable { mutableStateOf(false) }
    val welcomeFirst = languagesWelcomeFirst()
    val due = lock?.let { it.lockFlower && !it.lockFlowerCelebrated } == true && !welcomeFirst
    LaunchedEffect(due, router.planSource, summaryPending) {
        if (!due || router.planSource != null || summaryPending) return@LaunchedEffect
        // After the pages that open on their own at start; leaving Bugün cancels this.
        kotlinx.coroutines.delay(1500)
        if (app.model.reminderAskOpen) return@LaunchedEffect
        open = true
        app.model.prefs.update { it.copy(lockFlowerCelebrated = true) }
    }
    if (!open) return
    ModalBottomSheet(
        onDismissRequest = { open = false }, containerColor = c.background,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    ) {
        Column(
            Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).navigationBarsPadding().padding(horizontal = 20.dp).padding(bottom = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp), horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Image(painterResource(R.drawable.garden_plant_lock), contentDescription = null, modifier = Modifier.height(180.dp))
            Text(LockFlower.TITLE, style = KelimeType.english(28.sp), color = c.ink, textAlign = TextAlign.Center)
            Text(LockFlower.BODY, style = KelimeType.ui(15.sp), color = c.ink2, textAlign = TextAlign.Center)
            PrimaryButton(LockFlower.GO) {
                open = false
                router.openGarden()
            }
            TintedButton(LockFlower.CLOSE) { open = false }
        }
    }
}

/** Once after the exam, for a plan owner without Pro (§8.5). */
@Composable
private fun AfterExamCard(learned: Int) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    fun seen() { scope.launch { app.model.write("yds-after") { db -> YDSPlan.afterExamSeen(db) } } }
    SurfaceCard {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(YDSPlan.AFTER_TITLE, style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink, modifier = Modifier.weight(1f))
            IconButton(onClick = { seen() }) { Icon(Icons.Default.Close, contentDescription = "Kapat", tint = c.ink2) }
        }
        Text(YDSPlan.afterText(learned), style = KelimeType.ui(14.sp), color = c.ink2)
        Gap(12.dp)
        PrimaryButton(YDSPlan.AFTER_BUTTON, height = 44.dp) {
            seen()
            router.showPaywall(PaywallTrigger.AFTER_EXAM)
        }
    }
}

/** "Zorlandığın kelimeler" (§6.2). */
@Composable
private fun MistakesCard(count: Int, onStart: () -> Unit) {
    val c = Palette.current
    SurfaceCard {
        Text("Zorlandığın kelimeler", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
        Gap(6.dp)
        Text("$count kelime seni bekliyor", style = KelimeType.ui(14.sp), color = c.ink2)
        Gap(12.dp)
        PrimaryButton("Tekrar et", height = 44.dp, onClick = onStart)
    }
}

/** "Ne için öğreniyorsun?" once, for who never saw the question (docs/V1_4_3_PLAN.md §4.2). */
@Composable
private fun GoalAskCard() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val today = app.model.clock.today
    // Share suggestions stay away for the day.
    LaunchedEffect(today) {
        app.model.read { db -> Settings.set(db, SettingKey.GOAL_CARD_DAY, today.toString()) }
    }
    SurfaceCard {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(Goal.CARD_TITLE, style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink, modifier = Modifier.weight(1f))
            IconButton(onClick = { scope.launch { app.model.write("goal") { db -> Goal.asked(db) } } }) {
                Icon(Icons.Default.Close, contentDescription = "Kapat", tint = c.ink2)
            }
        }
        Text(Goal.CARD_SUBTITLE, style = KelimeType.ui(14.sp), color = c.ink2)
        Gap(10.dp)
        GoalChips(null, today) { exam, date ->
            router.toast = Goal.ready(exam)
            Analytics.signal(Analytics.Signal.GOAL_SELECTED, Goal.signal(exam, date, "today"))
            scope.launch {
                app.model.write("goal") { db ->
                    Goal.save(exam, date, db)
                    Goal.asked(db)
                }
            }
        }
    }
}

/** Bugün's exam card for everyone with an exam goal; the daily plan line is Pro (§4.3). */
@Composable
private fun ExamGoalCard(goal: Goal.Today, quizWeek: Int?, quizPrevious: Int?) {
    val c = Palette.current
    val app = LocalApp.current
    val router = LocalRouter.current
    val pro by app.model.isPro.collectAsState()
    val scope = rememberCoroutineScope()
    val lock by app.model.prefs.flow.collectAsState(null)
    val planOwned by app.model.ydsPlan.collectAsState()
    // Pro opens every exam's plan, the YDS plan only YDS (§8.2).
    val unlocked = pro || (planOwned && isPlanExam(goal.exam))
    val offer = rememberPlanOffer()
    val setExamCountdown = com.enesseval.kilitkelime.ui.profile.rememberExamCountdownSetter()
    SurfaceCard {
        Text(goal.title, style = KelimeType.english(28.sp), color = c.ink)
        Gap(6.dp)
        Text(goal.line, style = KelimeType.ui(14.sp), color = c.ink2)
        val plan = goal.plan
        if (unlocked && plan != null) {
            Gap(12.dp)
            if (plan.remaining == 0) {
                Text("Listedeki bütün kelimeleri öğrendin 🎉", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
            } else {
                Text(
                    buildAnnotatedString {
                        withStyle(SpanStyle(color = c.ink2)) { append("Bugün ") }
                        withStyle(SpanStyle(fontWeight = FontWeight.SemiBold)) { append("${minOf(plan.doneToday, plan.dailyTarget)} / ${plan.dailyTarget} kelime") }
                        withStyle(SpanStyle(color = c.ink2)) { append(" · kalan ${plan.remaining}") }
                    },
                    style = KelimeType.ui(16.sp), color = c.ink,
                )
                Gap(12.dp)
                ThinProgressBar(plan.fraction)
            }
        }
        if (unlocked) {
            Gap(12.dp)
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    ExamQuiz.cardLine(quizWeek, quizPrevious), style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.ink,
                    modifier = Modifier.weight(1f).clickable { router.openExamQuiz() }.padding(vertical = 8.dp),
                )
                if (quizWeek == null) OutlineButton("Başla") { router.openExamQuiz() }
            }
        }
        if (!unlocked) {
            Gap(12.dp)
            Row(
                Modifier.fillMaxWidth().heightIn(min = 44.dp).clip(RoundedCornerShape(12.dp)).background(c.accentSoft)
                    .clickable { router.planOrPaywall(offer, "today", PaywallTrigger.EXAM_PLAN) }.padding(horizontal = 14.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Icon(Icons.Default.Lock, contentDescription = "Pro", tint = c.accent, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(10.dp))
                Text(YDSPlan.LOCKED_LINE, style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.ink)
            }
        }
        Gap(12.dp)
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            PrimaryButton("Çalış", Modifier.weight(1f), height = 44.dp) { router.startQuickReview(goal.exam) }
            if (pro && plan != null && !plan.listOnWidget) {
                OutlineButton("Widget'a ekle") {
                    scope.launch { app.model.writeAndRequeue("exam-deck", keepCurrent = false) { db -> DeckQueries.setEnabled(true, goal.exam, db) } }
                }
            }
        }
        // The countdown on the lock screen is only offered while the plan has a date.
        if (unlocked && plan != null && lock?.examNotificationEnabled == false) {
            Gap(10.dp)
            Text(
                "Kilit ekranında geri sayım göster", style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.accent,
                modifier = Modifier.clickable { setExamCountdown(true) }.padding(vertical = 8.dp),
            )
        }
    }
}

val SAMPLE_GRID: Map<Int, Boolean> = buildMap {
    fun word(r: Int, c: Int, length: Int, across: Boolean) {
        for (i in 0 until length) put((if (across) r else r + i) * 8 + (if (across) c + i else c), false)
    }
    word(0, 2, 6, true); word(0, 3, 7, false); word(3, 0, 8, true); word(3, 5, 7, false); word(9, 1, 7, true)
}

/** 8 × 10 crossword thumbnail; letter cells tinted, solved words green. */
@Composable
fun PuzzleThumbnail(cell: Float, gap: Float, cells: Map<Int, Boolean>) {
    val c = Palette.current
    Canvas(Modifier.size(width = (cell * 8 + gap * 7).dp, height = (cell * 10 + gap * 9).dp)) {
        val s = cell.dp.toPx()
        val g = gap.dp.toPx()
        for (row in 0 until 10) for (col in 0 until 8) {
            val solved = cells[row * 8 + col] ?: continue
            drawRoundRect(
                if (solved) c.green else c.surface2,
                topLeft = Offset(col * (s + g), row * (s + g)),
                size = Size(s, s),
                cornerRadius = CornerRadius(s * 0.22f),
            )
        }
    }
}

@Composable
private fun WeekStatsRow(stats: WeekStats) {
    val c = Palette.current
    Row(
        Modifier.snowCard(18.dp).fillMaxWidth().height(IntrinsicSize.Min).clip(RoundedCornerShape(18.dp)).background(c.line).border(1.dp, c.line, RoundedCornerShape(18.dp)),
        horizontalArrangement = Arrangement.spacedBy(1.dp),
    ) {
        Stat("${stats.learnedThisWeek}", "bu hafta öğrenildi", c.ink, Modifier.weight(1f))
        Stat("${stats.strugglingNow}", "zorlanılan", c.amberInk, Modifier.weight(1f))
        Column(
            Modifier.weight(1.4f).fillMaxHeight().background(c.surface).padding(14.dp)
                .semantics { contentDescription = "Bu hafta ${stats.days.count { it.reviewed }} gün tekrar" + if (stats.streak >= 2) ", ${stats.streak} gün üst üste" else "" },
            verticalArrangement = Arrangement.SpaceBetween,
        ) {
            Row(horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                for (day in stats.days) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Box(Modifier.size(11.dp).clip(CircleShape).border(1.5.dp, c.green, CircleShape).background(if (day.reviewed) c.green else Color.Transparent))
                        Text(day.initial, style = KelimeType.ui(9.sp), color = c.ink2)
                    }
                }
            }
            Gap(8.dp)
            if (stats.streak >= 2) {
                Text("${stats.streak} gün üst üste", style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = c.greenInk)
            } else {
                Text("bu hafta", style = KelimeType.ui(12.sp), color = c.ink2)
            }
        }
    }
}

@Composable
private fun Stat(value: String, label: String, color: Color, modifier: Modifier) {
    val c = Palette.current
    Column(modifier.fillMaxHeight().background(c.surface).padding(14.dp)) {
        Text(value, style = KelimeType.ui(24.sp, FontWeight.SemiBold), color = color)
        Text(label, style = KelimeType.ui(12.sp), color = c.ink2)
    }
}
