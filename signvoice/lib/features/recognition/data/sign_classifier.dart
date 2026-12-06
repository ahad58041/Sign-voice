/// Runs the sign model on one window of features (plan 13.1).
///
/// The real implementation uses TFLite and exists only on Android; it is
/// created by the service factory, so this file stays free of `dart:ffi`
/// and the web build keeps compiling.
library;

import 'dart:typed_data';

import 'package:signvoice/features/recognition/domain/model_info.dart';

/// Loads the model files and classifies windows.
abstract interface class SignClassifier {
  /// Loads and checks the model; throws [ModelInfoException] on a mismatch.
  Future<ModelInfo> load();

  /// Class probabilities for one `window x featureSize` window, in the
  /// order of [ModelInfo.labels]. Only valid after [load].
  List<double> predict(Float32List window);

  /// Releases the model.
  void close();
}

/// A classifier with scripted outputs, for widget tests and the browser
/// preview, where TFLite does not run.
class FakeSignClassifier implements SignClassifier {
  FakeSignClassifier(this.info, {this.script});

  final ModelInfo info;

  /// Output for each call (0, 1, ...); "none" with certainty when null.
  final List<double> Function(int call)? script;
  int _calls = 0;

  /// How many windows were classified.
  int get calls => _calls;

  @override
  Future<ModelInfo> load() async => info;

  @override
  List<double> predict(Float32List window) {
    final call = _calls++;
    final scripted = script;
    if (scripted != null) return scripted(call);
    return [1, for (var i = 1; i < info.labels.length; i++) 0];
  }

  @override
  void close() {}
}
