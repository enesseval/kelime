package com.enesseval.kilitkelime.core.model

/** A voice an engine lists: enough of it to tell whether it can read right now. */
data class SpeechVoice(val name: String, val language: String, val country: String, val needsDownload: Boolean, val needsNetwork: Boolean) {
    companion object {
        /**
         * The voice Google's engine may read [language] with: one already on the phone, so nothing is asked to be
         * downloaded, the [country]'s own first. Null when there is none, and then there is no button.
         */
        fun installed(voices: List<SpeechVoice>, language: String, country: String): String? =
            voices.filter { it.language == language && !it.needsDownload && !it.needsNetwork }
                .sortedWith(compareBy({ it.country != country }, { it.name }))
                .firstOrNull()?.name
    }
}

/** Which engine reads a language: the phone's own, Google's beside it, or neither (no button then). Android only. */
enum class SpeechEngine {
    DEFAULT, GOOGLE, NONE;

    companion object {
        fun choose(defaultSpeaks: Boolean, googleSpeaks: Boolean): SpeechEngine = when {
            defaultSpeaks -> DEFAULT
            googleSpeaks -> GOOGLE
            else -> NONE
        }
    }
}
