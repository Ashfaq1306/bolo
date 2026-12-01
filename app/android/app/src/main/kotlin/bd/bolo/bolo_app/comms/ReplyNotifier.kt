package bd.bolo.bolo_app.comms

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import bd.bolo.bolo_app.R

/** Bolo's own silent "Suggest a reply" notification, one per chat. */
object ReplyNotifier {
    private const val CHANNEL = "bolo_reply_help"
    private const val GROUP = "bolo_reply_help_group"

    private fun id(key: String) = 8000 + (key.hashCode() and 0x0fffffff) % 100_000

    fun show(context: Context, key: String, title: String) {
        val nm = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26 && nm.getNotificationChannel(CHANNEL) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, context.getString(R.string.reply_channel), NotificationManager.IMPORTANCE_LOW).apply {
                    setShowBadge(false)
                    lockscreenVisibility = android.app.Notification.VISIBILITY_PRIVATE
                },
            )
        }
        val open = PendingIntent.getActivity(
            context, id(key),
            Intent(context, ReplyReviewActivity::class.java)
                .putExtra(ReplyReviewActivity.EXTRA_KEY, key)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val n = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_bolo)
            .setContentTitle(context.getString(R.string.reply_suggest_title, title))
            .setContentText(context.getString(R.string.reply_suggest_text))
            .setContentIntent(open)
            .addAction(0, context.getString(R.string.reply_suggest_action), open)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .setOnlyAlertOnce(true)
            .setAutoCancel(true)
            .setGroup(GROUP)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .build()
        try {
            nm.notify(id(key), n)
        } catch (e: SecurityException) { // POST_NOTIFICATIONS not granted: nothing to show
        }
    }

    fun cancel(context: Context, key: String) {
        context.getSystemService(NotificationManager::class.java).cancel(id(key))
    }

    fun cancelAll(context: Context) {
        val nm = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 23) {
            nm.activeNotifications.filter { it.notification.group == GROUP || it.id in 8000..108000 }
                .forEach { nm.cancel(it.id) }
        }
        LiveChats.clear()
    }
}
