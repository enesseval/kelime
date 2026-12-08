package com.enesseval.kilitkelime.core.garden

import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.learning.SpacedReview
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.CardState
import com.enesseval.kilitkelime.core.model.LearningState
import java.time.LocalDate

enum class PlantStage(val label: String) {
    SEED("Tohum"), SPROUT("Filiz"), SAPLING("Fidan"), FLOWER("Çiçek"), TREE("Ağaç"), FRUIT("Meyveli ağaç")
}

/** One studied card as a plant. [level] is null for the learner's own words (neutral tone). */
data class Plant(
    val cardID: String,
    val word: String,
    val level: CEFRLevel?,
    val stage: PlantStage,
    val thirsty: Boolean,
    val lastAnswered: LocalDate?,
    val variant: Int,
)

/** The garden rules (docs/V1_4_PLAN.md §5): the visible side of spaced review. */
object Garden {
    const val VARIANTS = 3

    /** Null for a card never studied: it is not in the garden. */
    fun stage(state: LearningState, correctStreak: Int): PlantStage? = when (state) {
        LearningState.NEW -> null
        LearningState.STRUGGLING -> PlantStage.SEED
        LearningState.LEARNED -> PlantStage.entries[correctStreak.coerceIn(1, 5)]
    }

    /** The same card is always the same drawing. */
    fun variant(cardID: String): Int = Math.floorMod(cardID.hashCode(), VARIANTS)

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

    fun plants(db: SqlDb, today: LocalDate): List<Plant> = order(
        db.query(
            """SELECT c.id, c.word, c.level, s.state, s.correct_streak, s.last_answered_on
               FROM card_state s JOIN card c ON c.id = s.card_id WHERE s.state IN ('struggling', 'learned')""",
        ) { row ->
            val id = row.requireString("id")
            val state = LearningState.fromRaw(row.string("state")) ?: LearningState.NEW
            val streak = row.int("correct_streak") ?: 0
            val last = row.localDate("last_answered_on")
            Plant(
                cardID = id,
                word = row.requireString("word"),
                level = if (id.startsWith("user-")) null else CEFRLevel.fromRaw(row.string("level")),
                stage = stage(state, streak) ?: PlantStage.SEED,
                thirsty = SpacedReview.isDue(CardState(id, state, streak, lastAnsweredOn = last), today),
                lastAnswered = last,
                variant = variant(id),
            )
        },
    )

    fun thirstyCount(db: SqlDb, today: LocalDate): Int = plants(db, today).count { it.thirsty }

    /** "12 bitki · 3 susamış". */
    fun countLine(plants: List<Plant>): String = "${plants.size} bitki · ${plants.count { it.thirsty }} susamış"

    /** The daily reminder's text when something is due. */
    fun reminderText(thirsty: Int): String? = if (thirsty > 0) "Bahçende $thirsty bitki susadı." else null
}
