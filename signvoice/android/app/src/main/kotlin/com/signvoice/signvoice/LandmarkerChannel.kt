package com.signvoice.signvoice

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Matrix
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.hardware.camera2.CaptureRequest
import android.util.Range
import android.util.Size
import androidx.camera.camera2.interop.Camera2Interop
import androidx.camera.camera2.interop.ExperimentalCamera2Interop
import androidx.camera.core.AspectRatio
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.MirrorMode
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Camera and MediaPipe hand and pose landmarks for SignVoice (plan 10.2,
 * Option B: Kotlin owns CameraX; the preview reaches Flutter as a texture and
 * only landmarks cross the channel).
 *
 * Channel contract (keep identical to the doc comment at the top of
 * lib/features/recognition/data/platform_landmark_source.dart):
 *
 * Method channel "signvoice/landmarker" (standard codec, main thread; all
 * MediaPipe work runs on one single-thread executor that owns both
 * landmarkers):
 *
 * start(args) -> Map
 *   contract: Int           must equal CONTRACT_VERSION (plan 4.1)
 *   generation: Int         echoed in every frame event (plan 10.2)
 *   facing: String          "front" or "back"
 *   resolution: String      "low" (320 x 240) or "medium" (640 x 480), 4:3
 *   handDet, handPresence, handTrack: Double   confidences, 0.0 to 1.0
 *   numHands: Int           1 or 2
 *   delegate: String        "cpu" or "gpu"
 *   result:
 *     textureId: Int        Flutter texture with the camera preview
 *     previewW, previewH: Int   size of the preview buffer, unrotated
 *     quarterTurns: Int     clockwise quarter turns Flutter applies to the
 *                           texture to make it upright (0 when the texture
 *                           is already upright)
 *   The preview buffer is never mirrored; Flutter mirrors the front preview
 *   for display (plan 4.1).
 *   Errors: "contract_mismatch", "bad_args", "camera_unavailable", "init_failed"
 *
 * stop() -> null            unbinds the camera, releases the texture and
 *                           both landmarkers; safe to call twice
 *
 * deviceModel() -> String    android.os.Build.MODEL, for clip headers (plan 4.3)
 *
 * Event channel "signvoice/landmarks": one event per processed frame:
 *     generation: Int, tMs: Int  frame time from the camera timestamp,
 *                           relative to the first frame after start (plan 4.6)
 *     imageW, imageH: Int   upright size (portrait: imageW < imageH)
 *     hands: List of { side: "person_right" | "person_left",
 *                      score: Double, lm: DoubleArray of 63 (x, y, z) * 21 }
 *     pose: null, or { nose, l_shoulder, r_shoulder: DoubleArray of 3 (x, y, v) }
 *           null on frames where pose did not run (every second frame, plan 4.2)
 *     nativeMs: Double      time from the frame reaching Kotlin to its event
 *     stageMs: DoubleArray of 3: upright conversion, hand landmarker, pose
 *                           landmarker (0 when pose did not run)
 *   Errors on the event stream: "process_failed"
 */
class LandmarkerChannel(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    messenger: BinaryMessenger,
    private val textures: TextureRegistry,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHODS = "signvoice/landmarker"
        const val EVENTS = "signvoice/landmarks"
        const val CONTRACT_VERSION = 1
        private const val HAND_MODEL = "models/hand_landmarker.task"
        private const val POSE_MODEL = "models/pose_landmarker_lite.task"
        private const val POSE_NOSE = 0
        private const val POSE_L_SHOULDER = 11
        private const val POSE_R_SHOULDER = 12
    }

    private val methods = MethodChannel(messenger, METHODS)
    private val events = EventChannel(messenger, EVENTS)
    private val main = Handler(Looper.getMainLooper())
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()

    // Pose runs on its own thread at the same time as hands, on the frames
    // where it runs. The landmarker itself is still used by one thread only.
    private val poseExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    // Main thread only.
    private var sink: EventChannel.EventSink? = null
    private var provider: ProcessCameraProvider? = null
    private var texture: TextureRegistry.SurfaceProducer? = null

    // Executor thread only.
    private var hands: HandLandmarker? = null
    private var pose: PoseLandmarker? = null
    private var generation = 0
    private var frameCount = 0L
    private var firstTimestampNs = -1L
    private var lastTMs = -1L
    private var upright: Bitmap? = null
    private val matrix = Matrix()

    init {
        methods.setMethodCallHandler(this)
        events.setStreamHandler(this)
    }

    fun dispose() {
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
        stopCamera()
        executor.submit { releaseLandmarkers() }
        executor.shutdown()
        poseExecutor.shutdown()
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private class ChannelError(val code: String, message: String) : Exception(message)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> start(call, result)
            "stop" -> {
                stopCamera()
                executor.submit { releaseLandmarkers() }.get()
                result.success(null)
            }
            "deviceModel" -> result.success(Build.MODEL)
            else -> result.notImplemented()
        }
    }

    private fun start(call: MethodCall, result: MethodChannel.Result) {
        val args = try {
            StartArgs.parse(call)
        } catch (e: ChannelError) {
            result.error(e.code, e.message, null)
            return
        }
        stopCamera()

        // Load both landmarkers on the executor before the camera starts.
        val loadError = executor.submit<String?> {
            try {
                loadLandmarkers(args)
                generation = args.generation
                frameCount = 0
                firstTimestampNs = -1
                lastTMs = -1
                null
            } catch (e: Exception) {
                releaseLandmarkers()
                e.message ?: e.toString()
            }
        }.get()
        if (loadError != null) {
            result.error("init_failed", loadError, null)
            return
        }

        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({
            try {
                val cameraProvider = future.get()
                provider = cameraProvider
                result.success(bindCamera(cameraProvider, args))
            } catch (e: Exception) {
                stopCamera()
                result.error("camera_unavailable", e.message ?: e.toString(), null)
            }
        }, ContextCompat.getMainExecutor(context))
    }

    private fun bindCamera(cameraProvider: ProcessCameraProvider, args: StartArgs): Map<String, Any> {
        val selector = if (args.front) CameraSelector.DEFAULT_FRONT_CAMERA else CameraSelector.DEFAULT_BACK_CAMERA
        if (!cameraProvider.hasCamera(selector)) {
            throw IllegalStateException("This phone has no ${if (args.front) "front" else "back"} camera.")
        }
        // Preview and analysis share the 4:3 aspect ratio, so the landmark
        // overlay lines up with the preview.
        val fourByThree = AspectRatioStrategy(AspectRatio.RATIO_4_3, AspectRatioStrategy.FALLBACK_RULE_AUTO)
        val analysisSelector = ResolutionSelector.Builder()
            .setAspectRatioStrategy(fourByThree)
            .setResolutionStrategy(
                ResolutionStrategy(args.analysisSize, ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER),
            )
            .build()
        val previewSelector = ResolutionSelector.Builder()
            .setAspectRatioStrategy(fourByThree)
            .build()

        val producer = textures.createSurfaceProducer()
        texture = producer
        val previewBuilder = Preview.Builder()
            .setResolutionSelector(previewSelector)
            .setMirrorMode(MirrorMode.MIRROR_MODE_OFF)
        holdFrameRate(previewBuilder)
        val preview = previewBuilder.build()
        preview.setSurfaceProvider { request ->
            producer.setSize(request.resolution.width, request.resolution.height)
            request.provideSurface(producer.surface, ContextCompat.getMainExecutor(context)) {}
        }

        val analysis = ImageAnalysis.Builder()
            .setResolutionSelector(analysisSelector)
            // At most one frame in flight: CameraX drops frames while the
            // analyzer is busy (plan 10.2).
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
            .build()
        analysis.setAnalyzer(executor) { image -> analyze(image) }

        cameraProvider.unbindAll()
        val camera = cameraProvider.bindToLifecycle(lifecycleOwner, selector, preview, analysis)
        val sensorRotation = camera.cameraInfo.sensorRotationDegrees
        val previewSize = preview.resolutionInfo?.resolution ?: Size(640, 480)
        return mapOf(
            "textureId" to producer.id(),
            "previewW" to previewSize.width,
            "previewH" to previewSize.height,
            "quarterTurns" to if (producer.handlesCropAndRotation()) 0 else sensorRotation / 90,
        )
    }

    /**
     * Asks for a steady 30 fps. Indoors the camera otherwise lowers its rate
     * to about 15 fps for longer exposures; with about 70 ms of processing
     * per frame and one frame in flight, every second frame then arrives
     * just after the analyzer became busy, halving the processed rate (10.4).
     */
    @androidx.annotation.OptIn(ExperimentalCamera2Interop::class)
    private fun holdFrameRate(builder: Preview.Builder) {
        Camera2Interop.Extender(builder).setCaptureRequestOption(
            CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE,
            Range(30, 30),
        )
    }

    private fun stopCamera() {
        provider?.unbindAll()
        provider = null
        texture?.release()
        texture = null
    }

    private fun loadLandmarkers(args: StartArgs) {
        releaseLandmarkers()
        hands = HandLandmarker.createFromOptions(
            context,
            HandLandmarker.HandLandmarkerOptions.builder()
                .setBaseOptions(base(HAND_MODEL, args.delegate))
                .setRunningMode(RunningMode.VIDEO)
                .setNumHands(args.numHands)
                .setMinHandDetectionConfidence(args.handDet)
                .setMinHandPresenceConfidence(args.handPresence)
                .setMinTrackingConfidence(args.handTrack)
                .build(),
        )
        pose = PoseLandmarker.createFromOptions(
            context,
            PoseLandmarker.PoseLandmarkerOptions.builder()
                .setBaseOptions(base(POSE_MODEL, args.delegate))
                .setRunningMode(RunningMode.VIDEO)
                .setNumPoses(1)
                .build(),
        )
    }

    private fun base(model: String, delegate: Delegate): BaseOptions =
        BaseOptions.builder().setModelAssetPath(model).setDelegate(delegate).build()

    private fun releaseLandmarkers() {
        hands?.close()
        pose?.close()
        hands = null
        pose = null
    }

    /** Runs on the executor for every frame CameraX delivers. */
    private fun analyze(image: ImageProxy) {
        image.use {
            val handLandmarker = hands ?: return
            val poseLandmarker = pose ?: return
            val started = SystemClock.elapsedRealtimeNanos()
            val timestampNs = image.imageInfo.timestamp
            if (firstTimestampNs < 0) firstTimestampNs = timestampNs
            val tMs = (timestampNs - firstTimestampNs) / 1_000_000
            // MediaPipe needs strictly increasing timestamps.
            if (tMs <= lastTMs) return
            lastTMs = tMs

            val bitmap = toUpright(image)
            val mpImage = BitmapImageBuilder(bitmap).build()
            val converted = SystemClock.elapsedRealtimeNanos()

            try {
                val poseFuture = if (frameCount % 2 == 0L) {
                    poseExecutor.submit<Pair<Map<String, DoubleArray>?, Long>> {
                        val poseStarted = SystemClock.elapsedRealtimeNanos()
                        val poseResult = poseLandmarker.detectForVideo(mpImage, tMs)
                        var anchors: Map<String, DoubleArray>? = null
                        if (poseResult.landmarks().isNotEmpty()) {
                            val p = poseResult.landmarks()[0]
                            fun point(index: Int): DoubleArray = doubleArrayOf(
                                p[index].x().toDouble(),
                                p[index].y().toDouble(),
                                p[index].visibility().orElse(0f).toDouble(),
                            )
                            anchors = mapOf(
                                "nose" to point(POSE_NOSE),
                                "l_shoulder" to point(POSE_L_SHOULDER),
                                "r_shoulder" to point(POSE_R_SHOULDER),
                            )
                        }
                        Pair(anchors, SystemClock.elapsedRealtimeNanos() - poseStarted)
                    }
                } else {
                    null
                }
                val handResult = handLandmarker.detectForVideo(mpImage, tMs)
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
                    // On the upright, unmirrored frame MediaPipe's label
                    // already names the signer's real hand: checked on the
                    // phone with each hand and both cameras (plan 4.1,
                    // 10.4). The documented "mirrored selfie" swap is wrong
                    // for this input.
                    val side = if (category.categoryName() == "Right") "person_right" else "person_left"
                    handList.add(mapOf("side" to side, "score" to category.score().toDouble(), "lm" to lm))
                }
                val handsDone = SystemClock.elapsedRealtimeNanos()

                // Wait for pose before the bitmap is reused for the next frame.
                val (poseMap, poseNs) = poseFuture?.get() ?: Pair(null, 0L)
                frameCount++
                val poseDone = SystemClock.elapsedRealtimeNanos()

                val event = mapOf(
                    "generation" to generation,
                    "tMs" to tMs,
                    "imageW" to bitmap.width,
                    "imageH" to bitmap.height,
                    "hands" to handList,
                    "pose" to poseMap,
                    "nativeMs" to (poseDone - started) / 1e6,
                    "stageMs" to doubleArrayOf(
                        (converted - started) / 1e6,
                        (handsDone - converted) / 1e6,
                        // Pose ran alongside hands; this is its own time.
                        poseNs / 1e6,
                    ),
                )
                main.post { sink?.success(event) }
            } catch (e: Exception) {
                val message = e.message ?: e.toString()
                main.post { sink?.error("process_failed", message, null) }
            }
        }
    }

    /** The RGBA frame turned upright, drawn into one reused bitmap. */
    private fun toUpright(image: ImageProxy): Bitmap {
        val source = image.toBitmap()
        val rotation = image.imageInfo.rotationDegrees
        val sideways = rotation == 90 || rotation == 270
        val w = if (sideways) source.height else source.width
        val h = if (sideways) source.width else source.height
        var out = upright
        if (out == null || out.width != w || out.height != h) {
            out?.recycle()
            out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            upright = out
        }
        matrix.reset()
        matrix.postTranslate(-source.width / 2f, -source.height / 2f)
        matrix.postRotate(rotation.toFloat())
        matrix.postTranslate(w / 2f, h / 2f)
        Canvas(out!!).drawBitmap(source, matrix, null)
        source.recycle()
        return out
    }

    /** Validated arguments of `start`. */
    private class StartArgs(
        val generation: Int,
        val front: Boolean,
        val analysisSize: Size,
        val handDet: Float,
        val handPresence: Float,
        val handTrack: Float,
        val numHands: Int,
        val delegate: Delegate,
    ) {
        companion object {
            fun parse(call: MethodCall): StartArgs {
                val contract = call.argument<Int>("contract")
                    ?: throw ChannelError("bad_args", "contract is missing")
                if (contract != CONTRACT_VERSION) {
                    throw ChannelError(
                        "contract_mismatch",
                        "Dart sent contract $contract, Kotlin implements $CONTRACT_VERSION",
                    )
                }
                fun confidence(key: String): Float {
                    val value = call.argument<Double>(key)
                        ?: throw ChannelError("bad_args", "$key is missing")
                    if (value < 0.0 || value > 1.0) throw ChannelError("bad_args", "$key must be 0 to 1")
                    return value.toFloat()
                }
                return StartArgs(
                    generation = call.argument<Int>("generation")
                        ?: throw ChannelError("bad_args", "generation is missing"),
                    front = when (call.argument<String>("facing")) {
                        "front" -> true
                        "back" -> false
                        else -> throw ChannelError("bad_args", "facing must be front or back")
                    },
                    analysisSize = when (call.argument<String>("resolution")) {
                        "low" -> Size(320, 240)
                        "medium" -> Size(640, 480)
                        else -> throw ChannelError("bad_args", "resolution must be low or medium")
                    },
                    handDet = confidence("handDet"),
                    handPresence = confidence("handPresence"),
                    handTrack = confidence("handTrack"),
                    numHands = call.argument<Int>("numHands")?.takeIf { it in 1..2 }
                        ?: throw ChannelError("bad_args", "numHands must be 1 or 2"),
                    delegate = when (call.argument<String>("delegate")) {
                        "cpu" -> Delegate.CPU
                        "gpu" -> Delegate.GPU
                        else -> throw ChannelError("bad_args", "delegate must be cpu or gpu")
                    },
                )
            }
        }
    }
}
