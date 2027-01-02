package bd.bolo.enctest

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import java.io.File
import java.io.FileOutputStream
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec

/**
 * PROTOTYPE (docs/43 § 43.3): keeps the database key in [file], wrapped by an
 * AES-GCM key that never leaves the Android Keystore.
 *
 * No "user must be present" and no PIN: reminders must work after a restart,
 * and a changed fingerprint must not destroy the data.
 */
class KeystoreVault(private val file: File, private val alias: String) {
    private val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun existing(): SecretKey? = store.getKey(alias, null) as SecretKey?

    private fun create(): SecretKey = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
        init(
            KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build(),
        )
        generateKey()
    }

    /**
     * The key, or null when there certainly is none. Throws when there is one
     * that can't be read: then nobody may make a new key.
     */
    fun read(): String? {
        if (!file.exists()) return null
        val key = existing() ?: throw IllegalStateException("keystore key gone")
        val all = file.readBytes()
        val n = all[0].toInt()
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, all, 1, n))
        cipher.updateAAD(alias.toByteArray())
        return cipher.doFinal(all, 1 + n, all.size - 1 - n).joinToString("") { "%02x".format(it) }
    }

    /** Stores [hex] so that a power cut leaves the old file or the new one. */
    fun write(hex: String) {
        require(hex.length == 64)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, existing() ?: create())
        cipher.updateAAD(alias.toByteArray())
        val wrapped = cipher.doFinal(ByteArray(32) { hex.substring(it * 2, it * 2 + 2).toInt(16).toByte() })
        val tmp = File(file.path + ".tmp")
        FileOutputStream(tmp).use {
            it.write(cipher.iv.size)
            it.write(cipher.iv)
            it.write(wrapped)
            it.fd.sync()
        }
        check(tmp.renameTo(file))
    }

    /** Where this phone keeps the wrapping key. */
    fun where(): String {
        val key = existing() ?: return "none"
        val info = SecretKeyFactory.getInstance(key.algorithm, "AndroidKeyStore").getKeySpec(key, KeyInfo::class.java) as KeyInfo
        if (Build.VERSION.SDK_INT >= 31) {
            return when (info.securityLevel) {
                KeyProperties.SECURITY_LEVEL_STRONGBOX -> "strongbox"
                KeyProperties.SECURITY_LEVEL_TRUSTED_ENVIRONMENT -> "secure hardware (TEE)"
                KeyProperties.SECURITY_LEVEL_SOFTWARE -> "software only"
                else -> "level ${info.securityLevel}"
            }
        }
        @Suppress("DEPRECATION")
        return if (info.isInsideSecureHardware) "secure hardware" else "software only"
    }

    /** Test: what happens on a phone whose Keystore loses the key. */
    fun loseKeystoreKey() = store.deleteEntry(alias)

    fun forget() {
        store.deleteEntry(alias)
        file.delete()
    }
}
