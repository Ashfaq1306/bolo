package bd.bolo.bolo_app.keyboard

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Log
import bd.bolo.bolo_app.ai.SilenceDetector
import java.io.ByteArrayOutputStream

/**
 * Records 16 kHz mono PCM16 from the microphone until the user taps stop, stays quiet
 * after speaking, or the time limit is reached. Audio is kept in memory only and handed
 * to [onDone] once; nothing is written to storage.
 */
class VoiceRecorder(
    private val onLevel: (Double) -> Unit,
    private val onDone: (pcm: ByteArray, heardSpeech: Boolean) -> Unit,
    private val onError: (String) -> Unit,
    private val maxMs: Int = 60_000,
    /** Debug builds only: log the peak level (a number; never audio or text). */
    private val logLevels: Boolean = false,
) {
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var stopRequested = false
    @Volatile private var cancelled = false
    private var thread: Thread? = null

    val running get() = thread?.isAlive == true

    @SuppressLint("MissingPermission") // checked by the keyboard before starting
    fun start() {
        val rate = 16_000
        val minBuf = AudioRecord.getMinBufferSize(rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
        if (minBuf <= 0) {
            onError("mic_unavailable")
            return
        }
        val record = try {
            AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, rate, AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT, maxOf(minBuf, rate))
        } catch (e: Exception) {
            onError("mic_unavailable")
            return
        }
        if (record.state != AudioRecord.STATE_INITIALIZED) {
            record.release()
            onError("mic_busy")
            return
        }
        stopRequested = false
        cancelled = false
        thread = Thread({
            val detector = SilenceDetector(rate, maxMs = maxMs)
            val out = ByteArrayOutputStream()
            val frame = ByteArray(rate / 50 * 2) // 20 ms
            var failed = false
            try {
                record.startRecording()
                if (record.recordingState != AudioRecord.RECORDSTATE_RECORDING) failed = true
                var lastLevel = 0L
                while (!failed && !stopRequested && !cancelled) {
                    val n = record.read(frame, 0, frame.size)
                    if (n < 0) { failed = true; break }
                    out.write(frame, 0, n)
                    val state = detector.feed(frame, n)
                    val t = System.currentTimeMillis()
                    if (t - lastLevel > 80) {
                        lastLevel = t
                        val level = detector.level
                        main.post { onLevel(level) }
                    }
                    if (state != SilenceDetector.State.WAITING && state != SilenceDetector.State.SPEAKING) break
                }
            } catch (e: Exception) {
                failed = true
            } finally {
                try { record.stop() } catch (_: Exception) {}
                record.release()
            }
            if (cancelled) return@Thread
            if (logLevels) {
                // A number only (no audio, no text): helps tune the detector on real phones.
                Log.d("BoloVoice", "peak=%.4f speech=%b".format(detector.peak, detector.heardSpeech))
            }
            val pcm = out.toByteArray()
            main.post {
                if (failed) onError("mic_busy") else onDone(pcm, detector.maybeSpeech)
            }
        }, "bolo-voice").also { it.start() }
    }

    /** Stop and deliver what was recorded. */
    fun stop() { stopRequested = true }

    /** Stop and throw the audio away. */
    fun cancel() { cancelled = true }
}

/**
 * Fallback when the PC is unreachable: the phone's own speech recognizer (on-device where
 * the phone supports it). Exact dictation only; AI modes need the PC.
 */
class OnDeviceDictation(
    private val context: Context,
    private val onPartial: (String) -> Unit,
    private val onResult: (String) -> Unit,
    private val onError: (String) -> Unit,
) {
    private var recognizer: SpeechRecognizer? = null

    fun available() = SpeechRecognizer.isRecognitionAvailable(context)

    fun start(language: String) {
        cancel()
        val r = SpeechRecognizer.createSpeechRecognizer(context)
        recognizer = r
        r.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onEvent(eventType: Int, params: Bundle?) {}
            override fun onPartialResults(partialResults: Bundle?) {
                partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.let(onPartial)
            }
            override fun onResults(results: Bundle?) {
                val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull().orEmpty()
                cancel()
                onResult(text)
            }
            override fun onError(error: Int) {
                cancel()
                onError(when (error) {
                    SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "no_speech"
                    SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "no_permission"
                    SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "network"
                    else -> "recognizer_error"
                })
            }
        })
        val tag = when (language) { "en" -> "en-US"; else -> "bn-BD" }
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, tag)
            .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            .putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 2000L)
        r.startListening(intent)
    }

    fun stop() { recognizer?.stopListening() }

    fun cancel() {
        recognizer?.let {
            try { it.cancel(); it.destroy() } catch (_: Exception) {}
        }
        recognizer = null
    }

    val running get() = recognizer != null
}
