package com.enesseval.kilitkelime.core.model

/**
 * The 1.5 Pro page's words (docs/V1_5_PLAN.md §5, §9). [Words] says which other languages the build has;
 * without any, the headline and reason are the ones from before.
 */
object PaywallText {
    enum class Plan { MONTHLY, ANNUAL, LIFETIME }

    /**
     * The other languages the page speaks of, each with its word count: all the build has while English is
     * open, otherwise ([english] false) the open ones.
     */
    data class Words(val languages: List<Pair<Language, Int>> = emptyList(), val english: Boolean = true) {
        val total: Int get() = languages.sumOf { it.second }
        /** False for someone learning only languages without crosswords: nothing promises them one. */
        val hasPuzzle: Boolean get() = english || languages.isEmpty() || languages.any { it.first.puzzles }
    }

    private const val MISTAKES_LINE = "Zorlandığın kelimelerin hepsini tekrar et"
    const val GAMES_LINE = "Sınırsız oyun"
    const val GAMES_SUBTITLE = "Ücretsizde günde 2 oyun var. Pro ile sınırsız oyna."
    private val general = setOf(PaywallTrigger.BASE, PaywallTrigger.MOMENT, PaywallTrigger.LANGUAGE)

    const val LANGUAGE_HEADLINE = "Telefonuna baktıkça öğren"
    const val ONLY_SUBTITLE = "İlk 100 kelime ücretsiz. Pro ile hepsi açılır."
    const val MANY_SUBTITLE = "İngilizce ücretsiz. Pro ile diğer diller de tamamen açılır."

    fun headline(trigger: PaywallTrigger, words: Words): String =
        if (words.languages.isNotEmpty() && trigger in general) LANGUAGE_HEADLINE else trigger.headline

    /** The languages' reason line, or null for the trigger's own one. */
    fun subtitle(trigger: PaywallTrigger, words: Words): String? {
        if (words.languages.isEmpty() || trigger !in general) return null
        val one = words.languages.singleOrNull()?.first
        return when {
            !words.english -> ONLY_SUBTITLE
            one != null -> "İngilizce ücretsiz. Pro ile ${one.name} ${one.too} açılır."
            else -> MANY_SUBTITLE
        }
    }

    /** Three lines; the feature the page opened for goes first, at most four. */
    fun bullets(trigger: PaywallTrigger, words: Words): List<String> {
        val daily = "Günde 24'e kadar yeni kelime"
        val one = words.languages.singleOrNull()
        val count = words.languages.size
        if (!words.english && count > 0) {
            val garden = "Gece ve Sonbahar bahçe temaları"
            val all = listOf(
                if (one != null) "${one.first.name} ${one.second} kelimenin tamamı" else "$count dilde ${words.total} kelimenin tamamı",
                daily, if (words.hasPuzzle) "Bulmaca arşivinin tamamı" else garden,
            )
            return when (trigger) {
                PaywallTrigger.GARDEN -> listOf(garden) + (all - garden)
                PaywallTrigger.ROTATION -> listOf(daily) + (all - daily)
                PaywallTrigger.ARCHIVE -> listOf(all[2], all[0], all[1])
                PaywallTrigger.MISTAKES -> listOf(MISTAKES_LINE) + all
                PaywallTrigger.GAMES -> listOf(GAMES_LINE) + all
                else -> all
            }
        }
        val languageLine = when {
            count == 0 -> null
            one != null -> "${one.first.name} ${one.second} kelime (ilk 100 ücretsiz)"
            else -> "$count dil daha, her birinde ilk 100 kelime ücretsiz"
        }
        val unlimited = "Sınırsız kendi listen ve bulmaca arşivi"
        val basic = listOfNotNull(languageLine, daily, unlimited)
        val first = when (trigger) {
            PaywallTrigger.LANGUAGE -> languageLine
            PaywallTrigger.ROTATION -> daily
            PaywallTrigger.LISTS, PaywallTrigger.ARCHIVE -> unlimited
            PaywallTrigger.SHARE -> "Listeni linkle paylaş"
            PaywallTrigger.DISCOVER -> "Keşfet'ten hazır listeler"
            PaywallTrigger.PERSONAL_PUZZLE -> "Sana özel bulmaca"
            PaywallTrigger.EXAM_PLAN, PaywallTrigger.YDS_PLAN -> "Sınav planı: güne göre kelime hedefi"
            PaywallTrigger.GARDEN -> "Gece ve Sonbahar bahçe temaları"
            PaywallTrigger.MISTAKES -> MISTAKES_LINE
            PaywallTrigger.GAMES -> GAMES_LINE
            else -> null
        } ?: return basic
        return (listOf(first) + (basic - first)).take(4)
    }

    /** The third day's page (docs/V1_5_PLAN.md §10). [offer]: the store gives the yearly plan free days. */
    const val DAY3_SUBTITLE = "Ücretsiz olan her şey öyle kalır; Pro hepsini açar."
    const val DAY3_FREE = "Ücretsiz olan"
    const val DAY3_PRO = "Pro ile açılan"

    /** "Ücretsiz olan". Own lists are English: not named to someone who does not learn it. */
    /** [limited]: the daily game limit is for this learner (§11). */
    fun day3Free(words: Words, limited: Boolean = false): List<String> = listOfNotNull(
        "Kilit ekranı widget'ı",
        "Günün Bulmacası".takeIf { words.hasPuzzle },
        if (limited) "Günde 2 oyun" else "Sınırsız oyunlar",
        "Arşivden haftada 2 bulmaca".takeIf { words.hasPuzzle },
        "İlk listen".takeIf { words.english },
    )

    /** "Pro ile açılan". */
    fun day3Pro(words: Words): List<String> {
        val english = listOf("Bulmaca arşivi sınırsız", "Sana Özel Bulmaca", "Sınav planı ve geri sayım", "Sınırsız liste")
        val one = words.languages.singleOrNull()
        val count = words.languages.size
        if (count == 0) return english
        if (words.english) return listOf(if (one != null) "${one.first.name} ${one.second} kelime" else "$count dil daha") + english
        val all = if (one != null) "${one.first.name} ${one.second} kelimenin tamamı" else "$count dilde ${words.total} kelimenin tamamı"
        return listOf(all) +
            if (words.hasPuzzle) listOf("Bulmaca arşivi sınırsız", "Sana Özel Bulmaca")
            else listOf("Günde 24'e kadar yeni kelime", "Gece ve Sonbahar bahçe temaları")
    }

    /** Profile's Pro row, for [open]: the languages being learned. */
    fun profileLine(open: List<Language>): String {
        if (open.any { it.code == Languages.EN }) return "Sınırsız liste, sınav planı, sana özel bulmaca ve daha fazlası"
        val puzzle = if (open.any { it.puzzles }) ", sana özel bulmaca" else ""
        return (open.singleOrNull()?.name ?: "Dillerindeki") + " kelimelerin tamamı$puzzle ve daha fazlası"
    }

    fun day3Button(offer: Boolean): String = if (offer) "7 gün ücretsiz dene" else "Yıllık Pro'ya geç"

    fun day3Price(offer: Boolean, price: String, perMonth: String): String =
        (if (offer) "Sonra yıllık " else "Yıllık ") + "$price (ayda $perMonth). İstediğin zaman iptal."

    /** The line right under the button: what is billed for the chosen plan. [price] is the store's text. */
    fun billing(plan: Plan, price: String, trial: Boolean): String = when (plan) {
        Plan.ANNUAL -> if (trial) "7 gün ücretsiz, sonra yılda $price" else "Yılda $price, istediğin zaman iptal"
        Plan.MONTHLY -> "Ayda $price, istediğin zaman iptal"
        Plan.LIFETIME -> "Tek ödeme, abonelik değil"
    }

    /** The small print under it (Google Play's subscription disclosure). */
    fun legal(plan: Plan, trial: Boolean): String = when {
        plan == Plan.LIFETIME -> "Satın alımın Geri yükle ile her cihazına gelir."
        plan == Plan.ANNUAL && trial ->
            "Deneme bitmeden en az 24 saat önce iptal edersen ücret alınmaz. Sonra her yıl yenilenir; Google Play › Abonelikler'den yönetilir."
        else -> "Abonelik iptal edene kadar otomatik yenilenir. Google Play › Abonelikler'den yönetilir."
    }
}
