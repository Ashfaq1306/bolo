package bd.bolo.bolo_app.keyboard

import bd.bolo.bolo_app.ai.FailureKind

/** Pure text helpers for inserting dictation (unit-tested). */
object TextJoin {
    private val noSpaceBefore = setOf('.', ',', '!', '?', ':', ';', '।', ')', '”', '’', '%')

    /** Adds a space between existing text and the new words when needed. */
    fun withSpacing(before: CharSequence?, insert: String): String {
        val text = insert.trim()
        if (text.isEmpty()) return ""
        val prev = before?.lastOrNull() ?: return text
        if (prev.isWhitespace() || prev == '(' || prev == '“' || text.first() in noSpaceBefore) return text
        return " $text"
    }
}

/** What the keyboard says, in Bangla or English (follows the phone's language). */
class KeyboardText(private val bangla: Boolean) {
    private fun t(bn: String, en: String) = if (bangla) bn else en

    fun modeLabel(mode: String, target: String) = when (mode) {
        "write" -> t("✨ লিখে দাও", "✨ Write")
        "translate" -> t("অনুবাদ → ", "Translate → ") + targetLabel(target)
        "edit" -> t("✎ ভয়েসে এডিট", "✎ Voice edit")
        else -> t("হুবহু লেখা", "Dictate")
    }

    fun targetLabel(target: String) = when (target) {
        "bn" -> "বাংলা"
        "banglish" -> "Banglish"
        else -> "EN"
    }

    fun listening(mode: String) = when (mode) {
        "write" -> t("বলুন কী লিখতে চান… (থামাতে ■)", "Say what to write… (■ to finish)")
        "translate" -> t("বলুন, অনুবাদ করে দেব… (■)", "Speak; I'll translate… (■)")
        "edit" -> t("কী বদলাবেন বলুন, যেমন “আরও ভদ্র করো”", "Say the change, e.g. “make it more formal”")
        else -> t("শুনছি… (থামাতে ■)", "Listening… (■ to finish)")
    }

    val listeningPhone get() = t("ফোনের রিকগনাইজার শুনছে…", "Phone recognizer listening…")
    val transcribing get() = t("লিখছি…", "Transcribing…")
    val thinking get() = t("ভাবছি… (PC-তে AI)", "Thinking… (AI on your PC)")
    val didntHear get() = t("কিছু শুনতে পাইনি", "Didn't hear anything")
    val done get() = t("হয়ে গেছে। ফেরাতে ↶", "Done. ↶ to undo")
    val undone get() = t("আগের লেখা ফিরিয়ে দিয়েছি", "Restored the previous text")
    val undoStale get() = t("লেখা বদলে গেছে, তাই ফেরানো গেল না", "The text changed, so undo isn't possible")
    val fieldChanged get() = t("ভাবার সময় লেখা বদলেছে, তাই বসাইনি", "The text changed while thinking; nothing replaced")
    val nothingToEdit get() = t("এডিট করার মতো লেখা নেই", "There's no text to work on")
    val cantRead get() = t("এই অ্যাপ লেখা পড়তে দেয় না", "This app doesn't let keyboards read its text")
    val allowMic get() = t("মাইক্রোফোনের অনুমতি দিন, তারপর আবার 🎤 চাপুন", "Allow the microphone, then tap 🎤 again")
    val notPaired get() = t("PC সার্ভার যুক্ত করা নেই: Bolo → সেটিংস → AI কিবোর্ড", "No PC server paired: Bolo → Settings → AI keyboard")
    val aiNeedsPc get() = t("এই কাজের জন্য PC-র AI লাগবে", "This needs the AI on your PC")
    val privateField get() = t("🔒 গোপন ঘর: ভয়েস ও AI বন্ধ", "🔒 Private field: voice and AI are off")
    val privateApp get() = t("🔒 গোপন অ্যাপ: ভয়েস ও AI বন্ধ", "🔒 Private app: voice and AI are off")
    val stopped get() = t("⏻ AI বন্ধ। চালু করতে: Bolo → সেটিংস → AI কিবোর্ড", "⏻ AI stopped. Turn on in Bolo → Settings → AI keyboard")
    val stoppedNow get() = t("⏻ জরুরি বন্ধ: মাইক, AI ও রিপ্লাই সহায়তা বন্ধ", "⏻ Emergency stop: mic, AI and reply help are off")
    val sensitive get() = t("কোড/পাসওয়ার্ডের মতো লাগছে, AI-তে পাঠাইনি", "Looks like a code or password; not sent to AI")
    val phoneFallbackHint get() = t(" 🎤 চাপলে ফোনের রিকগনাইজার চলবে", " Tap 🎤 to use the phone's recognizer")

    fun micError(code: String) = when (code) {
        "mic_busy" -> t("মাইক অন্য অ্যাপ ব্যবহার করছে", "Another app is using the microphone")
        "no_permission" -> allowMic
        "no_speech" -> didntHear
        "network" -> t("ফোনের রিকগনাইজারের ইন্টারনেট লাগবে", "The phone's recognizer needs internet")
        else -> t("মাইক চালু করা গেল না", "Couldn't start the microphone")
    }

    fun failure(kind: FailureKind) = when (kind) {
        FailureKind.NOT_CONFIGURED -> notPaired
        FailureKind.INSECURE_URL -> t("শুধু বাড়ির নেটওয়ার্ক বা HTTPS ঠিকানা চলবে", "Only a home-network or HTTPS server address is allowed")
        FailureKind.UNREACHABLE -> t("PC-তে পৌঁছানো যাচ্ছে না (একই Wi-Fi? সার্ভার চালু?)", "Can't reach your PC (same Wi-Fi? server running?)")
        FailureKind.TIMEOUT -> t("PC উত্তর দিতে দেরি করছে", "Your PC took too long to answer")
        FailureKind.UNAUTHORIZED -> t("টোকেন মেলেনি: Bolo-তে আবার যুক্ত করুন", "Pairing token rejected: pair again in Bolo")
        FailureKind.STT_UNAVAILABLE -> t("PC-তে স্পিচ রিকগনিশন চলছে না", "Speech recognition isn't running on the PC")
        FailureKind.LLM_UNAVAILABLE -> t("PC-তে AI মডেল (Ollama) চলছে না", "The AI model (Ollama) isn't available on the PC")
        FailureKind.SENSITIVE -> sensitive
        FailureKind.NO_TEXT -> nothingToEdit
        FailureKind.BAD_REQUEST, FailureKind.SERVER_ERROR -> t("PC-তে সমস্যা হয়েছে", "Something went wrong on the PC")
    }
}
