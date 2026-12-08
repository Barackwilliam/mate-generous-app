package com.mategenerous.mate_generous

import android.Manifest
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity lets audio keep playing with lock-screen controls.
// The "kesha/reminder" channel sets the nightly reminder (Reminder.kt);
// "kesha/links" opens email, phone and WhatsApp links (About us).
class MainActivity : AudioServiceActivity() {
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kesha/reminder").setMethodCallHandler { call, result ->
            when (call.method) {
                "set" -> {
                    Reminder.save(
                        this,
                        call.argument<Boolean>("enabled") ?: false,
                        call.argument<Int>("hour") ?: 21,
                        call.argument<Int>("minute") ?: 0,
                        call.argument<String>("title") ?: "Kesha la Usiku",
                        call.argument<List<String>>("bodies") ?: emptyList(),
                        call.argument<String>("channel") ?: "Kesha la Usiku"
                    )
                    Reminder.schedule(this)
                    result.success(null)
                }
                "canNotify" -> result.success(canNotify())
                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT < 33 || canNotify()) {
                        result.success(canNotify())
                    } else {
                        permissionResult?.success(false)
                        permissionResult = result
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), PERMISSION_REQUEST)
                    }
                }
                "showNow" -> {
                    Reminder.show(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kesha/links").setMethodCallHandler { call, result ->
            when (call.method) {
                "open" -> result.success(openLink(call.argument<String>("url") ?: ""))
                else -> result.notImplemented()
            }
        }
    }

    private fun openLink(url: String): Boolean {
        val uri = Uri.parse(url)
        val intent = when (uri.scheme) {
            "tel" -> Intent(Intent.ACTION_DIAL, uri)
            "mailto" -> Intent(Intent.ACTION_SENDTO, uri)
            "https" -> Intent(Intent.ACTION_VIEW, uri)
            else -> return false
        }
        return try {
            startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }

    private fun canNotify(): Boolean =
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).areNotificationsEnabled()

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST) {
            permissionResult?.success(canNotify())
            permissionResult = null
        }
    }

    companion object {
        private const val PERMISSION_REQUEST = 4207
    }
}
