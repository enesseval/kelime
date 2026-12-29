package com.enesseval.kilitkelime.core.content

import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.db.strings
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.CardLang
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.Json
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Settings
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonTransformingSerializer

/** `tr` may be written as one text or as a list. */
object TextOrList : JsonTransformingSerializer<List<String>>(ListSerializer(String.serializer())) {
    override fun transformDeserialize(element: JsonElement): JsonElement = element as? JsonArray ?: JsonArray(listOf(element))
}

/** Shape of a language's content file, e.g. `Content/almanca.json` (docs/V1_5_PLAN.md §1, §9). */
@Serializable
data class LanguageFile(val contentVersion: Int, val freeCount: Int = LanguageImporter.FREE_COUNT, val cards: List<LanguageCard>)

@Serializable
data class LanguageCard(
    val id: String,
    val word: String,
    val article: String? = null,
    val plural: String? = null,
    @SerialName("plural_only") val pluralOnly: Boolean = false,
    val pos: PartOfSpeech,
    val level: CEFRLevel,
    val topic: String? = null,
    @Serializable(with = TextOrList::class) val tr: List<String>,
    /** The sentence in the file's language (the field keeps the English name). */
    @SerialName("example_en") val exampleEN: String,
    @SerialName("example_tr") val exampleTR: String,
    val note: String? = null,
    val reading: String? = null,
) {
    fun card(lang: String) =
        Card(
            id, word, pos, level, tr, exampleEN, exampleTR, note,
            lang = lang, article = article, plural = plural, pluralOnly = pluralOnly, topic = topic, reading = reading,
        )
}

/**
 * The import of one language beside English. It only ever touches that language's cards: English content, the
 * other languages and the learner's own words are left alone, and progress is never deleted. Without its file
 * the language is not there at all.
 */
object LanguageImporter {
    const val FREE_COUNT = 100

    /** Whether this build has words in [code]; everything of the language is hidden without them. */
    fun available(db: SqlDb, code: String): Boolean =
        db.int("SELECT EXISTS (SELECT 1 FROM card WHERE lang = ?)", listOf(code)) == 1

    fun count(db: SqlDb, code: String): Int = db.int("SELECT COUNT(*) FROM card WHERE lang = ?", listOf(code))

    fun decode(text: String): LanguageFile = Json.decodeFromString(LanguageFile.serializer(), text)

    /** [text] is the bundled file, or null when this build has none. */
    fun importIfNeeded(language: Language, text: String?, db: SqlDb) {
        val code = language.code
        require(code != CardLang.EN)
        if (text == null) {
            remove(db, code)
            return
        }
        val file = decode(text)
        if (Settings.string(db, "contentVersion_$code") == file.contentVersion.toString() && available(db, code)) return
        db.transaction {
            val incoming = file.cards.map { it.id }.toSet()
            delete(db.strings("SELECT id FROM card WHERE lang = ?", listOf(code)).filter { it !in incoming }, db)
            file.cards.forEachIndexed { index, item ->
                val card = item.card(code)
                ContentImporter.upsert(card, db)
                db.execute(
                    "UPDATE card SET lang = ?, article = ?, plural = ?, plural_only = ?, topic = ?, reading = ?, position = ? WHERE id = ?",
                    listOf(code, card.article, card.plural, if (card.pluralOnly) 1 else 0, card.topic, card.reading, index + 1, card.id),
                )
                db.execute("DELETE FROM card_deck WHERE card_id = ?", listOf(card.id))
                db.execute("INSERT INTO card_deck (card_id, deck) VALUES (?, ?)", listOf(card.id, language.deckTag))
            }
            Settings.set(db, "freeCount_$code", file.freeCount.toString())
            Settings.set(db, "contentVersion_$code", file.contentVersion.toString())
        }
    }

    private fun remove(db: SqlDb, code: String) {
        val ids = db.strings("SELECT id FROM card WHERE lang = ?", listOf(code))
        if (ids.isEmpty()) return
        db.transaction {
            delete(ids, db)
            Settings.set(db, "contentVersion_$code", "0")
        }
    }

    /** Cards only: `card_state` and the answers stay. Queue slots that would show nothing go too. */
    private fun delete(ids: List<String>, db: SqlDb) {
        for (chunk in ids.chunked(500)) {
            val marks = chunk.joinToString(",") { "?" }
            db.execute("DELETE FROM card WHERE id IN ($marks)", chunk)
            db.execute("DELETE FROM widget_queue WHERE card_id IN ($marks)", chunk)
        }
    }
}
