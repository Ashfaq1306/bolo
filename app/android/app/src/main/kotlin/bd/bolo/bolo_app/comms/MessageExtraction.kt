package bd.bolo.bolo_app.comms

import android.app.Notification
import android.app.PendingIntent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.RemoteInput
import bd.bolo.bolo_app.ai.ChatMessage

/** A chat notification reduced to what the reply assistant needs. */
data class ChatNotification(
    val key: String,
    val title: String,
    val isGroup: Boolean,
    val messages: List<ChatMessage>,
    val reply: ReplyAction?,
    val contentIntent: PendingIntent?,
)

/** The app's own "Reply" button on its notification (the official way to reply). */
data class ReplyAction(val intent: PendingIntent, val remoteInputs: Array<RemoteInput>) {
    override fun equals(other: Any?) = other is ReplyAction && other.intent == intent
    override fun hashCode() = intent.hashCode()
}

object MessageExtraction {
    /** Only these apps are read, and only after the user grants notification access. */
    val SUPPORTED_PACKAGES = setOf("com.whatsapp", "com.whatsapp.w4b")

    fun isChatNotification(packageName: String, n: Notification): Boolean {
        if (packageName !in SUPPORTED_PACKAGES) return false
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return false
        if (n.flags and (Notification.FLAG_ONGOING_EVENT or Notification.FLAG_FOREGROUND_SERVICE) != 0) return false
        if (n.category == Notification.CATEGORY_CALL || n.category == Notification.CATEGORY_MISSED_CALL) return false
        return true
    }

    fun extract(packageName: String, n: Notification): ChatNotification? {
        val extras = n.extras ?: return null
        val style = NotificationCompat.MessagingStyle.extractMessagingStyleFromNotification(n)
        val messages: List<ChatMessage>
        val title: String
        val isGroup: Boolean
        if (style != null && style.messages.isNotEmpty()) {
            val me = style.user.name?.toString()
            messages = style.messages.mapNotNull { m ->
                val text = m.text?.toString()?.trim().orEmpty()
                if (text.isEmpty()) return@mapNotNull null
                val sender = m.person?.name?.toString()
                val fromMe = m.person == null || (me != null && sender == me)
                ChatMessage(if (fromMe) "me" else sender ?: "", text, fromMe, m.timestamp)
            }
            isGroup = style.isGroupConversation
            title = (style.conversationTitle ?: extras.getCharSequence(Notification.EXTRA_TITLE) ?: messages.lastOrNull { !it.fromMe }?.sender ?: "").toString()
        } else {
            val sender = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
            val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()
            if (text.isEmpty()) return null
            messages = listOf(ChatMessage(sender, text, false, n.`when`))
            isGroup = false
            title = sender
        }
        if (title.isBlank() || messages.none { !it.fromMe }) return null
        return ChatNotification(
            key = conversationKey(packageName, n, title),
            title = cleanTitle(title),
            isGroup = isGroup,
            messages = messages,
            reply = findReply(n),
            contentIntent = n.contentIntent,
        )
    }

    /** WhatsApp titles look like "Rahim (2 messages)" or "Family: Rahim"; keep the chat name. */
    fun cleanTitle(title: String): String =
        title.replace(Regex("\\s*\\(\\d+\\s+\\S+\\)\\s*$"), "").trim()

    fun conversationKey(packageName: String, n: Notification, title: String): String {
        val shortcut = if (Build.VERSION.SDK_INT >= 26) n.shortcutId else null
        return "$packageName|" + (shortcut ?: cleanTitle(title).lowercase())
    }

    private fun findReply(n: Notification): ReplyAction? {
        val count = NotificationCompat.getActionCount(n)
        var fallback: ReplyAction? = null
        for (i in 0 until count) {
            val action = NotificationCompat.getAction(n, i) ?: continue
            val inputs = action.remoteInputs?.filter { it.allowFreeFormInput }?.toTypedArray() ?: continue
            val intent = action.actionIntent ?: continue
            if (inputs.isEmpty()) continue
            val candidate = ReplyAction(intent, action.remoteInputs!!)
            if (action.semanticAction == NotificationCompat.Action.SEMANTIC_ACTION_REPLY) return candidate
            if (fallback == null) fallback = candidate
        }
        return fallback
    }
}
