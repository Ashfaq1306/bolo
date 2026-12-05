package bd.bolo.bolo_app.access

import java.security.SecureRandom
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/**
 * Password protection for backup files (v1.5, You → Backup).
 *
 * AES-256-GCM with a key from the user's password (PBKDF2-HMAC-SHA256,
 * [ITERATIONS] rounds, random 16-byte salt) and a random 12-byte IV. File:
 * `BOLOENC1` + salt + iv + ciphertext-with-tag. A wrong password (or a
 * changed file) fails the GCM check: nothing is returned, never garbage.
 * The password is never stored; a forgotten one can't be recovered.
 */
object BackupCrypto {
    private val MAGIC = "BOLOENC1".toByteArray(Charsets.US_ASCII)
    const val ITERATIONS = 120_000
    private const val SALT = 16
    private const val IV = 12
    private const val TAG_BITS = 128

    fun isEncrypted(data: ByteArray): Boolean =
        data.size > MAGIC.size + SALT + IV && data.copyOfRange(0, MAGIC.size).contentEquals(MAGIC)

    private fun key(password: CharArray, salt: ByteArray, iterations: Int): SecretKeySpec {
        val spec = PBEKeySpec(password, salt, iterations, 256)
        try {
            val bytes = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
            return SecretKeySpec(bytes, "AES")
        } finally {
            spec.clearPassword()
        }
    }

    fun encrypt(plain: ByteArray, password: CharArray, iterations: Int = ITERATIONS): ByteArray {
        require(password.isNotEmpty()) { "empty password" }
        val random = SecureRandom()
        val salt = ByteArray(SALT).also(random::nextBytes)
        val iv = ByteArray(IV).also(random::nextBytes)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key(password, salt, iterations), GCMParameterSpec(TAG_BITS, iv))
        return MAGIC + salt + iv + cipher.doFinal(plain)
    }

    /** The plain bytes, or null for a wrong password or a damaged file. */
    fun decrypt(data: ByteArray, password: CharArray, iterations: Int = ITERATIONS): ByteArray? {
        if (!isEncrypted(data) || password.isEmpty()) return null
        var at = MAGIC.size
        val salt = data.copyOfRange(at, at + SALT).also { at += SALT }
        val iv = data.copyOfRange(at, at + IV).also { at += IV }
        return try {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, key(password, salt, iterations), GCMParameterSpec(TAG_BITS, iv))
            cipher.doFinal(data, at, data.size - at)
        } catch (e: AEADBadTagException) {
            null
        } catch (e: Exception) {
            null
        }
    }
}
