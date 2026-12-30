package bd.bolo.bolo_app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build

/**
 * The sound while Bolo speaks (v1.9.2): other apps turn down, and get it back
 * after every reply, also one that failed. If a call, an alarm or a player
 * takes the sound over, [onLost] lets Bolo stop. Needs no permission.
 */
class SpeechFocus(context: Context, private val onLost: () -> Unit) {
    private val audio: AudioManager = context.getSystemService(AudioManager::class.java)
    private var held = false

    private val listener = AudioManager.OnAudioFocusChangeListener { change ->
        if (held && isLost(change)) {
            // Android has already taken it (or will hand it back to a reply that is over).
            release()
            onLost()
        }
    }

    private val request: AudioFocusRequest? =
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) null
        else AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build(),
            )
            .setOnAudioFocusChangeListener(listener)
            .build()

    /** A refusal (during a call) is no error: the reply is also on screen. */
    fun ask() {
        if (held) return
        held = true
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) audio.requestAudioFocus(request!!)
        else audio.requestAudioFocus(listener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
    }

    fun release() {
        if (!held) return
        held = false
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) audio.abandonAudioFocusRequest(request!!)
        else audio.abandonAudioFocus(listener)
    }

    companion object {
        /** A short notification sound only asks others to turn down: Bolo goes on. */
        fun isLost(change: Int): Boolean =
            change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT
    }
}
