import 'dart:math' as math;

/// A 3D point or direction for the signer model, in shoulder widths.
///
/// Plain Dart on purpose (no `vector_math` dependency): the avatar only needs
/// a handful of operations.
final class Vec3 {
  const Vec3(this.x, this.y, this.z);

  static const Vec3 zero = Vec3(0, 0, 0);

  final double x;
  final double y;
  final double z;

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double s) => Vec3(x * s, y * s, z * s);
  Vec3 operator -() => Vec3(-x, -y, -z);

  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;

  Vec3 cross(Vec3 o) =>
      Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get length => math.sqrt(x * x + y * y + z * z);

  /// This vector scaled to length 1, or [fallback] when it is (almost) zero.
  Vec3 normalized([Vec3 fallback = const Vec3(0, 0, 1)]) {
    final l = length;
    // `!(l > ...)` also catches NaN from degenerate input.
    return !(l > 1e-9) ? fallback : this * (1 / l);
  }

  /// The point a fraction [t] of the way from this one to [o].
  Vec3 lerp(Vec3 o, double t) =>
      Vec3(x + (o.x - x) * t, y + (o.y - y) * t, z + (o.z - z) * t);

  @override
  String toString() =>
      'Vec3(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)}, '
      '${z.toStringAsFixed(3)})';
}
