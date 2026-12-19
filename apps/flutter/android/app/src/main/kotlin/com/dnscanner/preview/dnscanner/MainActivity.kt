package com.dnscanner.preview.dnscanner

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var removeProbe: (() -> Unit)? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        removeProbe = installProbe(flutterEngine)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        removeProbe?.invoke()
        removeProbe = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
