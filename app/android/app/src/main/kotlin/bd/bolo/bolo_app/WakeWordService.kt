package bd.bolo.bolo_app

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import bd.bolo.bolo_app.access.AccessSettings
import bd.bolo.bolo_app.ai.AiSettings
import org.json.JSONArray
import org.json.JSONObject
import org.vosk.Recognizer
import org.vosk.android.RecognitionListener
import org.vosk.android.SpeechService
import java.util.concurrent.Executors

/**
 * Hands-free mode: listens for "Hey <name>" ("Hey Bolo") with an offline
 * Vosk recogniser while the screen is on, off, or locked.
 *
 * - Runs as a foreground service with a permanent notification (Android
 *   requires this for the microphone, and it keeps the user informed).
 * - Recognition is restricted to a small grammar: the name, some common
 *   "competitor" words (so "hello" isn't heard as "bolo"), and [unk]. What
 *   counts as a call, and how it was measured: [WakePhrase], docs/37.
 * - Audio is processed on the phone and immediately discarded.
 * - Lets go of the microphone during calls and while anything else records.
 * - When called, the service stops using the mic (so the normal speech
 *   recogniser can take over) and opens Bolo over the lock screen. While the
 *   phone is being used in another app it only shows a notification: Bolo and
 *   its microphone open when the user taps it, never by themselves.
 */
class WakeWordService : Service(), RecognitionListener {

    companion object {
        private const val TAG = "BoloWake"
        const val ACTION_START = "bd.bolo.wake.START"
        const val ACTION_STOP = "bd.bolo.wake.STOP"
        const val ACTION_PAUSE = "bd.bolo.wake.PAUSE"
        const val ACTION_RESUME = "bd.bolo.wake.RESUME"
        /** "Stop listening" on the notification: hands-free is switched off, not just this service. */
        const val ACTION_TURN_OFF = "bd.bolo.wake.TURN_OFF"
        const val EXTRA_NAME = "name"
        const val EXTRA_THRESHOLD = "threshold"
        const val EXTRA_LABEL = "label"

        private const val CHANNEL_LISTEN = "bolo_wake_listen"
        private const val CHANNEL_WAKE = "bolo_wake_alert"
        private const val NOTIF_LISTEN = 7001
        private const val NOTIF_WAKE = 7002

        /**
         * Common words that compete with the call inside the grammar. The last
         * line stands in for Bangla sounds near "hey" and "bolo" (হ্যাঁ, যে, এই).
         * Changing this list changes both misses and false wakes a lot: measure
         * with scripts/wake_word_eval.py first (docs/37).
         */
        private val DISTRACTORS = (
            "hello hi hey okay yes no below the a i you we it is to of and in for on that this what go come call play how are " +
                "yeah ha he hat say way care hair barlow paulo"
            ).split(" ")

        @Volatile var running = false
            private set
        @Volatile var listening = false
            private set

        fun intent(context: Context, action: String) = Intent(context, WakeWordService::class.java).setAction(action)
    }

    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private var speech: SpeechService? = null
    private var recognizer: Recognizer? = null
    private var name = "bolo"
    private var label = "Bolo"
    private var threshold = 0.6f
    private var paused = false
    /** After a microphone error: don't try again before this time. */
    private var notBefore = 0L
    private val autoResume = Runnable {
        paused = false
        resumeListening()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_TURN_OFF -> {
                // Remembered, so opening Bolo doesn't start it again.
                AccessSettings(this).turnHandsFreeOff()
                stopEverything()
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                stopEverything()
                return START_NOT_STICKY
            }
            ACTION_PAUSE -> {
                paused = true
                stopListening()
                // Safety net: never stay deaf forever if Bolo forgets to resume.
                main.removeCallbacks(autoResume)
                main.postDelayed(autoResume, 90_000)
                return START_STICKY
            }
            ACTION_RESUME -> {
                paused = false
                main.removeCallbacks(autoResume)
                resumeListening()
                return START_STICKY
            }
            else -> {
                // START (or a restart by the system with a null intent, which
                // must respect what was switched off meanwhile).
                if (AiSettings(this).stopped || (intent == null && !AccessSettings(this).handsFreeWanted)) {
                    stopEverything()
                    return START_NOT_STICKY
                }
                val prefs = getSharedPreferences("bolo_wake", MODE_PRIVATE)
                intent?.getStringExtra(EXTRA_NAME)?.let { prefs.edit().putString(EXTRA_NAME, it).apply() }
                intent?.getStringExtra(EXTRA_LABEL)?.let { prefs.edit().putString(EXTRA_LABEL, it).apply() }
                if (intent?.hasExtra(EXTRA_THRESHOLD) == true) {
                    prefs.edit().putFloat(EXTRA_THRESHOLD, intent.getFloatExtra(EXTRA_THRESHOLD, 0.6f)).apply()
                }
                name = (prefs.getString(EXTRA_NAME, "bolo") ?: "bolo").lowercase().trim()
                label = prefs.getString(EXTRA_LABEL, "Bolo") ?: "Bolo"
                threshold = prefs.getFloat(EXTRA_THRESHOLD, 0.6f)
                if (!goForeground()) return START_NOT_STICKY
                running = true
                paused = false
                stopListening()
                restartRecognizer()
                main.removeCallbacks(autoResume)
                main.removeCallbacks(watch)
                main.postDelayed(watch, 1_000)
                return START_STICKY
            }
        }
    }

    private fun goForeground(): Boolean {
        createChannels()
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val stop = PendingIntent.getService(
            this, 1, intent(this, ACTION_TURN_OFF), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val n = NotificationCompat.Builder(this, CHANNEL_LISTEN)
            .setSmallIcon(R.drawable.ic_stat_bolo)
            .setContentTitle(getString(R.string.wake_listening_title, WakePhrase.shown(label)))
            .setContentText(getString(R.string.wake_listening_text, label))
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(open)
            .addAction(0, getString(R.string.wake_stop), stop)
            .build()
        return try {
            ServiceCompat.startForeground(
                this, NOTIF_LISTEN, n,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE else 0,
            )
            true
        } catch (e: Exception) {
            // Android refuses a microphone service started from the background
            // (e.g. right after a reboot). Bolo restarts it when next opened.
            Log.w(TAG, "Can't start the microphone service now: $e")
            stopSelf()
            false
        }
    }

    private fun restartRecognizer() {
        worker.execute {
            try {
                val model = WakeModel.get(this)
                val words = WakePhrase.of(name)
                val grammar = JSONArray().apply {
                    put(words.joinToString(" "))
                    // Also apart, so "bolo" in a sentence is heard as itself, not forced into the call.
                    words.distinct().forEach { put(it) }
                    DISTRACTORS.filter { it !in words }.forEach { put(it) }
                    put("[unk]")
                }
                recognizer?.close()
                recognizer = null
                recognizer = Recognizer(model, 16000f, grammar.toString()).apply { setWords(true) }
                main.post { resumeListening() }
            } catch (e: Exception) {
                Log.e(TAG, "Wake word model failed: $e")
                main.post { stopEverything() }
            }
        }
    }

    /** Once a second: give the microphone up when it is needed elsewhere, take it back after. */
    private val watch = object : Runnable {
        override fun run() {
            if (!running) return
            if (speech != null && micNeededElsewhere()) stopListening() else resumeListening()
            main.postDelayed(this, 1_000)
        }
    }

    /** A call, or another recording (another app, Bolo's own dictation or keyboard). */
    private fun micNeededElsewhere(): Boolean {
        val audio = getSystemService(AudioManager::class.java)
        if (audio.mode == AudioManager.MODE_IN_CALL || audio.mode == AudioManager.MODE_IN_COMMUNICATION ||
            audio.mode == AudioManager.MODE_RINGTONE
        ) return true
        return MicUse.others(audio.activeRecordingConfigurations.map { it.clientAudioSource }, speech != null)
    }

    private fun resumeListening() {
        val rec = recognizer ?: return
        if (!running || paused || speech != null || SystemClock.elapsedRealtime() < notBefore || micNeededElsewhere()) return
        try {
            rec.reset()
            speech = SpeechService(rec, 16000f).also { it.startListening(this) }
            listening = true
        } catch (e: Exception) {
            // Mic busy: [watch] tries again.
            Log.w(TAG, "Mic unavailable, retrying: $e")
            speech = null
            listening = false
            notBefore = SystemClock.elapsedRealtime() + 5_000
        }
    }

    private fun stopListening() {
        speech?.let {
            it.stop()
            it.shutdown()
        }
        speech = null
        listening = false
    }

    private fun stopEverything() {
        running = false
        main.removeCallbacksAndMessages(null)
        stopListening()
        worker.execute {
            recognizer?.close()
            recognizer = null
        }
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        running = false
        main.removeCallbacksAndMessages(null)
        stopListening()
        worker.execute {
            recognizer?.close()
            recognizer = null
        }
        worker.shutdown()
        super.onDestroy()
    }

    // ---------------- recognition callbacks ----------------

    override fun onResult(hypothesis: String) = check(hypothesis)
    override fun onFinalResult(hypothesis: String) = check(hypothesis)
    override fun onPartialResult(hypothesis: String) {}
    override fun onTimeout() { resumeAfterGlitch() }
    override fun onError(exception: Exception) {
        Log.w(TAG, "Recognition error: $exception")
        resumeAfterGlitch()
    }

    private fun resumeAfterGlitch() {
        stopListening()
        notBefore = SystemClock.elapsedRealtime() + 2_000
    }

    /** The callbacks run on the main thread; a late one after a stop must not wake Bolo. */
    private fun check(hypothesis: String) {
        if (!running || paused || speech == null) return
        val words = try {
            JSONObject(hypothesis).optJSONArray("result") ?: return
        } catch (e: Exception) {
            return
        }
        val heard = List(words.length()) {
            val w = words.getJSONObject(it)
            HeardWord(w.optString("word"), w.optDouble("conf", 0.0))
        }
        if (WakePhrase.matches(heard, name, threshold.toDouble())) onWake()
    }

    private fun onWake() {
        Log.i(TAG, "Wake word heard")
        paused = true
        stopListening()
        // In use: only a notification, gone after 20 s; then listen for the name again.
        val inUse = getSystemService(PowerManager::class.java).isInteractive && !isLocked()
        main.removeCallbacks(autoResume)
        main.postDelayed(autoResume, if (inUse && !MainActivity.onScreen) 20_000L else 90_000L)
        vibrate()

        // 1) Bolo is already on screen: just tell it.
        if (MainActivity.deliverWake()) return

        // 2) Nobody is using the phone: bring Bolo up. Wake the screen briefly.
        if (!inUse) wakeScreen()
        val launch = Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
            .putExtra(MainActivity.EXTRA_WAKE, WakeTicket.issue())
        val canStartDirectly = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || Settings.canDrawOverlays(this)
        if (!inUse && canStartDirectly) {
            try {
                startActivity(launch)
                return
            } catch (e: Exception) {
                Log.w(TAG, "Direct start blocked: $e")
            }
        }
        // 3) Full-screen notification over the lock screen. While the phone is
        //    in use, only a "tap to talk" banner: the user decides.
        val pi = PendingIntent.getActivity(this, 2, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val n = NotificationCompat.Builder(this, CHANNEL_WAKE)
            .setSmallIcon(R.drawable.ic_stat_bolo)
            .setContentTitle(getString(R.string.wake_heard_title, label))
            .setContentText(getString(R.string.wake_heard_text))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setAutoCancel(true)
            .setTimeoutAfter(20_000)
            .setContentIntent(pi)
            .apply { if (!inUse) setFullScreenIntent(pi, true) }
            .build()
        getSystemService(NotificationManager::class.java).notify(NOTIF_WAKE, n)
    }

    private fun wakeScreen() {
        val pm = getSystemService(PowerManager::class.java)
        if (pm.isInteractive) return
        @Suppress("DEPRECATION")
        val lock = pm.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP or PowerManager.ON_AFTER_RELEASE,
            "bolo:wake",
        )
        lock.acquire(5_000)
    }

    private fun vibrate() {
        val v = getSystemService(Vibrator::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            v.vibrate(VibrationEffect.createOneShot(60, VibrationEffect.DEFAULT_AMPLITUDE))
        }
    }

    private fun createChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_LISTEN, getString(R.string.wake_channel_listen), NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false)
            },
        )
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_WAKE, getString(R.string.wake_channel_alert), NotificationManager.IMPORTANCE_HIGH).apply {
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            },
        )
    }

    private fun isLocked() = getSystemService(KeyguardManager::class.java).isKeyguardLocked
}
