import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'package:signvoice/core/widgets/printed_hand.dart';

/// A model hand: handshapes as joint bends, turned into 21 landmarks in the
/// MediaPipe order. Drives the moving Home hand and the drawn sign hands, so
/// every hand is clean whatever the recordings look like.
/// One handshape. Finger flexion at the three joints (radians, base to tip) and the thumb
/// as three segment directions.
class HandShape {
  const HandShape(
    this.fingers,
    this.thumb, {
    this.spread = 1,
    this.turn = 0,
    this.thumbReach = 1,
  });

  /// Index, middle, ring, little: (base, middle, end) joint bends.
  final List<(double, double, double)> fingers;
  final List<HandPoint> thumb;

  /// Scales the fan of the fingers (a V spreads them wider).
  final double spread;

  /// Turn of the whole hand about the forearm (radians): a thumbs up is
  /// shown side-on, as people make it.
  final double turn;

  /// Scales the thumb bones: in a thumbs up the thumb stands clear of the
  /// fist instead of resting on it.
  final double thumbReach;
}

abstract final class HandModel {
  static const straight = (0.0, 0.0, 0.0);
  static const curled = (1.55, 1.75, 1.0);
  static const List<HandPoint> thumbOpen = [
    (x: -0.62, y: 0.78, z: 0.1),
    (x: -0.5, y: 0.86, z: 0.05),
    (x: -0.45, y: 0.89, z: 0.0),
  ];
  static const List<HandPoint> thumbAcross = [
    (x: 0.25, y: 0.75, z: 0.6),
    (x: 0.9, y: 0.25, z: 0.45),
    (x: 1.0, y: -0.25, z: 0.2),
  ];
  static const List<HandPoint> thumbUp = [
    (x: -0.3, y: 0.95, z: 0.1),
    (x: -0.1, y: 1.0, z: 0.05),
    (x: 0.0, y: 1.0, z: 0.0),
  ];
  static const List<HandPoint> thumbToIndex = [
    (x: 0.0, y: 0.8, z: 0.6),
    (x: 0.3, y: 0.85, z: 0.5),
    (x: 0.45, y: 0.8, z: 0.4),
  ];

  static const open = HandShape([
    straight,
    straight,
    straight,
    straight,
  ], thumbOpen);

  /// Open, fist, thumbs up, open, point, V, "I love you", OK.
  static const List<HandShape> _sequence = [
    open,
    HandShape([curled, curled, curled, curled], thumbAcross, turn: -0.5),
    HandShape(
      [curled, curled, curled, curled],
      thumbUp,
      turn: -0.95,
      thumbReach: 1.6,
    ),
    open,
    HandShape([straight, curled, curled, curled], thumbAcross),
    HandShape([straight, straight, curled, curled], thumbAcross, spread: 2),
    HandShape([straight, curled, curled, straight], thumbOpen),
    HandShape([(0.75, 1.0, 0.7), straight, straight, straight], thumbToIndex),
  ];

  // Knuckle positions and bone lengths of a right hand, palm to the camera,
  // in hand space (wrist at the origin, about 0.8 from wrist to fingertip).
  static const List<HandPoint> _knuckles = [
    (x: -0.11, y: 0.36, z: 0),
    (x: 0.0, y: 0.38, z: 0),
    (x: 0.09, y: 0.36, z: 0),
    (x: 0.18, y: 0.31, z: 0),
  ];
  static const List<(double, double, double)> _bones = [
    (0.15, 0.10, 0.10),
    (0.17, 0.12, 0.11),
    (0.15, 0.10, 0.09),
    (0.11, 0.08, 0.08),
  ];

  /// Fan angle of each finger from straight up, towards the little finger.
  static const List<double> _fan = [-0.08, 0.0, 0.08, 0.2];
  static const HandPoint _thumbBase = (x: -0.15, y: 0.1, z: 0.02);
  static const List<double> _thumbBones = [0.13, 0.11, 0.09];

  /// Seconds-free timing: each shape holds, then eases into the next.
  static const double _hold = 0.55;

  static List<HandPoint> landmarks(double t) {
    final n = _sequence.length;
    final position = (t % 1) * n;
    final index = position.floor() % n;
    final within = position - position.floor();
    final blend = within < _hold
        ? 0.0
        : Curves.easeInOutCubic.transform((within - _hold) / (1 - _hold));
    return pose(_sequence[index], _sequence[(index + 1) % n], blend);
  }

  /// The 21 landmarks of [a] blended [k] of the way to [b], in hand space
  /// (x right, y up, z towards the viewer, wrist at the origin).
  static List<HandPoint> pose(HandShape a, HandShape b, double k) {
    double mix(double p, double q) => p + (q - p) * k;
    final points = <HandPoint>[(x: 0, y: 0, z: 0)];

    // Thumb: from its base along three blended directions.
    final reach = mix(a.thumbReach, b.thumbReach);
    var at = _thumbBase;
    points.add(at);
    for (var s = 0; s < 3; s++) {
      final d = _unit((
        x: mix(a.thumb[s].x, b.thumb[s].x),
        y: mix(a.thumb[s].y, b.thumb[s].y),
        z: mix(a.thumb[s].z, b.thumb[s].z),
      ));
      at = (
        x: at.x + d.x * _thumbBones[s] * reach,
        y: at.y + d.y * _thumbBones[s] * reach,
        z: at.z + d.z * _thumbBones[s] * reach,
      );
      points.add(at);
    }

    // Fingers: each joint bends the rest of the finger towards the palm
    // side (+z), so the bends add up along the finger.
    for (var f = 0; f < 4; f++) {
      final fan = _fan[f] * mix(a.spread, b.spread);
      final bends = (
        mix(a.fingers[f].$1, b.fingers[f].$1),
        mix(a.fingers[f].$2, b.fingers[f].$2),
        mix(a.fingers[f].$3, b.fingers[f].$3),
      );
      final lengths = _bones[f];
      var p = _knuckles[f];
      points.add(p);
      var bend = 0.0;
      for (final (angle, length) in [
        (bends.$1, lengths.$1),
        (bends.$2, lengths.$2),
        (bends.$3, lengths.$3),
      ]) {
        bend += angle;
        p = (
          x: p.x + math.sin(fan) * math.cos(bend) * length,
          y: p.y + math.cos(fan) * math.cos(bend) * length,
          z: p.z + math.sin(bend) * length,
        );
        points.add(p);
      }
    }

    // The shape's own turn about the forearm (the y axis).
    final turn = mix(a.turn, b.turn);
    final c = math.cos(turn), s = math.sin(turn);
    return [
      for (final q in points)
        (x: q.x * c + q.z * s, y: q.y, z: -q.x * s + q.z * c),
    ];
  }

  static HandPoint _unit(HandPoint v) {
    final l = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z);
    return l == 0 ? v : (x: v.x / l, y: v.y / l, z: v.z / l);
  }
}
