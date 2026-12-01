package bd.bolo.bolo_app.ai

/**
 * Recognises text that carries a secret: one-time codes, passwords, PINs, card and bank
 * details. Such text is never sent to the AI server, never stored in memory and never
 * offered as a reply. The PC server applies the same rules again (server/safety.py).
 */
object SensitiveText {
    private val words = Regex(
        "\\b(otp|one[- ]time (?:pass(?:word|code)|code)|verification code|security code|" +
            "passcode|password|passwd|pin(?: code| number)?|cvv|cvc|card number|" +
            "account number|routing number|iban|swift|bkash pin|nagad pin|login code|2fa|" +
            "auth(?:entication)? code)\\b" +
            "|ওটিপি|পাসওয়ার্ড|পাসওয়ার্ড|পিন নম্বর|পিন কোড|ভেরিফিকেশন কোড|গোপন কোড|কার্ড নম্বর",
        RegexOption.IGNORE_CASE,
    )
    private val codeNearWord = Regex(
        "(code|কোড|otp|pin|পিন)\\D{0,25}\\b\\d{4,8}\\b|\\b\\d{4,8}\\b\\D{0,25}(code|কোড|otp|pin|পিন)",
        RegexOption.IGNORE_CASE,
    )
    private val card = Regex("\\b(?:\\d[ -]?){13,19}\\b")

    fun isSensitive(text: String?): Boolean {
        if (text.isNullOrBlank()) return false
        val ascii = BanglaDigits.toAscii(text)
        if (words.containsMatchIn(ascii) || codeNearWord.containsMatchIn(ascii)) return true
        for (m in card.findAll(ascii)) {
            val digits = m.value.filter { it.isDigit() }
            if (digits.length in 13..19 && luhn(digits)) return true
        }
        return false
    }

    private fun luhn(digits: String): Boolean {
        var total = 0
        digits.reversed().forEachIndexed { i, ch ->
            var n = ch - '0'
            if (i % 2 == 1) {
                n *= 2
                if (n > 9) n -= 9
            }
            total += n
        }
        return total % 10 == 0
    }
}

object BanglaDigits {
    /** "৪৮২৯১৩" → "482913", so codes written in Bangla digits are caught too. */
    fun toAscii(text: String): String {
        if (text.none { it in '০'..'৯' }) return text
        return buildString(text.length) {
            for (ch in text) append(if (ch in '০'..'৯') '0' + (ch - '০') else ch)
        }
    }
}
