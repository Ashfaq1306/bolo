package bd.bolo.bolo_app.access

import bd.bolo.bolo_app.access.SendRules.Seen
import org.junit.Assert.*
import org.junit.Test

/** Bolo presses Send only for the confirmed words, in the confirmed chat. */
class SendRulesTest {
    private val msg = "আমি আসছি"
    private val title = Seen("com.whatsapp:id/conversation_contact_name", "Rahim Bhai", null)
    private val entry = Seen("com.whatsapp:id/entry", "আমি  আসছি\n", null, editable = true)
    private val send = Seen("com.whatsapp:id/send", null, "Send")

    @Test fun theConfirmedMessageIsFound() {
        val screen = listOf(title, Seen(null, "older message", null), entry, send)
        assertEquals(2, SendRules.box(screen, msg))
        assertTrue(SendRules.rightChat(screen, "rahim bhai", "8801712345678"))
        assertEquals(3, SendRules.sendButton(screen))
    }

    @Test fun otherWordsInTheBoxAreNeverSent() {
        assertNull(SendRules.box(listOf(title, entry.copy(text = "আমি আসছি না"), send), msg))
        assertNull(SendRules.box(listOf(title, entry.copy(text = ""), send), msg))
        assertNull("only seen as a bubble", SendRules.box(listOf(title, Seen(null, msg, null), send), msg))
    }

    @Test fun anotherChatIsRefusedEvenIfItMentionsTheName() {
        val other = listOf(title.copy(text = "Karim"), Seen(null, "Rahim Bhai", null), entry, send)
        assertFalse(SendRules.rightChat(other, "Rahim Bhai", "8801712345678"))
        assertFalse("part of a name", SendRules.rightChat(listOf(title), "Rahim", "8801999999999"))
    }

    @Test fun anUnsavedNumberIsRecognised() {
        val t = listOf(title.copy(text = "\u202A+880 1712-345678\u202C"))
        assertTrue(SendRules.rightChat(t, "01712345678", "8801712345678"))
        assertFalse(SendRules.rightChat(t, "01712345679", "8801712345679"))
    }

    @Test fun oneSendButtonOrNone() {
        assertNull(SendRules.sendButton(listOf(title, entry, Seen(null, null, "Voice message"))))
        assertNull(SendRules.sendButton(listOf(Seen(null, null, "Send SMS"), Seen(null, null, "Send"))))
        assertEquals(0, SendRules.sendButton(listOf(Seen(null, null, "Send SMS"), Seen(null, "Send money", null))))
        assertNull(SendRules.sendButton(listOf(Seen("x:id/send_payment", null, "Send payment"))))
    }

    // ---- v1.9.5 ----

    private val smsTitle = Seen(null, "Rahim Bhai", null)
    private val bubble = Seen(null, msg, null, inList = true)
    private val empty = entry.copy(text = null)

    @Test fun aNameInsideAMessageIsNotTheChat() {
        // An SMS app gives its title no known id, so only its place tells.
        val karim = listOf(Seen(null, "Karim", null), Seen(null, "Rahim Bhai", null, inList = true), entry, send)
        assertFalse(SendRules.rightChat(karim, "Rahim Bhai", "8801712345678"))
        assertTrue(SendRules.rightChat(listOf(smsTitle, entry, send), "Rahim Bhai", "8801712345678"))
        assertFalse(SendRules.rightChat(listOf(Seen(null, "01712345678", null, inList = true)), "Rahim Bhai", "01712345678"))
    }

    @Test fun aMessageThatSaysSendIsNotTheButton() {
        assertEquals(1, SendRules.sendButton(listOf(Seen(null, "Send", null, inList = true), Seen(null, null, "Send"))))
        assertNull(SendRules.sendButton(listOf(Seen(null, "পাঠান", null, inList = true))))
    }

    @Test fun sentMeansTheMessageIsSeenInThatChat() {
        fun sent(vararg n: Seen, before: Int = 0) = SendRules.visiblySent(n.toList(), msg, "Rahim Bhai", "8801712345678", before)
        assertTrue(sent(title, bubble, empty))
        assertFalse("still in the box", sent(title, bubble, entry))
        assertFalse("box emptied, nothing seen", sent(title, empty))
        assertFalse("another chat was opened", sent(title.copy(text = "Karim"), bubble, empty))
        assertFalse("the list of chats", sent(bubble))
        assertFalse("only the same message from earlier", sent(title, bubble, empty, before = 1))
        assertTrue(sent(title, bubble, bubble, empty, before = 1))
    }

    // ---- v1.9.6 ----

    @Test fun theUserPressedSendFirst() {
        fun seen(vararg n: Seen, before: Int? = 0) = SendRules.withoutBolo(n.toList(), msg, "Rahim Bhai", "8801712345678", before)
        assertEquals("already_sent", seen(title, bubble, empty))
        assertEquals("already_sent", seen(title, bubble, bubble, empty, before = 1))
        assertNull("still waiting in the box", seen(title, entry, send))
        assertNull("deleted, not sent", seen(title, empty))
        assertNull("only the same message from earlier", seen(title, bubble, empty, before = 1))
        assertNull("another chat was opened", seen(title.copy(text = "Karim"), bubble, empty))
        assertNull("never seen in the box: can't tell old from new", seen(title, bubble, empty, before = null))
    }

    /** As Google Messages really shows a short chat (Android 15 emulator, v1.9.6). */
    @Test fun googleMessages() {
        val g = "com.google.android.apps.messaging:id"
        val top = Seen("$g/conversation_title", "Testperson", "Testperson")
        val banner = Seen("$g/tombstone_message", "Texting with Testperson (SMS/MMS)", null, inList = true)
        val button = Seen("$g/send_message_button_icon", null, "Send SMS")
        val waiting = listOf(top, banner, Seen("$g/compose_message_text", "hello two", null, editable = true), button)
        assertEquals(2, SendRules.box(waiting, "hello two"))
        assertEquals(3, SendRules.sendButton(waiting))
        assertTrue(SendRules.rightChat(waiting, "Testperson", "5551234567"))
        assertFalse("a name elsewhere on the screen", SendRules.rightChat(waiting + Seen(null, "Karim", null), "Karim", "5550000000"))
        val gone = listOf(
            top, banner, Seen("$g/message_content", null, "You said  hello two  ., Now, SMS", inList = true),
            Seen("$g/compose_message_text", "Text message", null, editable = true),
        )
        assertTrue(SendRules.visiblySent(gone, "hello two", "Testperson", "5551234567", 0))
        assertFalse("only earlier", SendRules.visiblySent(gone, "hello two", "Testperson", "5551234567", 1))
        assertEquals("a part of a message is not the message", 0, SendRules.bubbles(gone, "hello"))
    }
}
