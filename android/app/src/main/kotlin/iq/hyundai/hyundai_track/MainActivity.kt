package iq.hyundai.hyundai_track

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.Intent
import android.nfc.NfcAdapter
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Without its own channel Android files the notifications under "Miscellaneous" and shows them silently.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                getString(R.string.notification_channel),
                getString(R.string.notification_channel_name),
                NotificationManager.IMPORTANCE_HIGH,
            )
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    /** The other side is lib/core/device/phone.dart. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "iq.hyundai.hyundai_track/phone").setMethodCallHandler { call, result ->
            when (call.method) {
                "keepScreenOn" -> {
                    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                    result.success(null)
                }
                "openNfcSettings" -> {
                    openSettings(Settings.ACTION_NFC_SETTINGS) || openSettings(Settings.ACTION_SETTINGS)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openSettings(page: String): Boolean = try {
        startActivity(Intent(page))
        true
    } catch (_: ActivityNotFoundException) {
        false
    }

    /**
     * Android looks for cards whenever the screen is on, and opens a window of its own for one it finds. A national card
     * stays on the phone for a moment before and after its reading, so while the app is open such cards come here instead.
     */
    override fun onResume() {
        super.onResume()
        val self = Intent(this, javaClass).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
        // Android writes the card into the intent, so from Android 12 on it has to be marked as mutable.
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        NfcAdapter.getDefaultAdapter(this)?.enableForegroundDispatch(this, PendingIntent.getActivity(this, 0, self, flags), null, null)
    }

    override fun onPause() {
        NfcAdapter.getDefaultAdapter(this)?.disableForegroundDispatch(this)
        super.onPause()
    }

    /** The reader asks for cards itself, so one that comes this way is only kept away from the system. */
    override fun onNewIntent(intent: Intent) {
        if (intent.action == NfcAdapter.ACTION_TAG_DISCOVERED) return
        super.onNewIntent(intent)
    }
}
