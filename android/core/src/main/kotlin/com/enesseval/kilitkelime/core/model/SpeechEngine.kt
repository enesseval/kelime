package com.enesseval.kilitkelime.core.model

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
