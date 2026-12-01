package bd.bolo.bolo_app.ai

import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.InetAddress
import java.net.SocketTimeoutException
import java.net.URI
import java.net.URL
import java.util.UUID

/** What went wrong, in terms the keyboard can explain to the user. */
enum class FailureKind {
    NOT_CONFIGURED, INSECURE_URL, UNREACHABLE, TIMEOUT, UNAUTHORIZED, STT_UNAVAILABLE,
    LLM_UNAVAILABLE, SENSITIVE, NO_TEXT, BAD_REQUEST, SERVER_ERROR,
}

sealed class ServerResult<out T> {
    data class Ok<T>(val value: T) : ServerResult<T>()
    data class Failure(val kind: FailureKind, val message: String = "") : ServerResult<Nothing>()
}

data class VoiceResult(
    val text: String,
    val heard: String,
    val language: String,
    val aiUsed: Boolean,
    val sensitive: Boolean = false,
)

data class HttpResponse(val code: Int, val body: String)

/** The network boundary, swapped for a fake in unit tests. */
interface HttpTransport {
    @Throws(IOException::class)
    fun request(method: String, url: String, headers: Map<String, String>, body: ByteArray?, timeoutMs: Int): HttpResponse
}

class UrlConnectionTransport : HttpTransport {
    override fun request(method: String, url: String, headers: Map<String, String>, body: ByteArray?, timeoutMs: Int): HttpResponse {
        val conn = URL(url).openConnection() as HttpURLConnection
        try {
            conn.requestMethod = method
            conn.connectTimeout = 4_000
            conn.readTimeout = timeoutMs
            conn.useCaches = false
            headers.forEach { (k, v) -> conn.setRequestProperty(k, v) }
            if (body != null) {
                conn.doOutput = true
                conn.setFixedLengthStreamingMode(body.size)
                conn.outputStream.use { it.write(body) }
            }
            val code = conn.responseCode
            val stream = if (code >= 400) conn.errorStream else conn.inputStream
            val text = stream?.use { it.readBytes().toString(Charsets.UTF_8) } ?: ""
            return HttpResponse(code, text)
        } finally {
            conn.disconnect()
        }
    }
}

/**
 * Plain HTTP is allowed only to addresses on the user's own network (home Wi-Fi, USB
 * tethering, Tailscale/WireGuard ranges); anything else must be HTTPS.
 */
object ServerUrl {
    fun normalize(raw: String): String? {
        var url = raw.trim().trimEnd('/')
        if (url.isEmpty()) return null
        if (!url.contains("://")) url = "http://$url"
        val uri = try { URI(url) } catch (e: Exception) { return null }
        if (uri.host.isNullOrEmpty() || uri.scheme !in setOf("http", "https")) return null
        return url
    }

    fun isAllowed(url: String): Boolean {
        val uri = try { URI(url) } catch (e: Exception) { return false }
        if (uri.scheme == "https") return true
        if (uri.scheme != "http") return false
        val host = uri.host ?: return false
        return isPrivateHost(host)
    }

    fun isPrivateHost(host: String): Boolean {
        val h = host.lowercase().trim('[', ']')
        if (h == "localhost" || h.endsWith(".local") || h.endsWith(".lan") || h.endsWith(".home.arpa") ||
            h.endsWith(".ts.net")
        ) return true
        val parts = h.split(".")
        if (parts.size == 4 && parts.all { it.toIntOrNull() in 0..255 }) {
            val (a, b) = parts[0].toInt() to parts[1].toInt()
            return a == 10 || a == 127 || (a == 172 && b in 16..31) || (a == 192 && b == 168) ||
                (a == 100 && b in 64..127) || (a == 169 && b == 254)
        }
        if (h.contains(":")) { // IPv6 literal: loopback, unique-local fc00::/7, link-local fe80::/10
            return try {
                val addr = InetAddress.getByName(h)
                addr.isLoopbackAddress || addr.isLinkLocalAddress || addr.isSiteLocalAddress ||
                    (addr.address[0].toInt() and 0xfe) == 0xfc
            } catch (e: Exception) {
                false
            }
        }
        return false
    }
}

class BoloServerClient(
    baseUrl: String,
    private val token: String,
    private val http: HttpTransport = UrlConnectionTransport(),
) {
    private val base = ServerUrl.normalize(baseUrl)

    private fun precheck(): ServerResult.Failure? = when {
        base == null || token.isBlank() -> ServerResult.Failure(FailureKind.NOT_CONFIGURED)
        !ServerUrl.isAllowed(base) -> ServerResult.Failure(FailureKind.INSECURE_URL)
        else -> null
    }

    fun health(): ServerResult<JSONObject> = call("GET", "/v1/health", null, null, 6_000) { it }

    fun transcribe(wav: ByteArray, language: String, script: String, cleanup: Boolean, profile: JSONObject?): ServerResult<VoiceResult> {
        val form = Multipart()
            .file("audio", "dictation.wav", "audio/wav", wav)
            .field("language", language)
            .field("script", script)
            .field("cleanup", cleanup.toString())
            .field("profile", profile?.toString() ?: "")
        return call("POST", "/v1/transcribe", form.body(), form.contentType, 60_000) {
            VoiceResult(it.optString("text"), it.optString("heard"), it.optString("language"),
                it.optBoolean("ai_used"), it.optBoolean("sensitive"))
        }
    }

    fun voice(wav: ByteArray, task: String, language: String, targetLanguage: String, fieldText: String, profile: JSONObject?): ServerResult<VoiceResult> {
        val form = Multipart()
            .file("audio", "voice.wav", "audio/wav", wav)
            .field("task", task)
            .field("language", language)
            .field("target_language", targetLanguage)
            .field("field_text", fieldText)
            .field("profile", profile?.toString() ?: "")
        return call("POST", "/v1/voice", form.body(), form.contentType, 120_000) {
            VoiceResult(it.optString("text"), it.optString("heard"), it.optString("language"), it.optBoolean("ai_used"))
        }
    }

    fun compose(task: String, text: String, targetLanguage: String = "", instruction: String = "", profile: JSONObject? = null): ServerResult<String> {
        if (SensitiveText.isSensitive(text) || SensitiveText.isSensitive(instruction)) {
            return ServerResult.Failure(FailureKind.SENSITIVE)
        }
        val body = JSONObject()
            .put("task", task).put("text", text).put("instruction", instruction)
            .put("target_language", targetLanguage)
        if (profile != null) body.put("profile", profile)
        return call("POST", "/v1/compose", body.toString().toByteArray(), "application/json", 120_000) {
            it.optString("text")
        }
    }

    fun replies(messages: List<ChatMessage>, profile: JSONObject?, count: Int = 3, language: String = "", intent: String = ""): ServerResult<List<String>> {
        if (messages.any { SensitiveText.isSensitive(it.text) }) return ServerResult.Failure(FailureKind.SENSITIVE)
        val arr = JSONArray()
        messages.takeLast(12).forEach {
            arr.put(JSONObject().put("sender", it.sender).put("text", it.text).put("from_me", it.fromMe))
        }
        val body = JSONObject().put("messages", arr).put("count", count).put("language", language).put("intent", intent)
        if (profile != null) body.put("profile", profile)
        return call("POST", "/v1/replies", body.toString().toByteArray(), "application/json", 120_000) { json ->
            val list = json.optJSONArray("replies") ?: JSONArray()
            (0 until list.length()).map { list.optString(it) }.filter { it.isNotBlank() && !SensitiveText.isSensitive(it) }
        }
    }

    private fun <T> call(
        method: String,
        path: String,
        body: ByteArray?,
        contentType: String?,
        timeoutMs: Int,
        parse: (JSONObject) -> T,
    ): ServerResult<T> {
        precheck()?.let { return it }
        val headers = mutableMapOf("Authorization" to "Bearer $token", "Accept" to "application/json")
        if (contentType != null) headers["Content-Type"] = contentType
        val response = try {
            http.request(method, base + path, headers, body, timeoutMs)
        } catch (e: SocketTimeoutException) {
            return ServerResult.Failure(FailureKind.TIMEOUT)
        } catch (e: IOException) {
            return ServerResult.Failure(FailureKind.UNREACHABLE)
        } catch (e: SecurityException) { // cleartext blocked, no INTERNET permission
            return ServerResult.Failure(FailureKind.UNREACHABLE)
        }
        val json = try { JSONObject(response.body.ifBlank { "{}" }) } catch (e: Exception) { JSONObject() }
        if (response.code in 200..299) {
            return try {
                ServerResult.Ok(parse(json))
            } catch (e: Exception) {
                ServerResult.Failure(FailureKind.SERVER_ERROR, "unexpected reply")
            }
        }
        val error = json.optJSONObject("error")
        val code = error?.optString("code") ?: ""
        val message = error?.optString("message") ?: json.optString("detail")
        val kind = when {
            response.code == 401 -> FailureKind.UNAUTHORIZED
            code == "stt_unavailable" -> FailureKind.STT_UNAVAILABLE
            code == "llm_unavailable" -> FailureKind.LLM_UNAVAILABLE
            code == "sensitive" -> FailureKind.SENSITIVE
            code == "no_text" -> FailureKind.NO_TEXT
            response.code in 400..499 -> FailureKind.BAD_REQUEST
            else -> FailureKind.SERVER_ERROR
        }
        return ServerResult.Failure(kind, message)
    }
}

data class ChatMessage(val sender: String, val text: String, val fromMe: Boolean, val time: Long = 0L)

/** Minimal multipart/form-data writer (no extra library). */
class Multipart {
    private val boundary = "bolo-" + UUID.randomUUID().toString().replace("-", "")
    private val out = ByteArrayOutputStream()
    val contentType get() = "multipart/form-data; boundary=$boundary"

    fun field(name: String, value: String) = apply {
        out.write("--$boundary\r\nContent-Disposition: form-data; name=\"$name\"\r\n\r\n".toByteArray())
        out.write(value.toByteArray(Charsets.UTF_8))
        out.write("\r\n".toByteArray())
    }

    fun file(name: String, filename: String, type: String, data: ByteArray) = apply {
        out.write("--$boundary\r\nContent-Disposition: form-data; name=\"$name\"; filename=\"$filename\"\r\nContent-Type: $type\r\n\r\n".toByteArray())
        out.write(data)
        out.write("\r\n".toByteArray())
    }

    fun body(): ByteArray = out.toByteArray() + "--$boundary--\r\n".toByteArray()
}
