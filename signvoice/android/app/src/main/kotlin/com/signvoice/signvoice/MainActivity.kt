package com.signvoice.signvoice

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Hosts the Flutter app and registers SignVoice's own platform channels. */
class MainActivity : FlutterActivity() {
    private var landmarker: LandmarkerChannel? = null
    private var device: DeviceChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        landmarker = LandmarkerChannel(
            applicationContext,
            this,
            flutterEngine.dartExecutor.binaryMessenger,
            flutterEngine.renderer,
        )
        device = DeviceChannel(
            applicationContext,
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        landmarker?.dispose()
        landmarker = null
        device?.dispose()
        device = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
