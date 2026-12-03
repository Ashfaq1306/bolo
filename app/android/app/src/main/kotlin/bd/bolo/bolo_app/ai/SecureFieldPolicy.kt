package bd.bolo.bolo_app.ai

/**
 * Decides what the keyboard may do in the focused text field.
 *
 * In password, PIN and OTP fields, in apps the user marked private (banking, bKash…),
 * and while the emergency stop is on, the keyboard still types, but the microphone and
 * AI are off and the field's text is never read. Plain ints/strings (not EditorInfo) so
 * the rules are unit-tested on the JVM.
 */
object SecureFieldPolicy {
    // android.text.InputType / EditorInfo values (stable platform constants).
    private const val TYPE_MASK_CLASS = 0x0000000f
    private const val TYPE_MASK_VARIATION = 0x00000ff0
    private const val TYPE_CLASS_TEXT = 1
    private const val TYPE_CLASS_NUMBER = 2
    private const val TEXT_PASSWORD = 0x80
    private const val TEXT_VISIBLE_PASSWORD = 0x90
    private const val TEXT_WEB_PASSWORD = 0xe0
    private const val NUMBER_PASSWORD = 0x10
    const val IME_FLAG_NO_PERSONALIZED_LEARNING = 0x1000000

    /** Banking and mobile-money apps in Bangladesh, private by default (editable). */
    val DEFAULT_PRIVATE_APPS = setOf(
        "com.bKash.customerapp", "com.konasl.nagad", "com.dbbl.mbs.apps.main",
        "com.upay.wallet", "com.tallykhata.app", "com.google.android.apps.authenticator2",
        "com.azure.authenticator", "com.x8bit.bitwarden", "com.lastpass.lpandroid",
        "com.onepassword.android",
    )

    private val secretHint = Regex(
        "pass(word|code)?|\\bpin\\b|otp|one.?time|verification|security code|cvv|cvc|" +
            "card number|2fa|auth code|ওটিপি|পাসওয়ার্ড|পাসওয়ার্ড|পিন|গোপন",
        RegexOption.IGNORE_CASE,
    )

    enum class Reason { NONE, PASSWORD, PIN, SECRET_HINT, PRIVATE_APP, STOPPED }

    data class Decision(
        val allowVoice: Boolean,
        val allowAi: Boolean,
        val allowReadText: Boolean,
        val reason: Reason,
        /** The app asked keyboards not to learn (incognito tab…). We never learn anyway. */
        val incognito: Boolean = false,
    ) {
        val secure get() = reason != Reason.NONE
    }

    fun evaluate(
        inputType: Int,
        imeOptions: Int,
        hint: String?,
        fieldName: String?,
        packageName: String?,
        privateApps: Set<String>,
        stopped: Boolean,
    ): Decision {
        val incognito = imeOptions and IME_FLAG_NO_PERSONALIZED_LEARNING != 0
        fun block(r: Reason) = Decision(false, false, false, r, incognito)
        if (stopped) return block(Reason.STOPPED)
        val cls = inputType and TYPE_MASK_CLASS
        val variation = inputType and TYPE_MASK_VARIATION
        if (cls == TYPE_CLASS_TEXT && variation in setOf(TEXT_PASSWORD, TEXT_VISIBLE_PASSWORD, TEXT_WEB_PASSWORD)) {
            return block(Reason.PASSWORD)
        }
        if (cls == TYPE_CLASS_NUMBER && variation == NUMBER_PASSWORD) return block(Reason.PIN)
        if (packageName != null && packageName in privateApps) return block(Reason.PRIVATE_APP)
        if (listOfNotNull(hint, fieldName).any { secretHint.containsMatchIn(it) }) {
            return block(Reason.SECRET_HINT)
        }
        return Decision(allowVoice = true, allowAi = true, allowReadText = true, reason = Reason.NONE, incognito = incognito)
    }
}
