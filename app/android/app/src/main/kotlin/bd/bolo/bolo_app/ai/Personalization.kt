package bd.bolo.bolo_app.ai

import org.json.JSONArray
import org.json.JSONObject

/**
 * The user's writing profile and per-contact preferences, written by the user in
 * Settings → AI keyboard & replies. Stored encrypted on the phone; sent to the PC server
 * only as part of a request the user started.
 *
 * profile:  {"name", "style", "personality", "instructions"}
 * contacts: [{"name", "relationship", "tone", "language", "notes", "excluded"}]
 */
object Personalization {
    fun normalizeName(name: String): String =
        name.lowercase().replace(Regex("[^\\p{L}\\p{N}]+"), " ").trim()

    fun findContact(contacts: JSONArray?, name: String?): JSONObject? {
        if (contacts == null || name.isNullOrBlank()) return null
        val wanted = normalizeName(name)
        if (wanted.isEmpty()) return null
        for (i in 0 until contacts.length()) {
            val c = contacts.optJSONObject(i) ?: continue
            if (normalizeName(c.optString("name")) == wanted) return c
        }
        return null
    }

    /** True if the user excluded this contact or group from reply assistance and memory. */
    fun isExcluded(contacts: JSONArray?, name: String?): Boolean =
        findContact(contacts, name)?.optBoolean("excluded", false) == true

    /** The profile sent with a request: the user's own fields plus this contact's notes. */
    fun requestProfile(profile: JSONObject?, contacts: JSONArray?, contactName: String?): JSONObject {
        val out = JSONObject()
        for (key in listOf("name", "style", "personality", "instructions")) {
            val v = profile?.optString(key, "")?.trim().orEmpty()
            if (v.isNotEmpty()) out.put(key, v)
        }
        val contact = findContact(contacts, contactName)
        if (contact != null || !contactName.isNullOrBlank()) {
            val c = JSONObject().put("name", contactName ?: contact?.optString("name"))
            for (key in listOf("relationship", "tone", "language", "notes")) {
                val v = contact?.optString(key, "")?.trim().orEmpty()
                if (v.isNotEmpty()) c.put(key, v)
            }
            out.put("contact", c)
        }
        return out
    }
}
