package com.enesseval.kilitkelime.ui.onboarding

import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.ui.components.pickExamDate
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.HeardFrom
import com.enesseval.kilitkelime.ui.components.GoalDateRow
import java.time.LocalDate
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Cancel
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Icon
import androidx.compose.ui.draw.scale
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.foundation.layout.size
import android.graphics.Paint
import android.graphics.RectF
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.clearAndSetSemantics
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.core.garden.GardenLayout
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.ui.garden.PlantArt
import com.enesseval.kilitkelime.ui.garden.colors
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.content.Curriculum
import com.enesseval.kilitkelime.core.learning.SystemRandom
import com.enesseval.kilitkelime.core.learning.WidgetQueue
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.LevelSamples
import com.enesseval.kilitkelime.core.model.OnboardingChoices
import com.enesseval.kilitkelime.core.review.PlacementQuestion
import com.enesseval.kilitkelime.core.review.PlacementTest
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.Kicker
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.ThinProgressBar
import com.enesseval.kilitkelime.ui.components.TintedButton
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.profile.LockSetupContent
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

// LANGUAGE comes after GARDEN but stands last, so the other steps keep their numbers in the signal.
private enum class Step { INTRO, GARDEN, LEVEL, PLACEMENT, GOAL, SOURCE, LOCK, LANGUAGE }

/**
 * First launch: intro, the garden, level (or the placement test), the goal, where the app was heard of, the
 * lock-screen choices. The daily reminder
 * is asked after the first good moment instead (`ReminderAsk`).
 */
@Composable
fun OnboardingFlow() {
    val app = LocalApp.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    var step by remember { mutableStateOf(Step.INTRO) }
    var level by remember { mutableStateOf(CEFRLevel.A1) }
    var finishing by remember { mutableStateOf(false) }
    var tested by remember { mutableStateOf(false) }
    var enteringCode by remember { mutableStateOf(false) }
    if (enteringCode) com.enesseval.kilitkelime.ui.profile.InviteCodeSheet { enteringCode = false }
    var goal by remember { mutableStateOf<DeckID?>(null) }
    var examDate by remember { mutableStateOf<LocalDate?>(null) }
    var sourceSent by remember { mutableStateOf(false) }
    val seen = remember { mutableSetOf<Step>() }
    var languages by remember { mutableStateOf(setOf(Languages.EN)) }
    // The language question is asked only in a build with another language's words.
    val offered by loadData { db -> Learning.available(db) }
    val askLanguage = (offered?.size ?: 0) > 1
    val english = Languages.EN in languages
    val questions = listOfNotNull(
        Step.LANGUAGE.takeIf { askLanguage }, Step.LEVEL.takeIf { english }, Step.GOAL.takeIf { english }, Step.SOURCE, Step.LOCK,
    )
    fun number(of: Step) = questions.indexOf(of) + 2
    val total = questions.size + 1
    LaunchedEffect(step) {
        val name = step.name.lowercase(java.util.Locale.ROOT)
        com.enesseval.kilitkelime.analytics.CrashLog.screen = "onboarding.$name"
        if (seen.add(step)) Analytics.signal(Analytics.Signal.ONBOARDING_STEP, mapOf("step" to "${step.ordinal + 1}", "name" to name))
    }

    BackHandler(enabled = step != Step.INTRO) {
        val beforeSource = if (english) Step.GOAL else Step.LANGUAGE
        step = when (step) {
            Step.GARDEN -> Step.INTRO
            Step.LANGUAGE -> Step.GARDEN
            Step.LEVEL -> if (askLanguage) Step.LANGUAGE else Step.GARDEN
            Step.PLACEMENT -> Step.LEVEL
            Step.GOAL -> Step.LEVEL
            Step.SOURCE -> beforeSource
            Step.LOCK -> if (Analytics.heardFrom == HeardFrom.INVITE.raw) beforeSource else Step.SOURCE
            Step.INTRO -> Step.INTRO
        }
    }

    fun sendSource() {
        if (!sourceSent) Analytics.signal(Analytics.Signal.ONBOARDING_SOURCE)
        sourceSent = true
    }

    fun toSource() {
        step = if (Analytics.heardFrom == HeardFrom.INVITE.raw) {
            sendSource()
            Step.LOCK
        } else Step.SOURCE
    }

    fun leaveGoal() {
        Analytics.signal(Analytics.Signal.GOAL_SELECTED, Goal.signal(goal, examDate, "onboarding"))
        toSource()
    }

    // Saved as it is answered: the previews on the last page show the language picked.
    fun leaveLanguage() {
        scope.launch {
            app.model.write("onboarding-language") { db ->
                Learning.set(languages, db)
                for (code in languages - Languages.EN) Extra.asked(db, code)
                // The queue was filled before the answer: the last page would still show an English word.
                WidgetQueue.clearCurrentAndFuture(db, app.model.clock)
                WidgetQueue.refill(db, app.model.clock, SystemRandom())
            }
            if (!english) {
                goal = null
                examDate = null
                toSource()
            } else step = Step.LEVEL
        }
    }

    fun heard(value: HeardFrom) {
        Analytics.heardFrom = value.raw
        app.model.scope.launch { app.model.read { db -> HeardFrom.save(value, db) } }
        sendSource()
        step = Step.LOCK
    }

    fun finish() {
        if (finishing) return
        finishing = true
        // Sent first and synchronously: the save below ends onboarding, this screen leaves the
        // composition and anything still waiting in its coroutine scope is cancelled.
        Analytics.send(Analytics.Event.onboardingDone, mapOf("language" to Languages.all.map { it.code }.filter { it in languages }.joinToString(",")))
        // The app's scope, not the screen's, so the last step (the prefs update) isn't cut off either.
        app.model.scope.launch {
            app.model.prefs.update { it.copy(onboardingLockAsked = true) }
            app.model.write("onboarding") { db ->
                OnboardingChoices(level, null, goal, examDate).save(db)
                Curriculum.switchLevel(level, db)
                WidgetQueue.clearCurrentAndFuture(db, app.model.clock)
                WidgetQueue.refill(db, app.model.clock, SystemRandom())
            }
        }
    }

    Box(Modifier.fillMaxSize().background(c.background)) {
        AnimatedContent(step, transitionSpec = { fadeIn() togetherWith fadeOut() }, label = "onboarding") { s ->
            when (s) {
                Step.INTRO -> Intro { step = Step.GARDEN }
                Step.GARDEN -> GardenPage { step = if (askLanguage) Step.LANGUAGE else Step.LEVEL }
                Step.LANGUAGE -> StepFrame(number(s), total, "Hangi dili öğrenmek istiyorsun?", "Birden fazla seçebilirsin.", "Devam", onNext = ::leaveLanguage) {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        // English first and picked; at least one stays picked.
                        for (option in offered.orEmpty()) {
                            val on = option.code in languages
                            ChoiceRow(option.name, option.levels, on) {
                                if (!on) languages = languages + option.code else if (languages.size > 1) languages = languages - option.code
                            }
                        }
                    }
                }
                Step.LEVEL -> LevelStep(number(s), total, level, onPick = { level = it }, onTest = { tested = true; step = Step.PLACEMENT }) {
                    if (!tested) Analytics.signal(Analytics.Signal.PLACEMENT_SKIPPED, mapOf("at" to "0"))
                    step = Step.GOAL
                }
                Step.PLACEMENT -> PlacementStep(onDone = { level = it; step = Step.GOAL }, onCancel = { step = Step.LEVEL })
                Step.GOAL -> GoalStep(
                    number(s), total, goal, examDate, app.model.clock.today,
                    onGoal = { picked ->
                        if (picked != goal) examDate = picked?.let { Goal.defaultDate(it, app.model.clock.today) }
                        goal = picked
                    },
                    onDate = { examDate = it }, onNext = ::leaveGoal,
                )
                Step.SOURCE -> SourceStep(number(s), total, ::heard)
                Step.LOCK -> StepFrame(
                    number(s), total, "Kilit ekranı", "En önemli adım bu: kelimeler kilit ekranında görünsün. 30 saniye sürer.", if (finishing) "…" else "Başla",
                    onNext = ::finish, nextEnabled = !finishing,
                    // A friend's invite code (docs/V1_4_3_PLAN.md §3.2).
                    secondary = if (app.invites.canEnter()) ({
                        Text(
                            "Davet kodun var mı?", style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.ink2, textAlign = TextAlign.Center,
                            modifier = Modifier.fillMaxWidth().clickable { enteringCode = true }.padding(vertical = 10.dp),
                        )
                    }) else null,
                ) {
                    LockSetupContent(showTitle = false, onboarding = true)
                }
            }
        }
    }
}

/** The cinematic intro, simplified: words are written on a lock screen, one after another. */
@Composable
private fun Intro(onStart: () -> Unit) {
    val c = Palette.current
    val words = listOf("serendipity" to "mutlu tesadüf", "brave" to "cesur", "journey" to "yolculuk", "curious" to "meraklı", "dream" to "hayal", "kind" to "nazik")
    var index by remember { mutableIntStateOf(0) }
    var typed by remember { mutableIntStateOf(0) }
    LaunchedEffect(Unit) {
        while (true) {
            val word = words[index % words.size].first
            for (i in 1..word.length) { typed = i; delay(70) }
            delay(1400)
            index++
            typed = 0
        }
    }
    val (word, meaning) = words[index % words.size]
    val meaningAlpha by animateFloatAsState(if (typed == word.length) 1f else 0f, tween(300), label = "meaning")
    Column(
        Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Color(0xFF1B2942), Color(0xFF121110)))).statusBarsPadding().navigationBarsPadding().padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text("KİLİT KELİME", style = KelimeType.ui(12.sp, FontWeight.Bold).copy(letterSpacing = 1.4.sp), color = Color(0xFF8BB1F7), modifier = Modifier.padding(top = 24.dp))
        Gap(36.dp)
        Text("09:41", style = KelimeType.ui(64.sp, FontWeight.Light), color = Color(0xFFF2EEE7))
        Gap(28.dp)
        Column(Modifier.fillMaxWidth().padding(horizontal = 12.dp)) {
            Text(word.take(typed), style = KelimeType.english(34.sp), color = Color(0xFFF2EEE7))
            Text(meaning, style = KelimeType.ui(15.sp), color = Color(0xFFD8D2C8), modifier = Modifier.alpha(meaningAlpha))
        }
        Box(Modifier.weight(1f))
        Text("Telefonuna her baktığında…\n…bir kelime.", style = KelimeType.english(30.sp), color = Color(0xFFF2EEE7), textAlign = TextAlign.Center)
        Gap(10.dp)
        Text("Kilit ekranında öğren. Oyunla pekiştir.", style = KelimeType.ui(15.sp), color = Color(0xFFD8D2C8), textAlign = TextAlign.Center)
        Gap(24.dp)
        PrimaryButton("Başla", height = 54.dp, onClick = onStart)
    }
}

/** What the studied words turn into. Nothing to choose here. */
@Composable
private fun GardenPage(onNext: () -> Unit) {
    val c = Palette.current
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding()) {
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 16.dp)) {
            GardenPicture()
            Gap(24.dp)
            Text("Her kelime bir bitki", style = KelimeType.ui(30.sp, FontWeight.Bold), color = c.ink)
            Gap(8.dp)
            Text("Çalıştığın kelimeler bahçende büyür. Tekrar zamanı gelen bitki susar; sulamak için tekrar etmen yeter.", style = KelimeType.ui(15.sp), color = c.ink2)
        }
        Box(Modifier.padding(horizontal = 20.dp, vertical = 12.dp)) {
            PrimaryButton("Devam", height = 54.dp, onClick = onNext)
        }
    }
}

/** A piece of the day-time ground around the horizon, with a sprout, a flower and a fruit tree. */
@Composable
private fun GardenPicture() {
    val context = LocalContext.current
    Canvas(Modifier.fillMaxWidth().aspectRatio(1.1f).clip(RoundedCornerShape(20.dp)).clearAndSetSemantics {}) {
        val colors = GardenTheme.DAY.colors()
        val width = size.width
        val top = size.height * 0.42f - GardenLayout.horizon(width)
        // One scale for all three, so that they keep their sizes.
        val scale = width / 1200f
        drawIntoCanvas {
            val canvas = it.nativeCanvas
            val paint = Paint(Paint.FILTER_BITMAP_FLAG)
            canvas.drawBitmap(PlantArt.bitmap(context, colors.background), null, RectF(0f, top, width, top + GardenLayout.backgroundHeight(width)), paint)
            for ((resource, x) in listOf(R.drawable.garden_plant_2 to 0.17f, R.drawable.garden_plant_4 to 0.45f, R.drawable.garden_plant_6 to 0.77f)) {
                val picture = PlantArt.bitmap(context, resource)
                PlantArt.draw(
                    canvas, picture, false, width * x, size.height * 0.84f, picture.width * scale, picture.height * scale,
                    GardenLayout.FILE_CELL * scale, false, colors.shadow,
                )
            }
        }
    }
}

@Composable
private fun StepFrame(number: Int, total: Int, title: String, subtitle: String, next: String, onNext: () -> Unit, nextEnabled: Boolean = true, secondary: (@Composable () -> Unit)? = null, content: @Composable () -> Unit) {
    val c = Palette.current
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding()) {
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 16.dp)) {
            Text("Adım $number / $total", style = KelimeType.ui(13.sp, FontWeight.Medium), color = c.ink2)
            Gap(6.dp)
            Text(title, style = KelimeType.ui(30.sp, FontWeight.Bold), color = c.ink)
            Gap(6.dp)
            Text(subtitle, style = KelimeType.ui(15.sp), color = c.ink2)
            Gap(18.dp)
            content()
        }
        Column(Modifier.padding(horizontal = 20.dp, vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            PrimaryButton(next, height = 54.dp, enabled = nextEnabled, onClick = onNext)
            secondary?.invoke()
        }
    }
}

@Composable
private fun LevelStep(number: Int, total: Int, level: CEFRLevel, onPick: (CEFRLevel) -> Unit, onTest: () -> Unit, onNext: () -> Unit) {
    val c = Palette.current
    val levels by loadData { db -> Curriculum.levels(db) }
    StepFrame(
        number, total, "Seviyen hangisi?", "Emin değilsen 2 dakikalık testle bulalım; seviyeni sonra Ayarlar'dan da değiştirebilirsin.", "Devam", onNext,
        secondary = { TintedButton("Seviyemi bilmiyorum · 2 dk test", onClick = onTest) },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            for (l in CEFRLevel.entries) {
                val available = levels?.contains(l) != false
                val selected = l == level
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 60.dp).clip(RoundedCornerShape(16.dp)).background(if (selected) c.accentSoft else c.surface)
                        .border(if (selected) 2.dp else 1.dp, if (selected) c.accent else c.line, RoundedCornerShape(16.dp))
                        .clickable(enabled = available) { onPick(l) }.padding(horizontal = 16.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(l.raw, style = KelimeType.ui(20.sp, FontWeight.Bold), color = if (available) c.ink else c.ink2, modifier = Modifier.padding(end = 16.dp))
                    Text(if (available) LevelSamples.words(l).joinToString(", ") else "Yakında", style = KelimeType.english(18.sp, italic = true), color = c.ink2)
                }
            }
        }
    }
}

/** "Ne için öğreniyorsun?" (docs/V1_4_3_PLAN.md §4.1). */
@Composable
private fun GoalStep(number: Int, total: Int, goal: DeckID?, date: LocalDate?, today: LocalDate, onGoal: (DeckID?) -> Unit, onDate: (LocalDate?) -> Unit, onNext: () -> Unit) {
    val context = LocalContext.current
    StepFrame(number, total, Goal.TITLE, Goal.SUBTITLE, Goal.BUTTON, onNext) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            for (option in Goal.options) {
                ChoiceRow(Goal.label(option), Goal.detail(option), option == goal) {
                    // YÖKDİL and IELTS have no date ready: it is asked for at once.
                    val ask = option != null && option != goal && Goal.defaultDate(option, today) == null
                    onGoal(option)
                    if (ask) pickExamDate(context, null, today) { onDate(it) }
                }
                if (option != null && option == goal) GoalDateRow(option, date, today, onDate, onNext)
            }
        }
    }
}

/** "Kilit Kelime'yi nereden duydun?" (§5): one tap answers and moves on. */
@Composable
private fun SourceStep(number: Int, total: Int, onPick: (HeardFrom) -> Unit) {
    val c = Palette.current
    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 16.dp)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text("Adım $number / $total", style = KelimeType.ui(13.sp, FontWeight.Medium), color = c.ink2, modifier = Modifier.weight(1f))
            Text("Geç", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.ink2, modifier = Modifier.clickable { onPick(HeardFrom.SKIPPED) }.padding(8.dp))
        }
        Gap(6.dp)
        Text(HeardFrom.QUESTION, style = KelimeType.ui(30.sp, FontWeight.Bold), color = c.ink)
        Gap(6.dp)
        Text(HeardFrom.SUBTITLE, style = KelimeType.ui(15.sp), color = c.ink2)
        Gap(18.dp)
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            for (value in HeardFrom.entries) value.label?.let { ChoiceRow(it, null, false) { onPick(value) } }
        }
    }
}

@Composable
private fun ChoiceRow(title: String, detail: String?, selected: Boolean, onClick: () -> Unit) {
    val c = Palette.current
    Column(
        Modifier.fillMaxWidth().heightIn(min = 54.dp).clip(RoundedCornerShape(16.dp)).background(if (selected) c.accentSoft else c.surface)
            .border(if (selected) 2.dp else 1.dp, if (selected) c.accent else c.line, RoundedCornerShape(16.dp))
            .clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 10.dp),
        verticalArrangement = Arrangement.Center,
    ) {
        Text(title, style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
        detail?.let { Text(it, style = KelimeType.ui(13.sp), color = c.ink2) }
    }
}

@Composable
private fun PlacementStep(onDone: (CEFRLevel) -> Unit, onCancel: () -> Unit) {
    val c = Palette.current
    val data by loadData { db -> PlacementTest.questions(db, SystemRandom()) to Curriculum.levels(db) }
    val scores = remember { mutableStateListOf<Pair<CEFRLevel, Int>>() }
    var asked by remember { mutableIntStateOf(0) }
    var correctThisLevel by remember { mutableIntStateOf(0) }
    var indexInLevel by remember { mutableIntStateOf(0) }
    var current by remember { mutableStateOf<CEFRLevel?>(null) }
    var result by remember { mutableStateOf<CEFRLevel?>(null) }
    // The tapped option while its colours show; "" is "Bilmiyorum".
    var picked by remember { mutableStateOf<String?>(null) }
    val haptics = com.enesseval.kilitkelime.ui.components.rememberHaptics()
    val activity = com.enesseval.kilitkelime.ui.LocalActivity.current
    // Leaving before the result (back, "×") is a skip at the question then on screen.
    DisposableEffect(Unit) {
        Analytics.signal(Analytics.Signal.PLACEMENT_STARTED)
        onDispose {
            if (result == null && !activity.isChangingConfigurations) Analytics.signal(Analytics.Signal.PLACEMENT_SKIPPED, mapOf("at" to "${asked + 1}"))
        }
    }
    val (questions, levels) = data ?: return
    val available = levels.filter { questions.containsKey(it) }
    LaunchedEffect(available) { if (current == null && result == null) current = PlacementTest.nextLevel(scores, available) }

    Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        val r = result
        if (r != null) {
            Kicker("ÖNERİLEN SEVİYEN")
            Text(r.raw, style = KelimeType.english(72.sp), color = c.ink)
            Text(LevelSamples.words(r).joinToString(", "), style = KelimeType.english(20.sp, italic = true), color = c.ink2)
            Text("Kolay ya da zor gelirse seviyeni istediğin zaman Ayarlar'dan değiştirebilirsin.", style = KelimeType.ui(14.sp), color = c.ink2)
            Box(Modifier.weight(1f))
            PrimaryButton("${r.raw} ile başla", height = 54.dp) { onDone(r) }
            TintedButton("Kendim seçeyim", onClick = onCancel)
            return@Column
        }
        val level = current ?: return@Column
        val question: PlacementQuestion = questions[level]?.getOrNull(indexInLevel) ?: return@Column
        ThinProgressBar(asked / 12.0, color = c.accent)
        Text("${asked + 1}. soru", style = KelimeType.ui(13.sp, FontWeight.Medium), color = c.ink2)
        Text("Bu kelimenin anlamı ne?", style = KelimeType.ui(15.sp), color = c.ink2)
        Text(question.card.word, style = KelimeType.english(44.sp), color = c.ink)
        fun answer(correct: Boolean) {
            asked++
            if (correct) correctThisLevel++
            if (indexInLevel + 1 < PlacementTest.PER_LEVEL) {
                indexInLevel++
            } else {
                scores += level to correctThisLevel
                correctThisLevel = 0
                indexInLevel = 0
                val next = PlacementTest.nextLevel(scores, available)
                if (next == null) {
                    result = PlacementTest.result(scores, available)
                    Analytics.send(Analytics.Event.placementTest)
                } else current = next
            }
        }
        fun pick(option: String) {
            if (picked != null) return
            picked = option
            if (option.isNotEmpty()) {
                if (option == question.answer) haptics.success() else haptics.error()
            }
        }
        LaunchedEffect(picked) {
            val chosen = picked ?: return@LaunchedEffect
            delay(1100)
            picked = null
            answer(chosen == question.answer)
        }
        for (option in question.options) {
            PlacementOption(option, picked, question.answer) { pick(option) }
        }
        TintedButton("Bilmiyorum", Modifier.alpha(if (picked == null) 1f else 0.35f)) { pick("") }
        // TalkBack reads the outcome.
        val outcome = when (picked) {
            null -> ""
            question.answer -> "Doğru"
            else -> "Yanlış, doğrusu ${question.answer}"
        }
        Box(Modifier.size(1.dp).semantics { liveRegion = LiveRegionMode.Polite; contentDescription = outcome })
        Box(Modifier.weight(1f))
        Text("Vazgeç", style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.ink2, modifier = Modifier.align(Alignment.CenterHorizontally).clickable(onClick = onCancel).padding(10.dp))
    }
}

/** One answer: after a pick the right one turns green, a wrong pick amber, the rest fade. Never red. */
@Composable
private fun PlacementOption(option: String, picked: String?, answer: String, onClick: () -> Unit) {
    val c = Palette.current
    val answered = picked != null
    val right = answered && option == answer
    val wrong = answered && option == picked && option != answer
    val scale by animateFloatAsState(if (answered && option == picked) 1.03f else 1f, spring(dampingRatio = Spring.DampingRatioMediumBouncy), label = "scale")
    val ink = when {
        right -> Color.White
        wrong -> Color.Black.copy(alpha = 0.85f)
        else -> c.ink
    }
    val fill = when {
        right -> c.green
        wrong -> c.amber
        else -> c.surface
    }
    Row(
        Modifier.fillMaxWidth().scale(scale).alpha(if (answered && !right && !wrong) 0.35f else 1f)
            .heightIn(min = 54.dp).clip(RoundedCornerShape(14.dp)).background(fill)
            .border(1.dp, if (right || wrong) fill else c.line, RoundedCornerShape(14.dp))
            .clickable(enabled = !answered, onClick = onClick).padding(horizontal = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(option, style = KelimeType.ui(16.sp), color = ink, modifier = Modifier.weight(1f))
        if (right) Icon(Icons.Filled.CheckCircle, null, tint = ink)
        if (wrong) Icon(Icons.Filled.Cancel, null, tint = ink)
    }
}
