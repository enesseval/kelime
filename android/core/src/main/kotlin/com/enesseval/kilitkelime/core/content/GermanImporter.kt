package com.enesseval.kilitkelime.core.content

import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.db.strings
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.CardLang
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.Json
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.SettingKey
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

/** Shape of `Content/almanca.json` (docs/V1_5_PLAN.md §1). */
@Serializable
data class GermanFile(val contentVersion: Int, val freeCount: Int = GermanImporter.FREE_COUNT, val cards: List<GermanCard>)

@Serializable
data class GermanCard(
    val id: String,
    val word: String,
    val article: String? = null,
    val plural: String? = null,
    @SerialName("plural_only") val pluralOnly: Boolean = false,
    val pos: PartOfSpeech,
    val level: CEFRLevel,
    val topic: String? = null,
    @Serializable(with = TextOrList::class) val tr: List<String>,
    /** The German sentence (the field keeps the English name). */
    @SerialName("example_en") val exampleEN: String,
    @SerialName("example_tr") val exampleTR: String,
    val note: String? = null,
) {
    val card: Card
        get() = Card(
            id, word, pos, level, tr, exampleEN, exampleTR, note,
            lang = CardLang.DE, article = article, plural = plural, pluralOnly = pluralOnly, topic = topic,
        )
}

/**
 * The German deck's import. It only ever touches `lang = 'de'` cards: English content and the learner's
 * own words are left alone, and progress is never deleted. Without the file there is no German at all.
 */
object GermanImporter {
    const val FREE_COUNT = 100

    /** Whether the app has German words; everything German is hidden without them. */
    fun available(db: SqlDb): Boolean = count(db) > 0

    fun count(db: SqlDb): Int = db.int("SELECT COUNT(*) FROM card WHERE lang = 'de'")

    fun decode(text: String): GermanFile = Json.decodeFromString(GermanFile.serializer(), text)

    /** [text] is the bundled file, or null when this build has none. */
    fun importIfNeeded(text: String?, db: SqlDb) {
        if (text == null) {
            remove(db)
            return
        }
        val file = decode(text)
        if (Settings.int(db, SettingKey.CONTENT_VERSION_DE) == file.contentVersion && available(db)) return
        db.transaction {
            val incoming = file.cards.map { it.id }.toSet()
            delete(db.strings("SELECT id FROM card WHERE lang = 'de'").filter { it !in incoming }, db)
            file.cards.forEachIndexed { index, item ->
                val card = item.card
                ContentImporter.upsert(card, db)
                db.execute(
                    "UPDATE card SET lang = 'de', article = ?, plural = ?, plural_only = ?, topic = ?, position = ? WHERE id = ?",
                    listOf(card.article, card.plural, if (card.pluralOnly) 1 else 0, card.topic, index + 1, card.id),
                )
                db.execute("DELETE FROM card_deck WHERE card_id = ?", listOf(card.id))
                db.execute("INSERT INTO card_deck (card_id, deck) VALUES (?, ?)", listOf(card.id, DeckTag.ALMANCA))
            }
            Settings.setInt(db, SettingKey.GERMAN_FREE_COUNT, file.freeCount)
            Settings.setInt(db, SettingKey.CONTENT_VERSION_DE, file.contentVersion)
        }
    }

    private fun remove(db: SqlDb) {
        val ids = db.strings("SELECT id FROM card WHERE lang = 'de'")
        if (ids.isEmpty()) return
        db.transaction {
            delete(ids, db)
            Settings.setInt(db, SettingKey.CONTENT_VERSION_DE, 0)
            val prefs = Preferences.load(db)
            if (DeckID.ALMANCA in prefs.enabledDecks) prefs.copy(enabledDecks = prefs.enabledDecks - DeckID.ALMANCA).save(db)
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
