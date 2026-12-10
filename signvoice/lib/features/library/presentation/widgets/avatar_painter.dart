import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/library/domain/avatar/avatar_mesh.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';

/// Paints the solid 3D signer for one [SignDemoFrame].
///
/// The mesh from [AvatarMeshBuilder] is turned by [yaw], seen through a
/// mild perspective, lit by a key and a fill light that stay with the
/// camera (a photo studio, so the figure is never lit from behind), and
/// drawn back to front. Silhouette edges are darkened slightly so a hand in
/// front of the face stays readable although both are skin.
class AvatarPainter extends CustomPainter {
  AvatarPainter({
    required this.frame,
    this.detail = AvatarDetail.full,
    this.yaw = defaultYaw,
    this.view = fullView,
  });

  final SignDemoFrame frame;
  final AvatarDetail detail;

  /// Turn around the vertical axis in radians; positive shows more of the
  /// signer's left side.
  final double yaw;

  /// The part of the signer's space that is shown, in shoulder widths.
  final Rect view;

  /// A slight three-quarter view: depth reads at once, and the sign still
  /// looks the way a person opposite would see it.
  static const double defaultYaw = 0.26;

  /// Head to waist and both elbows, with a margin.
  static const Rect fullView = Rect.fromLTRB(-1.5, -1.4, 1.5, 1.7);

  /// Closer view for thumbnails: face, chest and hands.
  static const Rect closeView = Rect.fromLTRB(-1.15, -1.15, 1.15, 1.15);

  /// Camera distance in shoulder widths: enough perspective to separate a
  /// hand held forwards from the chest, without distorting the face.
  static const double _cameraDistance = 8;

  /// Small downward look, like a person of the same height opposite.
  static const double _pitch = 0.07;

  /// Depth added (three vertices summed) when sorting eye, brow and mouth
  /// triangles within the head, in shoulder widths.
  static const double _featureBias = 0.12;

  /// The turn happens around the middle of the chest.
  static const double _pivotY = 0.5;

  static final _key = _unit(-0.45, -0.62, 0.64);
  static final _fill = _unit(0.75, -0.05, 0.55);
  static final _half = _unit(-0.45, -0.62, 1.64);

  static ({double x, double y, double z}) _unit(double x, double y, double z) {
    final l = math.sqrt(x * x + y * y + z * z);
    return (x: x / l, y: y / l, z: z / l);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final mesh = AvatarMeshBuilder(detail).build(frame);
    final scale = math.min(size.width / view.width, size.height / view.height);
    final originX = size.width / 2 - view.center.dx * scale;
    final originY = size.height / 2 - view.center.dy * scale;

    final n = mesh.vertexCount;
    final sx = Float32List(n);
    final sy = Float32List(n);
    final depth = Float32List(n);
    final facing = Float32List(n);
    final colors = Int32List(n);

    final cy = math.cos(yaw), sy0 = math.sin(yaw);
    final cp = math.cos(_pitch), sp = math.sin(_pitch);
    final base = [for (final m in AvatarMaterial.values) _baseColor(m)];

    final p = mesh.positions;
    final nr = mesh.normals;
    for (var i = 0; i < n; i++) {
      // Turn (yaw), then tilt (pitch), around the pivot.
      final x0 = p[3 * i], y0 = p[3 * i + 1] - _pivotY, z0 = p[3 * i + 2];
      final x1 = x0 * cy + z0 * sy0;
      final z1 = -x0 * sy0 + z0 * cy;
      final y2 = y0 * cp - z1 * sp;
      final z2 = y0 * sp + z1 * cp;
      final persp = _cameraDistance / (_cameraDistance - z2);
      sx[i] = originX + x1 * persp * scale;
      sy[i] = originY + (y2 + _pivotY) * persp * scale;
      depth[i] = z2;

      final nx0 = nr[3 * i], ny0 = nr[3 * i + 1], nz0 = nr[3 * i + 2];
      final nx = nx0 * cy + nz0 * sy0;
      final nz1 = -nx0 * sy0 + nz0 * cy;
      final ny = ny0 * cp - nz1 * sp;
      final nz = ny0 * sp + nz1 * cp;
      facing[i] = nz;
      final m = mesh.materials[i];
      colors[i] = _shade(base[m.index], nx, ny, nz, m);
    }

    // Back to front: whole parts (convex primitives) by their mean depth,
    // then the visible triangles of each part (see AvatarMesh.partStarts).
    final idx = mesh.indices;
    final triangleCount = mesh.triangleCount;
    final starts = mesh.partStarts;
    final parts = <(double, int, int)>[];
    for (var g = 0; g < starts.length; g++) {
      final from = starts[g];
      final to = g + 1 < starts.length ? starts[g + 1] : triangleCount;
      if (to <= from) continue;
      final facingDir = mesh.partFacing[g];
      if (facingDir != null) {
        // Turned with the head: hide once the patch faces away.
        final fz1 = -facingDir.x * sy0 + facingDir.z * cy;
        if (facingDir.y * sp + fz1 * cp < 0.12) continue;
      }
      var sum = 0.0;
      for (var t = from; t < to; t++) {
        sum += depth[idx[3 * t]];
      }
      parts.add((sum / (to - from) + mesh.partBias[g], from, to));
    }
    parts.sort((a, b) => a.$1.compareTo(b.$1));

    final order = <int>[];
    final keys = Float64List(triangleCount);
    for (final (_, from, to) in parts) {
      final visible = <int>[];
      for (var t = from; t < to; t++) {
        final a = idx[3 * t], b = idx[3 * t + 1], c = idx[3 * t + 2];
        if (facing[a] + facing[b] + facing[c] < -0.45) continue;
        // Eyes, brows and mouth sit on the face: draw them over it.
        final bias = mesh.materials[a] == AvatarMaterial.feature
            ? _featureBias
            : 0.0;
        keys[t] = depth[a] + depth[b] + depth[c] + bias;
        visible.add(t);
      }
      visible.sort((i, j) => keys[i].compareTo(keys[j]));
      order.addAll(visible);
    }

    final positions = Float32List(order.length * 6);
    final vertexColors = Int32List(order.length * 3);
    var k = 0;
    for (final t in order) {
      for (var v = 0; v < 3; v++) {
        final i = idx[3 * t + v];
        positions[2 * k] = sx[i];
        positions[2 * k + 1] = sy[i];
        vertexColors[k] = colors[i];
        k++;
      }
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawVertices(
      ui.Vertices.raw(ui.VertexMode.triangles, positions, colors: vertexColors),
      BlendMode.dst,
      Paint(),
    );
    canvas.restore();
  }

  static Color _baseColor(AvatarMaterial m) => switch (m) {
    AvatarMaterial.skin => AppColors.avatarSkin,
    AvatarMaterial.shirt => AppColors.avatarShirt,
    AvatarMaterial.hair => AppColors.avatarHair,
    AvatarMaterial.feature => AppColors.avatarFeature,
  };

  /// Lambert key and fill light, a soft specular highlight, warmer shadows
  /// on skin and darker silhouette edges. Returns ARGB.
  static int _shade(
    Color base,
    double nx,
    double ny,
    double nz,
    AvatarMaterial m,
  ) {
    final key = math.max(0.0, nx * _key.x + ny * _key.y + nz * _key.z);
    final fill = math.max(0.0, nx * _fill.x + ny * _fill.y + nz * _fill.z);
    final light = 0.36 + 0.62 * key + 0.2 * fill;
    final rim = 1 - nz.clamp(0.0, 1.0);
    final edge = rim * rim;
    final darken = 1 - 0.24 * edge;
    final shine = switch (m) {
      AvatarMaterial.skin => 0.1,
      AvatarMaterial.hair => 0.08,
      AvatarMaterial.feature => 0.2,
      AvatarMaterial.shirt => 0.04,
    };
    final h = math.max(0.0, nx * _half.x + ny * _half.y + nz * _half.z);
    final h2 = h * h, h4 = h2 * h2, h8 = h4 * h4;
    final spec = shine * h8 * h8 * h8; // h^24 without pow()
    // Skin: shadows lean red, as light scatters under real skin.
    final warm = m == AvatarMaterial.skin ? (1 - key) * 0.06 : 0.0;

    final k = light * darken;
    return (0xFF << 24) |
        (_channel(base.r * k + warm + spec) << 16) |
        (_channel(base.g * k - warm * 0.3 + spec) << 8) |
        _channel(base.b * k - warm * 0.5 + spec);
  }

  static int _channel(double v) {
    final c = v * 255;
    // NaN fails both tests and becomes 0.
    return c >= 255 ? 255 : (c > 0 ? c.round() : 0);
  }

  @override
  bool shouldRepaint(AvatarPainter old) =>
      old.frame != frame ||
      old.yaw != yaw ||
      old.detail != detail ||
      old.view != view;
}
