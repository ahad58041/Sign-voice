/// The trained model's description, read from `model_info.json` (plan 4.5).
///
/// Every tuned number lives here: frame rate, window length, labels, the
/// per-sign thresholds and the stabiliser timings. Anything that depends on
/// the files is checked at run time and reported as a [ModelInfoException],
/// never with an assert (CLAUDE.md section 6).
library;

import 'package:signvoice/features/recognition/domain/contract_versions.dart';
import 'package:signvoice/features/recognition/domain/landmark_contract.dart';

/// The model files do not fit this app; [message] says what is wrong.
class ModelInfoException implements Exception {
  const ModelInfoException(this.message);

  final String message;

  @override
  String toString() => 'ModelInfoException: $message';
}

/// Stabiliser timings in seconds (plan 13.3).
class StabiliserSettings {
  const StabiliserSettings({
    required this.tickS,
    required this.streak,
    required this.gapS,
    required this.repeatGapS,
    required this.noHandsS,
  });

  final double tickS;
  final int streak;
  final double gapS;
  final double repeatGapS;
  final double noHandsS;
}

/// The parsed and checked `model_info.json`.
class ModelInfo {
  const ModelInfo({
    required this.featureVersion,
    required this.fps,
    required this.window,
    required this.featureSize,
    required this.labels,
    required this.thresholds,
    required this.stabiliser,
  });

  /// The feature version this app computes (plan 4.4).
  static const int supportedFeatureVersion = 1;

  final int featureVersion;
  final double fps;
  final int window;
  final int featureSize;

  /// Output order of the model; `labels.first` is always "none".
  final List<String> labels;

  /// Per-sign probability needed before a sign counts (plan 12.3).
  final Map<String, double> thresholds;

  final StabiliserSettings stabiliser;

  /// Parses and checks [json]; throws [ModelInfoException] on any mismatch.
  static ModelInfo parse(Object? json) {
    if (json case {
      'feature_version': final int featureVersion,
      'contract': final int contract,
      'fps': final num fps,
      'window': final int window,
      'feature_size': final int featureSize,
      'labels': final List<Object?> labels,
      'thresholds': final Map<String, Object?> thresholds,
      'stabiliser': {
        'tick_s': final num tickS,
        'streak': final int streak,
        'gap_s': final num gapS,
        'repeat_gap_s': final num repeatGapS,
        'no_hands_s': final num noHandsS,
      },
    }) {
      if (contract != ContractVersions.contract) {
        throw ModelInfoException(
          'Model uses landmark contract $contract, '
          'the app uses ${ContractVersions.contract}.',
        );
      }
      if (featureVersion != supportedFeatureVersion) {
        throw ModelInfoException(
          'Model uses feature version $featureVersion, '
          'the app computes version $supportedFeatureVersion.',
        );
      }
      if (featureSize != LandmarkContract.featureSize) {
        throw ModelInfoException(
          'Model expects $featureSize features per frame, '
          'the app computes ${LandmarkContract.featureSize}.',
        );
      }
      if (fps <= 0 || window <= 0) {
        throw const ModelInfoException('Frame rate and window must be > 0.');
      }
      final names = [for (final l in labels) l is String ? l : '$l'];
      if (names.isEmpty || names.first != 'none') {
        throw const ModelInfoException('The first label must be "none".');
      }
      final limits = <String, double>{};
      for (final name in names.skip(1)) {
        final t = thresholds[name];
        if (t is! num || t <= 0 || t > 1) {
          throw ModelInfoException('No valid threshold for "$name".');
        }
        limits[name] = t.toDouble();
      }
      return ModelInfo(
        featureVersion: featureVersion,
        fps: fps.toDouble(),
        window: window,
        featureSize: featureSize,
        labels: List.unmodifiable(names),
        thresholds: Map.unmodifiable(limits),
        stabiliser: StabiliserSettings(
          tickS: tickS.toDouble(),
          streak: streak,
          gapS: gapS.toDouble(),
          repeatGapS: repeatGapS.toDouble(),
          noHandsS: noHandsS.toDouble(),
        ),
      );
    }
    throw const ModelInfoException('model_info.json is missing fields.');
  }

  /// Checks `labels.txt` against [labels]; throws on any difference.
  void checkLabelsFile(String labelsTxt) {
    final lines = [
      for (final l in labelsTxt.split('\n'))
        if (l.trim().isNotEmpty) l.trim(),
    ];
    if (lines.length != labels.length) {
      throw ModelInfoException(
        'labels.txt has ${lines.length} labels, '
        'model_info.json has ${labels.length}.',
      );
    }
    for (var i = 0; i < lines.length; i++) {
      if (lines[i] != labels[i]) {
        throw ModelInfoException(
          'Label ${i + 1} differs: "${lines[i]}" against "${labels[i]}".',
        );
      }
    }
  }
}
