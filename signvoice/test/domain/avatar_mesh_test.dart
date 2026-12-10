import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/avatar/avatar_mesh.dart';
import 'package:signvoice/features/library/domain/avatar/vec3.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';

SignDemoSet _bundled() => SignDemoSet.fromJson(
  jsonDecode(File(SignDemoAssets.path).readAsStringSync())
      as Map<String, Object?>,
);

void main() {
  test('every sign builds a closed, finite mesh at both detail levels', () {
    final set = _bundled();
    for (final MapEntry(key: id, value: demo) in set.demos.entries) {
      for (final detail in AvatarDetail.values) {
        final mesh = AvatarMeshBuilder(detail).build(demo.keyFrame);
        expect(mesh.positions.length, mesh.vertexCount * 3, reason: id);
        expect(mesh.normals.length, mesh.vertexCount * 3, reason: id);
        expect(mesh.indices.length % 3, 0, reason: id);
        expect(mesh.positions.every((v) => v.isFinite), isTrue, reason: id);
        expect(mesh.normals.every((v) => v.isFinite), isTrue, reason: id);
        expect(
          mesh.indices.every((i) => i >= 0 && i < mesh.vertexCount),
          isTrue,
          reason: id,
        );
        // Small enough to rebuild every frame on a mid-range phone.
        expect(mesh.triangleCount, lessThan(12000), reason: '$id $detail');
      }
    }
  });

  test('thumbnails use fewer triangles than the full view', () {
    final frame = _bundled()['hello']!.keyFrame;
    final full = AvatarMeshBuilder(AvatarDetail.full).build(frame);
    final small = AvatarMeshBuilder(AvatarDetail.thumbnail).build(frame);
    expect(small.triangleCount, lessThan(full.triangleCount));
  });

  test('a lost hand is replaced by a relaxed hand at the wrist', () {
    const elbow = Vec3(-0.6, 0.9, 0);
    const wrist = Vec3(-0.6, 1.6, 0);
    final hand = AvatarMeshBuilder.restHand(elbow, wrist, 1);

    expect(hand, hasLength(21));
    expect((hand[0] - wrist).length, lessThan(1e-9));
    // Fingers continue down the forearm's direction.
    expect(hand[12].y, greaterThan(wrist.y + 0.3));
    // Fingers curl towards the body's middle (+x for this arm).
    expect(hand[12].x, greaterThan(hand[9].x));
  });

  test('a frame without hands still builds arms with hands', () {
    final frame = _bundled()['hello']!.frames.first;
    final withoutHands = SignDemoFrame(pose: frame.pose);
    final mesh = AvatarMeshBuilder(AvatarDetail.thumbnail).build(withoutHands);
    expect(
      mesh.materials.where((m) => m == AvatarMaterial.skin).length,
      greaterThan(500),
    );
  });

  test('face features know which way their part of the head faces', () {
    final frame = _bundled()['yes']!.keyFrame;
    final mesh = AvatarMeshBuilder(AvatarDetail.full).build(frame);
    final facing = mesh.partFacing.whereType<Vec3>().toList();

    // Two eyes, two brows, the nose and the mouth.
    expect(facing, hasLength(6));
    // All on the front of the head, facing the viewer.
    expect(facing.every((f) => f.z > 0.5), isTrue);
    expect(mesh.partFacing, hasLength(mesh.partStarts.length));
  });
}
