package bd.bolo.bolo_app.ai

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import java.io.File

/**
 * The phone's real HTTP client against a running PC server (server/, `bolo-server serve`).
 * Skipped unless BOLO_LIVE_URL and BOLO_LIVE_TOKEN are set; BOLO_LIVE_WAV is optional
 * (a 16 kHz WAV with speech). Run from app/android:
 *   BOLO_LIVE_URL=http://127.0.0.1:8765 BOLO_LIVE_TOKEN=... ./gradlew :app:testDebugUnitTest --no-daemon \
 *     --tests '*LiveServerIntegrationTest*'
 */
class LiveServerIntegrationTest {
    private val url = System.getenv("BOLO_LIVE_URL").orEmpty()
    private val token = System.getenv("BOLO_LIVE_TOKEN").orEmpty()

    private fun client(t: String = token) = BoloServerClient(url, t)

    @Test fun healthWithAndWithoutToken() {
        assumeTrue(url.isNotEmpty() && token.isNotEmpty())
        val ok = client().health()
        assertTrue("health: $ok", ok is ServerResult.Ok)
        val bad = client("wrong-token").health()
        assertEquals(FailureKind.UNAUTHORIZED, (bad as ServerResult.Failure).kind)
    }

    @Test fun transcribesARealRecording() {
        val wav = System.getenv("BOLO_LIVE_WAV")?.let(::File)
        assumeTrue(url.isNotEmpty() && token.isNotEmpty() && wav != null && wav.exists())
        val result = client().transcribe(wav!!.readBytes(), "auto", "native", false, null)
        assertTrue("transcribe: $result", result is ServerResult.Ok)
        val voice = (result as ServerResult.Ok).value
        println("LIVE transcript language=${voice.language} aiUsed=${voice.aiUsed} chars=${voice.text.length}")
        assertTrue(voice.text.isNotBlank())
        assertTrue(voice.language in setOf("bn", "en"))
        assertTrue(!voice.aiUsed) // exact dictation never goes through the LLM
    }

    @Test fun composeEitherWorksOrSaysTheModelIsMissing() {
        assumeTrue(url.isNotEmpty() && token.isNotEmpty())
        val result = client().compose("grammar", "i has went to market yesterday")
        when (result) {
            is ServerResult.Ok -> assertTrue(result.value.isNotBlank())
            is ServerResult.Failure -> assertEquals(FailureKind.LLM_UNAVAILABLE, result.kind)
        }
        // Sensitive text is refused on the phone, before any request.
        assertEquals(FailureKind.SENSITIVE, (client().compose("grammar", "my OTP is 123456") as ServerResult.Failure).kind)
    }
}
