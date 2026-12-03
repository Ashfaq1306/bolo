package bd.bolo.bolo_app.ai

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Authenticated encryption of small blobs. */
interface Crypto {
    fun encrypt(plain: ByteArray): ByteArray
    fun decrypt(data: ByteArray): ByteArray
}

/** AES-GCM with a caller-supplied key: output = 12-byte IV + ciphertext + tag. */
open class AesGcmCrypto(private val keyProvider: () -> SecretKey) : Crypto {
    override fun encrypt(plain: ByteArray): ByteArray {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, keyProvider())
        return cipher.iv + cipher.doFinal(plain)
    }

    override fun decrypt(data: ByteArray): ByteArray {
        require(data.size > 12 + 16) { "ciphertext too short" }
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, keyProvider(), GCMParameterSpec(128, data, 0, 12))
        return cipher.doFinal(data, 12, data.size - 12)
    }
}

/**
 * The key lives in the Android Keystore (hardware-backed where the phone has it) and
 * never leaves it. If the key is lost (app data cleared), stored data can't be read and
 * is treated as deleted.
 */
class KeystoreCrypto(alias: String = "bolo_ai_memory_v1") : AesGcmCrypto({ keystoreKey(alias) }) {
    companion object {
        private fun keystoreKey(alias: String): SecretKey {
            val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            (ks.getEntry(alias, null) as? KeyStore.SecretKeyEntry)?.let { return it.secretKey }
            val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            gen.init(
                KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .setKeySize(256)
                    .build(),
            )
            return gen.generateKey()
        }
    }
}

fun Crypto.encryptString(text: String): String =
    Base64.encodeToString(encrypt(text.toByteArray(Charsets.UTF_8)), Base64.NO_WRAP)

fun Crypto.decryptString(data: String): String? = try {
    String(decrypt(Base64.decode(data, Base64.NO_WRAP)), Charsets.UTF_8)
} catch (e: Exception) {
    null
}
