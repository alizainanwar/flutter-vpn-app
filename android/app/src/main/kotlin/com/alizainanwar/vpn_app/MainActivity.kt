package com.alizainanwar.vpn_app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Android 13+ hides the VPN connection notification until
        // POST_NOTIFICATIONS is granted at runtime; Dart asks via
        // this channel when the user connects.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vpn_app/notifications")
            .setMethodCallHandler { call, result ->
                if (call.method == "requestPermission") {
                    if (Build.VERSION.SDK_INT >= 33 &&
                        ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS,
                        ) != PackageManager.PERMISSION_GRANTED
                    ) {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            1001,
                        )
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
