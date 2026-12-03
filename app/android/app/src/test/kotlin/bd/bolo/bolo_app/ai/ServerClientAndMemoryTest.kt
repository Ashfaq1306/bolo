package bd.bolo.bolo_app.ai

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException
import java.net.SocketTimeoutException
import javax.crypto.KeyGenerator

private class FakeHttp(var response: HttpResponse = HttpResponse(200, "{}"), var throws: Exception? = null) : HttpTransport {
    val calls = mutableListOf<Triple<String, Map<String, String>, ByteArray?>>()
    override fun request(method: String, url: String, headers: Map<String, String>, body: ByteArray?, timeoutMs: Int): HttpResponse {
        calls += Triple("$method $url", headers, body)
        throws?.let { throw it }
        return response
    }
}

class BoloServerClientTest {
    private val http = FakeHttp()
    private val client = BoloServerClient("192.168.1.9:8765", "tok", http)

    @Test fun notConfiguredOrInsecureNeverCallsNetwork() {
        assertEquals(FailureKind.NOT_CONFIGURED, (BoloServerClient("", "t", http).health() as ServerResult.Failure).kind)
        assertEquals(FailureKind.NOT_CONFIGURED, (BoloServerClient("http://10.0.0.1", "", http).health() as ServerResult.Failure).kind)
        assertEquals(FailureKind.INSECURE_URL, (BoloServerClient("http://example.com", "t", http).health() as ServerResult.Failure).kind)
        assertTrue(http.calls.isEmpty())
    }

    @Test fun transcribeSendsMultipartWithToken() {
        http.response = HttpResponse(200, """{"text":"আমি আসছি","heard":"আমি আসছি","language":"bn","ai_used":false}""")
        val r = client.transcribe(Wav.encode(ByteArray(320)), "auto", "native", false, null) as ServerResult.Ok
        assertEquals("আমি আসছি", r.value.text)
        val (target, headers, body) = http.calls.single()
        assertEquals("POST http://192.168.1.9:8765/v1/transcribe", target)
        assertEquals("Bearer tok", headers["Authorization"])
        assertTrue(headers["Content-Type"]!!.startsWith("multipart/form-data; boundary="))
        val text = String(body!!, Charsets.ISO_8859_1)
        assertTrue(text.contains("name=\"audio\"; filename=\"dictation.wav\""))
        assertTrue(text.contains("name=\"language\"\r\n\r\nauto"))
    }

    @Test fun errorsAreMapped() {
        val cases = mapOf(
            HttpResponse(401, """{"detail":"no"}""") to FailureKind.UNAUTHORIZED,
            HttpResponse(503, """{"error":{"code":"llm_unavailable","message":"x"}}""") to FailureKind.LLM_UNAVAILABLE,
            HttpResponse(503, """{"error":{"code":"stt_unavailable"}}""") to FailureKind.STT_UNAVAILABLE,
            HttpResponse(422, """{"error":{"code":"sensitive"}}""") to FailureKind.SENSITIVE,
            HttpResponse(500, "oops") to FailureKind.SERVER_ERROR,
        )
        for ((response, kind) in cases) {
            http.response = response
            assertEquals(kind, (client.compose("grammar", "hello") as ServerResult.Failure).kind)
        }
        http.throws = SocketTimeoutException()
        assertEquals(FailureKind.TIMEOUT, (client.health() as ServerResult.Failure).kind)
        http.throws = IOException("refused")
        assertEquals(FailureKind.UNREACHABLE, (client.health() as ServerResult.Failure).kind)
    }

    @Test fun sensitiveTextNeverLeavesThePhone() {
        assertEquals(FailureKind.SENSITIVE, (client.compose("grammar", "my password is abc") as ServerResult.Failure).kind)
        val chat = listOf(ChatMessage("Bank", "Your OTP is 123456", false))
        assertEquals(FailureKind.SENSITIVE, (client.replies(chat, null) as ServerResult.Failure).kind)
        assertTrue(http.calls.isEmpty())
    }

    @Test fun repliesParsedAndFiltered() {
        http.response = HttpResponse(200, """{"replies":["Ji ammu","", "code is 554433"]}""")
        val r = client.replies(listOf(ChatMessage("Ammu", "kokhon ashbi?", false)), JSONObject().put("style", "warm")) as ServerResult.Ok
        assertEquals(listOf("Ji ammu"), r.value)
        val body = JSONObject(String(http.calls.single().third!!))
        assertEquals("warm", body.getJSONObject("profile").getString("style"))
        assertEquals("Ammu", body.getJSONArray("messages").getJSONObject(0).getString("sender"))
    }
}

class ConversationMemoryTest {
    @get:Rule val tmp = TemporaryFolder()

    private val key = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
    private var now = 10 * 86_400_000L
    private fun memory(file: File = File(tmp.root, "m.bin")) =
        ConversationMemory(file, AesGcmCrypto { key }, now = { now }, maxPerConversation = 3, maxConversations = 2)

    @Test fun encryptedOnDisk() {
        val file = File(tmp.root, "m.bin")
        memory(file).append("w|ammu", "Ammu", false, listOf(ChatMessage("Ammu", "kokhon ashbi?", false, now)), 7)
        val raw = String(file.readBytes(), Charsets.ISO_8859_1)
        assertFalse(raw.contains("kokhon") || raw.contains("Ammu"))
        assertEquals("kokhon ashbi?", memory(file).get("w|ammu", 7)!!.messages.single().text)
    }

    @Test fun neverStoresSensitiveAndDeduplicates() {
        val m = memory()
        val msg = ChatMessage("Ammu", "hi", false, now)
        assertEquals(1, m.append("k", "Ammu", false, listOf(msg, ChatMessage("Bank", "OTP 123456", false, now)), 7))
        assertEquals(0, m.append("k", "Ammu", false, listOf(msg), 7))
        assertEquals(1, m.get("k", 7)!!.messages.size)
    }

    @Test fun capsAndRetention() {
        val m = memory()
        m.append("k", "A", false, (1..5).map { ChatMessage("A", "m$it", false, now + it) }, 7)
        assertEquals(listOf("m3", "m4", "m5"), m.get("k", 7)!!.messages.map { it.text })
        now += 8 * 86_400_000L // eight days later
        assertNull(m.get("k", 7))
    }

    @Test fun oldestConversationDropped() {
        val m = memory()
        m.append("a", "A", false, listOf(ChatMessage("A", "1", false, now)), 7); now += 1
        m.append("b", "B", false, listOf(ChatMessage("B", "2", false, now)), 7); now += 1
        m.append("c", "C", false, listOf(ChatMessage("C", "3", false, now)), 7)
        assertEquals(setOf("b", "c"), m.list(7).map { it.key }.toSet())
    }

    @Test fun deleteOneAndAll() {
        val file = File(tmp.root, "m.bin")
        val m = memory(file)
        m.append("a", "A", false, listOf(ChatMessage("A", "1", false, now)), 7)
        m.append("b", "B", true, listOf(ChatMessage("B", "2", false, now)), 7)
        m.delete("a")
        assertNull(m.get("a", 7))
        assertNotNull(m.get("b", 7))
        m.deleteAll()
        assertFalse(file.exists())
    }

    @Test fun wrongKeyMeansDeleted() {
        val file = File(tmp.root, "m.bin")
        memory(file).append("a", "A", false, listOf(ChatMessage("A", "1", false, now)), 7)
        val other = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
        val m2 = ConversationMemory(file, AesGcmCrypto { other }, now = { now })
        assertTrue(m2.list(7).isEmpty())
        assertFalse(file.exists())
    }
}
