package bd.bolo.enctest

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** TEST APP: made-up records only. */
class MainActivity : FlutterActivity() {
    private var waiting: MethodChannel.Result? = null
    private var toSave: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "enctest").setMethodCallHandler { call, result ->
            val name = call.argument<String>("name") ?: "main"
            fun done(r: MethodChannel.Result, run: () -> Unit) {
                run()
                r.success(null)
            }
            fun vault() = KeystoreVault(File(filesDir, "$name.key"), "enctest.$name")
            try {
                when (call.method) {
                    "dir" -> result.success(filesDir.path)
                    "phone" -> result.success(
                        mapOf(
                            "model" to "${Build.MANUFACTURER} ${Build.MODEL}",
                            "android" to "${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
                            "abi" to Build.SUPPORTED_ABIS.first(),
                            "boots" to Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, -1),
                        ),
                    )
                    "read" -> result.success(vault().read())
                    "write" -> done(result) { vault().write(call.argument<String>("key")!!) }
                    "where" -> result.success(vault().where())
                    "loseKeystoreKey" -> done(result) { vault().loseKeystoreKey() }
                    "forget" -> done(result) { vault().forget() }
                    "saveFile" -> {
                        waiting = result
                        toSave = call.argument<String>("text")
                        startActivityForResult(
                            Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("application/json").putExtra(Intent.EXTRA_TITLE, "enctest-backup.json"), 1,
                        )
                    }
                    "openFile" -> {
                        waiting = result
                        startActivityForResult(
                            Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), 2,
                        )
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                // The kind only: a message could hold more than that.
                result.error("vault", e.javaClass.simpleName, null)
            }
        }
    }

    @Deprecated("Enough for a test app")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val result = waiting ?: return
        waiting = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) return result.success(null)
        try {
            if (requestCode == 1) {
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(toSave!!.toByteArray()) }
                result.success("saved")
            } else {
                result.success(contentResolver.openInputStream(uri)!!.use { it.readBytes().decodeToString() })
            }
        } catch (e: Exception) {
            result.error("file", e.javaClass.simpleName, null)
        }
    }
}
