package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.garden.GardenLayout
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.learning.SystemRandom
import com.enesseval.kilitkelime.core.review.QuickReview
import com.enesseval.kilitkelime.core.garden.Plant
import com.enesseval.kilitkelime.core.garden.PlantStage
import com.enesseval.kilitkelime.core.model.CardState
import com.enesseval.kilitkelime.core.model.LearningState
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

/** docs/V1_4_PLAN.md §5. */
class GardenTest {
    private val today = LocalDate.of(2026, 12, 8)

    @Test fun stagesFollowStateAndStreak() {
        assertEquals(null, Garden.stage(LearningState.NEW, 0))
        assertEquals(PlantStage.SEED, Garden.stage(LearningState.STRUGGLING, 1))
        val learned = (1..7).map { Garden.stage(LearningState.LEARNED, it) }
        assertEquals(
            listOf(PlantStage.SPROUT, PlantStage.SAPLING, PlantStage.FLOWER, PlantStage.TREE, PlantStage.FRUIT, PlantStage.FRUIT, PlantStage.FRUIT),
            learned,
        )
    }

    @Test fun onlyDueLearnedWordsAreThirsty() {
        val db = TestSupport.bundled()
        val ids = db.query("SELECT id FROM card ORDER BY id LIMIT 4") { it.requireString("id") }
        CardState(ids[0], LearningState.LEARNED, 1, lastAnsweredOn = today.minusDays(3)).save(db) // due
        CardState(ids[1], LearningState.LEARNED, 1, lastAnsweredOn = today.minusDays(2)).save(db)
        CardState(ids[2], LearningState.STRUGGLING, 0, lastAnsweredOn = today.minusDays(30)).save(db)
        CardState(ids[3], LearningState.NEW).save(db)
        val plants = Garden.plants(db, today)
        assertEquals(listOf(ids[0], ids[1], ids[2]), plants.map { it.cardID })
        assertEquals(1, Garden.thirstyCount(db, today))
        assertEquals("3 bitki · 1 susamış", Garden.countLine(plants))
        assertEquals("Bahçende 1 bitki susadı.", Garden.reminderText(1))
        assertEquals(null, Garden.reminderText(0))
    }

    @Test fun theFourReminderTextsTurnWithTheDay() {
        assertEquals(null, Garden.reminder(0, 0))
        assertEquals("Bahçen susadı 💧" to "3 bitkin boynunu büktü. 2 dakikalık bir tur hepsini canlandırır.", Garden.reminder(3, 4))
        assertEquals("1 bitki seni bekliyor 🌱" to "Kelimen solmadan bir uğra, küçük bir tekrar yeter.", Garden.reminder(1, 5))
        assertEquals("Bugün sulama günü 🪴" to "2 kelimen unutulmak üzere. Sula, yeniden yeşersinler.", Garden.reminder(2, 6))
        assertEquals("Bahçıvan aranıyor 👀" to "1 susamış bitki var ve gözü sende.", Garden.reminder(1, 7))
        assertEquals("Bahçen susadı 💧", Garden.reminder(2, 8)!!.first)
    }

    @Test fun thirstyThenStageThenLatestAnswer() {
        fun plant(id: String, stage: PlantStage, thirsty: Boolean, daysAgo: Long) =
            Plant(id, id, stage, thirsty, today.minusDays(daysAgo))
        val order = Garden.order(
            listOf(plant("old", PlantStage.TREE, false, 9), plant("small", PlantStage.SPROUT, true, 1), plant("new", PlantStage.TREE, false, 1), plant("fruit", PlantStage.FRUIT, false, 20)),
        )
        assertEquals(listOf("small", "fruit", "new", "old"), order.map { it.cardID })
        assertEquals(listOf("fruit", "new"), Garden.biggest(order, 2).map { it.cardID })
    }

    @Test fun proThemesFallBackToDay() {
        assertEquals(GardenTheme.NIGHT, GardenTheme.effective("night", true))
        assertEquals(GardenTheme.DAY, GardenTheme.effective("autumn", false))
        assertEquals(GardenTheme.DAY, GardenTheme.effective(null, true))
    }

    @Test fun wateringAsksOnlyThirstyWords() {
        val db = TestSupport.bundled()
        val ids = db.query("SELECT id FROM card ORDER BY id LIMIT 2") { it.requireString("id") }
        CardState(ids[0], LearningState.LEARNED, 1, lastAnsweredOn = today.minusDays(5)).save(db)
        CardState(ids[1], LearningState.STRUGGLING, 0, lastAnsweredOn = today.minusDays(5)).save(db)
        assertEquals(listOf(ids[0]), QuickReview.startWatering(db, SystemRandom(), today).map { it.id })
    }

    @Test fun theCardMixesTheStages() {
        fun plant(id: String, stage: PlantStage, thirsty: Boolean = false) = Plant(id, id, stage, thirsty, today)
        val garden = listOf(
            plant("f1", PlantStage.FRUIT), plant("f2", PlantStage.FRUIT), plant("f3", PlantStage.FRUIT),
            plant("t1", PlantStage.TREE), plant("s1", PlantStage.SPROUT, thirsty = true), plant("seed", PlantStage.SEED),
        )
        assertEquals(listOf("s1", "f1", "t1", "seed", "f2"), Garden.preview(garden).map { it.cardID })
        assertEquals(listOf("f1", "f2", "f3"), Garden.preview(garden.take(3)).map { it.cardID })
    }

    @Test fun noThirstyPlantsNoThirstyCount() {
        assertEquals("1 bitki", Garden.countLine(listOf(Plant("a", "a", PlantStage.TREE, false, today))))
    }

    @Test fun aCardAlwaysStandsInTheSameSpot() {
        val width = 1000f
        val cell = 200f
        val spots = (0 until 500).map { GardenLayout.spot("card-$it", it, width) }
        spots.forEachIndexed { index, spot ->
            assertEquals(spot, GardenLayout.spot("card-$index", index, width))
            assertEquals(index / 5, spot.row)
            val shift = if (spot.row % 2 == 1) cell / 4 else 0f
            val middle = (index % 5 + 0.5f) * cell + shift
            assertTrue(spot.centerX in cell * 0.45f..width - cell * 0.45f)
            assertTrue(spot.centerX <= middle + cell * 0.09f + 0.01f)
            assertTrue(spot.dy in -cell * 0.08f..cell * 0.08f)
            assertTrue(spot.scale in 0.92f..1.08f)
        }
        assertTrue(spots.count { it.flipped } in 200..300)
    }

    @Test fun theHorizonAndFirstRowFollowThePicture() {
        val height = 1000f * 2395 / 1290
        assertEquals(height * 0.375f, GardenLayout.horizon(1000f), 0.01f)
        assertEquals(height * 0.375f + 200f * 0.95f, GardenLayout.firstBaseline(1000f), 0.01f)
    }
}
