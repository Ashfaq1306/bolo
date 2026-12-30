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
}
