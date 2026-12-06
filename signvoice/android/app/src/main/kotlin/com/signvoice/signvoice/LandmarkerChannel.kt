package com.signvoice.signvoice

import android.content.Context
import android.graphics.Bitmap
import android.os.Build
import android.os.SystemClock
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.ImageProcessingOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * MediaPipe hand and pose landmarks for SignVoice (plan 10.2, Option A).
 *
 * Channel contract (keep identical to the doc comment at the top of
 * lib/features/recognition/data/platform_landmark_source.dart):
 *
 * Channel name: "signvoice/landmarker", standard method codec, served on a
 * background task queue. All MediaPipe work runs on one single-thread
 * executor that owns both landmarkers, never on the Android main thread.
 *
 * start(args) -> null
 *   contract: Int           must equal CONTRACT_VERSION (plan 4.1)
 *   handDet, handPresence, handTrack: Double   confidences, 0.0 to 1.0
 *   numHands: Int           1 or 2
 *   delegate: String        "cpu" or "gpu"
 *   rotation: Int           0, 90, 180 or 270: clockwise degrees that make
 *                           the camera image upright (sensor orientation)
 *   Errors: "contract_mismatch", "bad_args", "init_failed"
 *
 * process(args) -> Map
 *   bytes: ByteArray        NV21, width * height * 3 / 2 bytes, row stride = width
 *   width, height: Int      size of the unrotated camera image
 *   tMs: Int                frame time on the Dart session clock (plan 4.6),
 *                           strictly increasing within one start
 *   generation: Int         echoed back unchanged (plan 10.2)
 *   result:
 *     generation: Int, tMs: Int
 *     imageW, imageH: Int   upright size (portrait: imageW < imageH)
 *     hands: List of { side: "person_right" | "person_left",
 *                      score: Double, lm: DoubleArray of 63 (x, y, z) * 21 }
 *     pose: null, or { nose, l_shoulder, r_shoulder: DoubleArray of 3 (x, y, v) }
 *           null on frames where pose did not run (every second frame, plan 4.2)
 *     nativeMs: Double      time spent in this call (conversion and MediaPipe)
 *     stageMs: DoubleArray of 3: NV21 conversion, hand landmarker, pose
 *                           landmarker (0 when pose did not run)
 *   Errors: "not_started", "bad_args", "process_failed"
 *
 * close() -> null           releases both landmarkers; safe to call twice
 *
 * deviceModel() -> String    android.os.Build.MODEL, for clip headers (plan 4.3)
 */
class LandmarkerChannel(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "signvoice/landmarker"
        const val CONTRACT_VERSION = 1
        private const val HAND_MODEL = "models/hand_landmarker.task"
        private const val POSE_MODEL = "models/pose_landmarker_lite.task"
        private const val POSE_NOSE = 0
        private const val POSE_L_SHOULDER = 11
        private const val POSE_R_SHOULDER = 12
    }

    private val channel = MethodChannel(
        messenger,
        CHANNEL,
        StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue(),
    )
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()

    // Owned by the executor thread only.
    private var hands: HandLandmarker? = null
    private var pose: PoseLandmarker? = null
    private var rotation = 0
    private var frameCount = 0L
    private var lastTMs = -1L
    private var pixels: IntArray? = null
    private var bitmap: Bitmap? = null

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        executor.submit { release() }
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        // The task queue is serial; blocking it on the executor keeps one
        // call in flight and pins MediaPipe (and a GPU context) to one thread.
        val outcome: Any? = try {
            executor.submit<Any?> { handle(call) }.get()
        } catch (e: java.util.concurrent.ExecutionException) {
            val cause = e.cause
            if (cause is ChannelError) {
                result.error(cause.code, cause.message, null)
            } else {
                result.error("process_failed", cause?.toString() ?: e.toString(), null)
            }
            return
        }
        if (outcome === NotImplemented) result.notImplemented() else result.success(outcome)
    }

    private object NotImplemented

    private class ChannelError(val code: String, message: String) : Exception(message)

    private fun handle(call: MethodCall): Any? = when (call.method) {
        "start" -> { start(call); null }
        "process" -> process(call)
        "close" -> { release(); null }
        "deviceModel" -> Build.MODEL
        else -> NotImplemented
    }

    private fun start(call: MethodCall) {
        val contract = call.argument<Int>("contract")
            ?: throw ChannelError("bad_args", "contract is missing")
        if (contract != CONTRACT_VERSION) {
            throw ChannelError(
                "contract_mismatch",
                "Dart sent contract $contract, Kotlin implements $CONTRACT_VERSION",
            )
        }
        val handDet = confidence(call, "handDet")
        val handPresence = confidence(call, "handPresence")
        val handTrack = confidence(call, "handTrack")
        val numHands = call.argument<Int>("numHands")
            ?.takeIf { it in 1..2 } ?: throw ChannelError("bad_args", "numHands must be 1 or 2")
        val delegate = when (call.argument<String>("delegate")) {
            "cpu" -> Delegate.CPU
            "gpu" -> Delegate.GPU
            else -> throw ChannelError("bad_args", "delegate must be cpu or gpu")
        }
        rotation = call.argument<Int>("rotation")
            ?.takeIf { it in listOf(0, 90, 180, 270) }
            ?: throw ChannelError("bad_args", "rotation must be 0, 90, 180 or 270")

        release()
        try {
            hands = HandLandmarker.createFromOptions(
                context,
                HandLandmarker.HandLandmarkerOptions.builder()
                    .setBaseOptions(base(HAND_MODEL, delegate))
                    .setRunningMode(RunningMode.VIDEO)
                    .setNumHands(numHands)
                    .setMinHandDetectionConfidence(handDet)
                    .setMinHandPresenceConfidence(handPresence)
                    .setMinTrackingConfidence(handTrack)
                    .build(),
            )
            pose = PoseLandmarker.createFromOptions(
                context,
                PoseLandmarker.PoseLandmarkerOptions.builder()
                    .setBaseOptions(base(POSE_MODEL, delegate))
                    .setRunningMode(RunningMode.VIDEO)
                    .setNumPoses(1)
                    .build(),
            )
        } catch (e: Exception) {
            release()
            throw ChannelError("init_failed", e.message ?: e.toString())
        }
        frameCount = 0
        lastTMs = -1
    }

    private fun base(model: String, delegate: Delegate): BaseOptions =
        BaseOptions.builder().setModelAssetPath(model).setDelegate(delegate).build()

    private fun confidence(call: MethodCall, key: String): Float {
        val value = call.argument<Double>(key)
            ?: throw ChannelError("bad_args", "$key is missing")
        if (value < 0.0 || value > 1.0) throw ChannelError("bad_args", "$key must be 0 to 1")
        return value.toFloat()
    }

    private fun process(call: MethodCall): Map<String, Any?> {
        val handLandmarker = hands ?: throw ChannelError("not_started", "call start first")
        val poseLandmarker = pose ?: throw ChannelError("not_started", "call start first")
        val started = SystemClock.elapsedRealtimeNanos()

        val bytes = call.argument<ByteArray>("bytes")
            ?: throw ChannelError("bad_args", "bytes is missing")
        val width = call.argument<Int>("width") ?: throw ChannelError("bad_args", "width is missing")
        val height = call.argument<Int>("height") ?: throw ChannelError("bad_args", "height is missing")
        val tMs = (call.argument<Number>("tMs") ?: throw ChannelError("bad_args", "tMs is missing")).toLong()
        val generation = call.argument<Int>("generation")
            ?: throw ChannelError("bad_args", "generation is missing")
        if (width <= 0 || height <= 0 || bytes.size < width * height * 3 / 2) {
            throw ChannelError("bad_args", "bytes do not match ${width}x$height NV21")
        }
        if (tMs <= lastTMs) {
            throw ChannelError("bad_args", "tMs $tMs is not after $lastTMs")
        }
        lastTMs = tMs

        val image = BitmapImageBuilder(toBitmap(bytes, width, height)).build()
        val converted = SystemClock.elapsedRealtimeNanos()
        val options = ImageProcessingOptions.builder().setRotationDegrees(rotation).build()

        val handResult = handLandmarker.detectForVideo(image, options, tMs)
        val handList = ArrayList<Map<String, Any>>()
        for (i in handResult.landmarks().indices) {
            val points = handResult.landmarks()[i]
            val lm = DoubleArray(63)
            for (j in 0 until 21) {
                lm[j * 3] = points[j].x().toDouble()
                lm[j * 3 + 1] = points[j].y().toDouble()
                lm[j * 3 + 2] = points[j].z().toDouble()
            }
            val category = handResult.handedness()[i][0]
            // MediaPipe labels handedness as if the image were a mirrored
            // selfie. The canonical frame is not mirrored, so the label is
            // swapped to give the signer's real hand (plan 4.1; the spike
            // verifies this on both cameras).
            val side = if (category.categoryName() == "Left") "person_right" else "person_left"
            handList.add(mapOf("side" to side, "score" to category.score().toDouble(), "lm" to lm))
        }

        val handsDone = SystemClock.elapsedRealtimeNanos()
        var poseMap: Map<String, DoubleArray>? = null
        if (frameCount % 2 == 0L) {
            val poseResult = poseLandmarker.detectForVideo(image, options, tMs)
            if (poseResult.landmarks().isNotEmpty()) {
                val p = poseResult.landmarks()[0]
                fun point(index: Int): DoubleArray = doubleArrayOf(
                    p[index].x().toDouble(),
                    p[index].y().toDouble(),
                    p[index].visibility().orElse(0f).toDouble(),
                )
                poseMap = mapOf(
                    "nose" to point(POSE_NOSE),
                    "l_shoulder" to point(POSE_L_SHOULDER),
                    "r_shoulder" to point(POSE_R_SHOULDER),
                )
            }
        }
        frameCount++
        val poseDone = SystemClock.elapsedRealtimeNanos()

        val upright = rotation == 90 || rotation == 270
        return mapOf(
            "generation" to generation,
            "tMs" to tMs,
            "imageW" to if (upright) height else width,
            "imageH" to if (upright) width else height,
            "hands" to handList,
            "pose" to poseMap,
            "nativeMs" to (poseDone - started) / 1e6,
            "stageMs" to doubleArrayOf(
                (converted - started) / 1e6,
                (handsDone - converted) / 1e6,
                (poseDone - handsDone) / 1e6,
            ),
        )
    }

    /** NV21 to an ARGB bitmap, reusing one pixel array and one bitmap. */
    private fun toBitmap(nv21: ByteArray, width: Int, height: Int): Bitmap {
        val size = width * height
        var out = pixels
        if (out == null || out.size != size) {
            out = IntArray(size)
            pixels = out
        }
        var bmp = bitmap
        if (bmp == null || bmp.width != width || bmp.height != height) {
            bmp?.recycle()
            bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            bitmap = bmp
        }
        var yIndex = 0
        for (row in 0 until height) {
            val uvRow = size + (row shr 1) * width
            for (col in 0 until width) {
                val y = (nv21[yIndex].toInt() and 0xFF) - 16
                val uvIndex = uvRow + (col and 1.inv())
                val v = (nv21[uvIndex].toInt() and 0xFF) - 128
                val u = (nv21[uvIndex + 1].toInt() and 0xFF) - 128
                val y1192 = 1192 * (if (y < 0) 0 else y)
                var r = y1192 + 1634 * v
                var g = y1192 - 833 * v - 400 * u
                var b = y1192 + 2066 * u
                r = r.coerceIn(0, 262143)
                g = g.coerceIn(0, 262143)
                b = b.coerceIn(0, 262143)
                out[yIndex] = -0x1000000 or
                    ((r shl 6) and 0xFF0000) or
                    ((g shr 2) and 0xFF00) or
                    ((b shr 10) and 0xFF)
                yIndex++
            }
        }
        bmp!!.setPixels(out, 0, width, 0, 0, width, height)
        return bmp
    }

    private fun release() {
        hands?.close()
        pose?.close()
        hands = null
        pose = null
    }
}
