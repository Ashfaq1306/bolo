package bd.bolo.bolo_app.ai

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SensitiveTextTest {
    @Test fun detectsSecrets() {
        listOf(
            "Your OTP is 482913. Do not share it.",
            "আপনার ওটিপি ৪৮২৯১৩",
            "Use code 5531 to log in",
            "৪৮২৯১৩ আপনার কোড",
            "my password is hunter2",
            "card 4111 1111 1111 1111",
            "bKash PIN 1234",
        ).forEach { assertTrue(it, SensitiveText.isSensitive(it)) }
    }

    @Test fun ordinaryTextPasses() {
        listOf(
            "kal 10 tay meeting ache",
            "আমি ৫০০ টাকা পাঠিয়েছি",
            "I'll be there by 5:30",
            "Order #12345678 shipped",
            "",
        ).forEach { assertFalse(it, SensitiveText.isSensitive(it)) }
    }

    @Test fun banglaDigits() = assertEquals("482913 ok", BanglaDigits.toAscii("৪৮২৯১৩ ok"))
}

class SecureFieldPolicyTest {
    private fun eval(type: Int, ime: Int = 0, hint: String? = null, pkg: String? = "com.example", stopped: Boolean = false) =
        SecureFieldPolicy.evaluate(type, ime, hint, null, pkg, SecureFieldPolicy.DEFAULT_PRIVATE_APPS, stopped)

    private val text = 0x1

    @Test fun plainTextAllowsEverything() {
        val d = eval(text)
        assertTrue(d.allowVoice && d.allowAi && d.allowReadText)
        assertFalse(d.secure)
    }

    @Test fun passwordVariantsBlocked() {
        for (variation in listOf(0x80, 0x90, 0xe0)) {
            val d = eval(text or variation)
            assertEquals(SecureFieldPolicy.Reason.PASSWORD, d.reason)
            assertFalse(d.allowVoice || d.allowAi || d.allowReadText)
        }
    }

    @Test fun numericPinBlocked() = assertEquals(SecureFieldPolicy.Reason.PIN, eval(0x2 or 0x10).reason)

    @Test fun otpHintBlocked() {
        assertEquals(SecureFieldPolicy.Reason.SECRET_HINT, eval(0x2, hint = "Enter OTP").reason)
        assertEquals(SecureFieldPolicy.Reason.SECRET_HINT, eval(text, hint = "পাসওয়ার্ড দিন").reason)
        assertFalse(eval(text, hint = "Type a message").secure)
    }

    @Test fun privateAppBlocked() =
        assertEquals(SecureFieldPolicy.Reason.PRIVATE_APP, eval(text, pkg = "com.bKash.customerapp").reason)

    @Test fun stopWins() = assertEquals(SecureFieldPolicy.Reason.STOPPED, eval(text, stopped = true).reason)

    @Test fun incognitoFlagNoted() {
        val d = eval(text, ime = SecureFieldPolicy.IME_FLAG_NO_PERSONALIZED_LEARNING)
        assertTrue(d.incognito && d.allowVoice)
    }
}

class ServerUrlTest {
    @Test fun normalizes() {
        assertEquals("http://192.168.0.5:8765", ServerUrl.normalize(" 192.168.0.5:8765/ "))
        assertNull(ServerUrl.normalize(""))
        assertNull(ServerUrl.normalize("ftp://x"))
    }

    @Test fun httpOnlyOnPrivateNetworks() {
        for (ok in listOf("http://192.168.1.4:8765", "http://10.0.0.2", "http://172.20.1.1", "http://100.101.2.3",
            "http://my-pc.local:8765", "http://pc.tailnet.ts.net", "https://example.com", "http://localhost:1")) {
            assertTrue(ok, ServerUrl.isAllowed(ok))
        }
        for (bad in listOf("http://example.com", "http://8.8.8.8", "http://172.32.0.1", "http://100.200.0.1", "javascript:x")) {
            assertFalse(bad, ServerUrl.isAllowed(bad))
        }
    }
}

class AudioTest {
    @Test fun wavHeader() {
        val wav = Wav.encode(ByteArray(3200))
        assertEquals(44 + 3200, wav.size)
        assertEquals("RIFF", String(wav, 0, 4))
        assertEquals("WAVE", String(wav, 8, 4))
        assertEquals(16_000, (wav[24].toInt() and 0xff) or ((wav[25].toInt() and 0xff) shl 8))
    }

    private fun frame(amplitude: Int, ms: Int = 20): ByteArray {
        val n = 16 * ms
        val out = ByteArray(n * 2)
        for (i in 0 until n) {
            val v = if (i % 2 == 0) amplitude else -amplitude
            out[2 * i] = v.toByte(); out[2 * i + 1] = (v shr 8).toByte()
        }
        return out
    }

    @Test fun endsAfterSilenceFollowingSpeech() {
        val d = SilenceDetector(silenceMs = 400)
        repeat(10) { assertEquals(SilenceDetector.State.WAITING, d.feed(frame(30))) } // quiet room
        repeat(10) { d.feed(frame(8000)) }
        assertTrue(d.heardSpeech)
        var state = SilenceDetector.State.SPEAKING
        repeat(25) { state = d.feed(frame(30)) }
        assertEquals(SilenceDetector.State.DONE_SILENCE, state)
    }

    @Test fun givesUpWhenNobodySpeaks() {
        val d = SilenceDetector(initialTimeoutMs = 500)
        var state = SilenceDetector.State.WAITING
        repeat(30) { state = d.feed(frame(20)) }
        assertEquals(SilenceDetector.State.DONE_NO_SPEECH, state)
    }

    @Test fun noisyRoomIsNotSpeech() {
        val d = SilenceDetector()
        repeat(20) { d.feed(frame(1200)) } // steady fan noise, calibrated as the floor
        assertFalse(d.heardSpeech)
    }

    @Test fun softSpeechIsStillSentToWhisper() {
        val d = SilenceDetector(initialTimeoutMs = 600)
        repeat(10) { d.feed(frame(30)) } // quiet room
        repeat(20) { d.feed(frame(200)) } // soft/distant voice, below the speech threshold
        assertFalse(d.heardSpeech)
        assertTrue(d.maybeSpeech)
        val silent = SilenceDetector()
        repeat(30) { silent.feed(frame(30)) }
        assertFalse(silent.maybeSpeech)
    }

    @Test fun stopsAtMax() {
        val d = SilenceDetector(maxMs = 200)
        var state = SilenceDetector.State.WAITING
        repeat(10) { state = d.feed(frame(8000)) }
        assertEquals(SilenceDetector.State.DONE_MAX, state)
    }
}

class PersonalizationTest {
    private val contacts = JSONArray()
        .put(JSONObject().put("name", "Ammu").put("relationship", "mother").put("tone", "respectful").put("language", "bn"))
        .put(JSONObject().put("name", "Office Group").put("excluded", true))

    @Test fun findsContactLoosely() {
        assertEquals("mother", Personalization.findContact(contacts, " ammu ")?.optString("relationship"))
        assertNull(Personalization.findContact(contacts, "Abbu"))
    }

    @Test fun exclusion() {
        assertTrue(Personalization.isExcluded(contacts, "office group"))
        assertFalse(Personalization.isExcluded(contacts, "Ammu"))
    }

    @Test fun requestProfileMergesContact() {
        val profile = JSONObject().put("style", "short").put("instructions", " ").put("secret", "x")
        val out = Personalization.requestProfile(profile, contacts, "Ammu")
        assertEquals("short", out.getString("style"))
        assertFalse(out.has("instructions") || out.has("secret"))
        assertEquals("respectful", out.getJSONObject("contact").getString("tone"))
        assertFalse(Personalization.requestProfile(profile, contacts, null).has("contact"))
    }
}
