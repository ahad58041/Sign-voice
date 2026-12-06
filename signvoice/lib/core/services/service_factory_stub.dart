import 'package:signvoice/core/services/service_factory.dart';
import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/data/sign_classifier.dart';

/// Browser implementations: no camera, no files, no TFLite (plan 16.4).
ServiceFactory createServiceFactory() => const _WebServiceFactory();

class _WebServiceFactory implements ServiceFactory {
  const _WebServiceFactory();

  @override
  bool get supportsCamera => false;

  @override
  LandmarkSource createLandmarkSource() =>
      throw UnsupportedError('The camera works only on the phone.');

  @override
  SignClassifier createSignClassifier() =>
      throw UnsupportedError('The sign model runs only on the phone.');

  @override
  Future<String> deviceModel() async => 'browser';

  @override
  CaptureStorage get captureStorage => const _NoStorage();

  @override
  ClassifierProbe get classifierProbe => const _NoProbe();
}

class _NoStorage implements CaptureStorage {
  const _NoStorage();

  @override
  Future<String> appendClip(String fileName, String line) =>
      Future.error(UnsupportedError('Clips are saved only on the phone.'));

  @override
  Future<String> writeFile(String folder, String fileName, String text) =>
      Future.error(UnsupportedError('Files are saved only on the phone.'));
}

class _NoProbe implements ClassifierProbe {
  const _NoProbe();

  @override
  Future<String> run({int runs = 20}) =>
      Future.error(UnsupportedError('TFLite runs only on the phone.'));
}
