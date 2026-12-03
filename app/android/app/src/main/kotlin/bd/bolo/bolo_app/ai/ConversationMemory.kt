package bd.bolo.bolo_app.ai

import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Encrypted, local-only memory of recent chat messages, so reply suggestions can see a
 * little context. Rules:
 * - one AES-GCM encrypted file in app-private storage (Keystore key);
 * - messages older than the retention period are dropped on every read and write;
 * - at most [maxPerConversation] messages per chat and [maxConversations] chats;
 * - sensitive messages (OTP, passwords, cards) and excluded contacts are never stored;
 * - the user can delete one chat or everything at any time; deleting removes the file.
 * Nothing here is synced or backed up (android:allowBackup="false").
 */
class ConversationMemory(
    private val file: File,
    private val crypto: Crypto,
    private val now: () -> Long = System::currentTimeMillis,
    private val maxPerConversation: Int = 40,
    private val maxConversations: Int = 50,
) {
    data class Conversation(val key: String, val title: String, val isGroup: Boolean, val messages: List<ChatMessage>)

    private val lock = Any()

    fun append(key: String, title: String, isGroup: Boolean, messages: List<ChatMessage>, retentionDays: Int): Int = synchronized(lock) {
        val clean = messages.filter { it.text.isNotBlank() && !SensitiveText.isSensitive(it.text) }
        if (clean.isEmpty()) return 0
        val root = load(retentionDays)
        val convs = root.optJSONObject("c") ?: JSONObject().also { root.put("c", it) }
        val conv = convs.optJSONObject(key) ?: JSONObject().put("m", JSONArray())
        conv.put("t", title).put("g", isGroup).put("u", now())
        val list = conv.getJSONArray("m")
        val seen = (0 until list.length()).map { list.getJSONObject(it) }
            .map { "${it.optString("s")}|${it.optString("x")}|${it.optLong("w")}" }.toMutableSet()
        var added = 0
        for (m in clean) {
            val time = if (m.time > 0) m.time else now()
            val id = "${m.sender}|${m.text}|$time"
            if (id in seen) continue
            seen += id
            list.put(JSONObject().put("s", m.sender).put("x", m.text).put("me", m.fromMe).put("w", time))
            added++
        }
        while (list.length() > maxPerConversation) list.remove(0)
        convs.put(key, conv)
        trimConversations(convs)
        save(root)
        added
    }

    fun get(key: String, retentionDays: Int): Conversation? = synchronized(lock) {
        val conv = load(retentionDays).optJSONObject("c")?.optJSONObject(key) ?: return null
        toConversation(key, conv)
    }

    fun list(retentionDays: Int): List<Conversation> = synchronized(lock) {
        val convs = load(retentionDays).optJSONObject("c") ?: return emptyList()
        convs.keys().asSequence().mapNotNull { k -> convs.optJSONObject(k)?.let { toConversation(k, it) } }
            .sortedByDescending { c -> c.messages.maxOfOrNull { it.time } ?: 0L }.toList()
    }

    fun delete(key: String) = synchronized(lock) {
        val root = load(Int.MAX_VALUE)
        root.optJSONObject("c")?.remove(key)
        save(root)
    }

    fun deleteAll() = synchronized(lock) {
        if (file.exists()) file.delete()
    }

    /** Drop expired messages now (also happens on every read/write). */
    fun purge(retentionDays: Int) = synchronized(lock) { save(load(retentionDays)) }

    private fun toConversation(key: String, conv: JSONObject): Conversation {
        val list = conv.optJSONArray("m") ?: JSONArray()
        val msgs = (0 until list.length()).map { list.getJSONObject(it) }.map {
            ChatMessage(it.optString("s"), it.optString("x"), it.optBoolean("me"), it.optLong("w"))
        }
        return Conversation(key, conv.optString("t"), conv.optBoolean("g"), msgs)
    }

    private fun trimConversations(convs: JSONObject) {
        val keys = convs.keys().asSequence().toList()
        if (keys.size <= maxConversations) return
        keys.sortedBy { convs.optJSONObject(it)?.optLong("u") ?: 0L }
            .take(keys.size - maxConversations).forEach { convs.remove(it) }
    }

    private fun load(retentionDays: Int): JSONObject {
        if (!file.exists()) return JSONObject()
        val root = try {
            JSONObject(String(crypto.decrypt(file.readBytes()), Charsets.UTF_8))
        } catch (e: Exception) {
            file.delete() // unreadable (key lost or file damaged): treat as deleted
            return JSONObject()
        }
        if (retentionDays == Int.MAX_VALUE) return root
        val cutoff = now() - retentionDays * 86_400_000L
        val convs = root.optJSONObject("c") ?: return root
        for (k in convs.keys().asSequence().toList()) {
            val conv = convs.optJSONObject(k) ?: continue
            val list = conv.optJSONArray("m") ?: JSONArray()
            val kept = JSONArray()
            for (i in 0 until list.length()) {
                val m = list.getJSONObject(i)
                if (m.optLong("w") >= cutoff) kept.put(m)
            }
            if (kept.length() == 0) convs.remove(k) else conv.put("m", kept)
        }
        return root
    }

    private fun save(root: JSONObject) {
        val convs = root.optJSONObject("c")
        if (convs == null || convs.length() == 0) {
            if (file.exists()) file.delete()
            return
        }
        val tmp = File(file.parentFile, file.name + ".tmp")
        tmp.writeBytes(crypto.encrypt(root.toString().toByteArray(Charsets.UTF_8)))
        if (!tmp.renameTo(file)) {
            file.delete()
            tmp.renameTo(file)
        }
    }
}
