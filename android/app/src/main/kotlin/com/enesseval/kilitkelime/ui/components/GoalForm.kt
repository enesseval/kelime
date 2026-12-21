package com.enesseval.kilitkelime.ui.components

import android.app.DatePickerDialog
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import java.time.LocalDate
import java.time.ZoneId

/** The date picker for an exam: from tomorrow on. */
fun pickExamDate(context: android.content.Context, date: LocalDate?, today: LocalDate, onDate: (LocalDate) -> Unit) {
    val from = date ?: today.plusMonths(2)
    DatePickerDialog(context, { _, y, m, d -> onDate(LocalDate.of(y, m + 1, d)) }, from.year, from.monthValue - 1, from.dayOfMonth).apply {
        datePicker.minDate = today.plusDays(1).atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
    }.show()
}

/** "Sınavın ne zaman?" under a chosen exam; "Tarih belli değil" where no date comes ready (docs/V1_4_3_PLAN.md §4.1). */
@Composable
fun GoalDateRow(exam: DeckID, date: LocalDate?, today: LocalDate, onDate: (LocalDate?) -> Unit, onNoDate: () -> Unit) {
    val c = Palette.current
    val context = LocalContext.current
    var custom by remember { mutableStateOf(false) }
    val ydsOwn = exam == DeckID.YDS && date == Goal.YDS_DATE && Goal.YDS_DATE.isAfter(today) && !custom
    Column {
        if (ydsOwn) {
            // YDS has one exam day ready: no question, only the line and a way out.
            Text(
                Goal.ydsInfo(today), style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.ink,
                modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).border(1.dp, c.line, RoundedCornerShape(12.dp)).padding(horizontal = 14.dp, vertical = 14.dp),
            )
            Text(
                Goal.OTHER_DATE, style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.accent,
                modifier = Modifier.clickable { custom = true; pickExamDate(context, date, today, onDate) }.padding(vertical = 10.dp, horizontal = 4.dp),
            )
            return@Column
        }
        Row(
            Modifier.fillMaxWidth().heightIn(min = 48.dp).clip(RoundedCornerShape(12.dp)).border(1.dp, c.line, RoundedCornerShape(12.dp))
                .clickable { pickExamDate(context, date, today, onDate) }.padding(horizontal = 14.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(Goal.DATE_QUESTION, style = KelimeType.ui(15.sp), color = c.ink, modifier = Modifier.weight(1f))
            Text(date?.let(TurkishDate::long) ?: "Tarih seç", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.accent)
        }
        if (exam != DeckID.YDS) {
            Text(
                "Tarih belli değil", style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.ink2,
                modifier = Modifier.clickable { onDate(null); onNoDate() }.padding(vertical = 10.dp, horizontal = 4.dp),
            )
        }
    }
}

/** The four goals as small buttons (Bugün's card, Profil › Hedef); "Günlük İngilizce" saves at once. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun GoalChips(initial: Goal.Selected?, today: LocalDate, onSave: (DeckID?, LocalDate?) -> Unit) {
    val c = Palette.current
    val context = LocalContext.current
    var exam by remember { mutableStateOf(initial?.exam) }
    var date by remember { mutableStateOf(initial?.date) }
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            for (option in Goal.options) {
                val selected = option != null && option == exam
                Text(
                    Goal.label(option), style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = if (selected) c.onAccent else c.ink,
                    modifier = Modifier.clip(CircleShape).background(if (selected) c.accent else c.background).border(1.dp, c.line, CircleShape)
                        .clickable {
                            if (option == null) onSave(null, null)
                            else if (option != exam) {
                                exam = option
                                date = Goal.defaultDate(option, today)
                                // No date comes ready: it is asked for at once.
                                if (date == null) pickExamDate(context, null, today) { date = it }
                            }
                        }.padding(horizontal = 14.dp, vertical = 10.dp),
                )
            }
        }
        exam?.let { chosen ->
            GoalDateRow(chosen, date, today, { date = it }) { onSave(chosen, null) }
            PrimaryButton("Kaydet", height = 44.dp) { onSave(chosen, date) }
        }
    }
}
