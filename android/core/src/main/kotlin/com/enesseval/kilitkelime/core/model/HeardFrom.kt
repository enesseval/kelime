package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.db.SqlDb

/** "Kilit Kelime'yi nereden duydun?" (docs/V1_4_3_PLAN.md §5). [label] is null for what is not offered. */
enum class HeardFrom(val raw: String, val label: String?) {
    INSTAGRAM("instagram", "Instagram"),
    TIKTOK("tiktok", "TikTok"),
    STORE("store", "Google Play'de arama"),
    FRIEND("friend", "Arkadaşım önerdi"),
    TEACHER("teacher", "Öğretmen ya da kurs"),
    YOUTUBE("youtube", "YouTube"),
    OTHER("other", "Diğer"),
    SKIPPED("skipped", null),
    INVITE("invite", null);

    companion object {
        const val QUESTION = "Son bir soru: bizi nereden duydun?"
        const val SUBTITLE = "Seni buraya getiren yolu bilmek, senin gibi daha çok kişiye ulaşmamızı sağlar."
        private val TAGGED = setOf("onboarding.source", "Usage.purchase", "goal.selected", "share.completed", "invite.claim")

        fun load(db: SqlDb): String? = Settings.string(db, SettingKey.HEARD_FROM)
        fun save(value: HeardFrom, db: SqlDb) = Settings.set(db, SettingKey.HEARD_FROM, value.raw)

        /** `heardFrom` on the signals that are split by where the learner came from. */
        fun tag(signal: String, parameters: Map<String, String>, heardFrom: String?): Map<String, String> =
            if (heardFrom == null || signal !in TAGGED) parameters else parameters + ("heardFrom" to heardFrom)
    }
}
