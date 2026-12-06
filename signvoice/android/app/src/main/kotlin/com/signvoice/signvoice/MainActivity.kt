package com.signvoice.signvoice

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Hosts the Flutter app and registers SignVoice's own platform channels. */
class MainActivity : FlutterActivity() {
    private var landmarker: LandmarkerChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        landmarker = LandmarkerChannel(
            applicationContext,
            this,
            flutterEngine.dartExecutor.binaryMessenger,
            flutterEngine.renderer,
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        landmarker?.dispose()
        landmarker = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
