package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.ContentImporter
import com.enesseval.kilitkelime.core.learning.ListImport
import com.enesseval.kilitkelime.core.learning.UserListException
import com.enesseval.kilitkelime.core.learning.UserLists
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

class ListImportTest {
    private fun db() = TestSupport.bundled(Preferences(level = CEFRLevel.A1, enabledDecks = listOf(DeckID.A1)))

    @Test fun splitsAtTheFirstSeparatorAndDropsNumbering() {
        val text = "1. abandon - terk etmek\n2) bold\tcesur\n- calm: sakin; dingin\n• dim = loş\neager – istekli\nfair — adil, güzel\n\n  well-known  \ngoal;amaç"
        assertEquals(
            listOf(
                "abandon" to "terk etmek", "bold" to "cesur", "calm" to "sakin; dingin", "dim" to "loş",
                "eager" to "istekli", "fair" to "adil, güzel", "well-known" to "", "goal" to "amaç",
            ),
            ListImport.parse(text).map { it.word to it.meaning },
        )
    }

    @Test fun countsRepeatsOnceAndKeepsTheLimits() {
        assertEquals(listOf("Apple"), ListImport.parse("Apple - elma\n\napple - elma\n APPLE ").map { it.word })
        assertEquals(200, ListImport.parse((1..250).joinToString("\n\n") { "word$it - x" }).size)
        assertEquals(listOf("a".repeat(40)), ListImport.parse("a".repeat(40) + "\n" + "b".repeat(41)).map { it.word })
    }

    @Test fun readsCsvWithQuotesAndHeader() {
        assertEquals("gate - kapı, geçit\nsay \"hi\" - selam\nalone", ListImport.csvToText("\uFEFFWord,Meaning\r\ngate,\"kapı, geçit\"\r\n\"say \"\"hi\"\"\",selam,extra\r\nalone,\r\n"))
        assertEquals("gate - kapı\nmap - harita", ListImport.csvToText("kelime;anlam\ngate;kapı\nmap;harita"))
    }

    @Test fun matchesAppCardsAndSkipsUnknownWordsWithoutAMeaning() {
        val db = db()
        for (level in listOf(CEFRLevel.A2, CEFRLevel.C1)) {
            ContentImporter.insert(Card("t-$level", "zorble", PartOfSpeech.NOUN, level, listOf("deneme"), "", ""), db)
        }
        val index = ListImport.index(db)
        val preview = ListImport.preview("ZORBLE - yok sayılır\nqwxz\nflumph - uçan şey, balon, top, dört\ntwo words - iki, ,\nvrr - ,", CEFRLevel.B2, index)
        assertEquals("t-C1", preview.entries[0].card?.id)
        assertEquals("t-A2", ListImport.preview("zorble", CEFRLevel.A1, index).entries[0].card?.id)
        assertEquals(listOf("qwxz", "vrr"), preview.skipped)
        assertEquals(Triple(3, 1, 2), Triple(preview.count, preview.matched, preview.custom))

        val list = ListImport.create("  ", preview, CEFRLevel.B2, false, db)
        assertEquals(ListImport.DEFAULT_TITLE, list.title)
        val cards = UserLists.cards(list.id, db)
        assertEquals(listOf("zorble", "flumph", "two words"), cards.map { it.word })
        assertEquals(listOf("deneme"), cards[0].tr)
        assertTrue(cards[1].id.startsWith(UserLists.CUSTOM_PREFIX))
        assertEquals(listOf("uçan şey", "balon", "top"), cards[1].tr)
        assertEquals(PartOfSpeech.PHRASE, cards[2].pos)
        assertTrue(!list.imported && list.enabled)

        try {
            ListImport.create("İkinci", preview, CEFRLevel.B2, false, db)
            fail("free limit")
        } catch (e: UserListException) {
            assertEquals(UserListException.Reason.LIMIT_REACHED, e.reason)
        }
    }
}
