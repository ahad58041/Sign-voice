import 'dart:convert';

import 'package:signvoice/features/recognition/domain/contract_versions.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';

/// One recorded clip in the file format of plan 4.3 (schema 1): a header
/// plus raw landmark frames. Written as one JSON line per clip.
class ClipRecord {
  ClipRecord({
    required this.sign,
    required this.signer,
    required this.session,
    required this.camera,
    required this.targetFps,
    required this.device,
    required this.appVersion,
    required this.dominantHand,
    required this.landmarker,
    required this.recordedAt,
    required List<LandmarkFrame> frames,
  }) : frames = List.unmodifiable(frames) {
    if (frames.isEmpty) {
      throw ArgumentError.value(frames, 'frames', 'a clip needs frames');
    }
  }

  final String sign;
  final String signer;
  final String session;
  final CameraFacing camera;
  final int targetFps;
  final String device;
  final String appVersion;

  /// `right` or `left` (plan 4.4 step 2).
  final String dominantHand;
  final LandmarkerSettings landmarker;
  final DateTime recordedAt;
  final List<LandmarkFrame> frames;

  /// File name of the session this clip belongs to (plan 4.3).
  String get fileName => '${signer}_$session.jsonl';

  Map<String, Object?> toJson() {
    final first = frames.first;
    final startMs = first.tMs;
    return {
      'schema': ContractVersions.clipSchema,
      'contract': ContractVersions.contract,
      'sign': sign,
      'signer': signer,
      'session': session,
      'camera': camera.name,
      'image_w': first.imageWidth,
      'image_h': first.imageHeight,
      'target_fps': targetFps,
      'device': device,
      'app_version': appVersion,
      'dominant_hand': dominantHand,
      'landmarker': landmarker.toJson(),
      'recorded_at': _isoSeconds(recordedAt),
      'frames': [for (final f in frames) f.toClipJson(f.tMs - startMs)],
    };
  }

  /// The clip as one line of a JSONL file, with the trailing newline.
  String toJsonLine() => '${jsonEncode(toJson())}\n';

  static String _isoSeconds(DateTime time) {
    final iso = time.toIso8601String();
    final dot = iso.indexOf('.');
    return dot == -1 ? iso : iso.substring(0, dot);
  }
}
