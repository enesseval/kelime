package com.enesseval.kilitkelime.ui

import com.enesseval.kilitkelime.core.learning.Learning
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Explore
import androidx.compose.material.icons.outlined.GridView
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material.icons.outlined.WbSunny
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import androidx.compose.foundation.clickable
import androidx.compose.foundation.indication
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.material3.ripple
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.material.icons.automirrored.outlined.MenuBook
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.learning.UserLists
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.widgets.WidgetLog
import com.enesseval.kilitkelime.ui.components.Toast
import com.enesseval.kilitkelime.ui.course.StoryScreen
import com.enesseval.kilitkelime.ui.course.UnitListScreen
import com.enesseval.kilitkelime.ui.course.UnitScreen
import com.enesseval.kilitkelime.ui.dev.WidgetLogScreen
import com.enesseval.kilitkelime.ui.discover.DiscoverScreen
import com.enesseval.kilitkelime.ui.discover.SharedListScreen
import com.enesseval.kilitkelime.ui.feedback.FeedbackScreen
import com.enesseval.kilitkelime.ui.games.MatchScreen
import com.enesseval.kilitkelime.ui.games.WordHuntScreen
import com.enesseval.kilitkelime.ui.lists.UserListScreen
import com.enesseval.kilitkelime.ui.paywall.PaywallScreen
import com.enesseval.kilitkelime.ui.play.PlayScreen
import com.enesseval.kilitkelime.ui.play.PuzzleArchiveScreen
import com.enesseval.kilitkelime.ui.profile.LockSetupScreen
import com.enesseval.kilitkelime.ui.profile.ProfileScreen
import com.enesseval.kilitkelime.ui.profile.RotationScreen
import com.enesseval.kilitkelime.ui.puzzle.CrosswordScreen
import com.enesseval.kilitkelime.ui.review.QuickReviewScreen
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.enesseval.kilitkelime.ui.today.TodayScreen
import com.enesseval.kilitkelime.ui.word.WordDetailScreen
import com.enesseval.kilitkelime.ui.words.WordsScreen
import kotlinx.coroutines.launch
import java.time.Instant

enum class Tab(val route: String, val label: String) {
    TODAY("today", "Bugün"), PLAY("play", "Oyna"), WORDS("words", "Kelimelerim"), DISCOVER("discover", "Keşfet"), PROFILE("profile", "Profil")
}

/** Screens shown full screen, without the tab bar. */
private const val WATERING = "garden"
private const val MISTAKES = "mistakes"
private const val TOPIC = "topic:"

private val fullScreen = listOf("review", "puzzle", "paywall", "wordhunt", "match", "sentence", "gapfill", "feedback", "weekly", "whatsnew", "examquiz")

/** Full-screen rounds that can count a streak day; the reminder card waits until they close. */
private val rounds = listOf("review", "puzzle", "wordhunt", "match", "sentence", "gapfill")

/** Navigation for the whole app (port of AppRouter). */
class AppRouter(val nav: NavHostController, private val onPaywall: (PaywallTrigger) -> Unit = {}) {
    var toast by mutableStateOf<String?>(null)
    /** Kelimelerim opens on Listeler once (Bugün's "Widget'ında … Değiştir"). */
    var listsRequested by mutableStateOf(false)
    /** Profil scrolls to Öğrendiğim diller once. */
    var languagesRequested by mutableStateOf(false)
    /** The YDS plan sheet is open; who asked (today, mistakes, countdown, paywall). */
    var planSource by mutableStateOf<String?>(null)

    fun showPlan(source: String) {
        Analytics.signal(Analytics.Signal.YDSPLAN_SHOWN, mapOf("source" to source))
        planSource = source
    }

    fun openExamQuiz() = nav.navigate("examquiz")

    fun selectTab(tab: Tab) {
        nav.navigate(tab.route) {
            popUpTo(nav.graph.findStartDestination().id) { saveState = true }
            launchSingleTop = true
            restoreState = true
        }
    }

    fun openWord(id: String) {
        Analytics.send(Analytics.Event.wordDetail)
        nav.navigate("word/${Uri.encode(id)}")
    }

    fun openLists() {
        listsRequested = true
        selectTab(Tab.WORDS)
    }

    fun startQuickReview(deck: DeckID? = null) {
        Analytics.send(Analytics.Event.quickReview)
        nav.navigate("review?deck=${deck?.name ?: ""}")
    }

    /** "Yanlışlarım"; [source] is today or play. */
    fun startMistakes(count: Int, source: String) {
        Analytics.signal(Analytics.Signal.MISTAKES_OPENED, mapOf("count" to "$count", "source" to source))
        nav.navigate("review?deck=$MISTAKES")
    }

    /** The garden's "Sula": Quick Review over the words that are due. */
    fun startWatering() {
        Analytics.send(Analytics.Event.quickReview)
        nav.navigate("review?deck=$WATERING")
    }

    fun openGarden() = nav.navigate("garden")

    fun openTopics(code: String) = nav.navigate("topics/$code")
    fun openTopic(code: String, topic: String) = nav.navigate("topic/$code/${Uri.encode(topic)}")

    /** "Çalış": Quick Review over one topic of a language. */
    fun startTopic(code: String, topic: String) {
        Analytics.send(Analytics.Event.quickReview)
        nav.navigate("review?deck=$TOPIC${Uri.encode("$code|$topic")}")
    }

    fun openWhatsNew(preview: Boolean = false) = nav.navigate("whatsnew?preview=$preview")
    fun openLanguagesWelcome(preview: Boolean = false) = nav.navigate("whatsnew-languages?preview=$preview")

    /** A language's page; [source] is words or whatsnew. */
    fun openLanguage(code: String, source: String) {
        val model = com.enesseval.kilitkelime.KilitKelimeApp.instance.model
        model.scope.launch(kotlinx.coroutines.Dispatchers.Main) {
            // A closed language's page is not opened from an old link; "Yenilikler" still shows the new one.
            if (source != "whatsnew" && !model.read { db -> Learning.isOpen(db, code) }) {
                openLearningLanguages()
                return@launch
            }
            Analytics.signal(Analytics.Signal.LANG_OPENED, mapOf("source" to source, "language" to code))
            nav.navigate("language/$code")
        }
    }

    fun openLearningLanguages() {
        languagesRequested = true
        selectTab(Tab.PROFILE)
    }

    fun openPuzzle(day: String? = null) {
        Analytics.send(Analytics.Event.puzzle)
        nav.navigate("puzzle?day=${day ?: ""}&personal=false")
    }

    fun openPersonalPuzzle() = nav.navigate("puzzle?day=&personal=true")
    fun openArchive() = nav.navigate("archive")
    fun openUnit(id: String) = nav.navigate("unit/${Uri.encode(id)}")
    fun openUnits() {
        Analytics.send(Analytics.Event.units)
        nav.navigate("units")
    }
    fun openStory(unit: String, story: String) = nav.navigate("story/${Uri.encode(unit)}/${Uri.encode(story)}")
    fun openList(id: String) = nav.navigate("list/${Uri.encode(id)}")
    fun openSharedList(id: String) = nav.navigate("shared/${Uri.encode(id)}")
    fun openFeedback(cardID: String? = null) = nav.navigate("feedback?card=${cardID?.let(Uri::encode) ?: ""}")
    fun openRotation() = nav.navigate("rotation")
    fun openInvite() = nav.navigate("invite")
    fun openLockSetup() = nav.navigate("locksetup")
    fun openWidgetLog() = nav.navigate("widgetlog")
    fun openWordHunt() = startGame { nav.navigate("wordhunt") }
    fun openStreak() = nav.navigate("streak")
    fun openWeekly() {
        Analytics.signal(Analytics.Signal.WEEKLY_OPENED)
        nav.navigate("weekly")
    }
    fun openMatch() = startGame { nav.navigate("match") }
    fun openSentence() = startGame { nav.navigate("sentence") }
    fun openGapFill() = startGame { nav.navigate("gapfill") }

    /** The one door to the four games (docs/V1_5_PLAN.md §11): [start] a round, or the Pro page when none is left today. */
    fun startGame(start: () -> Unit) {
        val model = com.enesseval.kilitkelime.KilitKelimeApp.instance.model
        model.scope.launch(kotlinx.coroutines.Dispatchers.Main) {
            val free = model.read { db -> com.enesseval.kilitkelime.core.games.FreeGameLimit.canStart(db, model.clock.today, model.isPro.value) }
            if (free) start() else showPaywall(PaywallTrigger.GAMES)
        }
    }

    fun showPaywall(trigger: PaywallTrigger) {
        if (!com.enesseval.kilitkelime.KilitKelimeApp.instance.model.devPreview) {
            Analytics.send(Analytics.Event.paywallShown, com.enesseval.kilitkelime.core.model.PaywallSignals.shown(trigger))
            onPaywall(trigger)
        }
        nav.navigate("paywall/${trigger.raw}")
    }

    fun back() {
        nav.popBackStack()
    }
}

val LocalRouter = staticCompositionLocalOf<AppRouter> { error("no router") }

/** The router where one may be absent (screens shared with onboarding). */
val LocalRouterOrNull = staticCompositionLocalOf<AppRouter?> { null }

@Composable
fun MainScaffold() {
    val app = LocalApp.current
    val activity = LocalActivity.current
    val nav = rememberNavController()
    val router = remember(nav) { AppRouter(nav) { trigger -> app.model.paywallShownThisSession = true; app.model.scope.launch { com.enesseval.kilitkelime.data.PaywallMomentStore.noteShown(app.model, trigger) } } }
    val c = Palette.current
    val entry by nav.currentBackStackEntryAsState()
    val route = entry?.destination?.route ?: ""
    val showBar = fullScreen.none { route.startsWith(it) }
    val roundOpen = rounds.any { route.startsWith(it) }
    var reminderAsk by remember { mutableStateOf(false) }

    val currentRoute by rememberUpdatedState(route)
    // Good moments only count while a round's screen is open (AppModel.studied checks this).
    SideEffect { app.model.roundOpen.value = roundOpen }

    // The reminder card comes over the round's result (docs/V1_4_PLAN.md §2). It waits while another
    // page is up (paywall, weekly summary, crossword).
    val askPending by app.model.reminderAskPending.collectAsState()
    LaunchedEffect(askPending, route) {
        if (!askPending || listOf("paywall", "weekly", "feedback").any { route.startsWith(it) }) return@LaunchedEffect
        kotlinx.coroutines.delay(900)
        // The card belongs on the open result: once the round's screen has closed it is dropped, not shown later (§8.3).
        if (!app.model.roundOpen.value) {
            app.model.reminderAskPending.value = false
            return@LaunchedEffect
        }
        app.model.reminderAskOpen = true
        reminderAsk = true
        // Last: it is a key of this effect.
        app.model.reminderAskPending.value = false
    }

    // After a round closes: the Pro offer, or else the streak's rating moment.
    LaunchedEffect(roundOpen) {
        if (roundOpen) return@LaunchedEffect
        val offer = app.model.paywallMomentPending.value
        val streak = app.model.streakMomentPending.value
        if (!offer && !streak) return@LaunchedEffect
        kotlinx.coroutines.delay(600)
        if (fullScreen.any { currentRoute.startsWith(it) } || reminderAsk) return@LaunchedEffect
        app.model.paywallMomentPending.value = false
        app.model.streakMomentPending.value = false
        // A share suggested on this result wins over the offer for today (docs/V1_4_3_PLAN.md §2.2).
        val shareAsked = app.model.read { db -> com.enesseval.kilitkelime.core.review.ShareProgress.load(db).askedOn(app.model.clock.today) }
        if (offer && !app.model.isPro.value && !shareAsked) {
            router.showPaywall(PaywallTrigger.MOMENT)
            Analytics.signal(Analytics.Signal.PAYWALL_MOMENT, mapOf("moment" to "studyDays"))
        } else if (streak) {
            com.enesseval.kilitkelime.store.AppReview.afterGoodMoment(app, activity, 1, 1)
        }
    }

    // The free trial ended: its one summary page opens once, when the app is up and no other full-screen page is open
    // (docs/V1_2_PLAN.md §2).
    // For app.crashed: the open screen's route name, never its arguments.
    LaunchedEffect(route) {
        if (route.isNotEmpty()) com.enesseval.kilitkelime.analytics.CrashLog.screen = route.substringBefore('/').substringBefore('?')
    }

    val summaryPending by app.model.trialSummaryPending.collectAsState()
    LaunchedEffect(summaryPending, route) {
        if (!summaryPending || route.isEmpty() || fullScreen.any { route.startsWith(it) }) return@LaunchedEffect
        kotlinx.coroutines.delay(600)
        val due = app.model.read { db -> com.enesseval.kilitkelime.core.model.FreeTrial.summaryDue(db, app.model.clock.now.toEpochMilli()) }
        // Last: it is a key of this effect, so nothing that suspends may follow it (up to 1.3.1 the page
        // was marked shown and then the cancelled effect never opened it). The page records itself.
        app.model.trialSummaryPending.value = false
        if (due) router.showPaywall(PaywallTrigger.DAY3)
    }

    // "Yenilikler" after the update to 1.4.0: once the main screen is up, never over another full-screen page, and
    // after the trial's end page if that is due (then it waits for the next launch).
    LaunchedEffect(route) {
        if (app.model.whatsNewHandled || route.isEmpty() || fullScreen.any { route.startsWith(it) } || reminderAsk) return@LaunchedEffect
        kotlinx.coroutines.delay(900)
        if (app.model.whatsNewHandled) return@LaunchedEffect
        val (languages, older, summaryDue) = app.model.read { db ->
            Triple(
                com.enesseval.kilitkelime.core.model.WhatsNew.languagesDue(db, app.model.clock.today),
                com.enesseval.kilitkelime.core.model.WhatsNew.due(db),
                com.enesseval.kilitkelime.core.model.FreeTrial.summaryDue(db, app.model.clock.now.toEpochMilli()),
            )
        }
        val due = languages || older
        if (!due) { app.model.whatsNewHandled = true; return@LaunchedEffect }
        if (summaryDue || app.model.trialSummaryPending.value || app.model.paywallShownThisSession) { app.model.whatsNewHandled = true; return@LaunchedEffect }
        app.model.whatsNewHandled = true
        if (languages) router.openLanguagesWelcome() else router.openWhatsNew()
    }

    // Deep links: widgets, notification, tile, shared list links.
    val link by activity.links.collectAsState()
    LaunchedEffect(link) {
        val intent = link ?: return@LaunchedEffect
        activity.links.value = null
        // A widget, notification or link opening (it carries data; a plain launcher start does not): no "Yenilikler" this launch.
        if (intent.data != null) app.model.whatsNewHandled = true
        handle(intent, router, app)
    }

    CompositionLocalProvider(LocalRouter provides router, LocalRouterOrNull provides router) {
        Box(Modifier.fillMaxSize().background(c.background)) {
            Column(Modifier.fillMaxSize()) {
                Box(Modifier.weight(1f)) {
                    NavHost(nav, startDestination = Tab.TODAY.route) {
                        composable(Tab.TODAY.route) { com.enesseval.kilitkelime.ui.components.WinterBackdrop { TodayScreen() } }
                        composable(Tab.PLAY.route) { com.enesseval.kilitkelime.ui.components.WinterBackdrop { PlayScreen() } }
                        composable(Tab.WORDS.route) { com.enesseval.kilitkelime.ui.components.WinterBackdrop { WordsScreen() } }
                        composable(Tab.DISCOVER.route) { com.enesseval.kilitkelime.ui.components.WinterBackdrop { DiscoverScreen() } }
                        composable(Tab.PROFILE.route) { com.enesseval.kilitkelime.ui.components.WinterBackdrop { ProfileScreen() } }
                        composable("word/{id}") { com.enesseval.kilitkelime.ui.components.Snowy { WordDetailScreen(it.arguments?.getString("id") ?: "") } }
                        composable("units") { com.enesseval.kilitkelime.ui.components.Snowy { UnitListScreen() } }
                        composable("unit/{id}") { com.enesseval.kilitkelime.ui.components.Snowy { UnitScreen(it.arguments?.getString("id") ?: "") } }
                        composable("story/{unit}/{story}") { com.enesseval.kilitkelime.ui.components.Snowy { StoryScreen(it.arguments?.getString("unit") ?: "", it.arguments?.getString("story") ?: "") } }
                        composable("list/{id}") { com.enesseval.kilitkelime.ui.components.Snowy { UserListScreen(it.arguments?.getString("id") ?: "") } }
                        composable("shared/{id}") { com.enesseval.kilitkelime.ui.components.Snowy { SharedListScreen(it.arguments?.getString("id") ?: "") } }
                        composable("archive") { com.enesseval.kilitkelime.ui.components.Snowy { PuzzleArchiveScreen() } }
                        composable("rotation") { com.enesseval.kilitkelime.ui.components.Snowy { RotationScreen() } }
                        composable("locksetup") { com.enesseval.kilitkelime.ui.components.Snowy { LockSetupScreen() } }
                        composable("invite") { com.enesseval.kilitkelime.ui.components.Snowy { com.enesseval.kilitkelime.ui.profile.InviteScreen() } }
                        composable("widgetlog") { com.enesseval.kilitkelime.ui.components.Snowy { WidgetLogScreen() } }
                        composable(
                            "review?deck={deck}",
                            arguments = listOf(navArgument("deck") { type = NavType.StringType; defaultValue = "" }),
                        ) {
                            val deck = it.arguments?.getString("deck")
                            QuickReviewScreen(
                                DeckID.entries.firstOrNull { d -> d.name == deck }, watering = deck == WATERING, mistakes = deck == MISTAKES,
                                topic = deck?.takeIf { d -> d.startsWith(TOPIC) }?.removePrefix(TOPIC),
                            )
                        }
                        composable(
                            "puzzle?day={day}&personal={personal}",
                            arguments = listOf(
                                navArgument("day") { type = NavType.StringType; defaultValue = "" },
                                navArgument("personal") { type = NavType.BoolType; defaultValue = false },
                            ),
                        ) { CrosswordScreen(it.arguments?.getString("day")?.takeIf { d -> d.isNotEmpty() }, it.arguments?.getBoolean("personal") ?: false) }
                        composable("paywall/{trigger}") { PaywallScreen(PaywallTrigger.entries.firstOrNull { t -> t.raw == it.arguments?.getString("trigger") } ?: PaywallTrigger.BASE) }
                        composable(
                            "feedback?card={card}",
                            arguments = listOf(navArgument("card") { type = NavType.StringType; defaultValue = "" }),
                        ) { com.enesseval.kilitkelime.ui.components.Snowy { FeedbackScreen(it.arguments?.getString("card")?.takeIf { id -> id.isNotEmpty() }) } }
                        composable("wordhunt") { WordHuntScreen() }
                        composable("streak") { com.enesseval.kilitkelime.ui.components.Snowy { com.enesseval.kilitkelime.ui.today.StreakScreen() } }
                        composable(
                            "whatsnew?preview={preview}",
                            arguments = listOf(navArgument("preview") { type = NavType.BoolType; defaultValue = false }),
                        ) { com.enesseval.kilitkelime.ui.whatsnew.WhatsNewScreen(it.arguments?.getBoolean("preview") ?: false) }
                        composable(
                            "whatsnew-languages?preview={preview}",
                            arguments = listOf(navArgument("preview") { type = NavType.BoolType; defaultValue = false }),
                        ) { com.enesseval.kilitkelime.ui.whatsnew.LanguagesWelcomeScreen(it.arguments?.getBoolean("preview") ?: false) }
                        composable("language/{code}") { com.enesseval.kilitkelime.ui.components.Snowy { com.enesseval.kilitkelime.ui.language.LanguageScreen(it.arguments?.getString("code") ?: "") } }
                        composable("topics/{code}") { com.enesseval.kilitkelime.ui.components.Snowy { com.enesseval.kilitkelime.ui.language.TopicsScreen(it.arguments?.getString("code") ?: "") } }
                        composable("topic/{code}/{name}") { com.enesseval.kilitkelime.ui.components.Snowy { com.enesseval.kilitkelime.ui.language.TopicScreen(it.arguments?.getString("code") ?: "", it.arguments?.getString("name") ?: "") } }
                        composable("garden") { com.enesseval.kilitkelime.ui.garden.GardenScreen() }
                        composable("weekly") { com.enesseval.kilitkelime.ui.components.Snowy { com.enesseval.kilitkelime.ui.today.WeeklyScreen() } }
                        composable("match") { MatchScreen() }
                        composable("examquiz") { com.enesseval.kilitkelime.ui.games.ExamQuizScreen() }
                        composable("sentence") { com.enesseval.kilitkelime.ui.games.SentenceScreen() }
                        composable("gapfill") { com.enesseval.kilitkelime.ui.games.GapFillScreen() }
                    }
                }
                if (showBar) TabBar(route, router)
            }
            com.enesseval.kilitkelime.ui.plan.YDSPlanHost()
            Toast(router.toast) { router.toast = null }
            if (reminderAsk) com.enesseval.kilitkelime.notifications.ReminderAskSheet { reminderAsk = false; app.model.reminderAskOpen = false }
        }
    }
}

@Composable
private fun TabBar(route: String, router: AppRouter) {
    val c = Palette.current
    val app = LocalApp.current
    val account by app.account.state.collectAsState()
    val current = Tab.entries.firstOrNull { route == it.route } ?: when {
        route.startsWith("archive") -> Tab.PLAY
        route.startsWith("list") || route.startsWith("language") || route.startsWith("topic") -> Tab.WORDS
        route.startsWith("shared") -> Tab.DISCOVER
        route.startsWith("rotation") || route.startsWith("locksetup") || route.startsWith("widgetlog") || route.startsWith("invite") -> Tab.PROFILE
        else -> null
    }
    Column {
        Box(Modifier.fillMaxWidth().height(1.dp).background(c.line))
        // Custom items instead of NavigationBarItem: its pill indicator and wide elliptical ripple
        // don't fit the design; the press effect here is a circle behind the icon.
        Row(Modifier.fillMaxWidth().background(c.background).navigationBarsPadding().height(64.dp), verticalAlignment = Alignment.CenterVertically) {
            // Keşfet is other people's English lists: not there while English is off.
            val english by loadData { db -> Learning.english(db) }
            for (tab in Tab.entries.filter { it != Tab.DISCOVER || english != false }) {
                val selected = tab == current
                val tint = if (selected) c.accent else c.ink2
                val interaction = remember { MutableInteractionSource() }
                Column(
                    Modifier.weight(1f).fillMaxHeight()
                        .clickable(interactionSource = interaction, indication = null, role = Role.Tab) { router.selectTab(tab) }
                        .semantics { this.selected = selected },
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center,
                ) {
                    Box(
                        Modifier.size(40.dp).clip(CircleShape).indication(interaction, ripple(bounded = true, color = c.accent)),
                        contentAlignment = Alignment.Center,
                    ) {
                        if (tab == Tab.PROFILE && account.profile != null) {
                            Avatar(account.profile?.avatar ?: "", account.profile?.name ?: "", 24)
                        } else {
                            Icon(
                                when (tab) {
                                    Tab.TODAY -> Icons.Outlined.WbSunny
                                    Tab.PLAY -> Icons.Outlined.GridView
                                    Tab.WORDS -> Icons.AutoMirrored.Outlined.MenuBook
                                    Tab.DISCOVER -> Icons.Outlined.Explore
                                    Tab.PROFILE -> Icons.Outlined.Person
                                },
                                contentDescription = null,
                                tint = tint,
                            )
                        }
                    }
                    Text(tab.label, style = KelimeType.ui(11.sp, FontWeight.Medium), color = tint, maxLines = 1)
                }
            }
        }
    }
}

/** Avatars chosen in Profil. iOS stores SF Symbol names; Android shows the same animal or thing as an emoji. */
val AVATARS: List<Pair<String, String>> = listOf(
    "letter" to "", "cat" to "🐱", "dog" to "🐶", "fox" to "🦊", "bird" to "🐦", "fish" to "🐟", "tortoise" to "🐢",
    "ladybug" to "🐞", "leaf" to "🍃", "flame" to "🔥", "bolt" to "⚡", "star" to "⭐", "moon" to "🌙", "sun" to "☀️",
    "globe" to "🌍", "book" to "📖",
)

/** The profile avatar: the chosen symbol, or the first letter of the name. */
@Composable
fun Avatar(avatar: String, name: String, size: Int) {
    val c = Palette.current
    val emoji = AVATARS.firstOrNull { it.first == avatar }?.second.orEmpty()
    Box(Modifier.size(size.dp).clip(CircleShape).background(c.accentSoft), contentAlignment = Alignment.Center) {
        Text(
            emoji.ifEmpty { name.trimStart('@').take(1).uppercase(com.enesseval.kilitkelime.ui.components.TR) },
            style = KelimeType.ui((size * 0.5).sp, FontWeight.SemiBold), color = c.accent,
        )
    }
}

/** kelime://word/<id>, kelime://puzzle, kelime://play, kelime://review, kelime://list/<uuid>, …/liste.html?id=, .kelimelist files. */
private suspend fun handle(intent: Intent, router: AppRouter, app: com.enesseval.kilitkelime.KilitKelimeApp) {
    val uri = intent.data ?: return
    val listLink = uri.scheme == "content" || uri.host == "list" || uri.path?.endsWith("liste.html") == true
    if (listLink && !app.model.read { db -> Learning.english(db) }) {
        router.toast = "Bu liste İngilizce. Açmak için Profil'den İngilizceyi de aç."
        return
    }
    when {
        uri.scheme == "content" -> {
            val text = runCatching { app.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() } }.getOrNull() ?: return
            val shared = runCatching { com.enesseval.kilitkelime.core.learning.SharedList.decode(text) }.getOrNull()
            if (shared == null) {
                router.toast = "Bu dosya okunamadı"
                return
            }
            val list = app.model.write("import") { db -> UserLists.import(shared, db) }
            Analytics.send(Analytics.Event.listImported, mapOf("source" to "file"))
            router.toast = "\"${list.title}\" eklendi"
            router.openList(list.id)
        }
        uri.scheme == "https" && uri.path?.endsWith("liste.html") == true -> uri.getQueryParameter("id")?.let { router.openSharedList(it.lowercase()) }
        uri.scheme == "kelime" -> when (uri.host) {
            "word" -> {
                val id = uri.lastPathSegment ?: return
                if (id.isEmpty()) return
                uri.getQueryParameter("src")?.let { source ->
                    val slot = uri.getQueryParameter("slot")?.toLongOrNull()?.let(Instant::ofEpochSecond)
                    app.model.scope.launch { runCatching { app.model.read { db -> WidgetLog.recordTap(source, id, slot, db, app.model.clock) } } }
                }
                router.selectTab(Tab.TODAY)
                if (app.model.read { db -> Learning.shows(id, db) }) router.openWord(id)
            }
            "list" -> uri.lastPathSegment?.let { id ->
                if (runCatching { java.util.UUID.fromString(id) }.isSuccess) router.openSharedList(id.lowercase())
            }
            "puzzle" -> {
                router.selectTab(Tab.PLAY)
                if (app.model.read { db -> Learning.hasPuzzle(db) }) router.openPuzzle()
            }
            "play" -> router.selectTab(Tab.PLAY)
            "review" -> router.startQuickReview()
            "paywall" -> {
                Analytics.signal(Analytics.Signal.CAMPAIGN_NOTIFICATION_OPENED, mapOf("kind" to (uri.getQueryParameter("kind") ?: "start")))
                router.showPaywall(com.enesseval.kilitkelime.core.model.PaywallTrigger.NEWYEAR)
            }
        }
    }
}
