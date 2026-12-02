package bd.bolo.bolo_app.keyboard

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.inputmethodservice.InputMethodService
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.ExtractedTextRequest
import android.view.inputmethod.InputMethodManager
import bd.bolo.bolo_app.WakeWordService
import bd.bolo.bolo_app.ai.AiSettings
import bd.bolo.bolo_app.ai.FailureKind
import bd.bolo.bolo_app.ai.SecureFieldPolicy
import bd.bolo.bolo_app.ai.SensitiveText
import bd.bolo.bolo_app.ai.ServerResult
import bd.bolo.bolo_app.ai.VoiceResult
import bd.bolo.bolo_app.ai.Wav
import bd.bolo.bolo_app.comms.ReplyNotifier
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Bolo keyboard: a full keyboard (English, Bangla, symbols) with voice and AI.
 *
 * - 🎤 records 16 kHz audio and sends it to the user's own PC server (Faster-Whisper):
 *   exact dictation in Bangla, English or mixed speech is inserted at the cursor.
 *   AI modes (write / translate / voice edit) use the PC's local LLM.
 * - If the PC is unreachable, dictation falls back to the phone's speech recognizer.
 * - Fix ✓ and অ⇄A work on the selection, or the whole field if nothing is selected.
 *   Every AI change can be undone with ↶.
 * - Never in password/PIN/OTP fields or private apps: the keys still type, but the mic
 *   and AI are off and the field's text is not read (SecureFieldPolicy).
 * - Nothing typed or said is stored or logged by the keyboard. Text leaves the phone only
 *   when the user taps 🎤 or an AI button, and only to the paired PC.
 */
class BoloKeyboardService : InputMethodService(), KeyboardUi.Listener {

    private lateinit var settings: AiSettings
    private lateinit var text: KeyboardText
    private val main = Handler(Looper.getMainLooper())
    private var worker: ExecutorService = Executors.newSingleThreadExecutor()
    private var ui: KeyboardUi? = null
    private var page = Page.EN_LOWER
    private var capsLock = false
    private var decision = SecureFieldPolicy.Decision(true, true, true, SecureFieldPolicy.Reason.NONE)
    private var recorder: VoiceRecorder? = null
    private var phoneDictation: OnDeviceDictation? = null
    /** Bumped on cancel or a new field, so late results from the PC are dropped. */
    private var generation = 0
    private var serverDownUntil = 0L
    private var undo: UndoState? = null
    private val clearStatus = Runnable { ui?.setStatus(null) }

    private data class UndoState(val original: String, val replacement: String)
    private data class Target(val text: String, val wholeField: Boolean, val start: Int, val end: Int)

    override fun onCreate() {
        super.onCreate()
        settings = AiSettings(this)
        text = KeyboardText(resources.configuration.locales[0].language == "bn")
    }

    override fun onCreateInputView(): View {
        ui?.release()
        return KeyboardUi(this, this).also { ui = it }.root
    }

    override fun onStartInputView(info: EditorInfo, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        if (!restarting) {
            cancelWork()
            undo = null
            capsLock = false
            page = when (info.inputType and 0x0f) {
                0x02, 0x03, 0x04 -> Page.SYMBOLS // number, phone, date/time
                else -> KeyboardLayouts.lettersFor(settings.keyboardLanguage)
            }
            if (page == Page.EN_LOWER && startsSentence(info)) page = Page.EN_UPPER
        }
        decision = SecureFieldPolicy.evaluate(
            info.inputType, info.imeOptions, info.hintText?.toString(),
            info.fieldName, info.packageName, settings.privateApps, settings.stopped,
        )
        render()
        val u = ui ?: return
        u.setLocked(!decision.allowVoice)
        u.setStopped(settings.stopped)
        u.setUndoVisible(false)
        u.setMode(text.modeLabel(settings.voiceMode, settings.translateTarget))
        u.setStatus(
            when (decision.reason) {
                SecureFieldPolicy.Reason.STOPPED -> text.stopped
                SecureFieldPolicy.Reason.PRIVATE_APP -> text.privateApp
                SecureFieldPolicy.Reason.NONE -> null
                else -> text.privateField
            },
        )
    }

    override fun onFinishInputView(finishingInput: Boolean) {
        cancelWork()
        super.onFinishInputView(finishingInput)
    }

    override fun onDestroy() {
        cancelWork()
        worker.shutdownNow()
        ui?.release()
        super.onDestroy()
    }

    private val EditorInfo.fieldName: String?
        get() = if (android.os.Build.VERSION.SDK_INT >= 26) extras?.getString("android.view.autofill.hint") ?: privateImeOptions else privateImeOptions

    private fun startsSentence(info: EditorInfo): Boolean {
        val caps = info.inputType and 0x3000 // CAP_CHARACTERS | CAP_WORDS | CAP_SENTENCES
        if (caps == 0) return false
        return currentInputConnection?.getCursorCapsMode(info.inputType)?.let { it != 0 } ?: false
    }

    private fun render() {
        ui?.showPage(page, enterLabel())
    }

    private fun enterLabel(): String {
        val info = currentInputEditorInfo ?: return "⏎"
        if (info.imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0) return "⏎"
        return when (info.imeOptions and EditorInfo.IME_MASK_ACTION) {
            EditorInfo.IME_ACTION_SEARCH -> "🔍"
            EditorInfo.IME_ACTION_SEND -> "➤"
            EditorInfo.IME_ACTION_GO -> "→"
            EditorInfo.IME_ACTION_NEXT -> "⇥"
            EditorInfo.IME_ACTION_DONE -> "✓"
            else -> "⏎"
        }
    }

    // ---------------------------------------------------------------- keys

    override fun onKey(key: Key) {
        val ic = currentInputConnection ?: return
        when (key.kind) {
            KeyKind.CHAR -> {
                ic.commitText(key.output, 1)
                if (page == Page.EN_UPPER && !capsLock) { page = Page.EN_LOWER; render() }
                undo = null; ui?.setUndoVisible(false)
            }
            KeyKind.SPACE -> {
                ic.commitText(" ", 1)
                if (page == Page.EN_LOWER && autoCap()) { page = Page.EN_UPPER; render() }
            }
            KeyKind.BACKSPACE -> {
                val selected = ic.getSelectedText(0)
                if (!selected.isNullOrEmpty()) ic.commitText("", 1) else ic.deleteSurroundingTextInCodePoints(1, 0)
            }
            KeyKind.ENTER -> enter()
            KeyKind.SHIFT -> {
                capsLock = false
                page = KeyboardLayouts.shifted(page)
                render()
            }
            KeyKind.SYMBOLS -> { page = Page.SYMBOLS; render() }
            KeyKind.LETTERS -> { page = KeyboardLayouts.lettersFor(settings.keyboardLanguage); render() }
            KeyKind.LANGUAGE -> {
                page = if (page == Page.SYMBOLS || page == Page.SYMBOLS_2) {
                    KeyboardLayouts.lettersFor(settings.keyboardLanguage)
                } else {
                    KeyboardLayouts.languageToggled(page)
                }
                settings.keyboardLanguage = if (KeyboardLayouts.isBangla(page)) "bn" else "en"
                render()
            }
        }
    }

    private fun autoCap(): Boolean {
        val info = currentInputEditorInfo ?: return false
        if (info.inputType and 0x3000 == 0) return false
        return (currentInputConnection?.getCursorCapsMode(info.inputType) ?: 0) != 0
    }

    private fun enter() {
        val ic = currentInputConnection ?: return
        val info = currentInputEditorInfo
        val action = (info?.imeOptions ?: 0) and EditorInfo.IME_MASK_ACTION
        val multiLine = (info?.inputType ?: 0) and 0x20000 != 0 // TYPE_TEXT_FLAG_MULTI_LINE
        val noAction = (info?.imeOptions ?: 0) and EditorInfo.IME_FLAG_NO_ENTER_ACTION != 0
        if (!multiLine && !noAction && action != EditorInfo.IME_ACTION_NONE && action != EditorInfo.IME_ACTION_UNSPECIFIED) {
            ic.performEditorAction(action)
        } else {
            ic.commitText("\n", 1)
        }
    }

    override fun onKeyLongPress(key: Key): Boolean {
        when {
            key.alt != null -> currentInputConnection?.commitText(key.alt, 1)
            key.kind == KeyKind.SPACE || key.kind == KeyKind.LANGUAGE ->
                getSystemService(InputMethodManager::class.java).showInputMethodPicker()
            key.kind == KeyKind.SHIFT && page == Page.EN_LOWER || page == Page.EN_UPPER && key.kind == KeyKind.SHIFT -> {
                capsLock = true
                page = Page.EN_UPPER
                render()
            }
            else -> return false
        }
        return true
    }

    // ---------------------------------------------------------------- voice

    override fun onModeTap() {
        val modes = AiSettings.VOICE_MODES
        settings.voiceMode = modes[(modes.indexOf(settings.voiceMode) + 1) % modes.size]
        ui?.setMode(text.modeLabel(settings.voiceMode, settings.translateTarget))
    }

    override fun onMic() {
        if (settings.stopped) return status(text.stopped)
        if (!decision.allowVoice) return status(text.privateField)
        recorder?.let { if (it.running) { it.stop(); status(text.transcribing, busy = true); return } }
        phoneDictation?.let { if (it.running) { it.stop(); return } }
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            startActivity(Intent(this, MicPermissionActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            return status(text.allowMic)
        }
        val mode = settings.voiceMode
        val pcReady = settings.isServerConfigured && System.currentTimeMillis() >= serverDownUntil
        if (!pcReady) {
            if (mode == "dictate" && settings.onDeviceFallback) return startPhoneDictation()
            return status(if (settings.isServerConfigured) text.failure(FailureKind.UNREACHABLE) else text.notPaired)
        }
        var snapshot: Target? = null
        if (mode == "edit") {
            if (!decision.allowReadText) return status(text.cantRead)
            snapshot = target() ?: return status(text.nothingToEdit)
            if (snapshot.text.isBlank()) return status(text.nothingToEdit)
            if (SensitiveText.isSensitive(snapshot.text)) return status(text.sensitive)
        }
        val gen = ++generation
        val r = VoiceRecorder(
            onLevel = { ui?.setLevel(it) },
            onDone = { pcm, heard -> onRecorded(gen, mode, snapshot, pcm, heard) },
            onError = { code ->
                ui?.setRecording(false)
                status(text.micError(code))
            },
            logLevels = applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE != 0,
        )
        recorder = r
        ui?.setRecording(true)
        status(text.listening(mode), busy = true)
        r.start()
    }

    private fun onRecorded(gen: Int, mode: String, snapshot: Target?, pcm: ByteArray, heardSpeech: Boolean) {
        ui?.setRecording(false)
        ui?.setLevel(0.0)
        recorder = null
        if (gen != generation) return
        if (!heardSpeech) return status(text.didntHear, autoHide = true)
        status(if (mode == "dictate") text.transcribing else text.thinking, busy = true)
        val wav = Wav.encode(pcm)
        val client = settings.client()
        val language = settings.voiceLanguage
        val profile = settings.requestProfile()
        val script = settings.outputScript
        val smart = settings.smartPunctuation
        val target = settings.translateTarget
        worker.execute {
            val result: ServerResult<VoiceResult> = if (mode == "dictate") {
                client.transcribe(wav, language, script, smart, profile)
            } else {
                client.voice(wav, mode, language, target, snapshot?.text ?: "", profile)
            }
            main.post { if (gen == generation) onVoiceResult(mode, snapshot, result) }
        }
    }

    private fun onVoiceResult(mode: String, snapshot: Target?, result: ServerResult<VoiceResult>) {
        when (result) {
            is ServerResult.Failure -> onFailure(result.kind, offerPhone = mode == "dictate")
            is ServerResult.Ok -> {
                val out = result.value.text
                if (out.isBlank()) return status(text.didntHear, autoHide = true)
                if (mode == "edit" && snapshot != null) {
                    replaceTarget(snapshot, out)
                } else {
                    insert(out, recordUndo = mode != "dictate")
                    if (mode == "dictate") status(null)
                }
            }
        }
    }

    private fun startPhoneDictation() {
        val d = OnDeviceDictation(
            this,
            onPartial = { status("“$it”", busy = true) },
            onResult = { heard ->
                ui?.setRecording(false)
                if (heard.isBlank()) status(text.didntHear, autoHide = true) else { insert(heard, recordUndo = false); status(null) }
            },
            onError = { code ->
                ui?.setRecording(false)
                status(text.micError(code))
            },
        )
        if (!d.available()) return status(text.notPaired)
        phoneDictation = d
        ui?.setRecording(true)
        status(text.listeningPhone, busy = true)
        d.start(settings.voiceLanguage)
    }

    // ---------------------------------------------------------------- AI tools

    override fun onTool(tool: KeyboardUi.Tool) {
        when (tool) {
            KeyboardUi.Tool.UNDO -> return applyUndo()
            KeyboardUi.Tool.STOP -> return emergencyStop()
            else -> {}
        }
        if (settings.stopped) return status(text.stopped)
        if (!decision.allowAi) return status(text.privateField)
        if (!decision.allowReadText) return status(text.cantRead)
        if (!settings.isServerConfigured) return status(text.notPaired)
        val t = target() ?: return status(text.cantRead)
        if (t.text.isBlank()) return status(text.nothingToEdit)
        if (SensitiveText.isSensitive(t.text)) return status(text.sensitive)
        val task = if (tool == KeyboardUi.Tool.GRAMMAR) "grammar" else "translate"
        val gen = ++generation
        val client = settings.client()
        val profile = settings.requestProfile()
        val targetLang = settings.translateTarget
        status(text.thinking, busy = true)
        worker.execute {
            val result = client.compose(task, t.text, targetLanguage = targetLang, profile = profile)
            main.post {
                if (gen != generation) return@post
                when (result) {
                    is ServerResult.Failure -> onFailure(result.kind, offerPhone = false)
                    is ServerResult.Ok -> if (result.value.isBlank()) status(text.failure(FailureKind.SERVER_ERROR)) else replaceTarget(t, result.value)
                }
            }
        }
    }

    /** The selection if there is one, otherwise the whole field. */
    private fun target(): Target? {
        val ic = currentInputConnection ?: return null
        val et = ic.getExtractedText(ExtractedTextRequest().apply { hintMaxChars = 20_000 }, 0)
        if (et?.text != null) {
            val full = et.text.toString()
            val s = (et.selectionStart).coerceIn(0, full.length)
            val e = (et.selectionEnd).coerceIn(0, full.length)
            val (a, b) = minOf(s, e) to maxOf(s, e)
            return if (b > a) Target(full.substring(a, b), false, a + et.startOffset, b + et.startOffset)
            else Target(full, true, et.startOffset, et.startOffset + full.length)
        }
        val selected = ic.getSelectedText(0)?.toString()
        if (!selected.isNullOrEmpty()) return Target(selected, false, -1, -1)
        val before = ic.getTextBeforeCursor(10_000, 0)?.toString() ?: return null
        val after = ic.getTextAfterCursor(10_000, 0)?.toString() ?: ""
        return Target(before + after, true, 0, before.length + after.length)
    }

    private fun replaceTarget(t: Target, replacement: String) {
        val ic = currentInputConnection ?: return
        val current = target()
        if (current == null || current.text != t.text) return status(text.fieldChanged)
        ic.beginBatchEdit()
        if (t.start >= 0) ic.setSelection(t.start, t.end)
        ic.commitText(replacement, 1)
        ic.endBatchEdit()
        undo = UndoState(t.text, replacement)
        ui?.setUndoVisible(true)
        status(text.done, autoHide = true)
    }

    private fun insert(words: String, recordUndo: Boolean) {
        val ic = currentInputConnection ?: return
        val selected = ic.getSelectedText(0)
        val before = if (selected.isNullOrEmpty()) ic.getTextBeforeCursor(1, 0) else ic.getTextBeforeCursor(1, 0)
        val out = TextJoin.withSpacing(before, words)
        ic.commitText(out, 1)
        if (recordUndo) {
            undo = UndoState(selected?.toString() ?: "", out)
            ui?.setUndoVisible(true)
            status(text.done, autoHide = true)
        }
    }

    private fun applyUndo() {
        val u = undo ?: return
        val ic = currentInputConnection ?: return
        val before = ic.getTextBeforeCursor(u.replacement.length, 0)?.toString()
        if (before != u.replacement) {
            undo = null
            ui?.setUndoVisible(false)
            return status(text.undoStale, autoHide = true)
        }
        ic.beginBatchEdit()
        ic.deleteSurroundingText(u.replacement.length, 0)
        ic.commitText(u.original, 1)
        ic.endBatchEdit()
        undo = null
        ui?.setUndoVisible(false)
        status(text.undone, autoHide = true)
    }

    // ---------------------------------------------------------------- stop, errors, status

    private fun emergencyStop() {
        if (settings.stopped) return status(text.stopped)
        settings.stopped = true
        cancelWork()
        if (WakeWordService.running) startService(WakeWordService.intent(this, WakeWordService.ACTION_STOP))
        ReplyNotifier.cancelAll(this)
        decision = decision.copy(allowVoice = false, allowAi = false, allowReadText = false, reason = SecureFieldPolicy.Reason.STOPPED)
        ui?.setLocked(true)
        ui?.setStopped(true)
        status(text.stoppedNow)
    }

    override fun onCancelBusy() {
        cancelWork()
        status(null)
    }

    private fun cancelWork() {
        generation++
        recorder?.cancel()
        recorder = null
        phoneDictation?.cancel()
        phoneDictation = null
        ui?.setRecording(false)
        ui?.setLevel(0.0)
    }

    private fun onFailure(kind: FailureKind, offerPhone: Boolean) {
        var message = text.failure(kind)
        if (kind == FailureKind.UNREACHABLE || kind == FailureKind.TIMEOUT) {
            serverDownUntil = System.currentTimeMillis() + 60_000 // use the phone for a minute
            if (offerPhone && settings.onDeviceFallback) message += text.phoneFallbackHint
        }
        status(message)
    }

    private fun status(message: String?, busy: Boolean = false, autoHide: Boolean = false) {
        main.removeCallbacks(clearStatus)
        ui?.setStatus(message, busy)
        if (autoHide) main.postDelayed(clearStatus, 4_000)
    }
}
