package com.enesseval.kilitkelime.core.garden

import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.learning.SpacedReview
import com.enesseval.kilitkelime.core.model.CardState
import com.enesseval.kilitkelime.core.model.LearningState
import java.time.LocalDate

enum class PlantStage(val label: String) {
    SEED("Tohum"), SPROUT("Filiz"), SAPLING("Fidan"), FLOWER("Çiçek"), TREE("Ağaç"), FRUIT("Meyveli ağaç")
}

/** One studied card as a plant. */
data class Plant(
    val cardID: String,
    val word: String,
    val stage: PlantStage,
    val thirsty: Boolean,
    val lastAnswered: LocalDate?,
)

/** The garden rules (docs/V1_4_PLAN.md §5): the visible side of spaced review. */
object Garden {
    /** Null for a card never studied: it is not in the garden. */
    fun stage(state: LearningState, correctStreak: Int): PlantStage? = when (state) {
        LearningState.NEW -> null
        LearningState.STRUGGLING -> PlantStage.SEED
        LearningState.LEARNED -> PlantStage.entries[correctStreak.coerceIn(1, 5)]
    }

    /** Thirsty first, then the bigger stage, then the later answer. */
    fun order(plants: List<Plant>): List<Plant> = plants.sortedWith(
        compareByDescending<Plant> { it.thirsty }
            .thenByDescending { it.stage }
            .thenByDescending { it.lastAnswered ?: LocalDate.MIN }
            .thenBy { it.cardID },
    )

    /** The five biggest plants, for the home card. */
    fun biggest(plants: List<Plant>, count: Int = 5): List<Plant> = plants.sortedWith(
        compareByDescending<Plant> { it.stage }.thenByDescending { it.lastAnswered ?: LocalDate.MIN }.thenBy { it.cardID },
    ).take(count)

    /**
     * The home card's five: a thirsty one first if there is any, then one of each stage from the biggest
     * down, and the rest of the garden's order if that is not enough.
     */
    fun preview(plants: List<Plant>, count: Int = 5): List<Plant> {
        val ordered = order(plants)
        val picked = ordered.filter { it.thirsty }.take(1).toMutableList()
        for (stage in PlantStage.entries.reversed()) {
            if (picked.none { it.stage == stage }) biggest(ordered, ordered.size).firstOrNull { it.stage == stage }?.let(picked::add)
        }
        picked += ordered.filter { it !in picked }
        return picked.take(count)
    }

    fun plants(db: SqlDb, today: LocalDate): List<Plant> = order(
        db.query(
            """SELECT c.id, c.word, c.article, s.state, s.correct_streak, s.last_answered_on
               FROM card_state s JOIN card c ON c.id = s.card_id WHERE s.state IN ('struggling', 'learned') AND ${Learning.LANGUAGE_C}""",
        ) { row ->
            val id = row.requireString("id")
            val state = LearningState.fromRaw(row.string("state")) ?: LearningState.NEW
            val streak = row.int("correct_streak") ?: 0
            val last = row.localDate("last_answered_on")
            Plant(
                cardID = id,
                // A German noun carries its article here too.
                word = Card.articleLead(row.string("article")) + row.requireString("word"),
                stage = stage(state, streak) ?: PlantStage.SEED,
                thirsty = SpacedReview.isDue(CardState(id, state, streak, lastAnsweredOn = last), today),
                lastAnswered = last,
            )
        },
    )

    fun thirstyCount(db: SqlDb, today: LocalDate): Int = plants(db, today).count { it.thirsty }

    /** "12 bitki · 3 susamış"; just "12 bitki" when none is thirsty. */
    fun countLine(plants: List<Plant>): String {
        val thirsty = plants.count { it.thirsty }
        return if (thirsty > 0) "${plants.size} bitki · $thirsty susamış" else "${plants.size} bitki"
    }

    /** The daily reminder's text when something is due. */
    /**
     * The thirsty-plant notification (docs/V1_4_PLAN.md §9.6): four texts that turn with `dayIndex mod 4`, the day
     * the notification arrives. Title to body; null when nothing is thirsty.
     */
    fun reminder(thirsty: Int, dayIndex: Long): Pair<String, String>? {
        if (thirsty <= 0) return null
        val one = thirsty == 1
        return when (((dayIndex % 4) + 4) % 4) {
            0L -> "Bahçen susadı 💧" to if (one) "1 bitkin boynunu büktü. 2 dakikalık bir tur onu canlandırır." else "$thirsty bitkin boynunu büktü. 2 dakikalık bir tur hepsini canlandırır."
            1L -> "$thirsty bitki seni bekliyor 🌱" to if (one) "Kelimen solmadan bir uğra, küçük bir tekrar yeter." else "Kelimelerin solmadan bir uğra, küçük bir tekrar yeter."
            2L -> "Bugün sulama günü 🪴" to if (one) "1 kelimen unutulmak üzere. Sula, yeniden yeşersin." else "$thirsty kelimen unutulmak üzere. Sula, yeniden yeşersinler."
            else -> "Bahçıvan aranıyor 👀" to if (one) "1 susamış bitki var ve gözü sende." else "$thirsty susamış bitki var ve hepsinin gözü sende."
        }
    }

    fun reminderText(thirsty: Int): String? = if (thirsty > 0) "Bahçende $thirsty bitki susadı." else null
}
