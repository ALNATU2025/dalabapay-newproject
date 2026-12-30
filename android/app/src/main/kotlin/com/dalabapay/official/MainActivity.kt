package com.dalabapay.official

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity is needed for fingerprint / face sign-in
// (local_auth). The "dalabapay/secure" channel blocks screenshots, screen
// recording and the app-switcher preview on sensitive screens (PIN, card
// details).
class MainActivity : FlutterFragmentActivity() {
    // TextureView instead of SurfaceView: on some phones (Galaxy A55,
    // One UI 8.5) the first screen was drawn only ~70% wide at start-up.
    // A TextureView always fills the app window.
    override fun getRenderMode(): RenderMode = RenderMode.texture

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dalabapay/secure")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecure" -> {
                        val on = call.argument<Boolean>("on") ?: false
                        runOnUiThread {
                            if (on) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
