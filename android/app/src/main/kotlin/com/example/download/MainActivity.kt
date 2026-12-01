package com.example.download

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
	private var channel: MethodChannel? = null
	private var pendingText: String? = null

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)
		MediaChannel.register(flutterEngine.dartExecutor.binaryMessenger)

		pendingText = extractSharedText(intent)
		channel = MethodChannel(
			flutterEngine.dartExecutor.binaryMessenger,
			"app.vidglass/share"
		).also { ch ->
			ch.setMethodCallHandler { call, result ->
				if (call.method == "getInitialText") {
					result.success(pendingText)
					pendingText = null
				} else {
					result.notImplemented()
				}
			}
		}
	}

	override fun onNewIntent(intent: Intent) {
		super.onNewIntent(intent)
		setIntent(intent)
		extractSharedText(intent)?.let {
			channel?.invokeMethod("onText", it)
		}
	}

	private fun extractSharedText(intent: Intent?): String? {
		if (intent?.action != Intent.ACTION_SEND) return null
		if (intent.type?.startsWith("text/") != true) return null
		return intent.getStringExtra(Intent.EXTRA_TEXT)
	}
}