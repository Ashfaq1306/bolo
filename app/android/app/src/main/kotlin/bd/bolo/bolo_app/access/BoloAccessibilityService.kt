package bd.bolo.bolo_app.access

import android.accessibilityservice.AccessibilityService
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import bd.bolo.bolo_app.ai.AiSettings
import bd.bolo.bolo_app.ai.SecureFieldPolicy
import bd.bolo.bolo_app.ai.SensitiveText

/**
 * "Screen control" (v1.4): lets the user drive the phone by voice after they
 * switch Bolo on in Android's Accessibility settings themselves.
 *
 * What it can do, only when the user asks:
 * - system buttons: back, home, recent apps, notifications, quick settings,
 *   screenshot, lock screen;
 * - read the text of the app behind Bolo aloud;
 * - scroll that app, or tap a button in it by its label (Bolo asks first);
 * - (v1.5) write text the user dictated into the text box in front (asked
 *   first); it presses nothing there;
 * - (v1.9.4) press Send for one WhatsApp or SMS message, right after the user
 *   confirmed its words and receiver in Bolo ([pressSend], [SendRules]).
 *
 * What it never does (enforced here, not only in Flutter):
 * - read or tap password fields, private apps (banking, bKash, Nagad,
 *   authenticators, the user's list) or Android's own settings, permission
 *   and installer screens;
 * - tap other buttons that send, pay, buy, confirm, delete, install, allow or sign
 *   in (Bolo never completes those for the user);
 * - keep anything: screen text is returned once and dropped, never stored,
 *   logged or sent. It listens only to "window changed" events, to know
 *   which app is in front.
 */
class BoloAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile var instance: BoloAccessibilityService? = null
            private set

        fun isEnabled(context: Context): Boolean {
            val enabled = Settings.Secure.getString(context.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: return false
            val me = ComponentName(context, BoloAccessibilityService::class.java)
            return enabled.split(':').any { ComponentName.unflattenFromString(it) == me }
        }

        /** Packages Bolo never reads or taps, whatever the user says. */
        private val protectedPackages = setOf(
            "com.android.settings", "com.android.permissioncontroller", "com.google.android.permissioncontroller",
            "com.android.packageinstaller", "com.google.android.packageinstaller", "com.android.vending",
            "com.google.android.gms", "com.android.systemui",
        )

        /** Buttons Bolo refuses to press: sending, paying, confirming, deleting, granting. */
        val riskyLabel = Regex(
            "\\b(send|pay|payment|buy|purchase|order|checkout|confirm|transfer|cash ?out|delete|remove|erase|uninstall|install|" +
                "submit|allow|accept|agree|grant|sign ?in|log ?in|login|password|pin|otp|unlock|reset)\\b|" +
                "পাঠান|পাঠাও|পেমেন্ট|পে করুন|কিনুন|অর্ডার|নিশ্চিত|কনফার্ম|ট্রান্সফার|মুছুন|মুছে|ডিলিট|সাবমিট|" +
                "অনুমতি|সম্মতি|লগ ?ইন|সাইন ?ইন|পাসওয়ার্ড|পিন",
            RegexOption.IGNORE_CASE,
        )

        /**
         * The first risky label among everything the click would press: the
         * clickable node and what it contains. The label the user asked for
         * may be plain text ("1200") inside a "Place order" button.
         */
        fun firstRisky(labels: Iterable<String?>): String? =
            labels.firstOrNull { !it.isNullOrBlank() && riskyLabel.containsMatchIn(it) }

        /**
         * The labels of [root] and everything under it, or null when there are
         * more than [maxNodes] nodes: then Bolo can't know what the click
         * presses and refuses (fail closed).
         */
        fun <N> labelsUnder(root: N, children: (N) -> List<N?>, labelsOf: (N) -> List<String?>, maxNodes: Int = 60): List<String?>? {
            val out = mutableListOf<String?>()
            val queue = ArrayDeque<N>().apply { add(root) }
            var seen = 0
            while (queue.isNotEmpty()) {
                if (++seen > maxNodes) return null
                val n = queue.removeFirst()
                out += labelsOf(n)
                children(n).forEach { c -> if (c != null) queue.add(c) }
            }
            return out
        }
    }

    /** The last app the user had in front (not Bolo, not the system bars). */
    @Volatile var lastApp: String? = null
        private set

    override fun onServiceConnected() {
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg != packageName && pkg != "com.android.systemui") lastApp = pkg
    }

    override fun onInterrupt() {}

    override fun onUnbind(intent: Intent?): Boolean {
        if (instance === this) instance = null
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    // ---------------- system buttons ----------------

    fun global(action: String): String {
        val code = when (action) {
            "back" -> GLOBAL_ACTION_BACK
            "home" -> GLOBAL_ACTION_HOME
            "recents" -> GLOBAL_ACTION_RECENTS
            "notifications" -> GLOBAL_ACTION_NOTIFICATIONS
            "quick_settings" -> GLOBAL_ACTION_QUICK_SETTINGS
            "power_menu" -> GLOBAL_ACTION_POWER_DIALOG
            "screenshot" -> if (Build.VERSION.SDK_INT >= 28) GLOBAL_ACTION_TAKE_SCREENSHOT else return "unsupported"
            "lock" -> if (Build.VERSION.SDK_INT >= 28) GLOBAL_ACTION_LOCK_SCREEN else return "unsupported"
            else -> return "invalid"
        }
        return if (performGlobalAction(code)) "done" else "failed"
    }

    // ---------------- the app in front ----------------

    private fun privateApps(): Set<String> =
        runCatching { AiSettings(this).privateApps }.getOrDefault(SecureFieldPolicy.DEFAULT_PRIVATE_APPS) + SecureFieldPolicy.DEFAULT_PRIVATE_APPS

    private fun launcherPackage(): String? = packageManager.resolveActivity(
        Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME), android.content.pm.PackageManager.MATCH_DEFAULT_ONLY,
    )?.activityInfo?.packageName

    private fun appLabel(pkg: String): String = runCatching {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
    }.getOrDefault(pkg)

    /** The window in front, or a reason why Bolo won't touch it. */
    private fun frontWindow(): Pair<AccessibilityNodeInfo?, String> {
        val root = rootInActiveWindow ?: return null to "no_window"
        val pkg = root.packageName?.toString() ?: return null to "no_window"
        // Protected and private first: Settings also registers a fallback home
        // screen, so it can look like "the launcher" on some phones.
        return when {
            pkg == packageName -> null to "bolo_in_front"
            pkg in protectedPackages -> null to "protected"
            pkg in privateApps() -> null to "private_app"
            pkg == launcherPackage() -> null to "no_app"
            else -> root to "ok"
        }
    }

    /** The visible text of the app in front, top to bottom (max ~1500 characters). */
    fun readScreen(): Map<String, Any?> {
        val (root, why) = frontWindow()
        if (root == null) return mapOf("status" to why)
        val lines = mutableListOf<String>()
        var size = 0
        fun walk(n: AccessibilityNodeInfo?, depth: Int) {
            if (n == null || depth > 40 || size > 1500) return
            if (!n.isVisibleToUser) return
            if (n.isPassword) return
            val t = (n.text ?: n.contentDescription)?.toString()?.trim()
            if (!t.isNullOrEmpty() && !SensitiveText.isSensitive(t) && lines.lastOrNull() != t) {
                lines += t.take(300)
                size += t.length
            }
            for (i in 0 until n.childCount) walk(n.getChild(i), depth + 1)
        }
        walk(root, 0)
        val pkg = root.packageName.toString()
        return mapOf("status" to if (lines.isEmpty()) "empty" else "done", "app" to appLabel(pkg), "text" to lines.joinToString("\n").take(1600))
    }

    fun scroll(forward: Boolean): Map<String, Any?> {
        val (root, why) = frontWindow()
        if (root == null) return mapOf("status" to why)
        val queue = ArrayDeque<AccessibilityNodeInfo>().apply { add(root) }
        var seen = 0
        while (queue.isNotEmpty() && seen < 400) {
            val n = queue.removeFirst()
            seen++
            if (n.isScrollable && n.isVisibleToUser) {
                val action = if (forward) AccessibilityNodeInfo.ACTION_SCROLL_FORWARD else AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD
                return mapOf("status" to if (n.performAction(action)) "done" else "edge")
            }
            for (i in 0 until n.childCount) n.getChild(i)?.let(queue::add)
        }
        return mapOf("status" to "not_scrollable")
    }

    /** Editable, visible boxes on screen (at most [max] looked at). */
    private fun editableFields(root: AccessibilityNodeInfo, max: Int = 600): List<AccessibilityNodeInfo> {
        val out = mutableListOf<AccessibilityNodeInfo>()
        val queue = ArrayDeque<AccessibilityNodeInfo>().apply { add(root) }
        var seen = 0
        while (queue.isNotEmpty() && seen < max) {
            val n = queue.removeFirst()
            seen++
            if (n.isEditable && n.isVisibleToUser) out += n
            for (i in 0 until n.childCount) n.getChild(i)?.let(queue::add)
        }
        return out
    }

    /** Password, PIN, OTP, card boxes (the keyboard's own rules, SecureFieldPolicy). */
    private fun isSecretField(field: AccessibilityNodeInfo, pkg: String): Boolean {
        if (field.isPassword) return true
        val hint = if (Build.VERSION.SDK_INT >= 26) field.hintText?.toString() else null
        return SecureFieldPolicy.evaluate(
            inputType = field.inputType,
            imeOptions = 0,
            hint = hint ?: field.contentDescription?.toString(),
            fieldName = field.viewIdResourceName,
            packageName = pkg,
            privateApps = privateApps(),
            stopped = false,
        ).secure
    }

    /**
     * Writes [text] at the end of the text box in front: the focused box, or
     * the only box on screen. Refuses secret boxes and secret-looking text;
     * presses nothing (the user sends it).
     */
    fun typeText(text: String): Map<String, Any?> {
        val clean = text.trim()
        if (clean.isEmpty()) return mapOf("status" to "invalid")
        if (SensitiveText.isSensitive(clean)) return mapOf("status" to "sensitive")
        val (root, why) = frontWindow()
        if (root == null) return mapOf("status" to why)
        val pkg = root.packageName.toString()
        val focused = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)?.takeIf { it.isEditable && it.isVisibleToUser }
        val field = focused ?: editableFields(root).let { all ->
            when (all.size) {
                0 -> return mapOf("status" to "no_field", "app" to appLabel(pkg))
                1 -> all.single()
                else -> return mapOf("status" to "which_field", "app" to appLabel(pkg))
            }
        }
        if (isSecretField(field, pkg)) return mapOf("status" to "secure_field", "app" to appLabel(pkg))
        val shown = field.text?.toString().orEmpty()
        val hint = if (Build.VERSION.SDK_INT >= 26) field.hintText?.toString() else null
        val showingHint = (Build.VERSION.SDK_INT >= 26 && field.isShowingHintText) || (hint != null && shown == hint)
        val existing = if (showingHint) "" else shown
        val joined = when {
            existing.isBlank() -> clean
            existing.endsWith(" ") || existing.endsWith("\n") -> existing + clean
            else -> "$existing $clean"
        }
        val args = Bundle().apply { putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, joined) }
        if (!field.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)) return mapOf("status" to "failed", "app" to appLabel(pkg))
        field.refresh()
        val after = field.text?.toString()
        return mapOf("status" to if (after == null || after.contains(clean)) "done" else "failed", "app" to appLabel(pkg))
    }

    /** Everything visible in [root], or null when there is too much to be sure. */
    private fun visibleNodes(root: AccessibilityNodeInfo, max: Int = 1500): List<Pair<AccessibilityNodeInfo, Boolean>>? {
        val out = mutableListOf<Pair<AccessibilityNodeInfo, Boolean>>()
        // The second value: inside a list (something above it scrolls).
        val queue = ArrayDeque<Pair<AccessibilityNodeInfo, Boolean>>().apply { add(root to false) }
        while (queue.isNotEmpty()) {
            if (out.size >= max) return null
            val (n, inList) = queue.removeFirst()
            if (n.isVisibleToUser && !n.isPassword) out += n to inList
            // Text boxes scroll too, but they are not lists.
            // A short list doesn't scroll yet but still says that it is one.
            val below = inList || (!n.isEditable && (n.isScrollable || n.collectionInfo != null))
            for (i in 0 until n.childCount) n.getChild(i)?.let { queue.add(it to below) }
        }
        return out
    }

    private val main = Handler(Looper.getMainLooper())
    private var sending = false

    /**
     * Presses Send in [pkg] for the message Bolo just put there, after the
     * user confirmed [message] and the receiver. Waits for the chat to open;
     * presses at most once. [done] gets "sent" only when the message is then
     * seen in that chat ([SendRules.visiblySent]), "unsure" when Send was
     * pressed but that can't be seen, "already_sent" when it went
     * without Bolo (the user pressed Send) and is seen in the chat, and
     * otherwise why nothing was pressed. The screen is looked at only for
     * this and nothing of it is kept.
     */
    fun pressSend(pkg: String, message: String, name: String, number: String, done: (String) -> Unit) {
        if (sending) return done("busy")
        if (pkg in privateApps() || pkg in protectedPackages) return done("private_app")
        if (SensitiveText.isSensitive(message)) return done("sensitive")
        sending = true
        val start = SystemClock.uptimeMillis()
        var steady = 0
        var why = "not_ready"
        // Equal messages in the chat while the words were still in the box;
        // null until Bolo has seen them there, in the right chat.
        var waiting: Int? = null
        fun finish(r: String) {
            sending = false
            done(r)
        }
        fun look(): Pair<List<AccessibilityNodeInfo>, List<SendRules.Seen>>? {
            val root = rootInActiveWindow ?: return null
            if (root.packageName?.toString() != pkg) return null
            val nodes = visibleNodes(root) ?: return null
            return nodes.map { it.first } to nodes.map { (n, inList) ->
                SendRules.Seen(n.viewIdResourceName, n.text?.toString(), n.contentDescription?.toString(), n.isEditable, inList)
            }
        }
        fun after(left: Int, before: Int) {
            val seen = runCatching { look() }.getOrNull()?.second
            when {
                seen != null && SendRules.visiblySent(seen, message, name, number, before) -> finish("sent")
                left <= 0 -> finish("unsure")
                else -> main.postDelayed({ after(left - 1, before) }, 250)
            }
        }
        fun attempt() {
            if (AiSettings(this).stopped) return finish("stopped")
            // On a slow phone one look can take seconds: when the last one was
            // right, the second look it needs may come a little later.
            if (SystemClock.uptimeMillis() - start > if (steady > 0) 15000 else 9000) return finish(why)
            val found = runCatching { look() }.getOrNull()
            found?.second?.let { seen ->
                if (SendRules.box(seen, message) != null && SendRules.rightChat(seen, name, number)) {
                    // The most ever seen: the chat may still be loading.
                    waiting = maxOf(waiting ?: 0, SendRules.bubbles(seen, message))
                } else {
                    SendRules.withoutBolo(seen, message, name, number, waiting)?.let { return finish(it) }
                }
            }
            val button = found?.second?.let { seen ->
                when {
                    SendRules.box(seen, message) == null -> null.also { why = "no_text" }
                    !SendRules.rightChat(seen, name, number) -> null.also { why = "other_chat" }
                    else -> SendRules.sendButton(seen).also { if (it == null) why = "no_button" }
                }
            }
            // Twice in a row, so an older chat still sliding away isn't used.
            steady = if (button == null) 0 else steady + 1
            if (button != null) why = "not_ready" // no longer what an earlier look saw
            if (button == null || steady < 2) {
                main.postDelayed({ attempt() }, 250)
                return
            }
            var target: AccessibilityNodeInfo? = found.first[button]
            var hops = 0
            while (target != null && !target.isClickable && hops < 4) {
                target = target.parent
                hops++
            }
            if (target == null || !target.isClickable || !target.isEnabled) return finish("no_button")
            // The button itself or its small wrapper, never a whole bar that
            // happens to be clickable and holds more than Send.
            if (hops > 0 && labelsUnder(
                    target,
                    children = { n -> (0 until n.childCount).map { n.getChild(it) } },
                    labelsOf = { n -> listOf(n.text?.toString()) },
                    maxNodes = 6,
                ) == null
            ) return finish("no_button")
            // The user may have sent or changed it a moment ago.
            val box = SendRules.box(found.second, message)?.let { found.first[it] }
            if (box == null || !box.refresh() || !SendRules.sameText(box.text?.toString(), message)) {
                steady = 0
                main.postDelayed({ attempt() }, 250)
                return
            }
            val before = maxOf(waiting ?: 0, SendRules.bubbles(found.second, message))
            if (!target.performAction(AccessibilityNodeInfo.ACTION_CLICK)) return finish("no_button")
            main.postDelayed({ after(12, before) }, 250)
        }
        main.postDelayed({ attempt() }, 500)
    }

    /** Finds a button by its visible label in the app in front and presses it. */
    fun tap(label: String): Map<String, Any?> {
        val wanted = label.trim().lowercase()
        if (wanted.isEmpty()) return mapOf("status" to "invalid")
        if (riskyLabel.containsMatchIn(wanted)) return mapOf("status" to "risky")
        val (root, why) = frontWindow()
        if (root == null) return mapOf("status" to why)
        var exact: AccessibilityNodeInfo? = null
        var partial: AccessibilityNodeInfo? = null
        val queue = ArrayDeque<AccessibilityNodeInfo>().apply { add(root) }
        var seen = 0
        while (queue.isNotEmpty() && seen < 800 && exact == null) {
            val n = queue.removeFirst()
            seen++
            if (n.isVisibleToUser && !n.isPassword && !n.isEditable) {
                val t = (n.text ?: n.contentDescription)?.toString()?.trim()?.lowercase()
                if (!t.isNullOrEmpty() && t.length <= 60) {
                    if (t == wanted) exact = n else if (partial == null && t.contains(wanted)) partial = n
                }
            }
            for (i in 0 until n.childCount) n.getChild(i)?.let(queue::add)
        }
        val target = exact ?: partial ?: return mapOf("status" to "not_found")
        val shown = (target.text ?: target.contentDescription)?.toString()?.trim() ?: label
        if (riskyLabel.containsMatchIn(shown)) return mapOf("status" to "risky", "label" to shown)
        var clickable: AccessibilityNodeInfo? = target
        var hops = 0
        while (clickable != null && !clickable.isClickable && hops < 6) {
            clickable = clickable.parent
            hops++
        }
        if (clickable == null || !clickable.isClickable) return mapOf("status" to "not_clickable", "label" to shown)
        val pressed = labelsUnder(
            clickable,
            children = { n -> (0 until n.childCount).map { n.getChild(it) } },
            labelsOf = { n -> listOf(n.text?.toString(), n.contentDescription?.toString()) },
        ) ?: return mapOf("status" to "risky", "label" to shown)
        firstRisky(pressed)?.let { return mapOf("status" to "risky", "label" to it.trim()) }
        return mapOf("status" to if (clickable.performAction(AccessibilityNodeInfo.ACTION_CLICK)) "done" else "failed", "label" to shown)
    }
}
