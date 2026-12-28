package com.florex.customer

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The Android side of PlatformLinkOpener (external_link_opener.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.florex.customer/external_link")
            .setMethodCallHandler { call, result ->
                val link = call.arguments as? String
                if (call.method == "open" && link != null) {
                    result.success(openOutside(Uri.parse(link)))
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun openOutside(link: Uri): Boolean {
        if (link.scheme != "https") return false
        return try {
            startActivity(Intent(Intent.ACTION_VIEW, link))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}
