package bd.bolo.bolo_app.access

/**
 * When Bolo may press Send for a message the user just confirmed (v1.9.4).
 *
 * Only this one message, once: the text box must hold exactly the confirmed
 * words, the chat must be the confirmed person's, and there must be exactly
 * one Send button. Any doubt: nothing is pressed and the user taps Send.
 *
 * What is inside a list (messages, chats) never counts as the chat's title or
 * as the Send button: anybody can write "Rahim" or "Send" in a message (v1.9.5).
 */
object SendRules {
    data class Seen(
        val id: String?, val text: String?, val desc: String?, val editable: Boolean = false,
        /** Inside something that scrolls: a message or a row, not the app's own bar. */
        val inList: Boolean = false,
    )

    private val titleIds = listOf(":id/conversation_contact_name", ":id/conversation_title")
    private val invisible = Regex("[\\u200B-\\u200F\\u202A-\\u202E\\u2060-\\u2069\\uFEFF]")
    private fun plain(s: String?) = s.orEmpty().replace(invisible, "").replace(Regex("\\s+"), " ").trim()
    private fun digits(s: String) = buildString { for (c in s) if (c.isDigit()) append(Character.digit(c, 10)) }

    fun sameText(a: String?, b: String?) = plain(a).isNotEmpty() && plain(a) == plain(b)

    /** The box holding [message], or null. */
    fun box(nodes: List<Seen>, message: String): Int? =
        nodes.indices.filter { nodes[it].editable && sameText(nodes[it].text, message) }.singleOrNull()

    /** Whether the chat on screen is with [name] or [number]. */
    fun rightChat(nodes: List<Seen>, name: String, number: String): Boolean {
        // WhatsApp's title, and Google Messages' (seen in its real screen, v1.9.6).
        val named = nodes.filter { n -> !n.inList && titleIds.any { n.id?.endsWith(it) == true } }
        val titles = named.ifEmpty { nodes.filter { !it.editable && !it.inList } }.flatMap { listOf(it.text, it.desc) }.map(::plain)
        val who = plain(name)
        val tail = digits(number).takeLast(10)
        return titles.any { t ->
            who.isNotEmpty() && (t.equals(who, ignoreCase = true) || t.startsWith("$who (", ignoreCase = true)) ||
                tail.length == 10 && t.none { it.isLetter() } && digits(t).takeLast(10) == tail
        }
    }

    private val sendId = Regex(":id/(send|send_button\\d?|send_message_button(_icon|_container)?)$")
    private val sendLabel = Regex("^(send|পাঠান)( (sms|mms|rcs|message|text|encrypted message))?$", RegexOption.IGNORE_CASE)

    /** The one Send button, or null when there is none or more than one. */
    fun sendButton(nodes: List<Seen>): Int? {
        val able = nodes.indices.filter { !nodes[it].editable && !nodes[it].inList }
        val byId = able.filter { nodes[it].id?.let(sendId::containsMatchIn) == true }
        if (byId.isNotEmpty()) return byId.singleOrNull()
        return able.filter { sendLabel.matches(plain(nodes[it].desc)) || sendLabel.matches(plain(nodes[it].text)) }.singleOrNull()
    }

    /**
     * After pressing: whether [message] can be seen to have gone. Still the
     * same chat, its box no longer holds the words, and they are in the list
     * of messages more often than [before]. An empty box alone proves nothing:
     * the user may have opened another chat or deleted the text. This is never
     * proof of delivery.
     */
    fun visiblySent(nodes: List<Seen>, message: String, name: String, number: String, before: Int): Boolean =
        nodes.any { it.editable } && nodes.none { it.editable && sameText(it.text, message) } &&
            rightChat(nodes, name, number) && bubbles(nodes, message) > before

    /**
     * What happened to the message while Bolo had not pressed Send, or null
     * to keep waiting for a chance to press it. [before] is how many such
     * messages the chat showed while the box still held the words, or null
     * when Bolo never saw them in the box: then an older, equal message can't
     * be told from a new one, so nothing is claimed.
     */
    fun withoutBolo(nodes: List<Seen>, message: String, name: String, number: String, before: Int?): String? =
        if (before != null && visiblySent(nodes, message, name, number, before)) "already_sent" else null

    /** How many messages in the chat on screen are exactly [message]. */
    fun bubbles(nodes: List<Seen>, message: String): Int =
        nodes.count { it.inList && !it.editable && (sameText(it.text, message) || it.text == null && (sameText(it.desc, message) || rowSays(it, message))) }

    /**
     * Google Messages shows other apps a message only as its row's
     * description, with the words between double spaces: "You said  hello  .,
     * Now, SMS" (v1.9.6). Exactly the words, not a part of them.
     */
    private fun rowSays(n: Seen, message: String) = n.id?.endsWith(":id/message_content") == true &&
        n.desc.orEmpty().replace(invisible, "").split(Regex("\\s{2,}")).any { sameText(it, message) }
}
