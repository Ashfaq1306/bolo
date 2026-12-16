package bd.bolo.bolo_app.keyboard

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.os.Handler
import android.os.Looper
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView

/** The keyboard's views, built in code. All behaviour lives in [BoloKeyboardService]. */
class KeyboardUi(private val context: Context, private val listener: Listener) {

    interface Listener {
        fun onKey(key: Key)
        fun onKeyLongPress(key: Key): Boolean
        fun onMic()
        fun onModeTap()
        fun onTool(tool: Tool)
        fun onCancelBusy()
    }

    enum class Tool { GRAMMAR, TRANSLATE, UNDO, STOP }

    private val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK ==
        Configuration.UI_MODE_NIGHT_YES
    private val bg = if (night) 0xFF17171C.toInt() else 0xFFE8EAEF.toInt()
    private val keyBg = if (night) 0xFF2E2E36.toInt() else Color.WHITE
    private val keyPressed = if (night) 0xFF45454F.toInt() else 0xFFD5D8E0.toInt()
    private val specialBg = if (night) 0xFF24242B.toInt() else 0xFFD3D6DE.toInt()
    private val textColor = if (night) 0xFFF2F2F5.toInt() else 0xFF15151A.toInt()
    private val subtle = if (night) 0xFF9A9AA6.toInt() else 0xFF5E6170.toInt()
    private val accent = if (night) 0xFF8B5CF6.toInt() else 0xFF7950D9.toInt() // Bolo violet (v1.8)
    private val danger = 0xFFE5484D.toInt()

    private val main = Handler(Looper.getMainLooper())
    val root = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        setBackgroundColor(bg)
        setPadding(dp(4), dp(4), dp(4), dp(6))
    }
    private val toolbar = LinearLayout(context).apply {
        orientation = LinearLayout.HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
    }
    private val keys = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
    private val mic = pill("🎤", accent, Color.WHITE).apply { contentDescription = "Voice input" }
    private val mode = pill("", specialBg, textColor)
    private val tools = LinearLayout(context).apply { orientation = LinearLayout.HORIZONTAL }
    private val grammar = pill("Fix ✓", specialBg, textColor).apply { contentDescription = "Fix grammar" }
    private val translate = pill("অ⇄A", specialBg, textColor).apply { contentDescription = "Translate" }
    private val undo = pill("↶", specialBg, textColor).apply { contentDescription = "Undo AI change"; visibility = View.GONE }
    private val stop = pill("⛔", specialBg, danger).apply { contentDescription = "Emergency stop: turn off voice and AI" }
    private val status = TextView(context).apply {
        setTextColor(subtle)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
        maxLines = 2
        ellipsize = TextUtils.TruncateAt.END
        visibility = View.GONE
        setPadding(dp(8), 0, dp(4), 0)
    }
    private val cancel = pill("✕", specialBg, textColor).apply { visibility = View.GONE; contentDescription = "Cancel" }
    private var backspaceRepeat: Runnable? = null

    init {
        mic.setOnClickListener { listener.onMic() }
        mode.setOnClickListener { listener.onModeTap() }
        grammar.setOnClickListener { listener.onTool(Tool.GRAMMAR) }
        translate.setOnClickListener { listener.onTool(Tool.TRANSLATE) }
        undo.setOnClickListener { listener.onTool(Tool.UNDO) }
        stop.setOnClickListener { listener.onTool(Tool.STOP) }
        cancel.setOnClickListener { listener.onCancelBusy() }
        tools.addView(grammar, toolParams())
        tools.addView(translate, toolParams())
        tools.addView(undo, toolParams())
        toolbar.addView(mic, LinearLayout.LayoutParams(dp(52), dp(38)).apply { marginEnd = dp(6) })
        toolbar.addView(mode, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, dp(38)))
        toolbar.addView(status, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        toolbar.addView(View(context), LinearLayout.LayoutParams(0, 1, 0.0001f).also { spacerParams = it })
        toolbar.addView(tools)
        toolbar.addView(cancel, toolParams())
        toolbar.addView(stop, toolParams())
        root.addView(toolbar, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(44)))
        root.addView(keys)
    }

    private var spacerParams: LinearLayout.LayoutParams? = null

    fun showPage(page: Page, enterLabel: String) {
        keys.removeAllViews()
        for (row in KeyboardLayouts.rows(page)) {
            val line = LinearLayout(context).apply { orientation = LinearLayout.HORIZONTAL }
            val inset = if (row.size == 9) 0.5f else 0f // centre the shorter middle row
            if (inset > 0) line.addView(View(context), LinearLayout.LayoutParams(0, 1, inset))
            for (key in row) {
                val shown = if (key.kind == KeyKind.ENTER) key.copy(label = enterLabel) else key
                line.addView(keyView(shown), LinearLayout.LayoutParams(0, dp(48), key.weight).apply {
                    setMargins(dp(2), dp(3), dp(2), dp(3))
                })
            }
            if (inset > 0) line.addView(View(context), LinearLayout.LayoutParams(0, 1, inset))
            keys.addView(line)
        }
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun keyView(key: Key): TextView {
        val special = key.kind != KeyKind.CHAR && key.kind != KeyKind.SPACE
        val v = TextView(context).apply {
            text = when (key.kind) { KeyKind.SPACE -> "Bolo"; else -> key.label }
            gravity = Gravity.CENTER
            setTextColor(if (key.kind == KeyKind.SPACE) subtle else textColor)
            val size = when {
                key.kind == KeyKind.SPACE -> 13f
                key.label.length > 2 -> 14f
                else -> 21f
            }
            setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
            if (key.kind == KeyKind.ENTER) setTextColor(Color.WHITE)
            background = keyBackground(
                when {
                    key.kind == KeyKind.ENTER -> accent
                    special -> specialBg
                    else -> keyBg
                },
            )
            contentDescription = when (key.kind) {
                KeyKind.BACKSPACE -> "Delete"
                KeyKind.SHIFT -> "Shift"
                KeyKind.SPACE -> "Space"
                KeyKind.ENTER -> "Enter"
                KeyKind.LANGUAGE -> "Switch language"
                else -> key.label
            }
            isHapticFeedbackEnabled = true
        }
        if (key.alt != null) { // small hint of the long-press digit
            v.text = key.label
            v.setTypeface(Typeface.DEFAULT, Typeface.NORMAL)
        }
        v.setOnClickListener {
            it.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
            if (key.kind != KeyKind.BACKSPACE) listener.onKey(key)
        }
        v.setOnLongClickListener { listener.onKeyLongPress(key) }
        if (key.kind == KeyKind.BACKSPACE) {
            v.setOnTouchListener { view, event ->
                when (event.actionMasked) {
                    MotionEvent.ACTION_DOWN -> {
                        view.isPressed = true
                        view.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
                        listener.onKey(key)
                        val repeat = object : Runnable {
                            override fun run() {
                                listener.onKey(key)
                                main.postDelayed(this, 50)
                            }
                        }
                        backspaceRepeat = repeat
                        main.postDelayed(repeat, 400)
                    }
                    MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                        view.isPressed = false
                        backspaceRepeat?.let { main.removeCallbacks(it) }
                        backspaceRepeat = null
                    }
                }
                true
            }
        }
        return v
    }

    fun setMode(label: String) { mode.text = label }

    private var locked = false
    private var recording = false

    fun setRecording(recording: Boolean) {
        this.recording = recording
        mic.alpha = if (locked) 0.35f else 1f
        mic.text = if (recording) "■" else "🎤"
        mic.background = pillBackground(if (recording) danger else accent)
        mic.contentDescription = if (recording) "Stop recording" else "Voice input"
    }

    /** Mic pulse while recording: the button's alpha follows the voice level. */
    fun setLevel(level: Double) {
        if (!recording) return
        mic.alpha = (0.55 + minOf(level * 8, 0.45)).toFloat()
    }

    fun setStatus(text: String?, busy: Boolean = false) {
        if (text.isNullOrBlank()) {
            status.visibility = View.GONE
            tools.visibility = View.VISIBLE
            cancel.visibility = View.GONE
        } else {
            status.text = text
            status.visibility = View.VISIBLE
            tools.visibility = View.GONE
            cancel.visibility = if (busy) View.VISIBLE else View.GONE
        }
        spacerParams?.weight = if (status.visibility == View.VISIBLE) 0.0001f else 1f
        toolbar.requestLayout()
    }

    /** Private field or emergency stop: voice and AI controls are disabled and say why. */
    fun setLocked(locked: Boolean) {
        this.locked = locked
        for (v in listOf(mic, mode, grammar, translate)) {
            v.isEnabled = !locked
            v.alpha = if (locked) 0.35f else 1f
        }
    }

    fun setUndoVisible(visible: Boolean) { undo.visibility = if (visible) View.VISIBLE else View.GONE }

    fun setStopped(stopped: Boolean) {
        stop.background = pillBackground(if (stopped) danger else specialBg)
        stop.setTextColor(if (stopped) Color.WHITE else danger)
    }

    fun release() {
        backspaceRepeat?.let { main.removeCallbacks(it) }
    }

    // ---------------------------------------------------------------- drawing helpers

    private fun pill(text: String, color: Int, fg: Int) = TextView(context).apply {
        this.text = text
        gravity = Gravity.CENTER
        setTextColor(fg)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
        setPadding(dp(12), 0, dp(12), 0)
        background = pillBackground(color)
        isClickable = true
        isFocusable = true
    }

    private fun toolParams() = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, dp(36)).apply {
        marginStart = dp(5)
    }

    private fun pillBackground(color: Int) = StateListDrawable().apply {
        addState(intArrayOf(android.R.attr.state_pressed), round(keyPressed, 19f))
        addState(intArrayOf(), round(color, 19f))
    }

    private fun keyBackground(color: Int) = StateListDrawable().apply {
        addState(intArrayOf(android.R.attr.state_pressed), round(keyPressed, 7f))
        addState(intArrayOf(), round(color, 7f))
    }

    private fun round(color: Int, radiusDp: Float) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = radiusDp * context.resources.displayMetrics.density
    }

    private fun dp(v: Int) = (v * context.resources.displayMetrics.density).toInt()
}
