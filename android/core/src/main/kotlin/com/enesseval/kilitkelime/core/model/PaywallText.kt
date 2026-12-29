package com.enesseval.kilitkelime.core.model

/**
 * The 1.5 Pro page's words (docs/V1_5_PLAN.md §5). [german] is the number of German words in the build;
 * 0 means there is no German, and the headline and reason are the ones from before.
 */
object PaywallText {
    enum class Plan { MONTHLY, ANNUAL, LIFETIME }

    private val general = setOf(PaywallTrigger.BASE, PaywallTrigger.MOMENT, PaywallTrigger.GERMAN)

    const val GERMAN_HEADLINE = "Telefonuna baktıkça öğren"
    const val GERMAN_SUBTITLE = "İngilizce ücretsiz. Pro ile Almanca da açılır."

    const val ONLY_GERMAN_SUBTITLE = "İlk 100 kelime ücretsiz. Pro ile hepsi açılır."

    fun headline(trigger: PaywallTrigger, german: Int): String =
        if (german > 0 && trigger in general) GERMAN_HEADLINE else trigger.headline

    /** The German reason line, or null for the trigger's own one. */
    fun germanSubtitle(trigger: PaywallTrigger, german: Int, onlyGerman: Boolean = false): String? =
        (if (onlyGerman) ONLY_GERMAN_SUBTITLE else GERMAN_SUBTITLE).takeIf { german > 0 && trigger in general }

    /** Three lines; the feature the page opened for goes first, at most four. */
    fun bullets(trigger: PaywallTrigger, german: Int, onlyGerman: Boolean = false): List<String> {
        val daily0 = "Günde 24'e kadar yeni kelime"
        if (onlyGerman && german > 0) {
            val all = listOf("Almanca $german kelimenin tamamı", daily0, "Bulmaca arşivinin tamamı")
            val first = if (trigger == PaywallTrigger.GARDEN) "Gece ve Sonbahar bahçe temaları" else return all
            return listOf(first) + all
        }
        val germanLine = "Almanca $german kelime (ilk 100 ücretsiz)"
        val daily = "Günde 24'e kadar yeni kelime"
        val unlimited = "Sınırsız kendi listen ve bulmaca arşivi"
        val basic = listOfNotNull(germanLine.takeIf { german > 0 }, daily, unlimited)
        val first = when (trigger) {
            PaywallTrigger.GERMAN -> germanLine.takeIf { german > 0 }
            PaywallTrigger.ROTATION -> daily
            PaywallTrigger.LISTS, PaywallTrigger.ARCHIVE -> unlimited
            PaywallTrigger.SHARE -> "Listeni linkle paylaş"
            PaywallTrigger.DISCOVER -> "Keşfet'ten hazır listeler"
            PaywallTrigger.PERSONAL_PUZZLE -> "Sana özel bulmaca"
            PaywallTrigger.EXAM_PLAN, PaywallTrigger.YDS_PLAN -> "Sınav planı: güne göre kelime hedefi"
            PaywallTrigger.GARDEN -> "Gece ve Sonbahar bahçe temaları"
            PaywallTrigger.MISTAKES -> "Zorlandığın kelimelerin hepsini tekrar et"
            else -> null
        } ?: return basic
        return (listOf(first) + (basic - first)).take(4)
    }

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
