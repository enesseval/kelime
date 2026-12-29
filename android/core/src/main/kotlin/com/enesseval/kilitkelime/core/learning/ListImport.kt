package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import java.time.Instant
import kotlin.math.abs

/** "Liste içe aktar": pasted text, txt or csv into one of the learner's own lists (docs/SYNC.md, 2026-12-05). */
object ListImport {
    const val MAX_LINES = 200
    const val MAX_WORD = 40
    const val DEFAULT_TITLE = "İçe aktarılan liste"

    private val separators = listOf("\t", " - ", " – ", " — ", ":", "=", ";")
    private val numbering = Regex("^(\\d+[.)]\\s+|[-•]\\s+)")

    data class Line(val word: String, val meaning: String)

    /** An app card to link, or [card] == null for an own word with [meaning]. */
    data class Entry(val word: String, val meaning: String, val card: Card?)

    /** Nothing is dropped silently: whatever is not in [lines] is in one of the other three. */
    data class Parsed(val lines: List<Line>, val tooLong: List<String>, val repeats: List<String>, val overLimit: Int)

    data class Preview(
        val entries: List<Entry>,
        val noMeaning: List<String>,
        val tooLong: List<String> = emptyList(),
        /** Shown, but not counted in [skipped]: the word is in the list once. */
        val repeats: List<String> = emptyList(),
        /** Non-blank lines past [MAX_LINES]. */
        val overLimit: Int = 0,
    ) {
        val count: Int get() = entries.size
        val matched: Int get() = entries.count { it.card != null }
        val custom: Int get() = count - matched
        val skipped: Int get() = noMeaning.size + tooLong.size + overLimit
    }

    /** One word per line; blank lines are ignored. */
    fun parse(text: String): Parsed {
        val all = text.lineSequence().map { it.trim() }.filter { it.isNotEmpty() }.toList()
        val seen = mutableSetOf<String>()
        val lines = mutableListOf<Line>()
        val tooLong = mutableListOf<String>()
        val repeats = mutableListOf<String>()
        for (raw in all.take(MAX_LINES)) {
            val line = raw.replaceFirst(numbering, "")
            val cut = separators.mapNotNull { sep -> line.indexOf(sep).takeIf { it >= 0 }?.let { it to sep.length } }.minByOrNull { it.first }
            val word = (if (cut == null) line else line.substring(0, cut.first)).trim()
            val meaning = if (cut == null) "" else line.substring(cut.first + cut.second).trim()
            when {
                // A line that starts with a separator has no word: show the line itself.
                word.isEmpty() -> lines += Line(raw, "")
                !seen.add(word.lowercase()) -> repeats += word
                word.length > MAX_WORD -> tooLong += word
                else -> lines += Line(word, meaning)
            }
        }
        return Parsed(lines, tooLong, repeats, (all.size - MAX_LINES).coerceAtLeast(0))
    }

    /** The app's cards by lowercased word, for [preview]. */
    fun index(db: SqlDb): Map<String, List<Card>> =
        db.query("SELECT * FROM card WHERE id NOT LIKE ? AND ${com.enesseval.kilitkelime.core.model.CardLang.ENGLISH} ORDER BY level, id", listOf("${UserLists.CUSTOM_PREFIX}%"), Card::from)
            .groupBy { it.word.trim().lowercase() }

    fun preview(text: String, level: CEFRLevel, index: Map<String, List<Card>>): Preview {
        val entries = mutableListOf<Entry>()
        val noMeaning = mutableListOf<String>()
        val parsed = parse(text)
        for (line in parsed.lines) {
            val card = index[line.word.lowercase()]?.minByOrNull { abs(it.level.ordinal - level.ordinal) }
            when {
                card != null -> entries += Entry(line.word, line.meaning, card)
                line.meaning.split(",").any { it.isNotBlank() } -> entries += Entry(line.word, line.meaning, null)
                else -> noMeaning += line.word
            }
        }
        return Preview(entries, noMeaning, parsed.tooLong, parsed.repeats, parsed.overLimit)
    }

    /** "{ad} eklendi · {N} kelime", plus "· {Z} atlandı" when something was left out. */
    fun message(title: String, preview: Preview): String =
        "$title eklendi · ${preview.count} kelime" + if (preview.skipped > 0) " · ${preview.skipped} atlandı" else ""

    /** Creates the learner's own list under the same free limit as "Yeni liste". Call inside one write. */
    fun create(title: String, preview: Preview, level: CEFRLevel, isPro: Boolean, db: SqlDb, now: Instant = Instant.now()): UserList {
        val list = UserLists.create(title.ifBlank { DEFAULT_TITLE }, isPro, db, now)
        for (entry in preview.entries) {
            val card = entry.card
            if (card != null) UserLists.add(card.id, list.id, db)
            else UserLists.addCustom(entry.word, entry.meaning, PartOfSpeech.NOUN, level, list.id, db)
        }
        return list
    }

    /** A csv file as pasteable text: first column the word, second the meaning; a "word/kelime" header is dropped. */
    fun csvToText(csv: String): String {
        val body = csv.removePrefix("\uFEFF")
        val delimiter = body.lineSequence().firstOrNull { it.isNotBlank() }?.let(::delimiterOf) ?: ','
        val rows = rows(body, delimiter).filter { row -> row.any { it.isNotBlank() } }
        val header = rows.firstOrNull()?.firstOrNull()?.trim()?.lowercase() in listOf("word", "kelime")
        return rows.drop(if (header) 1 else 0).mapNotNull { row ->
            val word = row[0].trim()
            val meaning = row.getOrNull(1)?.trim().orEmpty()
            when {
                word.isEmpty() -> null
                meaning.isEmpty() -> word
                else -> "$word - $meaning"
            }
        }.joinToString("\n")
    }

    private fun delimiterOf(line: String): Char {
        var quoted = false
        for (ch in line) {
            if (ch == '"') quoted = !quoted
            else if (!quoted && (ch == ',' || ch == ';')) return ch
        }
        return ','
    }

    /** Quoted fields may hold the delimiter, "" and line breaks (read as spaces). */
    private fun rows(text: String, delimiter: Char): List<List<String>> {
        val rows = mutableListOf<List<String>>()
        var row = mutableListOf<String>()
        val field = StringBuilder()
        var quoted = false
        var i = 0
        fun endField() { row.add(field.toString()); field.clear() }
        fun endRow() { endField(); rows.add(row); row = mutableListOf() }
        while (i < text.length) {
            val ch = text[i]
            if (quoted) {
                when {
                    ch == '"' && text.getOrNull(i + 1) == '"' -> { field.append('"'); i++ }
                    ch == '"' -> quoted = false
                    ch == '\n' -> field.append(' ')
                    ch != '\r' -> field.append(ch)
                }
            } else {
                when {
                    ch == '"' && field.isBlank() -> { field.clear(); quoted = true }
                    ch == delimiter -> endField()
                    ch == '\n' -> endRow()
                    ch != '\r' -> field.append(ch)
                }
            }
            i++
        }
        if (field.isNotEmpty() || row.isNotEmpty()) endRow()
        return rows
    }
}
