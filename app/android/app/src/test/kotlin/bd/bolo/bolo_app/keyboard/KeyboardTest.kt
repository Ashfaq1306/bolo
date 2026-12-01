package bd.bolo.bolo_app.keyboard

import bd.bolo.bolo_app.ai.FailureKind
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class KeyboardLayoutsTest {
    @Test fun everyPageHasBackspaceEnterSpaceAndLanguage() {
        for (page in Page.values()) {
            val keys = KeyboardLayouts.rows(page).flatten()
            for (kind in listOf(KeyKind.BACKSPACE, KeyKind.ENTER, KeyKind.SPACE, KeyKind.LANGUAGE, KeyKind.SHIFT)) {
                assertEquals("$page $kind", 1, keys.count { it.kind == kind })
            }
        }
    }

    @Test fun englishHasAllLetters() {
        val letters = KeyboardLayouts.rows(Page.EN_LOWER).flatten().filter { it.kind == KeyKind.CHAR }.map { it.output }
        assertEquals(('a'..'z').map { it.toString() }.toSet(), letters.filter { it.length == 1 && it[0].isLetter() }.toSet())
        val upper = KeyboardLayouts.rows(Page.EN_UPPER).flatten().filter { it.kind == KeyKind.CHAR }.map { it.output }
        assertTrue(upper.containsAll(('A'..'Z').map { it.toString() }))
    }

    @Test fun banglaPagesCoverConsonantsVowelsKarsAndDigits() {
        val bn = (KeyboardLayouts.rows(Page.BN_CONSONANTS) + KeyboardLayouts.rows(Page.BN_VOWELS)).flatten()
            .filter { it.kind == KeyKind.CHAR }.map { it.output }.toSet()
        val needed = "ক খ গ ঘ ঙ চ ছ জ ঝ ঞ ট ঠ ড ঢ ণ ত থ দ ধ ন প ফ ব ভ ম য র ল শ ষ স হ ড় ঢ় য় ৎ ং ঃ ঁ " +
            "অ আ ই ঈ উ ঊ ঋ এ ঐ ও ঔ া ি ী ু ূ ৃ ে ৈ ো ৌ ্ ০ ১ ২ ৩ ৪ ৫ ৬ ৭ ৮ ৯ । ৳"
        val missing = needed.split(" ").filter { it !in bn }
        assertTrue("missing $missing", missing.isEmpty())
    }

    @Test fun pageSwitching() {
        assertEquals(Page.EN_UPPER, KeyboardLayouts.shifted(Page.EN_LOWER))
        assertEquals(Page.BN_VOWELS, KeyboardLayouts.shifted(Page.BN_CONSONANTS))
        assertEquals(Page.BN_CONSONANTS, KeyboardLayouts.languageToggled(Page.EN_UPPER))
        assertEquals(Page.EN_LOWER, KeyboardLayouts.languageToggled(Page.BN_VOWELS))
        assertEquals(Page.BN_CONSONANTS, KeyboardLayouts.lettersFor("bn"))
    }

    @Test fun topRowLongPressDigits() {
        val top = KeyboardLayouts.rows(Page.EN_LOWER)[0]
        assertEquals("1", top.first().alt)
        assertEquals("0", top.last().alt)
    }
}

class TextJoinTest {
    @Test fun spacing() {
        assertEquals("hello", TextJoin.withSpacing(null, "hello"))
        assertEquals("hello", TextJoin.withSpacing("", " hello "))
        assertEquals(" world", TextJoin.withSpacing("hello", "world"))
        assertEquals("world", TextJoin.withSpacing("hello ", "world"))
        assertEquals(".", TextJoin.withSpacing("end", "."))
        assertEquals("।", TextJoin.withSpacing("আমি", "।"))
        assertEquals("", TextJoin.withSpacing("x", "   "))
    }
}

class KeyboardTextTest {
    @Test fun everyFailureHasAMessageInBothLanguages() {
        for (bangla in listOf(true, false)) {
            val t = KeyboardText(bangla)
            for (kind in FailureKind.values()) assertFalse(t.failure(kind).isBlank())
            assertTrue(t.modeLabel("translate", "bn").contains("বাংলা"))
        }
    }
}
