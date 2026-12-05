package bd.bolo.bolo_app.access

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Password-protected backup files (v1.5, You → Backup). Few rounds keep the test fast. */
class BackupCryptoTest {
    private val plain = """{"format":"bolo-backup","tables":{"expenses":[{"id":"e1","note":"ভাত ১২০"}]}}""".toByteArray()

    @Test fun roundTripWithTheRightPassword() {
        val enc = BackupCrypto.encrypt(plain, "correct horse".toCharArray(), iterations = 1000)
        assertTrue(BackupCrypto.isEncrypted(enc))
        assertFalse("the text is not readable in the file", String(enc, Charsets.ISO_8859_1).contains("bolo-backup"))
        assertArrayEquals(plain, BackupCrypto.decrypt(enc, "correct horse".toCharArray(), iterations = 1000))
    }

    @Test fun wrongPasswordOrChangedFileGivesNothing() {
        val enc = BackupCrypto.encrypt(plain, "correct horse".toCharArray(), iterations = 1000)
        assertNull(BackupCrypto.decrypt(enc, "wrong horse".toCharArray(), iterations = 1000))
        val tampered = enc.copyOf().also { it[it.size - 1] = (it[it.size - 1].toInt() xor 1).toByte() }
        assertNull(BackupCrypto.decrypt(tampered, "correct horse".toCharArray(), iterations = 1000))
    }

    @Test fun sameInputEncryptsDifferentlyEachTime() {
        val a = BackupCrypto.encrypt(plain, "pw123456".toCharArray(), iterations = 1000)
        val b = BackupCrypto.encrypt(plain, "pw123456".toCharArray(), iterations = 1000)
        assertFalse(a.contentEquals(b))
    }

    @Test fun plainBackupsAreNotMistakenForEncryptedOnes() {
        assertFalse(BackupCrypto.isEncrypted(plain))
        assertNull(BackupCrypto.decrypt(plain, "x".toCharArray()))
    }
}
