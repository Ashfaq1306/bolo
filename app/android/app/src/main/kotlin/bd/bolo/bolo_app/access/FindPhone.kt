package bd.bolo.bolo_app.access

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * "Where is my phone?" (v1.5): rings with the alarm sound at full alarm
 * volume (heard in silent and vibrate mode too) and vibrates, for at most
 * [MAX_SECONDS] or until the user taps "Found it". The alarm volume is put
 * back to what it was afterwards. Only ever started by the user's request.
 */
object FindPhone {
    const val MAX_SECONDS = 30

    private val handler = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var tone: ToneGenerator? = null
    private var savedVolume: Int? = null
    private var appContext: Context? = null
    private val autoStop = Runnable { appContext?.let { stop(it) } }

    val ringing: Boolean get() = player != null || tone != null

    fun start(context: Context, seconds: Int = MAX_SECONDS): String {
        val ctx = context.applicationContext
        stop(ctx)
        appContext = ctx
        val audio = ctx.getSystemService(AudioManager::class.java)
        try {
            savedVolume = audio.getStreamVolume(AudioManager.STREAM_ALARM)
            audio.setStreamVolume(AudioManager.STREAM_ALARM, audio.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0)
        } catch (e: Exception) {
            savedVolume = null // Do Not Disturb policies may refuse; ring at the current volume.
        }
        val uri: Uri? = RingtoneManager.getActualDefaultRingtoneUri(ctx, RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
        player = try {
            MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                setDataSource(ctx, uri ?: throw IllegalStateException("no sound"))
                isLooping = true
                prepare()
                start()
            }
        } catch (e: Exception) {
            null
        }
        if (player == null) {
            // No alarm sound on this phone: a loud repeating beep instead.
            tone = try {
                ToneGenerator(AudioManager.STREAM_ALARM, ToneGenerator.MAX_VOLUME).also {
                    it.startTone(ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD, seconds * 1000)
                }
            } catch (e: Exception) {
                null
            }
        }
        vibrate(ctx, seconds)
        handler.postDelayed(autoStop, seconds.coerceIn(1, MAX_SECONDS) * 1000L)
        return if (ringing) "ringing" else "failed"
    }

    fun stop(context: Context) {
        handler.removeCallbacks(autoStop)
        player?.let { runCatching { it.stop() }; it.release() }
        player = null
        tone?.let { runCatching { it.stopTone() }; it.release() }
        tone = null
        vibrator(context.applicationContext)?.cancel()
        savedVolume?.let { v ->
            runCatching { context.applicationContext.getSystemService(AudioManager::class.java).setStreamVolume(AudioManager.STREAM_ALARM, v, 0) }
        }
        savedVolume = null
    }

    private fun vibrator(ctx: Context): Vibrator? = if (Build.VERSION.SDK_INT >= 31) {
        ctx.getSystemService(VibratorManager::class.java)?.defaultVibrator
    } else {
        @Suppress("DEPRECATION")
        ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }

    private fun vibrate(ctx: Context, seconds: Int) {
        val v = vibrator(ctx) ?: return
        if (!v.hasVibrator()) return
        val pattern = LongArray(seconds.coerceIn(1, MAX_SECONDS) * 2) { if (it % 2 == 0) 400L else 600L }
        runCatching { v.vibrate(VibrationEffect.createWaveform(pattern, -1)) }
    }
}
