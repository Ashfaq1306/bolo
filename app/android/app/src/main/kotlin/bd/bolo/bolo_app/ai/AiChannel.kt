package bd.bolo.bolo_app.ai

import android.Manifest
import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import androidx.core.app.NotificationManagerCompat
import bd.bolo.bolo_app.WakeWordService
import bd.bolo.bolo_app.comms.BoloNotificationListener
import bd.bolo.bolo_app.comms.LiveChats
import bd.bolo.bolo_app.comms.ReplyNotifier
import bd.bolo.bolo_app.keyboard.BoloKeyboardService
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors

/**
 * "bolo/ai" channel: the Flutter settings screen reads and changes the keyboard and
 * reply-assistant settings here. Native code owns the settings (the keyboard and the
 * notification listener run without Flutter). The pairing token is write-only.
 */
class AiChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val settings = AiSettings(activity)
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, "bolo/ai").also { it.setMethodCallHandler(::onCall) }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getSettings" -> result.success(settings.toMap())
                "status" -> result.success(status())
                "update" -> {
                    update(call.arguments as? Map<*, *> ?: emptyMap<String, Any>())
                    result.success(settings.toMap())
                }
                "pair" -> pair(call.argument<String>("url") ?: "", call.argument<String>("token"), result)
                "testServer" -> testServer(result)
                "setStopped" -> {
                    setStopped(call.argument<Boolean>("stopped") == true)
                    result.success(settings.toMap())
                }
                "openKeyboardSettings" -> {
                    activity.startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                    result.success(null)
                }
                "showKeyboardPicker" -> {
                    activity.getSystemService(InputMethodManager::class.java).showInputMethodPicker()
                    result.success(null)
                }
                "openNotificationAccess" -> {
                    val intent = if (Build.VERSION.SDK_INT >= 30) {
                        Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                            .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                                ComponentName(activity, BoloNotificationListener::class.java).flattenToString())
                    } else {
                        Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS")
                    }
                    try { activity.startActivity(intent) } catch (e: Exception) {
                        activity.startActivity(Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS"))
                    }
                    result.success(null)
                }
                "memorySummary" -> worker.execute {
                    val list = runCatching {
                        BoloNotificationListener.memory(activity).list(settings.memoryRetentionDays)
                    }.getOrDefault(emptyList())
                    val out = list.map {
                        mapOf("key" to it.key, "title" to it.title, "isGroup" to it.isGroup,
                            "count" to it.messages.size, "last" to (it.messages.maxOfOrNull { m -> m.time } ?: 0L))
                    }
                    main.post { result.success(out) }
                }
                "deleteMemory" -> {
                    val key = call.argument<String>("key")
                    worker.execute {
                        val memory = BoloNotificationListener.memory(activity)
                        if (key == null) {
                            memory.deleteAll()
                            LiveChats.clear()
                        } else {
                            memory.delete(key)
                            LiveChats.forget(key)
                        }
                        main.post { result.success(true) }
                    }
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("ai_error", e.javaClass.simpleName, null)
        }
    }

    private fun update(values: Map<*, *>) {
        for ((k, v) in values) {
            when (k) {
                "voiceLanguage" -> (v as? String)?.takeIf { it in AiSettings.VOICE_LANGUAGES }?.let { settings.voiceLanguage = it }
                "outputScript" -> (v as? String)?.takeIf { it in AiSettings.SCRIPTS }?.let { settings.outputScript = it }
                "voiceMode" -> (v as? String)?.takeIf { it in AiSettings.VOICE_MODES }?.let { settings.voiceMode = it }
                "translateTarget" -> (v as? String)?.takeIf { it in AiSettings.TARGETS }?.let { settings.translateTarget = it }
                "smartPunctuation" -> (v as? Boolean)?.let { settings.smartPunctuation = it }
                "onDeviceFallback" -> (v as? Boolean)?.let { settings.onDeviceFallback = it }
                "replyAssist" -> (v as? Boolean)?.let {
                    settings.replyAssist = it
                    if (!it) ReplyNotifier.cancelAll(activity)
                }
                "memoryEnabled" -> (v as? Boolean)?.let {
                    settings.memoryEnabled = it
                    if (!it) worker.execute { BoloNotificationListener.memory(activity).deleteAll() }
                }
                "memoryRetentionDays" -> (v as? Number)?.let {
                    settings.memoryRetentionDays = it.toInt()
                    val days = settings.memoryRetentionDays
                    worker.execute { runCatching { BoloNotificationListener.memory(activity).purge(days) } }
                }
                "privateApps" -> (v as? List<*>)?.let { list -> settings.privateApps = list.mapNotNull { it as? String }.toSet() }
                "profile" -> (v as? String)?.let { settings.profile = JSONObject(it) }
                "contacts" -> (v as? String)?.let { settings.contacts = JSONArray(it) }
                "forgetServer" -> if (v == true) {
                    settings.serverUrl = ""
                    settings.token = ""
                }
            }
        }
    }

    private fun pair(rawUrl: String, token: String?, result: MethodChannel.Result) {
        val url = ServerUrl.normalize(rawUrl)
        if (url == null) return result.success(mapOf("ok" to false, "error" to "bad_url"))
        if (!ServerUrl.isAllowed(url)) return result.success(mapOf("ok" to false, "error" to "insecure_url"))
        settings.serverUrl = url
        if (!token.isNullOrBlank()) settings.token = token
        testServer(result)
    }

    private fun testServer(result: MethodChannel.Result) {
        val client = settings.client()
        worker.execute {
            val health = client.health()
            val out: Map<String, Any?> = when (health) {
                is ServerResult.Ok -> {
                    val stt = health.value.optJSONObject("stt")
                    val llm = health.value.optJSONObject("llm")
                    mapOf(
                        "ok" to true,
                        "version" to health.value.optString("version"),
                        "sttLoaded" to (stt?.optBoolean("loaded") ?: false),
                        "sttDevice" to stt?.optString("device"),
                        "sttError" to stt?.optString("error")?.takeIf { it != "null" && it.isNotEmpty() },
                        "llmReachable" to (llm?.optBoolean("reachable") ?: false),
                        "llmModel" to llm?.optString("model"),
                        "llmModelAvailable" to (llm?.optBoolean("model_available") ?: false),
                    )
                }
                is ServerResult.Failure -> mapOf("ok" to false, "error" to health.kind.name.lowercase())
            }
            main.post { result.success(out) }
        }
    }

    private fun setStopped(stopped: Boolean) {
        settings.stopped = stopped
        if (stopped) {
            if (WakeWordService.running) activity.startService(WakeWordService.intent(activity, WakeWordService.ACTION_STOP))
            ReplyNotifier.cancelAll(activity)
        }
    }

    private fun status(): Map<String, Any?> {
        val imm = activity.getSystemService(InputMethodManager::class.java)
        val ours = ComponentName(activity, BoloKeyboardService::class.java)
        val enabled = imm.enabledInputMethodList.any { it.component == ours }
        val selected = Settings.Secure.getString(activity.contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)
            ?.let { ComponentName.unflattenFromString(it) } == ours
        return mapOf(
            "keyboardEnabled" to enabled,
            "keyboardSelected" to selected,
            "notificationAccess" to NotificationManagerCompat.getEnabledListenerPackages(activity).contains(activity.packageName),
            "listenerConnected" to BoloNotificationListener.connected,
            "microphone" to (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED),
            "notifications" to (Build.VERSION.SDK_INT < 33 ||
                activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED),
            "wakeWordRunning" to WakeWordService.running,
            "stopped" to settings.stopped,
            "serverConfigured" to settings.isServerConfigured,
        )
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }
}
