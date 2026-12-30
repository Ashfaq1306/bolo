package bd.bolo.bolo_app.access

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import bd.bolo.bolo_app.comms.BoloNotificationListener

/**
 * Switches only the native side needs (they work without Flutter running).
 * Set from Flutter through the "bolo/device" channel.
 */
class AccessSettings(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("bolo_access", Context.MODE_PRIVATE)

    /** Notify when a bKash/Nagad/bank transaction SMS arrives (off by default). */
    var moneySmsAlerts: Boolean
        get() = prefs.getBoolean("money_sms_alerts", false)
        set(v) = prefs.edit().putBoolean("money_sms_alerts", v).apply()

    /** Hands-free was switched on (for the reminder after a restart or an update). */
    var handsFreeWanted: Boolean
        get() = prefs.getBoolean("hands_free_wanted", false)
        set(v) = prefs.edit().putBoolean("hands_free_wanted", v).apply()

    /** Switched off from the notification; Flutter owns the setting and picks this up. */
    fun turnHandsFreeOff() =
        prefs.edit().putBoolean("hands_free_wanted", false).putBoolean("hands_free_turned_off", true).apply()

    fun consumeHandsFreeOff(): Boolean {
        val off = prefs.getBoolean("hands_free_turned_off", false)
        if (off) prefs.edit().remove("hands_free_turned_off").apply()
        return off
    }
}

/**
 * Everything Bolo can be allowed to use on this phone, and where the user
 * allows it. Runtime permissions use Android's own dialog (asked by
 * MainActivity); "special access" opens the Android settings page where only
 * the user can switch it on. Bolo never grants anything itself.
 */
object PhoneAccess {

    /** Runtime permissions by the names Flutter uses. */
    fun permissionsFor(name: String): Array<String>? = when (name) {
        "phone" -> arrayOf(Manifest.permission.CALL_PHONE)
        "microphone" -> arrayOf(Manifest.permission.RECORD_AUDIO)
        "contacts" -> arrayOf(Manifest.permission.READ_CONTACTS)
        "notifications" -> if (Build.VERSION.SDK_INT >= 33) arrayOf(Manifest.permission.POST_NOTIFICATIONS) else null
        "location" -> arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION)
        "calendar" -> arrayOf(Manifest.permission.READ_CALENDAR)
        "sms" -> arrayOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS)
        "call_log" -> arrayOf(Manifest.permission.READ_CALL_LOG)
        else -> null
    }

    fun hasPermission(context: Context, name: String): Boolean {
        val ps = permissionsFor(name) ?: return true
        return ps.all { ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED }
    }

    private fun notificationAccess(context: Context): Boolean =
        NotificationManagerCompat.getEnabledListenerPackages(context).contains(context.packageName)

    /** Status of every permission and special access, for the Phone access screen. */
    fun status(context: Context): Map<String, Any?> {
        val nm = context.getSystemService(NotificationManager::class.java)
        val pm = context.getSystemService(PowerManager::class.java)
        val am = context.getSystemService(AlarmManager::class.java)
        val runtime = listOf("microphone", "notifications", "contacts", "phone", "location", "calendar", "sms", "call_log")
            .associateWith { hasPermission(context, it) }
        return runtime + mapOf(
            "notification_access" to notificationAccess(context),
            "notification_listener_connected" to BoloNotificationListener.connected,
            "accessibility" to BoloAccessibilityService.isEnabled(context),
            "accessibility_running" to (BoloAccessibilityService.instance != null),
            "write_settings" to (Build.VERSION.SDK_INT < 23 || Settings.System.canWrite(context)),
            "battery_unrestricted" to (Build.VERSION.SDK_INT < 23 || pm.isIgnoringBatteryOptimizations(context.packageName)),
            "dnd_access" to (Build.VERSION.SDK_INT < 23 || nm.isNotificationPolicyAccessGranted),
            "overlay" to (Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(context)),
            "full_screen" to (Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()),
            "exact_alarms" to (Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()),
            "telephony" to context.packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY),
            "money_sms_alerts" to AccessSettings(context).moneySmsAlerts,
            // Android 13+ blocks notification access and accessibility for apps
            // installed from a browser until the user allows "restricted settings".
            "restricted_settings_possible" to (Build.VERSION.SDK_INT >= 33 && !fromStore(context)),
            "sdk" to Build.VERSION.SDK_INT,
        )
    }

    private fun fromStore(context: Context): Boolean = try {
        val installer = if (Build.VERSION.SDK_INT >= 30) {
            context.packageManager.getInstallSourceInfo(context.packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION") context.packageManager.getInstallerPackageName(context.packageName)
        }
        installer in setOf("com.android.vending", "com.google.android.feedback", "com.sec.android.app.samsungapps")
    } catch (e: Exception) {
        false
    }

    /** Opens the Android settings page where the user can allow [name]. */
    fun open(activity: Activity, name: String): String {
        val pkg = Uri.parse("package:${activity.packageName}")
        val intent = when (name) {
            "notification_access" -> if (Build.VERSION.SDK_INT >= 30) {
                Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                    Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                    ComponentName(activity, BoloNotificationListener::class.java).flattenToString(),
                )
            } else Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS")
            "accessibility" -> Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            "write_settings" -> Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS, pkg)
            "battery_unrestricted" -> Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, pkg)
            "dnd_access" -> Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
            "overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkg)
            "full_screen" -> if (Build.VERSION.SDK_INT >= 34) Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, pkg) else null
            "exact_alarms" -> if (Build.VERSION.SDK_INT >= 31) Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, pkg) else null
            "app_details" -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg)
            else -> null
        } ?: return "unsupported"
        return try {
            activity.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            "opened"
        } catch (e: Exception) {
            // Some phones lack the detail pages: fall back to the app's own page.
            try {
                activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                "opened_app_details"
            } catch (e2: Exception) {
                "failed"
            }
        }
    }
}
