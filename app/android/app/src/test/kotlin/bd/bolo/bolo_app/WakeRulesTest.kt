package bd.bolo.bolo_app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WakeRulesTest {
    private fun heard(vararg w: Pair<String, Double>) = w.map { HeardWord(it.first, it.second) }
    private fun wakes(vararg w: Pair<String, Double>) = WakePhrase.matches(heard(*w), "bolo", 0.6)

    @Test fun `hey bolo on its own wakes Bolo`() {
        assertTrue(wakes("hey" to 1.0, "bolo" to 0.9))
        assertTrue(WakePhrase.matches(heard("hey" to 1.0, "mina" to 1.0), "Mina", 0.6))
        assertTrue(WakePhrase.matches(heard("hey" to 1.0, "bolo" to 1.0), "Hey Bolo", 0.6))
    }

    // What the recogniser really returned for these sentences (docs/37).
    @Test fun `ordinary Bangla does not`() {
        assertFalse("ভালো", wakes("bolo" to 1.0))
        assertFalse("ভালো আছি", wakes("bolo" to 1.0, "are" to 0.52))
        assertFalse("কী হয়েছে বলো তো", wakes("okay" to 1.0, "bolo" to 1.0, "to" to 0.58))
        assertFalse("হ্যালো কে বলছেন", wakes("hello" to 0.93, "okay" to 1.0, "bolo" to 0.88, "okay" to 0.67))
        assertFalse("part of a sentence", wakes("hey" to 1.0, "bolo" to 1.0, "to" to 0.9))
    }

    @Test fun `an unsure or empty result does not`() {
        assertFalse(wakes("hey" to 0.4, "bolo" to 1.0))
        assertFalse(wakes("hey" to 1.0, "bolo" to 0.59))
        assertFalse(wakes())
        assertFalse(WakePhrase.matches(emptyList(), " ", 0.6))
    }

    @Test fun `the call is shown as it must be said`() {
        assertEquals("Hey Bolo", WakePhrase.shown("Bolo"))
        assertEquals("Hey Bolo", WakePhrase.shown("Hey Bolo"))
    }

    @Test fun `another recording takes the microphone`() {
        assertFalse(MicUse.others(emptyList(), listenerRecording = false))
        assertFalse(MicUse.others(listOf(6), listenerRecording = true))
        assertTrue(MicUse.others(listOf(6, 1), listenerRecording = true))
        assertTrue(MicUse.others(listOf(1), listenerRecording = false))
        assertFalse("system hotword", MicUse.others(listOf(1999, 6), listenerRecording = true))
    }

    @Test fun `a ticket works once and can't be guessed`() {
        val t = WakeTicket.issue()
        assertFalse(WakeTicket.redeem(null))
        assertFalse(WakeTicket.redeem("true"))
        assertTrue(WakeTicket.redeem(t))
        assertFalse("reopened from Recents", WakeTicket.redeem(t))
    }
}
