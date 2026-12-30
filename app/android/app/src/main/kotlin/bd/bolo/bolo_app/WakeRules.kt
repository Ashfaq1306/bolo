package bd.bolo.bolo_app

import java.util.UUID

/** One recognised word and how sure the recogniser is (0..1). */
data class HeardWord(val word: String, val confidence: Double)

/**
 * When Bolo counts as called. Pure, so it is unit-tested (docs/37).
 *
 * The name alone is not enough: "bolo" (বলো) is an everyday Bangla word ("say
 * it"), and the recogniser hears ভালো ("good") as the same word with full
 * confidence. So the call is "Hey <name>", said on its own.
 */
object WakePhrase {
    private fun words(s: String) = s.lowercase().trim().split(Regex("\\s+")).filter { it.isNotEmpty() }

    /** "bolo" -> [hey, bolo]; a name that already starts with "hey" stays as it is. */
    fun of(name: String): List<String> {
        val w = words(name)
        return if (w.isEmpty() || (w.size > 1 && w[0] == "hey")) w else listOf("hey") + w
    }

    /** How the call is shown to the user: "Hey Bolo". */
    fun shown(label: String) = if (label.lowercase().startsWith("hey ")) label else "Hey $label"

    /** True only if the whole utterance is the call, every word sure enough. */
    fun matches(heard: List<HeardWord>, name: String, threshold: Double): Boolean {
        val call = of(name)
        return call.isNotEmpty() && heard.map { it.word } == call && heard.all { it.confidence >= threshold }
    }
}

/** Whether something other than the wake listener is recording right now. */
object MicUse {
    /** System hotword detectors run all the time; REMOTE_SUBMIX is not a microphone. */
    private const val HOTWORD = 1999
    private const val REMOTE_SUBMIX = 8

    /** [sources]: audio sources of every active recording on the phone, the listener's own included. */
    fun others(sources: List<Int>, listenerRecording: Boolean): Boolean =
        sources.count { it != HOTWORD && it != REMOTE_SUBMIX } > (if (listenerRecording) 1 else 0)
}

/**
 * Proof that a "start listening" intent comes from Bolo itself (the wake
 * listener or the quick tile). MainActivity can be opened by any app, and
 * Android replays an activity's old intent when it is reopened from Recents;
 * neither may switch the microphone on. Each ticket works once, in this process.
 */
object WakeTicket {
    private var current: String? = null

    @Synchronized
    fun issue(): String = UUID.randomUUID().toString().also { current = it }

    @Synchronized
    fun redeem(ticket: String?): Boolean {
        val ok = ticket != null && ticket == current
        if (ok) current = null
        return ok
    }
}
