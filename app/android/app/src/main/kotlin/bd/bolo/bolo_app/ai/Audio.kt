package bd.bolo.bolo_app.ai

import java.io.ByteArrayOutputStream
import kotlin.math.sqrt

/** 16-bit mono PCM → WAV (what the PC server's stdlib decoder reads). */
object Wav {
    fun encode(pcm: ByteArray, sampleRate: Int = 16_000): ByteArray {
        val out = ByteArrayOutputStream(44 + pcm.size)
        fun int(v: Int) = out.write(byteArrayOf(v.toByte(), (v shr 8).toByte(), (v shr 16).toByte(), (v shr 24).toByte()))
        fun short(v: Int) = out.write(byteArrayOf(v.toByte(), (v shr 8).toByte()))
        out.write("RIFF".toByteArray()); int(36 + pcm.size); out.write("WAVE".toByteArray())
        out.write("fmt ".toByteArray()); int(16); short(1); short(1)
        int(sampleRate); int(sampleRate * 2); short(2); short(16)
        out.write("data".toByteArray()); int(pcm.size); out.write(pcm)
        return out.toByteArray()
    }
}

/**
 * Decides when a dictation ends: after [silenceMs] of quiet once speech has started, if
 * nobody speaks within [initialTimeoutMs], or at [maxMs]. The noise floor adapts during
 * the first frames, so a noisy room doesn't count as speech.
 */
class SilenceDetector(
    private val sampleRate: Int = 16_000,
    private val silenceMs: Int = 1_800,
    private val initialTimeoutMs: Int = 8_000,
    private val maxMs: Int = 60_000,
) {
    enum class State { WAITING, SPEAKING, DONE_SILENCE, DONE_NO_SPEECH, DONE_MAX }

    private var elapsedMs = 0.0
    private var quietMs = 0.0
    private var floor = 0.0
    private var calibrated = 0
    var heardSpeech = false
        private set
    var level = 0.0
        private set
    /** Loudest frame so far (RMS); used to decide whether a quiet clip is worth sending. */
    var peak = 0.0
        private set

    /**
     * True if the clip may contain speech even though the detector never crossed its
     * threshold: VOICE_RECOGNITION audio has no automatic gain, so soft or distant speech
     * can stay below it. Such clips go to Whisper, which makes the final call.
     */
    val maybeSpeech get() = heardSpeech || peak > maxOf(MIN_SIGNAL, floor * 1.6)

    /** Feed little-endian PCM16 bytes; returns the state after this frame. */
    fun feed(pcm: ByteArray, length: Int = pcm.size): State {
        val samples = length / 2
        if (samples == 0) return if (heardSpeech) State.SPEAKING else State.WAITING
        var sum = 0.0
        var i = 0
        while (i + 1 < length) {
            val s = ((pcm[i + 1].toInt() shl 8) or (pcm[i].toInt() and 0xff)).toShort() / 32768.0
            sum += s * s
            i += 2
        }
        val rms = sqrt(sum / samples)
        level = rms
        val frameMs = samples * 1000.0 / sampleRate
        elapsedMs += frameMs
        if (calibrated < 5) { // ~first 100-300 ms: learn the room's noise
            floor = if (calibrated == 0) rms else (floor * calibrated + rms) / (calibrated + 1)
            calibrated++
        }
        if (rms > peak) peak = rms
        val threshold = maxOf(MIN_SPEECH, floor * 2.5)
        if (rms > threshold) {
            heardSpeech = true
            quietMs = 0.0
        } else if (heardSpeech) {
            quietMs += frameMs
        }
        return when {
            elapsedMs >= maxMs -> State.DONE_MAX
            heardSpeech && quietMs >= silenceMs -> State.DONE_SILENCE
            !heardSpeech && elapsedMs >= initialTimeoutMs -> State.DONE_NO_SPEECH
            heardSpeech -> State.SPEAKING
            else -> State.WAITING
        }
    }

    companion object {
        /** Absolute RMS floors (full scale = 1.0), tuned for no-AGC microphone audio. */
        const val MIN_SPEECH = 0.008
        const val MIN_SIGNAL = 0.003
    }
}
