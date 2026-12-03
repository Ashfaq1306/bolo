package bd.bolo.bolo_app.ai

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * Settings shared by the keyboard, the reply assistant and the Flutter settings screen
 * (through the "bolo/ai" channel). The pairing token, the writing profile and the contact
 * preferences are encrypted with the Keystore key; the rest are plain switches.
 */
class AiSettings(context: Context, private val crypto: Crypto = KeystoreCrypto()) {
    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences("bolo_ai", Context.MODE_PRIVATE)

    companion object {
        val VOICE_LANGUAGES = listOf("auto", "bn", "en")
        val SCRIPTS = listOf("native", "banglish")
        val VOICE_MODES = listOf("dictate", "write", "translate", "edit")
        val TARGETS = listOf("en", "bn", "banglish")
    }

    var serverUrl: String
        get() = prefs.getString("server_url", "") ?: ""
        set(v) = prefs.edit().putString("server_url", v.trim()).apply()

    var token: String
        get() = prefs.getString("token_enc", null)?.let { crypto.decryptString(it) } ?: ""
        set(v) = prefs.edit().putString("token_enc", if (v.isBlank()) null else crypto.encryptString(v.trim())).apply()

    val isServerConfigured get() = serverUrl.isNotBlank() && token.isNotBlank()

    /** Emergency stop: microphone, AI, reply assistance and the wake word are all off. */
    var stopped: Boolean
        get() = prefs.getBoolean("kill_switch", false)
        set(v) = prefs.edit().putBoolean("kill_switch", v).commit().let { }

    var voiceLanguage: String
        get() = prefs.getString("voice_language", "auto")!!.takeIf { it in VOICE_LANGUAGES } ?: "auto"
        set(v) = prefs.edit().putString("voice_language", v).apply()

    var outputScript: String
        get() = prefs.getString("output_script", "native")!!.takeIf { it in SCRIPTS } ?: "native"
        set(v) = prefs.edit().putString("output_script", v).apply()

    var voiceMode: String
        get() = prefs.getString("voice_mode", "dictate")!!.takeIf { it in VOICE_MODES } ?: "dictate"
        set(v) = prefs.edit().putString("voice_mode", v).apply()

    var translateTarget: String
        get() = prefs.getString("translate_target", "en")!!.takeIf { it in TARGETS } ?: "en"
        set(v) = prefs.edit().putString("translate_target", v).apply()

    /** "Smart punctuation": the LLM tidies punctuation/fillers of a dictation (not exact). */
    var smartPunctuation: Boolean
        get() = prefs.getBoolean("smart_punctuation", false)
        set(v) = prefs.edit().putBoolean("smart_punctuation", v).apply()

    /** Use the phone's own speech recognizer for dictation when the PC is unreachable. */
    var onDeviceFallback: Boolean
        get() = prefs.getBoolean("on_device_fallback", true)
        set(v) = prefs.edit().putBoolean("on_device_fallback", v).apply()

    var keyboardLanguage: String
        get() = prefs.getString("keyboard_language", "en") ?: "en"
        set(v) = prefs.edit().putString("keyboard_language", v).apply()

    var replyAssist: Boolean
        get() = prefs.getBoolean("reply_assist", false)
        set(v) = prefs.edit().putBoolean("reply_assist", v).apply()

    var memoryEnabled: Boolean
        get() = prefs.getBoolean("memory_enabled", true)
        set(v) = prefs.edit().putBoolean("memory_enabled", v).apply()

    var memoryRetentionDays: Int
        get() = prefs.getInt("memory_retention_days", 7).coerceIn(1, 90)
        set(v) = prefs.edit().putInt("memory_retention_days", v.coerceIn(1, 90)).apply()

    var privateApps: Set<String>
        get() = prefs.getStringSet("private_apps", null)?.toSet() ?: SecureFieldPolicy.DEFAULT_PRIVATE_APPS
        set(v) = prefs.edit().putStringSet("private_apps", v.map { it.trim() }.filter { it.isNotEmpty() }.toSet()).apply()

    var profile: JSONObject
        get() = prefs.getString("profile_enc", null)?.let { crypto.decryptString(it) }
            ?.let { runCatching { JSONObject(it) }.getOrNull() } ?: JSONObject()
        set(v) = prefs.edit().putString("profile_enc", crypto.encryptString(v.toString())).apply()

    var contacts: JSONArray
        get() = prefs.getString("contacts_enc", null)?.let { crypto.decryptString(it) }
            ?.let { runCatching { JSONArray(it) }.getOrNull() } ?: JSONArray()
        set(v) = prefs.edit().putString("contacts_enc", crypto.encryptString(v.toString())).apply()

    fun client(): BoloServerClient = BoloServerClient(serverUrl, token)

    fun requestProfile(contactName: String? = null): JSONObject =
        Personalization.requestProfile(profile, contacts, contactName)

    /** Everything the settings screen shows (never the token itself). */
    fun toMap(): Map<String, Any?> = mapOf(
        "serverUrl" to serverUrl,
        "hasToken" to token.isNotBlank(),
        "stopped" to stopped,
        "voiceLanguage" to voiceLanguage,
        "outputScript" to outputScript,
        "voiceMode" to voiceMode,
        "translateTarget" to translateTarget,
        "smartPunctuation" to smartPunctuation,
        "onDeviceFallback" to onDeviceFallback,
        "replyAssist" to replyAssist,
        "memoryEnabled" to memoryEnabled,
        "memoryRetentionDays" to memoryRetentionDays,
        "privateApps" to privateApps.sorted(),
        "profile" to profile.toString(),
        "contacts" to contacts.toString(),
    )
}
