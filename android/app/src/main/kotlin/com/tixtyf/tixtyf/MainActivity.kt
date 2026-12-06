package com.tixtyf.tixtyf

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "tixtyf/native",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openPlatform" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("invalid_url", "A URL is required", null)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(this, NativeWebViewActivity::class.java).apply {
                        putExtra(NativeWebViewActivity.EXTRA_URL, url)
                        putExtra(
                            NativeWebViewActivity.EXTRA_PROFILE_URL,
                            call.argument<String>("profileUrl") ?: url,
                        )
                        putExtra(
                            NativeWebViewActivity.EXTRA_NAME,
                            call.argument<String>("name") ?: "Tixtyf",
                        )
                        putExtra(
                            NativeWebViewActivity.EXTRA_USER_AGENT,
                            call.argument<String>("userAgent"),
                        )
                    }
                    try {
                        startActivity(intent)
                        result.success(true)
                    } catch (error: Exception) {
                        result.error(
                            "launch_failed",
                            error.message ?: "Unable to open the platform.",
                            null,
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
