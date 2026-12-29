package com.enesseval.kilitkelime.core.review

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put

/** The invite code and its texts (docs/V1_4_3_PLAN.md §3). */
object InviteRules {
    const val ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
    const val LENGTH = 6
    const val WINDOW_MS = 7L * 24 * 3600 * 1000
    /** The inviter's counts: every time the app comes forward, at most this often. */
    const val STATUS_EVERY_MS = 10L * 60 * 1000
    /** After a claim: when the entitlement is read again (seconds). */
    val PRO_CHECKS_SECONDS = listOf(10L, 60L, 300L)
    const val PRO_ARRIVED = "Pro üyeliğin tanımlandı!"

    const val TITLE = "Arkadaşını davet et"
    const val SUBTITLE = "Arkadaşın uygulamayı kurup kodunu girince ikinize de 1 hafta Pro."

    /** Typed input: upper case, no spaces. */
    fun normalize(input: String): String = input.filterNot { it.isWhitespace() }.uppercase(java.util.Locale.ROOT)

    fun isValid(code: String): Boolean = code.length == LENGTH && code.all { it in ALPHABET }

    /** `utm_content` of the Play install referrer, when it is a code. */
    fun codeFromReferrer(referrer: String): String? = referrer.split("&")
        .firstOrNull { it.startsWith("utm_content=") }
        ?.substringAfter('=')?.let(::normalize)?.takeIf(::isValid)

    fun shareText(code: String): String =
        "Kilit ekranında her gün ${ShareTexts.languageName} kelime öğreniyorum. Kilit Kelime'yi kur, $code koduyla ikimiz de 1 hafta Pro kazanalım: " +
            ShareTexts.link("invite", code = code)

    /** Under the code; null while nobody has joined. */
    fun statusLine(joined: Int, weeks: Int, capped: Boolean): String? = when {
        capped -> "10 arkadaş sınırına ulaştın, teşekkürler!"
        joined == 0 -> null
        else -> "$joined arkadaşın katıldı · $weeks hafta Pro kazandın"
    }

    /** The one-time strip on Bugün. */
    fun rewardLine(count: Int): String = "$count arkadaşın katıldı, $count hafta Pro eklendi."
}

/** A claim's answer: [raw] is `invite.claim`'s `result`. */
enum class ClaimResult(val raw: String, val message: String) {
    OK("ok", "1 haftalık Pro üyeliğin tanımlandı. Arkadaşına da 1 hafta eklendi."),
    /** Accepted, the week not granted yet (the server retries). */
    OK_LATER("ok", "Kodun kaydedildi. Pro üyeliğin birkaç dakika içinde hesabına tanımlanacak."),
    NOT_FOUND("not_found", "Bu kod bulunamadı."),
    SELF("self", "Kendi kodunu kullanamazsın."),
    USED("used", "Bu cihazda bir davet kodu zaten kullanıldı."),
    EXPIRED("expired", "Davet kodları kurulumdan sonraki 7 gün içinde kullanılır."),
    ERROR("error", "Bağlanılamadı, birazdan tekrar dene.");

    val accepted: Boolean get() = this == OK || this == OK_LATER
}

data class InviteStatus(val code: String, val joined: Int, val weeks: Int, val capped: Boolean)

/** What the app keeps between launches and how it asks the server; both faked in tests. */
class Invites(
    private val store: Store,
    /** POSTs JSON to the `referral` function; the reply body, or null when it could not be reached. */
    private val post: (String) -> String?,
    private val now: () -> Long,
) {
    interface Store {
        fun get(key: String): String?
        fun put(key: String, value: String?)
    }

    val code: String? get() = store.get(CODE)

    val status: InviteStatus?
        get() = code?.let {
            InviteStatus(it, store.get(JOINED)?.toIntOrNull() ?: 0, store.get(WEEKS)?.toIntOrNull() ?: 0, store.get(CAPPED) == YES)
        }

    /** A code was used on this device: the entry rows go away. */
    val used: Boolean get() = store.get(USED) == YES

    /** "Davet kodum var": the first 7 days after install, until a code is used. */
    fun canEnter(installedAt: Long): Boolean = !used && now() - installedAt < InviteRules.WINDOW_MS

    /**
     * Asks for the code and counts: at most every 6 hours unless [force] or the user id changed.
     * Null when the server could not be reached.
     */
    fun refresh(userID: String, force: Boolean = false): InviteStatus? {
        val previous = store.get(USER)
        val last = store.get(CHECKED)?.toLongOrNull()
        if (!force && previous == userID && last != null && now() - last < InviteRules.STATUS_EVERY_MS) return status
        val reply = send(buildJsonObject { put("action", "code"); put("rc_id", userID) }) ?: return null
        val code = reply.text("code")?.takeIf(InviteRules::isValid) ?: return null
        val weeks = reply.number("weeks")
        // Another account's weeks are not news here.
        if (previous != null && previous != userID) store.put(SEEN, "$weeks")
        store.put(USER, userID)
        store.put(CHECKED, "${now()}")
        store.put(CODE, code)
        store.put(JOINED, "${reply.number("joined")}")
        store.put(WEEKS, "$weeks")
        store.put(CAPPED, if (reply.flag("capped")) YES else NO)
        return status
    }

    fun claim(input: String, userID: String, device: String, installedAt: Long): ClaimResult {
        val code = InviteRules.normalize(input)
        if (!InviteRules.isValid(code)) return ClaimResult.NOT_FOUND
        val reply = send(
            buildJsonObject {
                put("action", "claim")
                put("code", code)
                put("rc_id", userID)
                put("device", device)
                put("platform", "android")
                put("installed_at", java.time.Instant.ofEpochMilli(installedAt).toString())
            },
        ) ?: return ClaimResult.ERROR
        val result = if (reply.flag("ok")) {
            if (reply.flag("granted")) ClaimResult.OK else ClaimResult.OK_LATER
        } else {
            ClaimResult.entries.firstOrNull { it.raw == reply.text("reason") && !it.accepted } ?: ClaimResult.ERROR
        }
        if (result.accepted || result == ClaimResult.USED) store.put(USED, YES)
        return result
    }

    /** The install referrer brought a code; kept until the server has answered once. */
    fun offerReferrer(code: String) {
        if (!used && store.get(AUTO_DONE) != YES) store.put(PENDING, code)
    }

    /** The waiting referrer code, claimed without asking; null when there is none. */
    fun autoClaim(userID: String, device: String, installedAt: Long): ClaimResult? {
        val code = store.get(PENDING) ?: return null
        val result = claim(code, userID, device, installedAt)
        // Unreachable: tried again at the next launch.
        if (result != ClaimResult.ERROR) {
            store.put(PENDING, null)
            store.put(AUTO_DONE, YES)
        }
        return result
    }

    /** Weeks earned since the strip was last shown; null when there is nothing new. */
    fun newReward(): Int? {
        val new = (store.get(WEEKS)?.toIntOrNull() ?: 0) - (store.get(SEEN)?.toIntOrNull() ?: 0)
        return new.takeIf { it > 0 }
    }

    fun rewardSeen() = store.put(SEEN, store.get(WEEKS) ?: "0")

    private fun send(body: JsonObject): JsonObject? = runCatching {
        post(body.toString())?.let { Json.parseToJsonElement(it).jsonObject }
    }.getOrNull()

    private fun JsonObject.text(key: String) = get(key)?.jsonPrimitive?.contentOrNull
    private fun JsonObject.number(key: String) = get(key)?.jsonPrimitive?.intOrNull ?: 0
    private fun JsonObject.flag(key: String) = get(key)?.jsonPrimitive?.booleanOrNull == true

    private companion object {
        const val CODE = "code"
        const val USER = "user"
        const val JOINED = "joined"
        const val WEEKS = "weeks"
        const val CAPPED = "capped"
        const val CHECKED = "checkedAt"
        const val SEEN = "seenWeeks"
        const val USED = "used"
        const val PENDING = "pendingReferrer"
        const val AUTO_DONE = "autoDone"
        const val YES = "1"
        const val NO = "0"
    }
}
