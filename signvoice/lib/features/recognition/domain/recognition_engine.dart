/// The recognition pipeline without any platform code (plan 13.1 and 13.2):
/// frames in, sign events and a status out.
///
/// Frames go onto the time grid, each grid frame becomes a feature vector,
/// the newest T vectors form the window, and on every classification tick
/// (frame time, plan 4.2) the window goes to the classifier and its output
/// to the stabiliser. The classifier is a plain function, so the whole
/// pipeline runs in unit tests and in replay exactly as it runs live.
library;

import 'dart:typed_data';

import 'package:signvoice/features/recognition/domain/landmark_contract.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';
import 'package:signvoice/features/recognition/domain/prediction_stabiliser.dart';

/// Runs the model on one window of `window x featureSize` values.
typedef WindowClassifier = List<double> Function(Float32List window);

/// What the live screen shows besides the phrase.
enum EngineStatus {
  /// Not enough frames yet since the start or the last reset.
  warmingUp,

  /// Classifying.
  running,

  /// No hand seen for [StabiliserSettings.noHandsS] (plan 13.3 rule 5).
  noHands,

  /// No usable pose: "Step back so your shoulders are visible" (plan 4.2).
  noShoulders,
}

/// The result of one incoming frame.
class EngineUpdate {
  const EngineUpdate({required this.status, required this.events});

  final EngineStatus status;
  final List<StabiliserEvent> events;
}

/// Grid, features, window, ticks and stabiliser for one session.
class RecognitionEngine {
  RecognitionEngine({
    required this.info,
    required this.classify,
    required bool leftHanded,
    Sensitivity sensitivity = Sensitivity.normal,
  }) : _sampler = GridSampler(info.fps),
       _extractor = FeatureExtractor(leftHanded: leftHanded),
       stabiliser = PredictionStabiliser(info, sensitivity: sensitivity),
       _window = Float32List(info.window * info.featureSize);

  final ModelInfo info;
  final WindowClassifier classify;
  final PredictionStabiliser stabiliser;

  final GridSampler _sampler;
  final FeatureExtractor _extractor;

  /// The newest [ModelInfo.window] feature vectors, oldest first.
  final Float32List _window;
  int _filled = 0;
  int _gridIndex = 0;
  double _nextTickS = 0;
  double _lastHandS = 0;
  EngineStatus _status = EngineStatus.warmingUp;

  /// The current status.
  EngineStatus get status => _status;

  /// The model output of the newest tick, in label order (diagnostics).
  List<double>? get lastProbabilities => _lastProbabilities;
  List<double>? _lastProbabilities;

  /// Adds one frame; classifies on every tick that this frame completes.
  EngineUpdate addFrame(LandmarkFrame frame) {
    final events = <StabiliserEvent>[];
    for (final grid in _sampler.add(frame)) {
      final event = _onGridFrame(grid);
      if (event != null) events.add(event);
    }
    return EngineUpdate(status: _status, events: events);
  }

  /// Empties the window (plan 4.2 resets: camera switch, wake, resume).
  void reset() {
    _sampler.reset();
    _extractor.reset();
    stabiliser.reset();
    _window.fillRange(0, _window.length, 0);
    _filled = 0;
    _gridIndex = 0;
    _nextTickS = 0;
    _lastHandS = 0;
    _status = EngineStatus.warmingUp;
    _lastProbabilities = null;
  }

  StabiliserEvent? _onGridFrame(GridFrame grid) {
    final timeS = _gridIndex / info.fps;
    _gridIndex++;
    final features = _extractor.features(grid);
    // Frames without a usable pose enter the window as zeros, as in
    // training (ml/src/contract.py sequence_features).
    _push(features);

    if (grid.hands.isNotEmpty) _lastHandS = timeS;
    final noHands = timeS - _lastHandS >= info.stabiliser.noHandsS - 1e-9;
    if (noHands) stabiliser.resetStreak();

    if (!canClassify(grid)) {
      _status = EngineStatus.noShoulders;
      return null;
    }
    if (_filled < info.window) {
      _status = EngineStatus.warmingUp;
      return null;
    }
    _status = noHands ? EngineStatus.noHands : EngineStatus.running;
    if (timeS < _nextTickS - 1e-9) return null;
    final tick = info.stabiliser.tickS;
    _nextTickS = ((timeS + 1e-9) / tick).floor() * tick + tick;
    if (noHands) return null;
    final probabilities = classify(Float32List.fromList(_window));
    if (probabilities.length != info.labels.length) {
      throw ModelInfoException(
        'Model gave ${probabilities.length} outputs '
        'for ${info.labels.length} labels.',
      );
    }
    _lastProbabilities = probabilities;
    return stabiliser.onTick(probabilities, timeS);
  }

  void _push(Float32List? features) {
    final size = info.featureSize;
    // Shift the window one frame to the left, then write the newest frame.
    _window.setRange(0, _window.length - size, _window, size);
    final start = _window.length - size;
    if (features == null) {
      _window.fillRange(start, _window.length, 0);
    } else {
      _window.setRange(start, _window.length, features);
    }
    if (_filled < info.window) _filled++;
  }
}
