package bd.bolo.bolo_app

import android.Manifest
import android.app.KeyguardManager
import android.app.NotificationManager
import android.app.SearchManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.MediaStore
import android.provider.Settings
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.speech.RecognitionService
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import bd.bolo.bolo_app.ai.AiChannel
import bd.bolo.bolo_app.ai.AiSettings
import bd.bolo.bolo_app.access.AccessSettings
import bd.bolo.bolo_app.access.BackupCrypto
import bd.bolo.bolo_app.access.FindPhone
import bd.bolo.bolo_app.access.BackgroundNotices
import bd.bolo.bolo_app.access.BoloAccessibilityService
import bd.bolo.bolo_app.access.PhoneAccess
import bd.bolo.bolo_app.access.PhoneData
import bd.bolo.bolo_app.comms.BoloNotificationListener

/**
 * Bolo's bridge to the phone ("bolo/device" channel): calling, playing music,
 * opening apps, the hands-free wake word service, and showing over the lock
 * screen when the user calls Bolo by name.
 *
 * Every action here runs only because the user asked for it (by voice or tap)
 * in the Flutter UI; nothing runs in the background except the wake word
 * listener, which the user switches on in Settings.
 */
class MainActivity : FlutterActivity() {

    companion object {
        /** A [WakeTicket]: opens Bolo listening. Without a valid one Bolo just opens. */
        const val EXTRA_WAKE = "bolo.wake"
        /** A call not picked up by the UI this long after (slow start, a setup screen) is dropped. */
        private const val WAKE_EXPIRES_MS = 30_000L

        /** What a background notification asks Bolo to show ("money_sms", "hands_free"). */
        const val EXTRA_ACTION = "bolo.action"
        private const val CHANNEL = "bolo/device"
        private const val REQ_PERMISSION = 4100
        private const val REQ_SAVE_BACKUP = 4101
        private const val REQ_OPEN_BACKUP = 4102
        private const val REQ_OWNER = 4103

        @Volatile private var visible: MainActivity? = null

        /** Bolo is in front of the user right now. */
        val onScreen get() = visible != null

        /** Called by the wake service. True if Bolo was on screen and got the event. */
        fun deliverWake(): Boolean {
            val activity = visible ?: return false
            activity.runOnUiThread { activity.handleWake() }
            return true
        }
    }

    private var channel: MethodChannel? = null
    private val tools by lazy { DeviceTools(this) }
    private var pendingWakeAt: Long? = null
    private var pendingPermission: MethodChannel.Result? = null
    private var wakeSessionOverLock = false
    private var aiChannel: AiChannel? = null
    private var pendingAction: String? = null
    private val phoneData by lazy { PhoneData(this) }
    private val speechFocus by lazy { SpeechFocus(this) { channel?.invokeMethod("onSpeechFocusLost", null) } }
    private var pendingOwner: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(::onCall)
        }
        // A notification tap that started the app: Flutter asks for it with consumeAction.
        // AI keyboard and reply assistant settings (docs/17).
        aiChannel = AiChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        speechFocus.release()
        aiChannel?.dispose()
        aiChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (WakeTicket.redeem(intent?.getStringExtra(EXTRA_WAKE))) prepareWake()
        takeAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (WakeTicket.redeem(intent.getStringExtra(EXTRA_WAKE))) handleWake()
        takeAction(intent)
        pendingAction?.let { a -> channel?.let { it.invokeMethod("onAction", a); pendingAction = null } }
    }

    /** A tap on one of Bolo's background notifications (BackgroundNotices). */
    private fun takeAction(intent: Intent?) {
        val action = intent?.getStringExtra(EXTRA_ACTION) ?: return
        intent.removeExtra(EXTRA_ACTION)
        getSystemService(NotificationManager::class.java).cancel(
            if (action == "money_sms") BackgroundNotices.ID_MONEY_SMS else BackgroundNotices.ID_HANDS_FREE,
        )
        pendingAction = action
    }

    override fun onResume() {
        super.onResume()
        visible = this
    }

    override fun onPause() {
        if (visible === this) visible = null
        super.onPause()
    }

    // ---------------- wake word → Bolo appears ----------------

    /** Show over the lock screen and turn the screen on for this session. */
    private fun prepareWake() {
        getSystemService(NotificationManager::class.java).cancel(7002)
        val locked = getSystemService(KeyguardManager::class.java).isKeyguardLocked
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            // Called by voice: always light the screen; show over the lock
            // screen only for this session (personal data stays hidden).
            setTurnScreenOn(true)
            if (locked) setShowWhenLocked(true)
        }
        if (locked) wakeSessionOverLock = true
        pendingWakeAt = SystemClock.elapsedRealtime()
    }

    private fun handleWake() {
        prepareWake()
        val ch = channel ?: return
        pendingWakeAt = null
        ch.invokeMethod("onWake", mapOf("locked" to wakeSessionOverLock))
    }

    private fun endWakeSession() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(false)
            setTurnScreenOn(false)
        }
        wakeSessionOverLock = false
    }

    // ---------------- method channel ----------------

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            if (tools.handles(call.method)) {
                @Suppress("UNCHECKED_CAST")
                val args = (call.arguments as? Map<String, Any?>) ?: emptyMap()
                result.success(tools.call(call.method, args))
                return
            }
            when (call.method) {
                "pressSend" -> pressSend(
                    call.argument<String>("channel") ?: "", call.argument<String>("text") ?: "",
                    call.argument<String>("name") ?: "", call.argument<String>("number") ?: "", result,
                )
                "consumeAction" -> {
                    result.success(pendingAction)
                    pendingAction = null
                }
                "accessStatus" -> result.success(PhoneAccess.status(this))
                "openAccess" -> result.success(PhoneAccess.open(this, call.argument<String>("name") ?: ""))
                "setMoneySmsAlerts" -> {
                    AccessSettings(this).moneySmsAlerts = call.argument<Boolean>("on") == true
                    result.success(null)
                }
                "location" -> phoneData.location { result.success(it) }
                "calendarEvents" -> {
                    val from = (call.argument<Number>("from") ?: 0).toLong()
                    val to = (call.argument<Number>("to") ?: 0).toLong()
                    PhoneData.background(this, { phoneData.calendarEvents(from, to) }) { result.success(it) }
                }
                "callLog" -> {
                    val limit = call.argument<Int>("limit") ?: 5
                    val missed = call.argument<Boolean>("missed") == true
                    PhoneData.background(this, { phoneData.callLog(limit, missed) }) { result.success(it) }
                }
                "sms" -> {
                    val limit = call.argument<Int>("limit") ?: 3
                    val financial = call.argument<Boolean>("financial") == true
                    val since = (call.argument<Number>("since") ?: 0).toLong()
                    PhoneData.background(this, { phoneData.sms(limit, financial, since) }) { result.success(it) }
                }
                "notificationsNow" -> {
                    val listener = BoloNotificationListener.instance
                    if (listener == null) {
                        result.success(mapOf("status" to if (PhoneAccess.status(this)["notification_access"] == true) "not_connected" else "needs_access"))
                    } else {
                        val only = call.argument<List<String>>("packages")?.toSet()
                        result.success(mapOf("status" to "done", "items" to listener.current(call.argument<Int>("limit") ?: 5, only)))
                    }
                }
                "screenAction" -> screenAction(
                    call.argument<String>("action") ?: "",
                    call.argument<String>("label") ?: "",
                    call.argument<String>("text") ?: "",
                    result,
                )
                // v1.5: "where is my phone?"
                "findPhone" -> result.success(FindPhone.start(this))
                "findPhoneStop" -> {
                    FindPhone.stop(this)
                    result.success(null)
                }
                "findPhoneRinging" -> result.success(FindPhone.ringing)
                // v1.5: backup files (Android's own file picker; Bolo never chooses the place).
                "saveBackupFile" -> saveBackupFile(call.argument<String>("name") ?: "bolo-backup.bolo", call.argument<ByteArray>("bytes"), result)
                "openBackupFile" -> openBackupFile(result)
                "encryptBackup" -> crypt(call.argument<ByteArray>("bytes"), call.argument<String>("password"), encrypt = true, result)
                "decryptBackup" -> crypt(call.argument<ByteArray>("bytes"), call.argument<String>("password"), encrypt = false, result)
                "isEncryptedBackup" -> result.success(call.argument<ByteArray>("bytes")?.let(BackupCrypto::isEncrypted) == true)
                "consumeWake" -> {
                    val had = pendingWakeAt?.let { SystemClock.elapsedRealtime() - it < WAKE_EXPIRES_MS } == true
                    pendingWakeAt = null
                    result.success(mapOf("wake" to had, "locked" to wakeSessionOverLock))
                }
                "primaryAbi" -> result.success(Build.SUPPORTED_ABIS.firstOrNull() ?: "")
                "isLocked" -> result.success(getSystemService(KeyguardManager::class.java).isKeyguardLocked)
                "requestUnlock" -> requestUnlock(result)
                // v1.9.2: Bolo's own lock, with the phone's fingerprint, face or PIN.
                "confirmOwner" -> confirmOwner(result)
                "hideInRecents" -> {
                    hideInRecents(call.argument<Boolean>("on") == true)
                    result.success(null)
                }
                "speechFocus" -> {
                    if (call.argument<Boolean>("on") == true) speechFocus.ask() else speechFocus.release()
                    result.success(null)
                }
                "endWakeSession" -> {
                    endWakeSession()
                    result.success(null)
                }
                "requestPermission" -> requestPermission(call.argument<String>("name") ?: "", result)
                "hasPermission" -> result.success(hasPermission(call.argument<String>("name") ?: ""))
                "callNumber" -> result.success(callNumber(call.argument<String>("number") ?: ""))
                "playMedia" -> result.success(
                    playMedia(call.argument<String>("query") ?: "", call.argument<Boolean>("youtube") == true),
                )
                "openApp" -> result.success(openApp(call.argument<String>("name") ?: ""))
                "emergencyStopped" -> result.success(AiSettings(this).stopped)
                // "Stop listening" was tapped on the notification (reported once).
                "consumeHandsFreeOff" -> result.success(AccessSettings(this).consumeHandsFreeOff())
                "wakeStart" -> {
                    if (AiSettings(this).stopped) {
                        result.success(false)
                        return
                    }
                    val i = WakeWordService.intent(this, WakeWordService.ACTION_START)
                        .putExtra(WakeWordService.EXTRA_NAME, call.argument<String>("name") ?: "bolo")
                        .putExtra(WakeWordService.EXTRA_LABEL, call.argument<String>("label") ?: "Bolo")
                        .putExtra(WakeWordService.EXTRA_THRESHOLD, (call.argument<Double>("threshold") ?: 0.6).toFloat())
                    ContextCompat.startForegroundService(this, i)
                    AccessSettings(this).handsFreeWanted = true
                    getSystemService(NotificationManager::class.java).cancel(BackgroundNotices.ID_HANDS_FREE)
                    result.success(true)
                }
                "wakeStop" -> {
                    AccessSettings(this).handsFreeWanted = false
                    if (WakeWordService.running) startService(WakeWordService.intent(this, WakeWordService.ACTION_STOP))
                    result.success(null)
                }
                "wakePause" -> {
                    if (WakeWordService.running) startService(WakeWordService.intent(this, WakeWordService.ACTION_PAUSE))
                    result.success(null)
                }
                "wakeResume" -> {
                    if (WakeWordService.running) startService(WakeWordService.intent(this, WakeWordService.ACTION_RESUME))
                    result.success(null)
                }
                "speechEnvironment" -> result.success(speechEnvironment())
                "wakeStatus" -> result.success(mapOf("running" to WakeWordService.running, "listening" to WakeWordService.listening))
                "wakeKnowsName" -> {
                    val name = call.argument<String>("name") ?: ""
                    Thread {
                        val ok = try { WakeModel.knows(this, name) } catch (e: Exception) { false }
                        runOnUiThread { result.success(ok) }
                    }.start()
                }
                "canAppearOverApps" -> result.success(Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || Settings.canDrawOverlays(this))
                "openAppearOverAppsSettings" -> {
                    startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
                    result.success(null)
                }
                "canUseFullScreen" -> result.success(
                    Build.VERSION.SDK_INT < 34 || getSystemService(NotificationManager::class.java).canUseFullScreenIntent(),
                )
                "openFullScreenSettings" -> {
                    if (Build.VERSION.SDK_INT >= 34) {
                        startActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("device_error", e.message, null)
        }
    }

    private fun requestUnlock(result: MethodChannel.Result) {
        val km = getSystemService(KeyguardManager::class.java)
        if (!km.isKeyguardLocked) {
            result.success(true)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.success(false)
            return
        }
        km.requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
            override fun onDismissSucceeded() = result.success(true)
            override fun onDismissCancelled() = result.success(false)
            override fun onDismissError() = result.success(false)
        })
    }

    // ---------------- app lock (v1.9.2) ----------------

    /**
     * Android's own screen confirms the owner; Bolo only learns yes or no.
     * "confirmed", "cancelled", "no_screen_lock" or "failed". No permission.
     */
    private fun confirmOwner(result: MethodChannel.Result) {
        val km = getSystemService(KeyguardManager::class.java)
        if (!km.isDeviceSecure) {
            result.success("no_screen_lock")
            return
        }
        @Suppress("DEPRECATION") // BiometricPrompt would need a permission and a second PIN path before Android 11.
        val intent = km.createConfirmDeviceCredentialIntent(null, null)
        if (intent == null) {
            result.success("failed")
            return
        }
        pendingOwner?.success("cancelled")
        pendingOwner = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_OWNER)
        } catch (e: Exception) {
            pendingOwner = null
            result.success("failed")
        }
    }

    /** Android 13+ can hide only the recent-apps picture; before that, screenshots of Bolo are blocked too. */
    private fun hideInRecents(on: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(!on)
        } else if (on) {
            window.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    // ---------------- permissions ----------------

    private fun hasPermission(name: String): Boolean = PhoneAccess.hasPermission(this, name)

    private fun requestPermission(name: String, result: MethodChannel.Result) {
        val ps = PhoneAccess.permissionsFor(name)
        if (ps == null || hasPermission(name)) {
            result.success(true)
            return
        }
        pendingPermission?.success(false)
        pendingPermission = result
        ActivityCompat.requestPermissions(this, ps, REQ_PERMISSION)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_PERMISSION) {
            // SMS asks for two (read + receive): reading is what the feature needs.
            pendingPermission?.success(grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED)
            pendingPermission = null
        }
    }

    // ---------------- screen control (accessibility, v1.4) ----------------

    /** Presses Send for the message just confirmed and prepared (v1.9.4). */
    private fun pressSend(channel: String, text: String, name: String, number: String, result: MethodChannel.Result) {
        val service = BoloAccessibilityService.instance
        val pkg = if (channel == "whatsapp") tools.whatsappPackage() else android.provider.Telephony.Sms.getDefaultSmsPackage(this)
        when {
            service == null -> result.success(if (BoloAccessibilityService.isEnabled(this)) "not_connected" else "needs_access")
            pkg == null -> result.success("no_app")
            else -> service.pressSend(pkg, text, name, number) { result.success(it) }
        }
    }

    /**
     * Back, scroll, tap, read and screenshot act on the app behind Bolo, so
     * Bolo first steps aside (moves its task back), waits for that app to be
     * in front, then acts. Home, recents, notifications, quick settings and
     * lock act right away.
     */
    private fun screenAction(action: String, label: String, text: String, result: MethodChannel.Result) {
        val service = BoloAccessibilityService.instance
        if (service == null) {
            result.success(mapOf("status" to if (BoloAccessibilityService.isEnabled(this)) "not_connected" else "needs_access"))
            return
        }
        val behind = action in setOf("back", "scroll_down", "scroll_up", "tap", "read", "screenshot", "type")
        fun act(): Map<String, Any?> = when (action) {
            "read" -> service.readScreen()
            "scroll_down" -> service.scroll(true)
            "scroll_up" -> service.scroll(false)
            "tap" -> service.tap(label)
            "type" -> service.typeText(text)
            else -> mapOf("status" to service.global(action))
        }
        if (!behind) {
            result.success(act())
            return
        }
        moveTaskToBack(true)
        val view = window.decorView
        fun attempt(left: Int) {
            val r = try { act() } catch (e: Exception) { mapOf("status" to "failed") }
            // The app behind may still be coming forward (slow phones): try again once.
            if (left > 0 && r["status"] in setOf("bolo_in_front", "no_window")) {
                view.postDelayed({ attempt(left - 1) }, 700L)
            } else {
                result.success(r)
            }
        }
        view.postDelayed({ attempt(1) }, if (action == "screenshot") 900L else 700L)
    }

    // ---------------- backup files (v1.5) ----------------

    private var pendingFile: MethodChannel.Result? = null
    private var pendingSave: ByteArray? = null

    /**
     * Android's "save as" screen; the user picks where. "saved" (read back and
     * the same), "unverified" (written, but couldn't be checked), "cancelled"
     * or "failed" (the unfinished file is removed if possible).
     */
    private fun saveBackupFile(name: String, bytes: ByteArray?, result: MethodChannel.Result) {
        if (bytes == null || bytes.isEmpty()) {
            result.success("failed")
            return
        }
        pendingFile?.success("cancelled")
        pendingFile = result
        pendingSave = bytes
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/octet-stream")
            .putExtra(Intent.EXTRA_TITLE, name.replace(Regex("[^A-Za-z0-9._-]"), "_"))
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_SAVE_BACKUP)
        } catch (e: ActivityNotFoundException) {
            pendingFile = null
            pendingSave = null
            result.success("no_app")
        }
    }

    /** Android's file picker; the chosen file's bytes (at most 50 MB), or null. */
    private fun openBackupFile(result: MethodChannel.Result) {
        pendingFile?.success(null)
        pendingFile = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_OPEN_BACKUP)
        } catch (e: ActivityNotFoundException) {
            pendingFile = null
            result.success(null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_OWNER) {
            pendingOwner?.success(if (resultCode == RESULT_OK) "confirmed" else "cancelled")
            pendingOwner = null
            return
        }
        if (requestCode != REQ_SAVE_BACKUP && requestCode != REQ_OPEN_BACKUP) return
        val result = pendingFile ?: return
        pendingFile = null
        val uri = data?.data
        if (requestCode == REQ_SAVE_BACKUP) {
            val bytes = pendingSave
            pendingSave = null
            if (resultCode != RESULT_OK || uri == null || bytes == null) {
                result.success("cancelled")
                return
            }
            Thread {
                val written = try {
                    contentResolver.openOutputStream(uri, "wt")?.use { it.write(bytes) } != null
                } catch (e: Exception) {
                    false
                }
                val answer = if (written) {
                    val same = try {
                        contentResolver.openInputStream(uri)?.use { it.readBytes().contentEquals(bytes) } == true
                    } catch (e: Exception) {
                        false
                    }
                    if (same) "saved" else "unverified"
                } else {
                    // Half a backup must not look like one.
                    runCatching { android.provider.DocumentsContract.deleteDocument(contentResolver, uri) }
                    "failed"
                }
                runOnUiThread { result.success(answer) }
            }.start()
        } else {
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            Thread {
                val bytes = try {
                    contentResolver.openInputStream(uri)?.use { input ->
                        val out = java.io.ByteArrayOutputStream()
                        val buf = ByteArray(64 * 1024)
                        var total = 0
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            total += n
                            if (total > 50 * 1024 * 1024) return@use null
                            out.write(buf, 0, n)
                        }
                        out.toByteArray()
                    }
                } catch (e: Exception) {
                    null
                }
                runOnUiThread { result.success(bytes) }
            }.start()
        }
    }

    /** Password protection, off the UI thread (the key derivation takes a moment). */
    private fun crypt(bytes: ByteArray?, password: String?, encrypt: Boolean, result: MethodChannel.Result) {
        if (bytes == null || password.isNullOrEmpty()) {
            result.success(null)
            return
        }
        Thread {
            val out = try {
                if (encrypt) BackupCrypto.encrypt(bytes, password.toCharArray()) else BackupCrypto.decrypt(bytes, password.toCharArray())
            } catch (e: Exception) {
                null
            }
            runOnUiThread { result.success(out) }
        }.start()
    }

    // ---------------- actions ----------------

    /** Places the call directly if allowed, otherwise opens the dialer with the number filled in. */
    private fun callNumber(number: String): String {
        val clean = number.filter { it.isDigit() || it == '+' }
        if (clean.length < 3) return "invalid"
        val uri = Uri.fromParts("tel", clean, null)
        return if (hasPermission("phone")) {
            startActivity(Intent(Intent.ACTION_CALL, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            "called"
        } else {
            startActivity(Intent(Intent.ACTION_DIAL, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            "dialer"
        }
    }

    /**
     * "Play X": asks the phone's music apps (Spotify, YouTube Music, ...)
     * through Android's standard play-from-search intent; falls back to a
     * YouTube search.
     */
    private fun playMedia(query: String, youtubeOnly: Boolean = false): String {
        val search = Intent(MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH)
            .putExtra(SearchManager.QUERY, query)
            .putExtra(MediaStore.EXTRA_MEDIA_FOCUS, "vnd.android.cursor.item/*")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (!youtubeOnly && query.isNotBlank() && search.resolveActivity(packageManager) != null) {
            try {
                startActivity(search)
                return "player"
            } catch (_: ActivityNotFoundException) {}
        }
        val q = if (query.isBlank()) "bangla song" else query
        val yt = Intent(Intent.ACTION_VIEW, Uri.parse("https://www.youtube.com/results?search_query=" + Uri.encode(q)))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            startActivity(yt)
            "youtube"
        } catch (_: ActivityNotFoundException) {
            "none"
        }
    }

    /** Opens an installed app whose name best matches [name]; returns its label or null. */
    private fun openApp(name: String): String? {
        val wanted = name.lowercase().replace(Regex("[^\\p{L}\\p{N}]"), "")
        if (wanted.isEmpty()) return null
        val pm = packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val apps = pm.queryIntentActivities(launcher, 0)
        var best: Pair<String, String>? = null // label, package
        var bestScore = 0
        for (info in apps) {
            val label = info.loadLabel(pm).toString()
            val norm = label.lowercase().replace(Regex("[^\\p{L}\\p{N}]"), "")
            val score = when {
                norm == wanted -> 3
                norm.isNotEmpty() && (norm.startsWith(wanted) || wanted.startsWith(norm)) -> 2
                norm.contains(wanted) -> 1
                else -> 0
            }
            if (score > bestScore && info.activityInfo.packageName != packageName) {
                bestScore = score
                best = label to info.activityInfo.packageName
            }
        }
        val (label, pkg) = best ?: return null
        val launch = pm.getLaunchIntentForPackage(pkg) ?: return null
        startActivity(launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        return label
    }

    // ---------------- voice check (diagnostics) ----------------

    /**
     * Facts about the phone's speech recognition setup for the Voice check
     * screen. Shown only on the phone; nothing here is sent anywhere, and it
     * contains no audio or speech.
     */
    private fun speechEnvironment(): Map<String, Any?> {
        val pm = packageManager
        fun version(pkg: String): String? = try {
            val info = pm.getPackageInfo(pkg, 0)
            val enabled = info.applicationInfo?.enabled != false
            (info.versionName ?: "?") + if (enabled) "" else " (disabled)"
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
        val services = pm.queryIntentServices(Intent(RecognitionService.SERVICE_INTERFACE), 0)
            .mapNotNull { it.serviceInfo?.packageName }
            .distinct()
        val inputs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            getSystemService(AudioManager::class.java).getDevices(AudioManager.GET_DEVICES_INPUTS).map {
                when (it.type) {
                    AudioDeviceInfo.TYPE_BUILTIN_MIC -> "builtin_mic"
                    AudioDeviceInfo.TYPE_BLUETOOTH_SCO -> "bluetooth"
                    AudioDeviceInfo.TYPE_WIRED_HEADSET -> "wired_headset"
                    AudioDeviceInfo.TYPE_USB_DEVICE, AudioDeviceInfo.TYPE_USB_HEADSET -> "usb"
                    else -> "type_${it.type}"
                }
            }.distinct()
        } else emptyList()
        // Bolo's replies play on the media stream.
        val audio = getSystemService(AudioManager::class.java)
        val outputs = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).map {
            when (it.type) {
                AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> "speaker"
                AudioDeviceInfo.TYPE_BUILTIN_EARPIECE -> "earpiece"
                AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLUETOOTH_SCO -> "bluetooth"
                AudioDeviceInfo.TYPE_WIRED_HEADSET, AudioDeviceInfo.TYPE_WIRED_HEADPHONES -> "wired"
                else -> "type_${it.type}"
            }
        }.distinct()
        return mapOf(
            "ttsEngine" to Settings.Secure.getString(contentResolver, Settings.Secure.TTS_DEFAULT_SYNTH),
            "mediaVolume" to "${audio.getStreamVolume(AudioManager.STREAM_MUSIC)}/${audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)}",
            "mediaMuted" to audio.isStreamMute(AudioManager.STREAM_MUSIC),
            "audioOutputs" to outputs,
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "android" to Build.VERSION.RELEASE,
            "sdk" to Build.VERSION.SDK_INT,
            // The recognizer Android uses by default (what speech_to_text gets).
            "defaultRecognizer" to Settings.Secure.getString(contentResolver, "voice_recognition_service"),
            "recognizers" to services,
            "recognitionAvailable" to SpeechRecognizer.isRecognitionAvailable(this),
            "onDeviceAvailable" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                SpeechRecognizer.isOnDeviceRecognitionAvailable(this)),
            "googleApp" to version("com.google.android.googlequicksearchbox"),
            "speechServices" to version("com.google.android.tts"),
            "playServices" to version("com.google.android.gms"),
            "micInputs" to inputs,
            "wakeWordListening" to WakeWordService.listening,
        )
    }
}
