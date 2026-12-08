package com.enesseval.kilitkelime.core.garden

/** Gündüz is free; the others are Pro. A lapsed Pro goes back to Gündüz. */
enum class GardenTheme(val raw: String, val label: String, val pro: Boolean) {
    DAY("day", "Gündüz", false), NIGHT("night", "Gece", true), AUTUMN("autumn", "Sonbahar", true);

    companion object {
        fun effective(raw: String?, isPro: Boolean): GardenTheme =
            entries.firstOrNull { it.raw == raw }?.takeIf { isPro || !it.pro } ?: DAY
    }
}
