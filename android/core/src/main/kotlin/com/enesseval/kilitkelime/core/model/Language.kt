package com.enesseval.kilitkelime.core.model

/**
 * One language that can be learned (docs/V1_5_PLAN.md §9). Everything that differs between languages is
 * here; nothing else names one. A new language is one more row, its content file and its line in build.gradle.kts.
 */
data class Language(
    val code: String,
    /** "Almanca" */
    val name: String,
    /** "Almancayla" */
    val withName: String,
    /** "Almancaya" */
    val toName: String,
    /** "Almancası" */
    val possessive: String,
    /** The word for "too" after [name]: "da" or "de". */
    val too: String = "da",
    /** The bundled content file; null for English, whose words come from cards.json. */
    val contentFile: String? = null,
    /** The only deck tag its cards carry. */
    val deckTag: String = "",
    /** The text-to-speech voice, a language tag. */
    val speech: String,
    val articles: List<String> = emptyList(),
    /** What a search also accepts for a letter the keyboard lacks: ä → ae. */
    val spellings: List<Pair<String, String>> = emptyList(),
    /** Letters read the same on both sides of a search: ß → ss. */
    val folds: List<Pair<String, String>> = emptyList(),
    /** Word search letters beyond A–Z, uppercase. */
    val huntLetters: String = "",
    val puzzles: Boolean = true,
    /** Written with Latin letters; a search looks into readings only where it is not. */
    val latin: Boolean = true,
    /** Written right to left: only its words and sentences are drawn that way. */
    val rtl: Boolean = false,
    /** Under its row in the first run. */
    val levels: String? = null,
    /** Its nouns are capitalised anywhere, so only [openers] lose the capital at a sentence's start. */
    val keepsCapitals: Boolean = false,
    val openers: Set<String> = emptySet(),
    /** Proper names in its sentences: they keep their capital at a sentence's start too. */
    val names: Set<String> = emptySet(),
    /** The article a noun's plural takes, by its singular one; none where the language shows no article there. */
    val pluralArticles: Map<String, String> = emptyMap(),
    /** Words the previews show: article (or ""), word, meaning. */
    val samples: List<Triple<String, String, String>> = emptyList(),
)

object Languages {
    const val EN = "en"

    val english = Language(EN, "İngilizce", "İngilizceyle", "İngilizceye", "İngilizcesi", too = "de", speech = "en-US")

    val german = Language(
        "de", "Almanca", "Almancayla", "Almancaya", "Almancası",
        contentFile = "almanca.json", deckTag = "almanca", speech = "de-DE", articles = listOf("der", "die", "das"),
        spellings = listOf("ä" to "ae", "ö" to "oe", "ü" to "ue"), folds = listOf("ß" to "ss"), huntLetters = "ÄÖÜß",
        levels = "A1 ve A2", keepsCapitals = true,
        pluralArticles = mapOf("der" to "die", "die" to "die", "das" to "die"),
        samples = listOf(Triple("der", "Schlüssel", "anahtar"), Triple("die", "Reise", "yolculuk"), Triple("das", "Geschenk", "hediye")),
        openers = setOf(
            "Der", "Die", "Das", "Ein", "Eine", "Ich", "Du", "Er", "Sie", "Es", "Wir", "Ihr", "Mein", "Meine", "Dein", "Unser",
            "Wo", "Was", "Wie", "Wer", "Wann", "Heute", "Morgen", "Am", "Im", "In", "Um", "Bitte", "Hier", "Dort", "Kannst", "Hast", "Ist", "Bist",
        ),
    )

    val spanish = Language(
        "es", "İspanyolca", "İspanyolcayla", "İspanyolcaya", "İspanyolcası",
        contentFile = "ispanyolca.json", deckTag = "ispanyolca", speech = "es-ES", articles = listOf("el", "la", "los", "las"),
        huntLetters = "ÑÁÉÍÓÚ", levels = "A1 ve A2",
        pluralArticles = mapOf("el" to "los", "la" to "las", "los" to "los", "las" to "las"),
        names = setOf(
            "Alemania", "Ana", "Ankara", "Deniz", "Elena", "España", "García", "Izmir", "López", "Luna", "Madrid", "Marta",
            "Pablo", "Pedro", "Sevilla", "Turquía", "Valencia",
        ),
        samples = listOf(Triple("la", "llave", "anahtar"), Triple("el", "viaje", "yolculuk"), Triple("el", "regalo", "hediye")),
    )

    val french = Language(
        "fr", "Fransızca", "Fransızcayla", "Fransızcaya", "Fransızcası",
        contentFile = "fransizca.json", deckTag = "fransizca", speech = "fr-FR", articles = listOf("le", "la", "les", "l'"),
        folds = listOf("œ" to "oe", "æ" to "ae"), huntLetters = "ÉÈÊÀÇ", levels = "A1 ve A2",
        pluralArticles = mapOf("le" to "les", "la" to "les", "les" to "les", "l'" to "les"),
        names = setOf("Allemagne", "Ankara", "Anne", "Claire", "Durand", "Izmir", "Lyon", "Minou", "Paris", "Paul", "Petit", "Turquie"),
        samples = listOf(Triple("la", "clé", "anahtar"), Triple("le", "voyage", "yolculuk"), Triple("le", "cadeau", "hediye")),
    )

    val russian = Language(
        "ru", "Rusça", "Rusçayla", "Rusçaya", "Rusçası",
        contentFile = "rusca.json", deckTag = "rusca", speech = "ru-RU", folds = listOf("ё" to "е"), puzzles = false, latin = false,
        levels = "A1 ve A2",
        names = setOf(
            "Анкаре", "Анна", "Байкал", "Волга", "Германии", "Дениз", "Иван", "Измире", "Казань", "Лена", "Москве", "Москвы",
            "Мурка", "Петровна", "России", "Стамбул",
        ),
        samples = listOf(Triple("", "ключ", "anahtar"), Triple("", "путешествие", "yolculuk"), Triple("", "подарок", "hediye")),
    )

    val arabic = Language(
        "ar", "Arapça", "Arapçayla", "Arapçaya", "Arapçası",
        contentFile = "arapca.json", deckTag = "arapca", speech = "ar-SA", puzzles = false, latin = false, rtl = true, levels = "A1 ve A2",
        samples = listOf(Triple("", "مِفْتَاح", "anahtar"), Triple("", "رِحْلَة", "gezi"), Triple("", "هَدِيَّة", "hediye")),
    )

    /** The languages beside English, in the order they are listed. Tests put made-up ones here. */
    @Volatile var extra: List<Language> = listOf(german, spanish, french, russian, arabic)

    val all: List<Language> get() = listOf(english) + extra

    fun of(code: String): Language? = all.firstOrNull { it.code == code }
}
