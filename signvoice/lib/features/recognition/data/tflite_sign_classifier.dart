import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:signvoice/features/recognition/data/sign_classifier.dart';
import 'package:signvoice/features/recognition/domain/model_assets.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// The TFLite sign model from the app's assets (plan 4.5 and 13.2).
///
/// Inference runs on the main isolate: the model takes about 4 ms per
/// window on the test phone (spike, 10.4), under the 5 ms limit of 13.2.
class TfliteSignClassifier implements SignClassifier {
  TfliteSignClassifier({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String modelAsset = ModelAssets.model;
  static const String infoAsset = ModelAssets.info;
  static const String labelsAsset = ModelAssets.labels;

  final AssetBundle _bundle;
  Interpreter? _interpreter;
  ModelInfo? _info;
  late List<List<double>> _output;

  @override
  Future<ModelInfo> load() async {
    final info = ModelInfo.parse(
      jsonDecode(await _bundle.loadString(infoAsset)),
    );
    info.checkLabelsFile(await _bundle.loadString(labelsAsset));
    final interpreter = await Interpreter.fromAsset(modelAsset);
    final input = interpreter.getInputTensor(0).shape;
    final output = interpreter.getOutputTensor(0).shape;
    final expectedInput = [1, info.window, info.featureSize];
    if (!_sameShape(input, expectedInput)) {
      interpreter.close();
      throw ModelInfoException(
        'Model input is $input, model_info.json says $expectedInput.',
      );
    }
    if (!_sameShape(output, [1, info.labels.length])) {
      interpreter.close();
      throw ModelInfoException(
        'Model output is $output for ${info.labels.length} labels.',
      );
    }
    _output = [List<double>.filled(info.labels.length, 0)];
    _interpreter = interpreter;
    _info = info;
    return info;
  }

  @override
  List<double> predict(Float32List window) {
    final interpreter = _interpreter;
    final info = _info;
    if (interpreter == null || info == null) {
      throw StateError('Call load() before predict().');
    }
    interpreter.run(
      window.reshape([1, info.window, info.featureSize]),
      _output,
    );
    return List<double>.of(_output.first);
  }

  @override
  void close() {
    _interpreter?.close();
    _interpreter = null;
  }

  static bool _sameShape(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
