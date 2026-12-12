import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:signvoice/core/services/app_database.dart';
import 'package:signvoice/core/services/camera_permissions.dart';
import 'package:signvoice/core/services/device_channel.dart';
import 'package:signvoice/core/services/flutter_tts_service.dart';
import 'package:signvoice/core/services/platform_device_channel.dart';
import 'package:signvoice/core/services/service_factory.dart';
import 'package:signvoice/core/services/system_camera_permissions.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/features/history/data/sqlite_history_repository.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/practice/data/sqlite_practice_repository.dart';
import 'package:signvoice/features/practice/domain/practice_repository.dart';
import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/platform_landmark_source.dart';
import 'package:signvoice/features/recognition/data/sign_classifier.dart';
import 'package:signvoice/features/recognition/data/tflite_sign_classifier.dart';
import 'package:sqflite/sqflite.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// Android implementations.
ServiceFactory createServiceFactory() => _IoServiceFactory();

class _IoServiceFactory implements ServiceFactory {
  @override
  bool get supportsCamera => Platform.isAndroid;

  @override
  LandmarkSource createLandmarkSource() => PlatformLandmarkSource();

  @override
  SignClassifier createSignClassifier() => TfliteSignClassifier();

  @override
  Future<String> deviceModel() => PlatformLandmarkSource.deviceModel();

  @override
  final CaptureStorage captureStorage = _FileCaptureStorage();

  @override
  final ClassifierProbe classifierProbe = _TfliteProbe();

  @override
  final CameraPermissions cameraPermissions = const SystemCameraPermissions();

  @override
  final DeviceChannel device = PlatformDeviceChannel();

  @override
  TtsService createTts() => FlutterTtsService();

  @override
  HistoryRepository createHistoryRepository() => SqliteHistoryRepository(_db);

  @override
  PracticeRepository createPracticeRepository() =>
      SqlitePracticeRepository(_db);

  /// One database for history and practice, opened on first use.
  late final AppDatabase _db = AppDatabase(
    factory: databaseFactory,
    path: 'signvoice.db',
  );
}

class _FileCaptureStorage implements CaptureStorage {
  Future<Directory> _folder(String name) async {
    // The app's external files folder: no storage permission needed, and
    // `adb pull` can copy it (plan 9.6, checked by spike step 7).
    final base =
        await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final folder = Directory('${base.path}/$name');
    await folder.create(recursive: true);
    return folder;
  }

  @override
  Future<String> appendClip(String fileName, String line) async {
    final file = File('${(await _folder('clips')).path}/$fileName');
    // One complete line per clip, written only after it is recorded
    // (plan 4.3).
    await file.writeAsString(line, mode: FileMode.append, flush: true);
    return file.path;
  }

  @override
  Future<String> writeFile(String folder, String fileName, String text) async {
    final file = File('${(await _folder(folder)).path}/$fileName');
    await file.writeAsString(text, flush: true);
    return file.path;
  }
}

class _TfliteProbe implements ClassifierProbe {
  /// The shipped sign model (plan 4.5).
  static const String asset = TfliteSignClassifier.modelAsset;

  @override
  Future<String> run({int runs = 20}) async {
    final interpreter = await Interpreter.fromAsset(asset);
    try {
      final inputShape = interpreter.getInputTensor(0).shape;
      final outputShape = interpreter.getOutputTensor(0).shape;
      final inputSize = inputShape.fold<int>(1, (a, b) => a * b);
      final outputSize = outputShape.fold<int>(1, (a, b) => a * b);
      final input = Float32List(inputSize).reshape(inputShape);
      final output = Float32List(outputSize).reshape(outputShape);
      final times = <double>[];
      final watch = Stopwatch();
      for (var i = 0; i < runs; i++) {
        watch
          ..reset()
          ..start();
        interpreter.run(input, output);
        times.add(watch.elapsedMicroseconds / 1000);
      }
      times.sort();
      final median = times[times.length ~/ 2];
      final probabilities = (output as List<Object?>).first! as List<Object?>;
      final sum = probabilities.cast<double>().fold<double>(0, (a, b) => a + b);
      return 'input $inputShape, output $outputShape, '
          'median ${median.toStringAsFixed(2)} ms over $runs runs, '
          'softmax sum ${sum.toStringAsFixed(3)}';
    } finally {
      interpreter.close();
    }
  }
}
