/// Where the shipped sign model lives in the app's assets (plan 4.5).
/// Plain constants, so screens can read `model_info.json` without
/// importing TFLite (which would break the web build).
abstract final class ModelAssets {
  static const String model = 'assets/models/signs.tflite';
  static const String info = 'assets/models/model_info.json';
  static const String labels = 'assets/models/labels.txt';
}
