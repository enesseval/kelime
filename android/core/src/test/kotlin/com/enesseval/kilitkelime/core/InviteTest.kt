package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.review.ClaimResult
import com.enesseval.kilitkelime.core.review.InviteRules
import com.enesseval.kilitkelime.core.review.Invites
import com.enesseval.kilitkelime.core.review.ShareTexts
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** "Arkadaşını davet et", docs/V1_4_3_PLAN.md §3.6, against a fake server. */
class InviteTest {
    private class MapStore : Invites.Store {
        val values = HashMap<String, String>()
        override fun get(key: String) = values[key]
        override fun put(key: String, value: String?) {
            if (value == null) values.remove(key) else values[key] = value
        }
    }

    private val day = 24L * 3600 * 1000
    private var now = 100 * day
    private var reply: String? = null
    private val sent = mutableListOf<String>()
    private val store = MapStore()
    private val invites = Invites(store, { sent += it; reply }, { now })

    private fun codeReply(joined: Int, weeks: Int, capped: Boolean = false) =
        """{"code":"ABC234","joined":$joined,"weeks":$weeks,"capped":$capped}"""

    @Test fun codeFormat() {
        assertEquals("ABC234", InviteRules.normalize(" abc 234 "))
        assertTrue(InviteRules.isValid("ABC234"))
        for (bad in listOf("ABC23", "ABC2345", "ABC230", "ABC231", "ABCI23", "ABCO23", "ABCL23")) assertFalse(bad, InviteRules.isValid(bad))
        assertEquals(ClaimResult.NOT_FOUND, invites.claim("abc", "u", "d", now))
        assertTrue(sent.isEmpty())
    }

    @Test fun entryRowGoesAfterSevenDaysOrAUsedCode() {
        assertTrue(invites.canEnter(now - 7 * day + 1))
        assertFalse(invites.canEnter(now - 7 * day))
        reply = """{"ok":true,"granted":true}"""
        invites.claim("ABC234", "u", "d", now)
        assertFalse(invites.canEnter(now))
    }

    @Test fun referrerClaimsOnce() {
        assertEquals("ABC234", InviteRules.codeFromReferrer("utm_source=kilitkelime&utm_campaign=invite&utm_content=ABC234"))
        assertNull(InviteRules.codeFromReferrer("utm_source=google-play&utm_medium=organic"))
        invites.offerReferrer("ABC234")
        // Unreachable server: kept for the next launch.
        assertEquals(ClaimResult.ERROR, invites.autoClaim("u", "d", now))
        reply = """{"ok":true,"granted":true}"""
        assertEquals(ClaimResult.OK, invites.autoClaim("u", "d", now))
        assertNull(invites.autoClaim("u", "d", now))
        invites.offerReferrer("ABC234")
        assertNull(invites.autoClaim("u", "d", now))
        assertEquals(2, sent.size)
        assertTrue(sent.last().contains("\"platform\":\"android\""))
    }

    @Test fun resultTexts() {
        val cases = mapOf(
            """{"ok":true,"granted":true}""" to "1 haftalık Pro üyeliğin tanımlandı. Arkadaşına da 1 hafta eklendi.",
            """{"ok":true,"granted":false}""" to "Kodun kaydedildi. Pro üyeliğin birkaç dakika içinde hesabına tanımlanacak.",
            """{"ok":false,"reason":"not_found"}""" to "Bu kod bulunamadı.",
            """{"ok":false,"reason":"self"}""" to "Kendi kodunu kullanamazsın.",
            """{"ok":false,"reason":"used"}""" to "Bu cihazda bir davet kodu zaten kullanıldı.",
            """{"ok":false,"reason":"expired"}""" to "Davet kodları kurulumdan sonraki 7 gün içinde kullanılır.",
            """{"ok":false,"reason":"error"}""" to "Bağlanılamadı, birazdan tekrar dene.",
            "<html>404</html>" to "Bağlanılamadı, birazdan tekrar dene.",
        )
        for ((body, message) in cases) {
            reply = body
            assertEquals(body, message, invites.claim("ABC234", "u", "d", now).message)
        }
    }

    @Test fun linksCarryTheCodeOnlyWhenThereIsOne() {
        val page = "https://enesseval.github.io/kelime/indir.html"
        assertEquals("$page?k=word&p=android", ShareTexts.link("word", code = null))
        assertEquals("$page?k=invite&r=ABC234&p=android", ShareTexts.link("invite", code = "ABC234"))
        assertTrue(InviteRules.shareText("ABC234").endsWith("ikimiz de 1 hafta Pro kazanalım: $page?k=invite&r=ABC234&p=android"))
    }

    @Test fun rewardStripOncePerNewFriend() {
        reply = codeReply(0, 0)
        invites.refresh("u")
        assertNull(invites.newReward())
        assertNull(InviteRules.statusLine(0, 0, false))
        // Not asked again within 6 hours.
        reply = codeReply(2, 2)
        invites.refresh("u")
        assertEquals(1, sent.size)
        now += InviteRules.STATUS_EVERY_MS
        invites.refresh("u")
        assertEquals(2, invites.newReward())
        assertEquals("2 arkadaşın katıldı · 2 hafta Pro kazandın", InviteRules.statusLine(2, 2, false))
        invites.rewardSeen()
        invites.refresh("u", force = true)
        assertNull(invites.newReward())
        // Signing in to an account with its own weeks shows nothing either.
        reply = codeReply(10, 10, capped = true)
        invites.refresh("account")
        assertNull(invites.newReward())
        assertEquals("10 arkadaş sınırına ulaştın, teşekkürler!", InviteRules.statusLine(10, 10, true))
    }
}
