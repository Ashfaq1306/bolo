package bd.bolo.bolo_app

import android.app.Activity
import android.app.NotificationManager
import android.app.SearchManager
import android.app.role.RoleManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.os.SystemClock
import android.provider.AlarmClock
import android.provider.ContactsContract
import android.provider.MediaStore
import android.provider.Settings
import android.view.KeyEvent

/**
 * The phone actions behind Bolo's tools (lib/features/assistant/tools/).
 *
 * Rules every method follows:
 * - Only official Android APIs and documented intents. No accessibility
 *   automation, no root, no private app data.
 * - Each result says what really happened: "done" only when Android reported
 *   success (and the Dart side re-reads the state where it can, e.g. torch,
 *   volume, ringer); "opened" / "handed_off" when another app (Clock,
 *   WhatsApp, Gmail…) has to finish the job; "needs_access" or "unsupported"
 *   when Android doesn't allow it.
 * - Messages are only prepared here. After the user confirmed one in Bolo,
 *   BoloAccessibilityService.pressSend may press Send for it if the user
 *   switched Screen control on; otherwise, and for email, the user taps Send.
 */
class DeviceTools(private val activity: Activity) {

    private val main = Handler(Looper.getMainLooper())
    private val camera: CameraManager = activity.getSystemService(CameraManager::class.java)
    private val audio: AudioManager = activity.getSystemService(AudioManager::class.java)

    /** Last torch state reported by Android for the back camera. */
    @Volatile private var torchOn: Boolean? = null
    private var torchId: String? = null

    init {
        torchId = try {
            camera.cameraIdList.firstOrNull {
                camera.getCameraCharacteristics(it).get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
            }
        } catch (e: Exception) {
            null
        }
        try {
            camera.registerTorchCallback(object : CameraManager.TorchCallback() {
                override fun onTorchModeChanged(cameraId: String, enabled: Boolean) {
                    if (cameraId == torchId) torchOn = enabled
                }
                override fun onTorchModeUnavailable(cameraId: String) {
                    if (cameraId == torchId) torchOn = null
                }
            }, main)
        } catch (_: Exception) {}
    }

    fun handles(method: String) = method in METHODS

    /** Returns the channel result, or throws for bad arguments. */
    fun call(method: String, args: Map<String, Any?>): Any? = when (method) {
        "torch" -> torch(args["on"] == true)
        "torchState" -> mapOf("available" to (torchId != null), "on" to torchOn)
        "volume" -> volume(args["action"] as? String ?: "", (args["percent"] as? Number)?.toInt())
        "ringerMode" -> ringerMode(args["mode"] as? String ?: "")
        "deviceStatus" -> deviceStatus()
        "musicActive" -> audio.isMusicActive
        "mediaKey" -> mediaKey(args["action"] as? String ?: "")
        "setAlarm" -> setAlarm(
            (args["hour"] as Number).toInt(), (args["minute"] as Number).toInt(), args["label"] as? String ?: "",
        )
        "setTimer" -> setTimer((args["seconds"] as Number).toInt(), args["label"] as? String ?: "")
        // Apps can't delete or switch off the Clock app's alarms: show the list.
        // The same for its timers (Bolo's own are in bolo_timers.dart).
        "showTimers" -> showTimers()
        "showAlarms" -> start(Intent(AlarmClock.ACTION_SHOW_ALARMS))
        "openSettings" -> openSettings(args["target"] as? String ?: "")
        "navigate" -> navigate(args["query"] as? String ?: "")
        "webSearch" -> webSearch(args["query"] as? String ?: "")
        "openCamera" -> openCamera(args["video"] == true)
        "composeSms" -> composeSms(args["number"] as? String ?: "", args["body"] as? String ?: "")
        "whatsappInstalled" -> whatsappPackage() != null
        "composeWhatsapp" -> composeWhatsapp(args["number"] as? String ?: "", args["body"] as? String ?: "")
        "composeEmail" -> composeEmail(
            args["to"] as? String ?: "", args["subject"] as? String ?: "", args["body"] as? String ?: "",
        )
        "insertContact" -> insertContact(args["name"] as? String ?: "", args["phone"] as? String ?: "", args["email"] as? String ?: "")
        "brightness" -> brightness(args["action"] as? String ?: "", (args["percent"] as? Number)?.toInt())
        "shareText" -> shareText(args["text"] as? String ?: "")
        "assistantRole" -> assistantRole()
        "openAssistantSettings" -> start(Intent(Settings.ACTION_VOICE_INPUT_SETTINGS))
            .let { if (it == "opened") it else start(Intent(Settings.ACTION_SETTINGS)) }
        else -> throw IllegalArgumentException("unknown tool method $method")
    }

    // ---------------- device control ----------------

    private fun torch(on: Boolean): Map<String, Any?> {
        val id = torchId ?: return mapOf("status" to "unsupported")
        return try {
            camera.setTorchMode(id, on)
            mapOf("status" to "done")
        } catch (e: Exception) {
            // CameraAccessException: the camera is busy (e.g. a camera app is open).
            mapOf("status" to "failed", "reason" to (e.javaClass.simpleName))
        }
    }

    /**
     * Media volume. "up"/"down" move about a fifth of the range; "set" uses
     * [percent]. Returns the level Android reports afterwards.
     */
    private fun volume(action: String, percent: Int?): Map<String, Any?> {
        val stream = AudioManager.STREAM_MUSIC
        val max = audio.getStreamMaxVolume(stream)
        val steps = maxOf(1, max / 5)
        try {
            when (action) {
                "up" -> repeat(steps) { audio.adjustStreamVolume(stream, AudioManager.ADJUST_RAISE, 0) }
                "down" -> repeat(steps) { audio.adjustStreamVolume(stream, AudioManager.ADJUST_LOWER, 0) }
                "max" -> audio.setStreamVolume(stream, max, 0)
                "mute" -> audio.adjustStreamVolume(stream, AudioManager.ADJUST_MUTE, 0)
                "unmute" -> audio.adjustStreamVolume(stream, AudioManager.ADJUST_UNMUTE, 0)
                "set" -> audio.setStreamVolume(stream, ((percent ?: 50).coerceIn(0, 100) * max + 50) / 100, 0)
                else -> return mapOf("status" to "invalid")
            }
            // Show Android's own volume bar so the user sees the change.
            audio.adjustStreamVolume(stream, AudioManager.ADJUST_SAME, AudioManager.FLAG_SHOW_UI)
        } catch (e: SecurityException) {
            // Do Not Disturb can block volume changes.
            return mapOf("status" to "needs_access")
        }
        val level = audio.getStreamVolume(stream)
        val muted = Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && audio.isStreamMute(stream)
        return mapOf(
            "status" to "done",
            "level" to level,
            "max" to max,
            "percent" to if (muted) 0 else (level * 100 + max / 2) / max,
        )
    }

    /** silent / vibrate / normal. Silent needs "Do Not Disturb access" (Android 7+). */
    private fun ringerMode(mode: String): Map<String, Any?> {
        val target = when (mode) {
            "silent" -> AudioManager.RINGER_MODE_SILENT
            "vibrate" -> AudioManager.RINGER_MODE_VIBRATE
            "normal" -> AudioManager.RINGER_MODE_NORMAL
            else -> return mapOf("status" to "invalid")
        }
        val nm = activity.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !nm.isNotificationPolicyAccessGranted &&
            (target == AudioManager.RINGER_MODE_SILENT || audio.ringerMode == AudioManager.RINGER_MODE_SILENT)
        ) {
            return mapOf("status" to "needs_access")
        }
        return try {
            audio.ringerMode = target
            val now = audio.ringerMode
            mapOf("status" to if (now == target) "done" else "failed", "mode" to now)
        } catch (e: SecurityException) {
            mapOf("status" to "needs_access")
        }
    }

    private fun deviceStatus(): Map<String, Any?> {
        val bm = activity.getSystemService(BatteryManager::class.java)
        val sticky = activity.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY).takeIf { it in 0..100 }
            ?: sticky?.let {
                val l = it.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
                val s = it.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
                if (l >= 0 && s > 0) l * 100 / s else null
            }
        val status = sticky?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val charging = status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL
        val stat = StatFs(Environment.getDataDirectory().path)
        return mapOf(
            "battery" to level,
            "charging" to charging,
            "full" to (status == BatteryManager.BATTERY_STATUS_FULL),
            "storageFree" to stat.availableBytes,
            "storageTotal" to stat.totalBytes,
        )
    }

    /** Sends a media button press to whichever app is playing. */
    private fun mediaKey(action: String): Map<String, Any?> {
        val code = when (action) {
            "pause" -> KeyEvent.KEYCODE_MEDIA_PAUSE
            "play" -> KeyEvent.KEYCODE_MEDIA_PLAY
            "toggle" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            else -> return mapOf("status" to "invalid")
        }
        val before = audio.isMusicActive
        val t = SystemClock.uptimeMillis()
        audio.dispatchMediaKeyEvent(KeyEvent(t, t, KeyEvent.ACTION_DOWN, code, 0))
        audio.dispatchMediaKeyEvent(KeyEvent(t, t, KeyEvent.ACTION_UP, code, 0))
        return mapOf("status" to "sent", "activeBefore" to before)
    }

    // ---------------- other apps (they finish the job) ----------------

    private fun setAlarm(hour: Int, minute: Int, label: String): String {
        val i = Intent(AlarmClock.ACTION_SET_ALARM)
            .putExtra(AlarmClock.EXTRA_HOUR, hour.coerceIn(0, 23))
            .putExtra(AlarmClock.EXTRA_MINUTES, minute.coerceIn(0, 59))
            .putExtra(AlarmClock.EXTRA_SKIP_UI, true)
        if (label.isNotBlank()) i.putExtra(AlarmClock.EXTRA_MESSAGE, label.take(60))
        return start(i, "handed_off")
    }

    private fun setTimer(seconds: Int, label: String): String {
        if (seconds !in 1..86_400) return "invalid"
        val i = Intent(AlarmClock.ACTION_SET_TIMER)
            .putExtra(AlarmClock.EXTRA_LENGTH, seconds)
            .putExtra(AlarmClock.EXTRA_SKIP_UI, true)
        if (label.isNotBlank()) i.putExtra(AlarmClock.EXTRA_MESSAGE, label.take(60))
        return start(i, "handed_off")
    }

    private fun showTimers(): String {
        if (Build.VERSION.SDK_INT >= 26 && start(Intent(AlarmClock.ACTION_SHOW_TIMERS)) == "opened") return "opened"
        return start(Intent(AlarmClock.ACTION_SHOW_ALARMS))
    }

    /**
     * Android doesn't let normal apps switch Wi-Fi, Bluetooth, mobile data,
     * airplane mode or location on/off (Android 10+), so Bolo opens the
     * screen (or quick panel) where the user can.
     */
    private fun openSettings(target: String): String {
        val q = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        val action = when (target) {
            "wifi" -> if (q) Settings.Panel.ACTION_WIFI else Settings.ACTION_WIFI_SETTINGS
            "internet", "data" -> if (q) Settings.Panel.ACTION_INTERNET_CONNECTIVITY else Settings.ACTION_WIRELESS_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "volume" -> if (q) Settings.Panel.ACTION_VOLUME else Settings.ACTION_SOUND_SETTINGS
            "sound" -> Settings.ACTION_SOUND_SETTINGS
            "display", "brightness" -> Settings.ACTION_DISPLAY_SETTINGS
            "location" -> Settings.ACTION_LOCATION_SOURCE_SETTINGS
            "airplane" -> Settings.ACTION_AIRPLANE_MODE_SETTINGS
            "hotspot" -> Settings.ACTION_WIRELESS_SETTINGS
            "battery_saver" -> Settings.ACTION_BATTERY_SAVER_SETTINGS
            "nfc" -> Settings.ACTION_NFC_SETTINGS
            "dnd" -> "android.settings.ZEN_MODE_SETTINGS"
            "dnd_access" -> Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS
            "assistant" -> Settings.ACTION_VOICE_INPUT_SETTINGS
            "app" -> Settings.ACTION_APPLICATION_DETAILS_SETTINGS
            else -> Settings.ACTION_SETTINGS
        }
        val i = Intent(action)
        if (target == "app") i.data = Uri.parse("package:${activity.packageName}")
        val r = start(i)
        return if (r == "opened" || action == Settings.ACTION_SETTINGS) r else start(Intent(Settings.ACTION_SETTINGS))
    }

    private fun navigate(query: String): String {
        if (query.isBlank()) return "invalid"
        val maps = Intent(Intent.ACTION_VIEW, Uri.parse("google.navigation:q=" + Uri.encode(query)))
            .setPackage("com.google.android.apps.maps")
        if (start(maps) == "opened") return "maps"
        if (start(Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode(query)))) == "opened") return "geo"
        val web = Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/maps/search/?api=1&query=" + Uri.encode(query)))
        return if (start(web) == "opened") "web" else "no_app"
    }

    private fun webSearch(query: String): String {
        if (query.isBlank()) return "invalid"
        // The Google app first: with Chrome also installed, a plain search
        // intent shows a "Complete action using" chooser every time.
        val google = Intent(Intent.ACTION_WEB_SEARCH).putExtra(SearchManager.QUERY, query)
            .setPackage("com.google.android.googlequicksearchbox")
        if (start(google) == "opened") return "search"
        if (start(Intent(Intent.ACTION_WEB_SEARCH).putExtra(SearchManager.QUERY, query)) == "opened") return "search"
        val web = Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/search?q=" + Uri.encode(query)))
        return if (start(web) == "opened") "web" else "no_app"
    }

    private fun openCamera(video: Boolean): String =
        start(Intent(if (video) MediaStore.INTENT_ACTION_VIDEO_CAMERA else MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA))

    /** Opens the SMS app with the text filled in. The user taps Send. */
    private fun composeSms(number: String, body: String): String {
        val clean = number.filter { it.isDigit() || it == '+' }
        if (clean.length < 3) return "invalid"
        return start(Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:$clean")).putExtra("sms_body", body))
    }

    fun whatsappPackage(): String? = listOf("com.whatsapp", "com.whatsapp.w4b").firstOrNull {
        try {
            activity.packageManager.getPackageInfo(it, 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }

    /**
     * Opens the WhatsApp chat with the message typed in, using WhatsApp's
     * documented click-to-chat link. [number] must be international digits
     * (8801…). WhatsApp offers no API for another app to press Send.
     */
    private fun composeWhatsapp(number: String, body: String): String {
        val pkg = whatsappPackage() ?: return "not_installed"
        val digits = number.filter { it.isDigit() }
        if (digits.length < 8) return "invalid"
        val uri = Uri.parse("https://api.whatsapp.com/send?phone=$digits&text=" + Uri.encode(body))
        return start(Intent(Intent.ACTION_VIEW, uri).setPackage(pkg))
    }

    /** Opens the email app with the draft. The user reviews and taps Send. */
    private fun composeEmail(to: String, subject: String, body: String): String {
        val i = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:"))
            .putExtra(Intent.EXTRA_SUBJECT, subject)
            .putExtra(Intent.EXTRA_TEXT, body)
        if (to.isNotBlank()) i.putExtra(Intent.EXTRA_EMAIL, arrayOf(to))
        return start(i)
    }

    /** Opens the "new contact" screen pre-filled. No contacts write permission needed. */
    private fun insertContact(name: String, phone: String, email: String): String {
        val i = Intent(ContactsContract.Intents.Insert.ACTION).setType(ContactsContract.RawContacts.CONTENT_TYPE)
        if (name.isNotBlank()) i.putExtra(ContactsContract.Intents.Insert.NAME, name)
        if (phone.isNotBlank()) i.putExtra(ContactsContract.Intents.Insert.PHONE, phone)
        if (email.isNotBlank()) i.putExtra(ContactsContract.Intents.Insert.EMAIL, email)
        return start(i)
    }

    /**
     * Screen brightness (v1.4). Needs "Modify system settings", which only the
     * user can allow in Android settings; without it: "needs_access".
     * Reads the value back to report what Android really set.
     */
    private fun brightness(action: String, percent: Int?): Map<String, Any?> {
        if (Build.VERSION.SDK_INT >= 23 && !Settings.System.canWrite(activity)) return mapOf("status" to "needs_access")
        val cr = activity.contentResolver
        return try {
            if (action == "auto") {
                Settings.System.putInt(cr, Settings.System.SCREEN_BRIGHTNESS_MODE, Settings.System.SCREEN_BRIGHTNESS_MODE_AUTOMATIC)
                return mapOf("status" to "done", "auto" to true)
            }
            val now = Settings.System.getInt(cr, Settings.System.SCREEN_BRIGHTNESS, 128) * 100 / 255
            val target = when (action) {
                "up" -> now + 25
                "down" -> now - 25
                "max" -> 100
                "min" -> 1
                "set" -> percent ?: return mapOf("status" to "invalid")
                else -> return mapOf("status" to "invalid")
            }.coerceIn(1, 100)
            Settings.System.putInt(cr, Settings.System.SCREEN_BRIGHTNESS_MODE, Settings.System.SCREEN_BRIGHTNESS_MODE_MANUAL)
            Settings.System.putInt(cr, Settings.System.SCREEN_BRIGHTNESS, ((target * 255 + 50) / 100).coerceIn(1, 255))
            val read = Settings.System.getInt(cr, Settings.System.SCREEN_BRIGHTNESS, -1)
            mapOf("status" to "done", "percent" to (read * 100 + 127) / 255)
        } catch (e: SecurityException) {
            mapOf("status" to "needs_access")
        }
    }

    /** Android's share sheet with [text]; the user picks the app and the person and sends it. */
    private fun shareText(text: String): String {
        if (text.isBlank()) return "invalid"
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        return start(Intent.createChooser(send, null))
    }

    private fun assistantRole(): Map<String, Any?> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return mapOf("available" to false, "held" to null)
        val rm = activity.getSystemService(RoleManager::class.java)
        val available = rm.isRoleAvailable(RoleManager.ROLE_ASSISTANT)
        return mapOf("available" to available, "held" to (available && rm.isRoleHeld(RoleManager.ROLE_ASSISTANT)))
    }

    private fun start(intent: Intent, ok: String = "opened"): String = try {
        activity.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        ok
    } catch (e: ActivityNotFoundException) {
        "no_app"
    } catch (e: SecurityException) {
        "failed"
    }

    companion object {
        private val METHODS = setOf(
            "torch", "torchState", "volume", "ringerMode", "deviceStatus", "musicActive", "mediaKey",
            "setAlarm", "setTimer", "showTimers", "showAlarms", "openSettings", "navigate", "webSearch", "openCamera",
            "composeSms", "whatsappInstalled", "composeWhatsapp", "composeEmail", "insertContact",
            "assistantRole", "openAssistantSettings", "brightness", "shareText",
        )
    }
}
