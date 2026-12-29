package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.content.Curriculum
import com.enesseval.kilitkelime.core.db.Sql
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.CardLang
import com.enesseval.kilitkelime.core.model.CardState
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.WidgetContent
import java.time.LocalDate

/** Narrow queries over cards (port of `CardQueries.swift`). */
object CardQueries {
    /**
     * Cards in any of [decks] with their learning state. Course cards count only once their unit
     * is started. [day] marks learned words due for review; [content] keeps words or phrases.
     */
    fun candidates(
        decks: List<DeckID>,
        db: SqlDb,
        day: LocalDate? = null,
        content: WidgetContent = WidgetContent.ALL,
        /** Only this language's words, whatever is on the lock screen (games and puzzles). */
        lang: String? = null,
    ): List<SchedulerCandidate> {
        var filter = when (lang) {
            null -> sourceFilter(decks, db)
            CardLang.EN -> sourceFilter(decks, db, setOf(CardLang.EN))?.let { it + " AND " + CardLang.ENGLISH_C }
            else -> Sql("(c.lang = ? AND ${Extra.VISIBLE_C})", listOf(lang))
        } ?: return emptyList()
        content.condition?.let { filter = filter + " AND " + it }
        val sql = Sql(
            """SELECT c.id, COALESCE(s.state, 'new') AS state, s.last_shown_at,
                      COALESCE(s.correct_streak, 0) AS streak, s.last_answered_on, COALESCE(s.score, 1) AS score
               FROM card c LEFT JOIN card_state s ON s.card_id = c.id WHERE """,
        ) + filter
        return db.query(sql) { row ->
            val state = LearningState.fromRaw(row.string("state")) ?: LearningState.NEW
            val last = row.localDate("last_answered_on")
            val due = day != null && state == LearningState.LEARNED && last != null &&
                SpacedReview.isDue(CardState(row.requireString("id"), state, row.int("streak") ?: 0, lastAnsweredOn = last), day)
            SchedulerCandidate(row.requireString("id"), state, row.instant("last_shown_at"), due, row.int("score") ?: 1)
        }
    }

    /**
     * What the lock screen and Quick Review draw from: with English open, [decks] (course cards of started
     * units) and the lists that are on; then every other open language, whole. When every deck is off but a
     * list is on, only the lists count for English.
     */
    fun sourceFilter(decks: List<DeckID>, db: SqlDb, codes: Set<String> = Learning.codes(db)): Sql? {
        val prefs = Preferences.load(db)
        val english = CardLang.EN in codes
        // The own lists are English words.
        val lists = english && UserLists.hasEnabledLists(db)
        val own = if (!english || (prefs.enabledDecks.isEmpty() && lists)) emptyList() else decks
        val extras = (codes - CardLang.EN).sorted().takeIf { it.isNotEmpty() }
            ?.let { Sql("(c.lang IN (" + it.joinToString(",") { "?" } + ") AND ${Extra.VISIBLE_C})", it) }
        val clauses = listOfNotNull(
            deckFilter(own, Curriculum.startedFilter(db)), extras, UserLists.enabledListsCondition.takeIf { lists },
        )
        return when (clauses.size) {
            0 -> null
            1 -> clauses.single()
            else -> Sql("(") + Sql.join(clauses, " OR ") + ")"
        }
    }

    /** Cards that belong to any of [decks]; null when empty. Exam decks ignore [started]. */
    fun deckFilter(decks: List<DeckID>, started: Sql = Sql("1")): Sql? {
        val levels = decks.mapNotNull { it.level }
        val tags = decks.mapNotNull { it.tag }
        val clauses = mutableListOf<Sql>()
        if (levels.isNotEmpty()) {
            clauses += Sql("(${CardLang.ENGLISH_C} AND c.level IN ") + Sql.list(levels) +
                Sql(" AND EXISTS (SELECT 1 FROM card_deck d WHERE d.card_id = c.id AND d.deck = ?) AND ", listOf(DeckTag.GENERAL)) +
                started + ")"
        }
        if (tags.isNotEmpty()) {
            clauses += Sql("EXISTS (SELECT 1 FROM card_deck d WHERE d.card_id = c.id AND d.deck IN ") + Sql.list(tags) + ")"
        }
        return if (clauses.isEmpty()) null else Sql("((") + Sql.join(clauses, " OR ") + ") AND ${Extra.VISIBLE_C})"
    }

    /**
     * Up to [count] distinct words to use as wrong options for [card], from cards of its own language:
     * same level and part of speech first, then same part of speech, then anything. Never a word sharing
     * a meaning. Other languages: a noun only among nouns (every choice then has its article), other words never
     * among nouns, so the article does not give the answer away. Returned as shown ([Card.display]).
     */
    fun distractors(card: Card, count: Int, db: SqlDb, rng: RandomSource): List<String> {
        val phrase = PartOfSpeech.PHRASE.raw
        val rest = when {
            card.isPhrase -> Sql("pos = ?", listOf(phrase))
            !card.isForeign -> Sql("pos <> ?", listOf(phrase))
            card.pos == PartOfSpeech.NOUN -> null
            else -> Sql("pos <> ? AND pos <> ?", listOf(phrase, PartOfSpeech.NOUN.raw))
        }
        val tiers = listOfNotNull(
            Sql("level = ? AND pos = ?", listOf(card.level, card.pos)),
            Sql("pos = ?", listOf(card.pos)),
            rest,
        )
        // The choices come from the answer's own sentence type ("?", "!" or plain). Too few of them:
        // the pool opens up and the screen then shows every choice without its ending punctuation.
        val pools = tiers.map { tier -> lazy {
            db.query(Sql("SELECT * FROM card WHERE lang = ? AND ", listOf(card.lang)) + tier + Sql(" AND id <> ? ORDER BY id", listOf(card.id)), Card::from) }
        }
        val sameType = pick(card, count, pools, rng, OptionStyle.ending(card.word))
        if (sameType.size >= count) return sameType
        return pick(card, count, pools, rng, null)
    }

    private fun pick(card: Card, count: Int, pools: List<Lazy<List<Card>>>, rng: RandomSource, ending: OptionStyle.Ending?): List<String> {
        val chosen = mutableListOf<String>()
        val seen = mutableSetOf(card.word)
        val meanings = Card.normalizedMeanings(card.tr)
        for (cards in pools) {
            if (chosen.size >= count) break
            for (other in cards.value.shuffledWith(rng)) {
                if (chosen.size >= count) break
                if (other.word in seen || other.display in seen) continue
                if (ending != null && OptionStyle.ending(other.word) != ending) continue
                if (Card.normalizedMeanings(other.tr).intersect(meanings).isNotEmpty()) continue
                chosen += other.display
                seen += other.word
            }
        }
        return chosen
    }

    /** The answer plus distractors, shuffled. */
    fun quizOptions(card: Card, optionCount: Int, db: SqlDb, rng: RandomSource): List<String> {
        val wrong = distractors(card, optionCount - 1, db, rng)
        return (listOf(card.display) + wrong).shuffledWith(rng)
    }

    fun card(id: String, db: SqlDb): Card? = db.query("SELECT * FROM card WHERE id = ?", listOf(id), Card::from).firstOrNull()

    fun cards(ids: Collection<String>, db: SqlDb): List<Card> =
        ids.chunked(500).flatMap { chunk -> db.query(Sql("SELECT * FROM card WHERE id IN ") + Sql.list(chunk), Card::from) }
}
