package bd.bolo.bolo_app.keyboard

/** Key layouts as plain data (unit-tested), drawn by [KeyboardUi]. */
enum class KeyKind { CHAR, SHIFT, BACKSPACE, SPACE, ENTER, SYMBOLS, LETTERS, LANGUAGE }

data class Key(
    val label: String,
    val kind: KeyKind = KeyKind.CHAR,
    val output: String = label,
    val weight: Float = 1f,
    /** Long-press alternative (e.g. digits on the top letter row). */
    val alt: String? = null,
)

enum class Page { EN_LOWER, EN_UPPER, SYMBOLS, SYMBOLS_2, BN_CONSONANTS, BN_VOWELS }

object KeyboardLayouts {
    private fun chars(s: String, alts: String? = null): List<Key> =
        s.split(" ").mapIndexed { i, c -> Key(c, alt = alts?.split(" ")?.getOrNull(i)) }

    private fun bottom(langLabel: String, symbolsLabel: String = "?123", symbolsKind: KeyKind = KeyKind.SYMBOLS, comma: String = ",", period: String = ".") = listOf(
        Key(symbolsLabel, symbolsKind, weight = 1.4f),
        Key(langLabel, KeyKind.LANGUAGE, weight = 1.1f),
        Key(comma),
        Key("space", KeyKind.SPACE, " ", weight = 4.2f),
        Key(period),
        Key("⏎", KeyKind.ENTER, "\n", weight = 1.6f),
    )

    fun rows(page: Page): List<List<Key>> = when (page) {
        Page.EN_LOWER, Page.EN_UPPER -> {
            val up = page == Page.EN_UPPER
            fun c(s: String) = if (up) s.uppercase() else s
            listOf(
                chars(c("q w e r t y u i o p"), "1 2 3 4 5 6 7 8 9 0"),
                chars(c("a s d f g h j k l")),
                listOf(Key(if (up) "⬆" else "⇧", KeyKind.SHIFT, weight = 1.5f)) + chars(c("z x c v b n m")) +
                    Key("⌫", KeyKind.BACKSPACE, weight = 1.5f),
                bottom("বাং"),
            )
        }
        Page.SYMBOLS -> listOf(
            chars("1 2 3 4 5 6 7 8 9 0"),
            chars("@ # ৳ _ & - + ( ) /"),
            listOf(Key("=\\<", KeyKind.SHIFT, weight = 1.5f)) + chars("* \" ' : ; ! ?") +
                Key("⌫", KeyKind.BACKSPACE, weight = 1.5f),
            bottom("🌐", "ABC", KeyKind.LETTERS),
        )
        Page.SYMBOLS_2 -> listOf(
            chars("~ ` | • √ π ÷ × ¶ ∆"),
            chars("$ € £ ¥ ^ ° = { } \\"),
            listOf(Key("?123", KeyKind.SHIFT, weight = 1.5f)) + chars("% © ® ™ ✓ [ ]") +
                Key("⌫", KeyKind.BACKSPACE, weight = 1.5f),
            bottom("🌐", "ABC", KeyKind.LETTERS),
        )
        // Bangla: consonants on the first page, vowels, kar signs and digits on the second.
        Page.BN_CONSONANTS -> listOf(
            chars("ক খ গ ঘ ঙ চ ছ জ ঝ ঞ"),
            chars("ট ঠ ড ঢ ণ ত থ দ ধ ন"),
            chars("প ফ ব ভ ম য র ল শ ষ"),
            listOf(Key("কার", KeyKind.SHIFT, weight = 1.5f)) + chars("স হ ড় ঢ় য় ৎ ং ঁ") +
                Key("⌫", KeyKind.BACKSPACE, weight = 1.5f),
            bottom("EN", period = "।"),
        )
        Page.BN_VOWELS -> listOf(
            chars("অ আ ই ঈ উ ঊ ঋ এ ঐ ও"),
            chars("ঔ া ি ী ু ূ ৃ ে ৈ ো"),
            chars("ৌ ্ ঃ ০ ১ ২ ৩ ৪ ৫ ৬"),
            listOf(Key("কখ", KeyKind.SHIFT, weight = 1.5f)) + chars("৭ ৮ ৯ ৳ ? ! -") +
                Key("⌫", KeyKind.BACKSPACE, weight = 1.5f),
            bottom("EN", period = "।"),
        )
    }

    /** What the shift-like key on a page switches to. */
    fun shifted(page: Page): Page = when (page) {
        Page.EN_LOWER -> Page.EN_UPPER
        Page.EN_UPPER -> Page.EN_LOWER
        Page.SYMBOLS -> Page.SYMBOLS_2
        Page.SYMBOLS_2 -> Page.SYMBOLS
        Page.BN_CONSONANTS -> Page.BN_VOWELS
        Page.BN_VOWELS -> Page.BN_CONSONANTS
    }

    fun isBangla(page: Page) = page == Page.BN_CONSONANTS || page == Page.BN_VOWELS

    /** The language key switches English ↔ Bangla; from symbols it returns to letters. */
    fun languageToggled(page: Page): Page =
        if (isBangla(page)) Page.EN_LOWER else Page.BN_CONSONANTS

    fun lettersFor(language: String) = if (language == "bn") Page.BN_CONSONANTS else Page.EN_LOWER
}
