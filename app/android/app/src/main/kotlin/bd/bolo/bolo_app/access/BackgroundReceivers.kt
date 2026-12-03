package bd.bolo.bolo_app.access

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Telephony
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import bd.bolo.bolo_app.MainActivity
import bd.bolo.bolo_app.R
import bd.bolo.bolo_app.ai.AiSettings
import bd.bolo.bolo_app.ai.SensitiveText

/** Notifications Bolo posts from the background (v1.4). */
object BackgroundNotices {
    private const val CHANNEL = "bolo_background"
    const val ID_HANDS_FREE = 7101
    const val ID_MONEY_SMS = 7102

    private fun channel(context: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(CHANNEL, context.getString(R.string.bg_channel), NotificationManager.IMPORTANCE_DEFAULT),
        )
    }

    private fun canPost(context: Context) = Build.VERSION.SDK_INT < 33 ||
        ContextCompat.checkSelfPermission(context, android.Manifest.permission.POST_NOTIFICATIONS) ==
        android.content.pm.PackageManager.PERMISSION_GRANTED

    /** Opens Bolo; [action] tells Flutter what to show (MainActivity.EXTRA_ACTION). */
    private fun open(context: Context, action: String, request: Int): PendingIntent = PendingIntent.getActivity(
        context, request,
        Intent(context, MainActivity::class.java).putExtra(MainActivity.EXTRA_ACTION, action)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun handsFreeOff(context: Context) {
        if (!canPost(context)) return
        channel(context)
        val n = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_bolo)
            .setContentTitle(context.getString(R.string.bg_hands_free_title))
            .setContentText(context.getString(R.string.bg_hands_free_text))
            .setContentIntent(open(context, "hands_free", 1))
            .setAutoCancel(true)
            .build()
        context.getSystemService(NotificationManager::class.java).notify(ID_HANDS_FREE, n)
    }

    /** No amount or sender on the notification: it may show on the lock screen. */
    fun moneySms(context: Context) {
        if (!canPost(context)) return
        channel(context)
        val n = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_bolo)
            .setContentTitle(context.getString(R.string.bg_money_sms_title))
            .setContentText(context.getString(R.string.bg_money_sms_text))
            .setContentIntent(open(context, "money_sms", 2))
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
            .build()
        context.getSystemService(NotificationManager::class.java).notify(ID_MONEY_SMS, n)
    }
}

/**
 * After a restart or an app update Android stops the hands-free listener and
 * doesn't let an app start a microphone service from the background. If the
 * user had hands-free on, Bolo posts one notification: tapping it opens Bolo,
 * which switches hands-free back on.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED, "android.intent.action.QUICKBOOT_POWERON" -> {
                if (AccessSettings(context).handsFreeWanted && !AiSettings(context).stopped) {
                    BackgroundNotices.handsFreeOff(context)
                }
            }
        }
    }
}

/**
 * Money SMS alerts (off until the user turns them on in Phone access): when a
 * bKash/Nagad/bank SMS arrives, Bolo posts "New transaction SMS, tap to add
 * it". Nothing is read, saved or sent here: the SMS is only looked at again,
 * on the phone, after the user taps, and a record is saved only after they
 * confirm the card.
 */
class MoneySmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        if (!AccessSettings(context).moneySmsAlerts || AiSettings(context).stopped) return
        val messages = runCatching { Telephony.Sms.Intents.getMessagesFromIntent(intent) }.getOrNull() ?: return
        val sender = messages.firstOrNull()?.originatingAddress ?: return
        if (!MoneySenders.isFinancial(sender)) return
        val body = messages.joinToString("") { it.messageBody ?: "" }
        if (SensitiveText.isSensitive(body)) return // OTPs and PINs: never
        if (!Regex("(?i)(tk|bdt|taka|টাকা|৳)\\s?[0-9০-৯]").containsMatchIn(body)) return
        BackgroundNotices.moneySms(context)
    }
}
