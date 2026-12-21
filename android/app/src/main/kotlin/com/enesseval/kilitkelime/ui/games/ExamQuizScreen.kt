package com.enesseval.kilitkelime.ui.games

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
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
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.games.ExamQuiz
import com.enesseval.kilitkelime.core.games.StreakSource
import com.enesseval.kilitkelime.core.learning.LearningEvent
import com.enesseval.kilitkelime.core.learning.LearningStore
import com.enesseval.kilitkelime.core.learning.SystemRandom
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.ReviewSource
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** The weekly mini exam (docs/V1_4_3_PLAN.md §8.4): no clock, no share moment. */
@Composable
fun ExamQuizScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    var questions by remember { mutableStateOf<List<ExamQuiz.Question>?>(null) }
    var index by remember { mutableIntStateOf(0) }
    var picked by remember { mutableStateOf<Int?>(null) }
    var correct by remember { mutableIntStateOf(0) }
    val wrong = remember { mutableStateListOf<Card>() }
    var result by remember { mutableStateOf<Pair<Int, String>?>(null) }
    var exam by remember { mutableStateOf<com.enesseval.kilitkelime.core.model.DeckID?>(null) }

    LaunchedEffect(Unit) {
        val (chosen, made) = app.model.read { db ->
            val chosen = Goal.current(db, app.model.clock.today)?.exam
            chosen to chosen?.let { ExamQuiz.questions(db, SystemRandom(), it) }.orEmpty()
        }
        exam = chosen
        questions = made
    }

    suspend fun answer(question: ExamQuiz.Question, choice: Int, total: Int) {
        if (picked != null) return
        val right = choice == question.answerIndex
        picked = choice
        if (right) correct++ else wrong += question.card
        app.model.write("exam-quiz") { db ->
            LearningStore.record(LearningEvent.Answered(right), question.card.id, ReviewSource.EXAM_QUIZ, app.model.clock, db)
        }
        delay(if (right) 500 else 1400)
        if (index + 1 < total) {
            index++
            picked = null
            return
        }
        val deck = exam ?: return
        val today = app.model.clock.today
        val percent = ExamQuiz.percent(correct, total)
        val previous = app.model.write("exam-quiz-result") { db ->
            ExamQuiz.record(db, deck, today, percent)
            ExamQuiz.previous(db, deck, today)
        }
        app.model.studied("exam-quiz", StreakSource.EXAM_QUIZ) { db -> LearningStore.markStudied(today, StreakSource.EXAM_QUIZ, db) }
        Analytics.signal(Analytics.Signal.EXAMQUIZ_FINISHED, mapOf("score" to "$percent", "week" to "${ExamQuiz.week(today)}"))
        result = percent to ExamQuiz.change(percent, previous)
    }

    GameFrame("Mini deneme", trailing = {
        questions?.takeIf { result == null && it.isNotEmpty() }?.let { Text("${index + 1}/${it.size}", style = KelimeType.ui(13.sp), color = c.ink2) }
    }) {
        val list = questions ?: return@GameFrame
        if (list.isEmpty()) {
            NotEnoughWords()
            return@GameFrame
        }
        val done = result
        Column(
            Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            if (done != null) {
                Text("%${done.first} doğru", style = KelimeType.english(48.sp), color = c.ink)
                Text(done.second, style = KelimeType.ui(15.sp), color = c.ink2)
                for (card in wrong) {
                    Column {
                        Text(card.word, style = KelimeType.english(20.sp), color = c.ink)
                        Text(card.primaryMeaning, style = KelimeType.ui(13.sp), color = c.ink2)
                    }
                }
                PrimaryButton("Kapat", height = 52.dp) { router.back() }
            } else {
                val question = list[index]
                Text(question.card.word, style = KelimeType.english(40.sp), color = c.ink, modifier = Modifier.align(Alignment.CenterHorizontally).padding(vertical = 24.dp))
                question.options.forEachIndexed { i, option ->
                    val background = when {
                        picked == null -> c.surface
                        i == question.answerIndex -> c.green.copy(alpha = 0.3f)
                        i == picked -> c.amberInk.copy(alpha = 0.3f)
                        else -> c.surface
                    }
                    Text(
                        option, style = KelimeType.ui(16.sp, FontWeight.Medium), color = c.ink,
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp).clip(RoundedCornerShape(14.dp)).background(background)
                            .clickable(enabled = picked == null) { scope.launch { answer(question, i, list.size) } }.padding(16.dp),
                    )
                }
            }
        }
    }
}
