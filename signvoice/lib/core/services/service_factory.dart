import 'package:signvoice/core/services/camera_permissions.dart';
import 'package:signvoice/core/services/device_channel.dart';
import 'package:signvoice/core/services/service_factory_stub.dart'
    if (dart.library.io) 'package:signvoice/core/services/service_factory_io.dart'
    as platform;
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/practice/domain/practice_repository.dart';
import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/sign_classifier.dart';

/// The one place that picks platform implementations (plan 16.4). On
/// Android it returns the camera, file and TFLite implementations; in the
/// browser, which is only a UI preview, those features report that they are
/// not available, so the web build never imports `dart:io` or `dart:ffi`.
abstract interface class ServiceFactory {
  /// Whether the camera and MediaPipe exist on this platform.
  bool get supportsCamera;

  /// A new camera landmark source. Only call when [supportsCamera].
  LandmarkSource createLandmarkSource();

  /// The phone model written into clip headers (plan 4.3).
  Future<String> deviceModel();

  /// Storage for recorded clips and measurement files.
  CaptureStorage get captureStorage;

  /// A new sign classifier. Only call when [supportsCamera].
  SignClassifier createSignClassifier();

  /// Times the sign model (spike tool, plan 10.3 step 3).
  ClassifierProbe get classifierProbe;

  /// The camera permission.
  CameraPermissions get cameraPermissions;

  /// Vibration, keep-screen-on, TTS settings and media volume.
  DeviceChannel get device;

  /// The text-to-speech service (one per app).
  TtsService createTts();

  /// The history store (one per app); the database opens on first use.
  HistoryRepository createHistoryRepository();

  /// The practice store (one per app), in the same database as history.
  PracticeRepository createPracticeRepository();
}

/// Appends clips and writes measurement files in the app's external files
/// folder, where `adb pull` can reach them (plan 11.2).
abstract interface class CaptureStorage {
  /// Appends [line] to `clips/<fileName>` and returns the file's path.
  Future<String> appendClip(String fileName, String line);

  /// Writes [text] to `<folder>/<fileName>` and returns the file's path.
  Future<String> writeFile(String folder, String fileName, String text);
}

/// Loads a TFLite model and times one inference per call.
abstract interface class ClassifierProbe {
  /// Loads the sign model, runs it [runs] times on zeros, and returns a
  /// one-line summary (input shape, output size, median time).
  Future<String> run({int runs = 20});
}

/// The implementations for the platform this build runs on.
ServiceFactory createServiceFactory() => platform.createServiceFactory();
