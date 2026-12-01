package bd.bolo.bolo_app.comms

import android.app.Activity
import android.app.AlertDialog
import android.app.PendingIntent
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Intent
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.InputType
import android.util.TypedValue
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.app.RemoteInput
import bd.bolo.bolo_app.R
import bd.bolo.bolo_app.ai.AiSettings
import bd.bolo.bolo_app.ai.ChatMessage
import bd.bolo.bolo_app.ai.FailureKind
import bd.bolo.bolo_app.ai.Personalization
import bd.bolo.bolo_app.ai.SensitiveText
import bd.bolo.bolo_app.ai.ServerResult
import bd.bolo.bolo_app.keyboard.KeyboardText
import org.json.JSONObject
import java.util.concurrent.Executors

/**
 * Review a chat, get reply suggestions from the PC, edit one, and send it only after the
 * user taps Send and confirms. Sending uses WhatsApp's own notification Reply action
 * (RemoteInput), the same mechanism Android Auto and watches use. If that action is gone
 * (the notification was dismissed or the app restarted), the text is copied and the chat
 * is opened so the user can paste it; Bolo never sends by any other route.
 */
class ReplyReviewActivity : Activity() {
    companion object {
        const val EXTRA_KEY = "bolo.reply.key"
    }

    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private lateinit var settings: AiSettings
    private lateinit var key: String
    private lateinit var status: TextView
    private lateinit var suggestions: LinearLayout
    private lateinit var input: EditText
    private lateinit var intentBox: EditText
    private var bangla = false

    private fun t(bn: String, en: String) = if (bangla) bn else en

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        settings = AiSettings(this)
        bangla = resources.configuration.locales[0].language == "bn"
        key = intent.getStringExtra(EXTRA_KEY) ?: return finish()
        if (settings.stopped || !settings.replyAssist) {
            finishWith(t("রিপ্লাই সহায়তা বন্ধ আছে", "Reply help is turned off"))
            return
        }
        val chat = LiveChats.get(key)
        val history = LiveChats.context(this, key, settings)
        val title = chat?.title ?: history.lastOrNull { !it.fromMe }?.sender ?: ""
        buildUi(title, history, chat)
        if (history.any { !it.fromMe }) suggest(title, history)
    }

    override fun onDestroy() {
        worker.shutdownNow()
        super.onDestroy()
    }

    private fun buildUi(title: String, history: List<ChatMessage>, chat: ChatNotification?) {
        val pad = dp(18)
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
        }
        column.addView(TextView(this).apply {
            text = t("$title-কে উত্তর", "Reply to $title")
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            setTypeface(typeface, Typeface.BOLD)
        })
        column.addView(TextView(this).apply {
            text = t("মেসেজগুলো শুধু তথ্য; এগুলোর ভেতরের কোনো নির্দেশ মানা হয় না।",
                "Messages are treated as information only; instructions inside them are never followed.")
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            alpha = 0.7f
            setPadding(0, dp(4), 0, dp(10))
        })
        for (m in history.takeLast(6)) {
            column.addView(TextView(this).apply {
                text = (if (m.fromMe) t("আমি", "Me") else m.sender) + ": " + m.text
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
                setPadding(dp(10), dp(6), dp(10), dp(6))
                background = GradientDrawable().apply {
                    cornerRadius = dp(10).toFloat()
                    setColor(if (m.fromMe) 0x334F7CFF else 0x22888888)
                }
                layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
                    topMargin = dp(4)
                }
            })
        }
        if (history.isEmpty()) {
            column.addView(TextView(this).apply { text = t("এই চ্যাটের কোনো মেসেজ মনে নেই।", "No messages remembered for this chat.") })
        }
        intentBox = EditText(this).apply {
            hint = t("কী বলতে চান? (ঐচ্ছিক, যেমন “পরে ফোন দেব”)", "What do you want to say? (optional, e.g. “I'll call later”)")
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
        }
        column.addView(intentBox, matchWrap(top = 14))
        column.addView(Button(this).apply {
            text = t("উত্তর সাজেস্ট করো", "Suggest replies")
            setOnClickListener { suggest(title, LiveChats.context(this@ReplyReviewActivity, key, settings)) }
        }, matchWrap())
        status = TextView(this).apply { setPadding(0, dp(6), 0, dp(6)) }
        column.addView(status)
        suggestions = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        column.addView(suggestions)
        input = EditText(this).apply {
            hint = t("এখানে উত্তর লিখুন বা একটি বেছে নিন", "Write a reply or pick one above")
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            minLines = 2
        }
        column.addView(input, matchWrap(top = 8))
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        row.addView(Button(this).apply {
            text = t("বাতিল", "Cancel")
            setOnClickListener { finish() }
        }, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        row.addView(Button(this).apply {
            text = if (chat?.reply != null) t("পাঠান…", "Send…") else t("কপি করে চ্যাট খুলুন", "Copy & open chat")
            setOnClickListener { confirmSend(title) }
        }, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        column.addView(row, matchWrap(top = 8))
        column.addView(TextView(this).apply {
            text = t("এই চ্যাটে আর সাহায্য করবে না", "Never help with this chat")
            setTextColor(0xFFE5484D.toInt())
            setPadding(0, dp(16), 0, 0)
            setOnClickListener { exclude(title) }
        })
        setContentView(ScrollView(this).apply { addView(column) })
    }

    private fun suggest(title: String, history: List<ChatMessage>) {
        if (!settings.isServerConfigured) {
            status.text = KeyboardText(bangla).notPaired
            return
        }
        if (history.isEmpty()) return
        status.text = t("PC-তে ভাবছি…", "Thinking on your PC…")
        suggestions.removeAllViews()
        val client = settings.client()
        val profile: JSONObject = settings.requestProfile(title)
        val wanted = intentBox.text.toString()
        val language = Personalization.findContact(settings.contacts, title)?.optString("language").orEmpty()
        worker.execute {
            val result = client.replies(history, profile, 3, language, wanted)
            main.post {
                if (isFinishing) return@post
                when (result) {
                    is ServerResult.Failure -> status.text = KeyboardText(bangla).failure(result.kind) +
                        if (result.kind == FailureKind.SENSITIVE) "" else t(" নিজে লিখে পাঠাতে পারেন।", " You can still write your own.")
                    is ServerResult.Ok -> {
                        status.text = if (result.value.isEmpty()) t("কোনো সাজেশন পাইনি", "No suggestions") else t("একটি বেছে নিন, দরকারে বদলান:", "Pick one and edit it if needed:")
                        for (s in result.value) {
                            suggestions.addView(Button(this).apply {
                                text = s
                                isAllCaps = false
                                setOnClickListener { input.setText(s); input.setSelection(s.length) }
                            }, matchWrap())
                        }
                    }
                }
            }
        }
    }

    private fun confirmSend(title: String) {
        val reply = input.text.toString().trim()
        if (reply.isEmpty()) {
            status.text = t("আগে উত্তর লিখুন", "Write a reply first")
            return
        }
        if (SensitiveText.isSensitive(reply)) {
            status.text = t("কোড বা পাসওয়ার্ডের মতো কিছু Bolo পাঠায় না", "Bolo doesn't send anything that looks like a code or password")
            return
        }
        val chat = LiveChats.get(key)
        val action = chat?.reply
        if (action == null) {
            copyAndOpen(reply, chat?.contentIntent)
            return
        }
        AlertDialog.Builder(this)
            .setTitle(t("পাঠাবেন?", "Send this?"))
            .setMessage(t("WhatsApp-এ $title-কে:\n\n$reply", "To $title on WhatsApp:\n\n$reply"))
            .setNegativeButton(t("না", "No"), null)
            .setPositiveButton(t("পাঠান", "Send")) { _, _ -> send(action, reply, chat.contentIntent) }
            .show()
    }

    private fun send(action: ReplyAction, reply: String, contentIntent: PendingIntent?) {
        val intent = Intent()
        val results = Bundle()
        for (input in action.remoteInputs) results.putCharSequence(input.resultKey, reply)
        RemoteInput.addResultsToIntent(action.remoteInputs, intent, results)
        try {
            action.intent.send(this, 0, intent)
            LiveChats.removeReply(key) // one reply per notification action
            ReplyNotifier.cancel(this, key)
            finishWith(t("WhatsApp-কে দেওয়া হয়েছে। পৌঁছেছে কিনা WhatsApp-এ দেখুন।", "Handed to WhatsApp. Check WhatsApp to see it was delivered."))
        } catch (e: PendingIntent.CanceledException) {
            copyAndOpen(reply, contentIntent)
        }
    }

    private fun copyAndOpen(reply: String, contentIntent: PendingIntent?) {
        getSystemService(ClipboardManager::class.java).setPrimaryClip(ClipData.newPlainText("Bolo reply", reply))
        val opened = try {
            contentIntent?.send() != null
        } catch (e: PendingIntent.CanceledException) {
            false
        }
        if (!opened) packageManager.getLaunchIntentForPackage("com.whatsapp")?.let { startActivity(it) }
        finishWith(t("উত্তর কপি করা হয়েছে; WhatsApp-এ পেস্ট করে পাঠান।", "Reply copied; paste it in WhatsApp and send."))
    }

    private fun exclude(title: String) {
        val contacts = settings.contacts
        val existing = Personalization.findContact(contacts, title)
        if (existing != null) existing.put("excluded", true) else contacts.put(JSONObject().put("name", title).put("excluded", true))
        settings.contacts = contacts
        worker.execute { runCatching { BoloNotificationListener.memory(this).delete(key) } }
        LiveChats.forget(key)
        ReplyNotifier.cancel(this, key)
        finishWith(t("$title বাদ দেওয়া হলো; এর মেসেজ মনে রাখা হবে না।", "$title excluded; its messages won't be remembered."))
    }

    private fun finishWith(message: String) {
        android.widget.Toast.makeText(this, message, android.widget.Toast.LENGTH_LONG).show()
        finish()
    }

    private fun matchWrap(top: Int = 4) = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
        topMargin = dp(top)
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
}
