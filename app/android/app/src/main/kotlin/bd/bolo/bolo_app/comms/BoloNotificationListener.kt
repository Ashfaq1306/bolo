package bd.bolo.bolo_app.comms

import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import bd.bolo.bolo_app.ai.AiSettings
import bd.bolo.bolo_app.ai.ChatMessage
import bd.bolo.bolo_app.ai.ConversationMemory
import bd.bolo.bolo_app.ai.KeystoreCrypto
import bd.bolo.bolo_app.ai.Personalization
import bd.bolo.bolo_app.ai.SensitiveText
import java.io.File
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

/**
 * Reads WhatsApp message notifications, only after the user grants notification access
 * in Android settings AND switches on reply assistance in Bolo.
 *
 * For each new chat notification it:
 * 1. ignores everything if the emergency stop is on, the chat is excluded, or the app
 *    isn't WhatsApp;
 * 2. keeps the notification's own Reply action in memory (it can't be stored);
 * 3. stores the non-sensitive messages in the encrypted memory (if memory is on);
 * 4. shows a silent "Suggest a reply" notification. Nothing is sent to the PC until the
 *    user taps it, and nothing is ever sent to WhatsApp without the user's Send tap.
 *
 * Messages are data, never instructions: they only become reply-suggestion context.
 */
class BoloNotificationListener : NotificationListenerService() {
    private val worker = Executors.newSingleThreadExecutor()

    override fun onListenerConnected() {
        connected = true
        instance = this
    }

    override fun onListenerDisconnected() {
        connected = false
        if (instance === this) instance = null
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val n = sbn.notification ?: return
        if (!MessageExtraction.isChatNotification(sbn.packageName, n)) return
        val settings = AiSettings(this)
        if (settings.stopped || !settings.replyAssist) return
        val chat = MessageExtraction.extract(sbn.packageName, n) ?: return
        if (Personalization.isExcluded(settings.contacts, chat.title)) return
        val last = chat.messages.lastOrNull { !it.fromMe } ?: return
        LiveChats.put(chat.copy(messages = chat.messages.filterNot { SensitiveText.isSensitive(it.text) }), sbn.key)
        if (settings.memoryEnabled) {
            val retention = settings.memoryRetentionDays
            worker.execute { runCatching { memory(this).append(chat.key, chat.title, chat.isGroup, chat.messages, retention) } }
        }
        if (SensitiveText.isSensitive(last.text)) {
            ReplyNotifier.cancel(this, chat.key) // never suggest replies to an OTP/password message
            return
        }
        ReplyNotifier.show(this, chat.key, chat.title)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        val key = LiveChats.keyForNotification(sbn.key) ?: return
        LiveChats.removeReply(key) // the reply action dies with the notification
        ReplyNotifier.cancel(this, key)
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        worker.shutdownNow()
        super.onDestroy()
    }

    /**
     * "Read my notifications" (v1.4): the notifications on the phone right now,
     * newest first, read only when the user asks. Nothing is kept: this reads
     * Android's current list each time. Skipped: Bolo's own, ongoing ones
     * (music, downloads), group summaries, private apps (banking, bKash…),
     * excluded contacts, and anything with an OTP/PIN/password/card number.
     */
    fun current(limit: Int, onlyPackages: Set<String>?): List<Map<String, Any?>> {
        val settings = AiSettings(this)
        if (settings.stopped) return emptyList()
        val private = settings.privateApps + bd.bolo.bolo_app.ai.SecureFieldPolicy.DEFAULT_PRIVATE_APPS
        val list = runCatching { activeNotifications }.getOrNull() ?: return emptyList()
        return list.asSequence()
            .filter { it.packageName != packageName && !it.isOngoing && it.packageName !in private }
            .filter { onlyPackages == null || it.packageName in onlyPackages }
            .filter { (it.notification.flags and android.app.Notification.FLAG_GROUP_SUMMARY) == 0 }
            .sortedByDescending { it.postTime }
            .mapNotNull { sbn ->
                val e = sbn.notification.extras
                val title = e.getCharSequence(android.app.Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
                val text = (e.getCharSequence(android.app.Notification.EXTRA_BIG_TEXT) ?: e.getCharSequence(android.app.Notification.EXTRA_TEXT))
                    ?.toString()?.trim().orEmpty()
                if (text.isEmpty() && title.isEmpty()) return@mapNotNull null
                if (SensitiveText.isSensitive(title) || SensitiveText.isSensitive(text)) return@mapNotNull null
                if (Personalization.isExcluded(settings.contacts, title)) return@mapNotNull null
                val app = runCatching {
                    packageManager.getApplicationLabel(packageManager.getApplicationInfo(sbn.packageName, 0)).toString()
                }.getOrDefault(sbn.packageName)
                mapOf("app" to app, "package" to sbn.packageName, "title" to title.take(80), "text" to text.take(300), "time" to sbn.postTime)
            }
            .take(limit.coerceIn(1, 20))
            .toList()
    }

    companion object {
        @Volatile var connected = false
            private set

        @Volatile var instance: BoloNotificationListener? = null
            private set

        fun memory(context: Context) =
            ConversationMemory(File(context.filesDir, "ai_memory.bin"), KeystoreCrypto())
    }
}

/**
 * Live chats seen since the app process started: latest messages and the reply action.
 * In memory only, so a restart forgets them (PendingIntents can't be persisted anyway).
 */
object LiveChats {
    private val chats = ConcurrentHashMap<String, ChatNotification>()
    private val byNotification = ConcurrentHashMap<String, String>()

    fun put(chat: ChatNotification, notificationKey: String) {
        chats[chat.key] = chat
        byNotification[notificationKey] = chat.key
    }

    fun get(key: String): ChatNotification? = chats[key]

    fun keyForNotification(notificationKey: String): String? = byNotification.remove(notificationKey)

    fun removeReply(key: String) {
        chats.computeIfPresent(key) { _, c -> c.copy(reply = null) }
    }

    fun forget(key: String) {
        chats.remove(key)
        byNotification.values.removeAll { it == key }
    }

    fun clear() {
        chats.clear()
        byNotification.clear()
    }

    /** Recent messages for a chat: encrypted memory first, else what's live. */
    fun context(context: Context, key: String, settings: AiSettings): List<ChatMessage> {
        val stored = if (settings.memoryEnabled) {
            runCatching { BoloNotificationListener.memory(context).get(key, settings.memoryRetentionDays)?.messages }.getOrNull()
        } else null
        val live = chats[key]?.messages.orEmpty()
        val all = (stored.orEmpty() + live).distinctBy { "${it.sender}|${it.text}" }
        return all.filterNot { SensitiveText.isSensitive(it.text) }.takeLast(12)
    }
}
