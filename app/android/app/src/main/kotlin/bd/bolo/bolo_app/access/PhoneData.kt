package bd.bolo.bolo_app.access

import android.Manifest
import android.annotation.SuppressLint
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.CancellationSignal
import android.provider.CalendarContract
import android.provider.CallLog
import android.provider.Telephony
import androidx.core.content.ContextCompat
import bd.bolo.bolo_app.ai.SensitiveText
import java.util.concurrent.Executors
import java.util.function.Consumer

/**
 * Reads the phone data the user allowed with Android's own permission dialogs
 * (docs/03 device access policy, v1.4): coarse location, calendar events, the
 * call history and SMS.
 *
 * Rules every method follows:
 * - Read only when the user asks (a voice command or a tap), never in the
 *   background; a missing permission returns "needs_permission".
 * - Small, recent slices only (a few calls, today's events, the last
 *   messages); results stay in memory on the phone and are never stored,
 *   logged or sent anywhere by Bolo.
 * - SMS: OTPs, PINs, passwords and card numbers are dropped here, before the
 *   text ever reaches Flutter (SensitiveText).
 */
class PhoneData(private val context: Context) {

    private fun granted(permission: String) =
        ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED

    // ---------------- location ----------------

    /**
     * The phone's approximate position (coarse, about a city block to a few km).
     * Uses the network/fused provider; no Google Play services dependency.
     * Calls [done] on the main thread with lat/lon/accuracy, or a status.
     */
    @SuppressLint("MissingPermission")
    fun location(done: (Map<String, Any?>) -> Unit) {
        if (!granted(Manifest.permission.ACCESS_COARSE_LOCATION)) return done(mapOf("status" to "needs_permission"))
        val lm = context.getSystemService(LocationManager::class.java)
        val providers = lm.getProviders(true)
        if (providers.isEmpty() || (Build.VERSION.SDK_INT >= 28 && !lm.isLocationEnabled)) {
            return done(mapOf("status" to "off"))
        }
        val provider = when {
            Build.VERSION.SDK_INT >= 31 && LocationManager.FUSED_PROVIDER in providers -> LocationManager.FUSED_PROVIDER
            LocationManager.NETWORK_PROVIDER in providers -> LocationManager.NETWORK_PROVIDER
            else -> providers.first()
        }
        fun answer(l: Location?) {
            val best = l ?: providers.mapNotNull { runCatching { lm.getLastKnownLocation(it) }.getOrNull() }
                .maxByOrNull { it.time }
            done(
                if (best == null) mapOf("status" to "unavailable")
                else mapOf(
                    "status" to "done",
                    "lat" to best.latitude,
                    "lon" to best.longitude,
                    "accuracy" to best.accuracy.toDouble(),
                    "ageMs" to (System.currentTimeMillis() - best.time).coerceAtLeast(0),
                ),
            )
        }
        if (Build.VERSION.SDK_INT >= 30) {
            val cancel = CancellationSignal()
            val main = ContextCompat.getMainExecutor(context)
            var answered = false
            val timeout = Runnable { if (!answered) { answered = true; cancel.cancel(); answer(null) } }
            val handler = android.os.Handler(context.mainLooper)
            handler.postDelayed(timeout, 6000)
            try {
                lm.getCurrentLocation(provider, cancel, main, Consumer { l ->
                    if (!answered) { answered = true; handler.removeCallbacks(timeout); answer(l) }
                })
            } catch (e: Exception) {
                if (!answered) { answered = true; handler.removeCallbacks(timeout); answer(null) }
            }
        } else {
            answer(null)
        }
    }

    // ---------------- calendar ----------------

    /** Event instances between [fromMs] and [toMs] from every calendar on the phone (max 25). */
    fun calendarEvents(fromMs: Long, toMs: Long): Map<String, Any?> {
        if (!granted(Manifest.permission.READ_CALENDAR)) return mapOf("status" to "needs_permission")
        val uri = CalendarContract.Instances.CONTENT_URI.buildUpon().also {
            ContentUris.appendId(it, fromMs)
            ContentUris.appendId(it, toMs)
        }.build()
        val cols = arrayOf(
            CalendarContract.Instances.TITLE, CalendarContract.Instances.BEGIN, CalendarContract.Instances.END,
            CalendarContract.Instances.ALL_DAY, CalendarContract.Instances.EVENT_LOCATION,
        )
        val events = mutableListOf<Map<String, Any?>>()
        context.contentResolver.query(uri, cols, null, null, "${CalendarContract.Instances.BEGIN} ASC")?.use { c ->
            while (c.moveToNext() && events.size < 25) {
                events += mapOf(
                    "title" to (c.getString(0) ?: "").take(120),
                    "begin" to c.getLong(1),
                    "end" to c.getLong(2),
                    "allDay" to (c.getInt(3) == 1),
                    "location" to (c.getString(4) ?: "").take(80),
                )
            }
        }
        return mapOf("status" to "done", "events" to events)
    }

    // ---------------- call history ----------------

    /** The latest calls (number, contact name if saved, type, time). */
    fun callLog(limit: Int, missedOnly: Boolean): Map<String, Any?> {
        if (!granted(Manifest.permission.READ_CALL_LOG)) return mapOf("status" to "needs_permission")
        val cols = arrayOf(CallLog.Calls.NUMBER, CallLog.Calls.CACHED_NAME, CallLog.Calls.TYPE, CallLog.Calls.DATE, CallLog.Calls.DURATION)
        val where = if (missedOnly) "${CallLog.Calls.TYPE} = ${CallLog.Calls.MISSED_TYPE}" else null
        val calls = mutableListOf<Map<String, Any?>>()
        context.contentResolver.query(CallLog.Calls.CONTENT_URI, cols, where, null, "${CallLog.Calls.DATE} DESC")?.use { c ->
            while (c.moveToNext() && calls.size < limit.coerceIn(1, 20)) {
                calls += mapOf(
                    "number" to (c.getString(0) ?: ""),
                    "name" to (c.getString(1) ?: ""),
                    "type" to when (c.getInt(2)) {
                        CallLog.Calls.INCOMING_TYPE -> "incoming"
                        CallLog.Calls.OUTGOING_TYPE -> "outgoing"
                        CallLog.Calls.MISSED_TYPE -> "missed"
                        CallLog.Calls.REJECTED_TYPE -> "rejected"
                        CallLog.Calls.BLOCKED_TYPE -> "blocked"
                        else -> "other"
                    },
                    "date" to c.getLong(3),
                    "duration" to c.getLong(4),
                )
            }
        }
        return mapOf("status" to "done", "calls" to calls)
    }

    // ---------------- SMS ----------------

    /**
     * The latest received SMS. [financialOnly]: only messages from mobile-money
     * and bank senders (for money SMS), optionally newer than [sinceMs].
     * Sensitive messages (OTP, PIN, password, card number) are never returned.
     */
    fun sms(limit: Int, financialOnly: Boolean, sinceMs: Long): Map<String, Any?> {
        if (!granted(Manifest.permission.READ_SMS)) return mapOf("status" to "needs_permission")
        val cols = arrayOf(Telephony.Sms._ID, Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE, Telephony.Sms.READ)
        val where = if (sinceMs > 0) "${Telephony.Sms.DATE} > ?" else null
        val whereArgs = if (sinceMs > 0) arrayOf(sinceMs.toString()) else null
        val out = mutableListOf<Map<String, Any?>>()
        var skipped = 0
        context.contentResolver.query(Telephony.Sms.Inbox.CONTENT_URI, cols, where, whereArgs, "${Telephony.Sms.DATE} DESC")?.use { c ->
            var scanned = 0
            while (c.moveToNext() && out.size < limit.coerceIn(1, 60) && scanned < 400) {
                scanned++
                val address = c.getString(1) ?: ""
                val body = c.getString(2) ?: ""
                if (financialOnly && !MoneySenders.isFinancial(address)) continue
                if (SensitiveText.isSensitive(body)) {
                    skipped++
                    continue
                }
                out += mapOf(
                    "id" to c.getLong(0),
                    "address" to address.take(40),
                    "body" to body.take(500),
                    "date" to c.getLong(3),
                    "read" to (c.getInt(4) == 1),
                )
            }
        }
        return mapOf("status" to "done", "messages" to out, "skippedSensitive" to skipped)
    }

    companion object {
        private val io = Executors.newSingleThreadExecutor()

        /** Runs [work] off the main thread and delivers its result on the main thread. */
        fun background(context: Context, work: () -> Any?, done: (Any?) -> Unit) {
            val main = ContextCompat.getMainExecutor(context)
            io.execute {
                val r = try { work() } catch (e: Exception) { mapOf("status" to "failed") }
                main.execute { done(r) }
            }
        }
    }
}

/** Mobile-money and bank SMS senders in Bangladesh (sender names and short codes). */
object MoneySenders {
    private val names = Regex(
        "bkash|nagad|rocket|16216|upay|\\btap\\b|dbbl|dutch.?bangla|brac|city ?bank|citybank|ebl|eastern|" +
            "islami|ibbl|sonali|janata|agrani|pubali|prime|dhaka ?bank|mtb|mutual|ucb|ab ?bank|bank asia|" +
            "standard ?chartered|scb|hsbc|one ?bank|southeast|ific|jamuna|mercantile|premier|trust ?bank|" +
            "nrb|midland|meghna|nccbank|ncc|uttara|exim|shahjalal|al-?arafah|social islami|first security|" +
            "mkash|surecash|okwallet|cellfin|\\bbank\\b",
        RegexOption.IGNORE_CASE,
    )

    fun isFinancial(address: String): Boolean = names.containsMatchIn(address)
}
