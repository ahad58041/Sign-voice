package com.signvoice.signvoice

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Small phone features without a package (plan 7).
 *
 * Contract (same text in platform_device_channel.dart):
 * - `vibrate` `{ms: int}` -> null
 * - `keepScreenOn` `{on: bool}` -> null
 * - `openTtsSettings` -> null
 * - `mediaVolume` -> double from 0 to 1
 */
class DeviceChannel(
    private val context: Context,
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "signvoice/device")

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "vibrate" -> {
                val ms = (call.argument<Int>("ms") ?: 80).coerceIn(1, 1000)
                vibrate(ms.toLong())
                result.success(null)
            }
            "keepScreenOn" -> {
                val on = call.argument<Boolean>("on") ?: false
                activity.runOnUiThread {
                    if (on) {
                        activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                }
                result.success(null)
            }
            "openTtsSettings" -> {
                try {
                    activity.startActivity(
                        Intent("com.android.settings.TTS_SETTINGS")
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                    result.success(null)
                } catch (e: ActivityNotFoundException) {
                    result.error("no_settings", "No text-to-speech settings page", null)
                }
            }
            "mediaVolume" -> {
                val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                val now = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
                result.success(if (max <= 0) 0.0 else now.toDouble() / max)
            }
            else -> result.notImplemented()
        }
    }

    private fun vibrate(ms: Long) {
        val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)
                ?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        if (vibrator?.hasVibrator() != true) return
        vibrator.vibrate(VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE))
    }
}
