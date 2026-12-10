import 'dart:math' as math;

import 'package:signvoice/features/library/domain/avatar/vec3.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';

/// What a part of the signer is made of; the painter picks the colour.
enum AvatarMaterial { skin, shirt, hair, feature }

/// How finely the signer is built. [full] for the large view on the sign
/// page, [thumbnail] for the small pictures in lists.
enum AvatarDetail {
  full(sides: 12, capRings: 3, handSides: 8, handCapRings: 2),
  thumbnail(sides: 8, capRings: 2, handSides: 6, handCapRings: 1);

  const AvatarDetail({
    required this.sides,
    required this.capRings,
    required this.handSides,
    required this.handCapRings,
  });

  /// Segments around a body part (arms, torso, head).
  final int sides;
  final int capRings;

  /// Segments around a finger: hands are the content, but small.
  final int handSides;
  final int handCapRings;
}

/// A triangle mesh of the signer for one frame: positions and normals per
/// vertex (x, y, z each), a material per vertex and three indices per
/// triangle. Same axes as [DemoPoint]: x right, y down, z towards the viewer.
///
/// Every primitive (a finger segment, the palm, the head, an arm segment)
/// is a part starting at a triangle in [partStarts]. Parts are convex, so
/// the painter sorts whole parts by depth and culls back faces within each:
/// fingers stay in front of or behind the palm correctly at any turn, and a
/// hand near the face is never cut by face triangles.
class AvatarMesh {
  AvatarMesh._(
    this.positions,
    this.normals,
    this.materials,
    this.indices,
    this.partStarts,
    this.partBias,
    this.partFacing,
  );

  final List<double> positions;
  final List<double> normals;
  final List<AvatarMaterial> materials;
  final List<int> indices;

  /// First triangle of each part; a part ends where the next one starts.
  final List<int> partStarts;

  /// Depth added to each part when ordering parts (shoulder widths).
  final List<double> partBias;

  /// For parts on the head's surface (eyes, brows, nose, mouth): the way
  /// that patch of the head faces. The painter hides the part when this
  /// turns away from the viewer, as the head itself would cover it.
  final List<Vec3?> partFacing;

  int get vertexCount => materials.length;
  int get triangleCount => indices.length ~/ 3;
}

/// Builds a solid signer (head, torso, sleeved arms and skin-coloured hands)
/// around the landmarks of one [SignDemoFrame].
///
/// Every part is a sphere, an ellipsoid or a tapered capsule, so the result
/// reads as one rounded figure, like an artist's mannequin. Sizes are fixed
/// fractions of the shoulder width or of the hand's own size, so they follow
/// each recorded signer's proportions.
class AvatarMeshBuilder {
  AvatarMeshBuilder(this.detail);

  final AvatarDetail detail;

  final List<double> _positions = [];
  final List<double> _normals = [];
  final List<AvatarMaterial> _materials = [];
  final List<int> _indices = [];

  // Body proportions in shoulder widths (one unit = shoulder-point width).
  static const double _upperArmRadius = 0.14;
  static const double _elbowRadius = 0.112;
  static const double _wristRadius = 0.08;
  static const double _shoulderCapRadius = 0.155;
  static const double _neckRadius = 0.11;

  /// Torso outline from the neckline down: (y, half width, half depth).
  static const List<(double, double, double)> _torso = [
    (-0.13, 0.17, 0.12),
    (-0.06, 0.38, 0.19),
    (0.04, 0.52, 0.25),
    (0.22, 0.57, 0.28),
    (0.6, 0.54, 0.29),
    (1.0, 0.49, 0.27),
    (1.5, 0.47, 0.25),
    (2.2, 0.48, 0.25),
  ];

  /// Finger bones as (from, to, radius at the joint as a fraction of the
  /// wrist to middle-knuckle length).
  static const List<(int, int, double)> _fingerBones = [
    (1, 2, 0.13), (2, 3, 0.105), (3, 4, 0.092), // thumb
    (5, 6, 0.085), (6, 7, 0.076), (7, 8, 0.068), // index
    (9, 10, 0.09), (10, 11, 0.08), (11, 12, 0.07), // middle
    (13, 14, 0.085), (14, 15, 0.075), (15, 16, 0.066), // ring
    (17, 18, 0.075), (18, 19, 0.066), (19, 20, 0.06), // little
  ];

  /// Radius at the far end of each finger bone (fingers taper to the tip).
  static const List<double> _fingerTipRadius = [
    0.105, 0.092, 0.08, //
    0.076, 0.068, 0.058, //
    0.08, 0.07, 0.06, //
    0.075, 0.066, 0.056, //
    0.066, 0.06, 0.052, //
  ];

  /// Builds the mesh for [frame].
  AvatarMesh build(SignDemoFrame frame) {
    final pose = [for (final p in frame.pose) _v(p)];
    _torsoMesh(pose);
    _head(pose);

    for (final (shoulder, elbow, wrist, hand, towardsCentre) in [
      (
        DemoPose.rightShoulder,
        DemoPose.rightElbow,
        DemoPose.rightWrist,
        frame.right,
        1.0,
      ),
      (
        DemoPose.leftShoulder,
        DemoPose.leftElbow,
        DemoPose.leftWrist,
        frame.left,
        -1.0,
      ),
    ]) {
      final s = pose[shoulder];
      final e = pose[elbow];
      final points = hand == null
          ? restHand(e, pose[wrist], towardsCentre)
          : [for (final p in hand) _v(p)];
      final w = points[0];
      // Shoulder cap a little inside the shoulder point, so it rounds the
      // torso's corner instead of sticking out.
      final inwards =
          (pose[DemoPose.leftShoulder] + pose[DemoPose.rightShoulder]) * 0.5 -
          s;
      _sphere(
        s + inwards * 0.06 + const Vec3(0, 0.02, 0),
        _shoulderCapRadius,
        AvatarMaterial.shirt,
      );
      _capsule(s, e, _upperArmRadius, _elbowRadius, AvatarMaterial.shirt);
      _capsule(e, w, _elbowRadius, _wristRadius, AvatarMaterial.shirt);
      _hand(points);
    }

    return AvatarMesh._(
      _positions,
      _normals,
      _materials,
      _indices,
      _partStarts,
      _partBias,
      _partFacing,
    );
  }

  final List<int> _partStarts = [];
  final List<double> _partBias = [];

  /// Starts a new part at the next triangle. Every primitive is its own
  /// part; [bias] moves it in the drawing order (negative: drawn earlier).
  void _part([double bias = 0]) {
    _partStarts.add(_indices.length ~/ 3);
    _partBias.add(bias);
    _partFacing.add(null);
  }

  final List<Vec3?> _partFacing = [];

  /// Runs [build] and marks every part it adds as lying on the surface of
  /// a round body centred at [centre] (eyes, brows, nose and mouth on the
  /// head): each part gets the direction its patch of surface faces.
  void _onSurfaceOf(Vec3 centre, void Function() build) {
    final first = _partStarts.length;
    build();
    for (var g = first; g < _partStarts.length; g++) {
      final from = _partStarts[g] * 3;
      final to = g + 1 < _partStarts.length
          ? _partStarts[g + 1] * 3
          : _indices.length;
      var sum = Vec3.zero;
      for (var k = from; k < to; k++) {
        final i = _indices[k] * 3;
        sum = sum + Vec3(_positions[i], _positions[i + 1], _positions[i + 2]);
      }
      _partFacing[g] = (sum * (1 / (to - from)) - centre).normalized();
    }
  }

  static Vec3 _v(DemoPoint p) => Vec3(p.x, p.y, p.z);

  // ---------------------------------------------------------------- body

  void _torsoMesh(List<Vec3> pose) {
    final ls = pose[DemoPose.leftShoulder];
    final rs = pose[DemoPose.rightShoulder];
    final centre = ls.lerp(rs, 0.5);
    // Leaning signers: the torso follows the shoulder line's tilt.
    final tilt = math.atan2(ls.y - rs.y, ls.x - rs.x);
    final cosT = math.cos(tilt);
    final sinT = math.sin(tilt);
    final halfWidth = (ls - rs).length / 2;
    final widthScale = halfWidth / 0.5;

    final rings = <List<Vec3>>[];
    final sides = detail.sides + 2;
    for (final (y, w, d) in _torso) {
      final ring = <Vec3>[];
      for (var i = 0; i < sides; i++) {
        final a = 2 * math.pi * i / sides;
        // Squarer than an ellipse: a chest, not a barrel.
        final cx = _superCos(a, 2.6) * w * widthScale;
        final cz = _superSin(a, 2.6) * d - 0.12;
        ring.add(
          Vec3(
            centre.x + cx * cosT - y * sinT,
            centre.y + cx * sinT + y * cosT,
            centre.z + cz,
          ),
        );
      }
      rings.add(ring);
    }
    _loft(rings, AvatarMaterial.shirt, closeTop: true);

    // Neck from inside the collar up to the head.
    final neckTop = centre + const Vec3(0, -0.42, 0.02);
    _capsule(
      centre + const Vec3(0, -0.05, -0.02),
      neckTop,
      _neckRadius,
      _neckRadius * 0.95,
      AvatarMaterial.skin,
      bias: -0.3, // behind the chin, which is nearer the head's centre
    );
  }

  void _head(List<Vec3> pose) {
    final le = pose[DemoPose.leftEyeOuter];
    final re = pose[DemoPose.rightEyeOuter];
    final ml = pose[DemoPose.mouthLeft];
    final mr = pose[DemoPose.mouthRight];
    final eyeSpan = (le - re).length;
    final r = math.max(0.25, eyeSpan * 1.02);
    final faceCentre = (le + re + ml + mr) * 0.25;
    final centre = Vec3(faceCentre.x, faceCentre.y - 0.04, faceCentre.z - r);
    final radii = Vec3(r * 0.86, r * 1.12, r * 0.98);

    _headShell(centre, radii);
    // Ears.
    for (final side in [-1.0, 1.0]) {
      _ellipsoid(
        centre + Vec3(side * radii.x * 0.97, r * 0.05, -r * 0.1),
        Vec3(r * 0.08, r * 0.19, r * 0.12),
        AvatarMaterial.skin,
        sides: detail.handSides,
      );
    }

    // Face: points pushed onto the head's front surface.
    Vec3 onFace(Vec3 p, double lift) {
      final dy = (p.y - centre.y) / radii.y;
      // Same egg shape as the head shell (_headShell).
      final jaw = dy > 0 ? 1 - 0.22 * dy * dy : 1.0;
      final dx = (p.x - centre.x) / (radii.x * jaw);
      final inside = math.max(0.0, 1 - dx * dx - dy * dy);
      return Vec3(
        p.x,
        p.y,
        centre.z + radii.z * jaw * math.sqrt(inside) + lift,
      );
    }

    _onSurfaceOf(centre, () {
      final eyeMid = le.lerp(re, 0.5);
      for (final eye in [le, re]) {
        // The file has the outer eye corners; the pupil sits further in.
        final pupil = eye.lerp(eyeMid, 0.3);
        _sphere(onFace(pupil, -r * 0.02), r * 0.075, AvatarMaterial.feature);
        // Eyebrow: a short dark stroke above the eye, rising to the outside.
        final brow = pupil + Vec3(0, -r * 0.24, 0);
        final out = (eye.x - eyeMid.x).sign;
        _capsule(
          onFace(brow + Vec3(-out * r * 0.13, r * 0.02, 0), -r * 0.02),
          onFace(brow + Vec3(out * r * 0.13, -r * 0.01, 0), -r * 0.02),
          r * 0.035,
          r * 0.028,
          AvatarMaterial.feature,
          sides: detail.handSides,
          capRings: 1,
        );
      }
      // Nose tip between the eyes and the mouth, following the head's turn.
      final nose = pose[DemoPose.nose];
      _sphere(
        onFace(
          Vec3(nose.x, (eyeMid.y + _mouthMidY(ml, mr)) / 2 + 0.03, 0),
          -r * 0.06,
        ),
        r * 0.11,
        AvatarMaterial.skin,
      );
      final mouthMid = ml.lerp(mr, 0.5);
      _capsule(
        onFace(mouthMid.lerp(ml, 0.55), -r * 0.035),
        onFace(mouthMid.lerp(mr, 0.55), -r * 0.035),
        r * 0.045,
        r * 0.045,
        AvatarMaterial.feature,
        sides: detail.handSides,
        capRings: 1,
      );
    });
  }

  static double _mouthMidY(Vec3 ml, Vec3 mr) => (ml.y + mr.y) / 2;

  /// The head ellipsoid with short hair painted onto its upper back: one
  /// surface, so hair and face never fight over which is in front. Hair
  /// vertices stand a little proud of the skull for volume.
  void _headShell(Vec3 c, Vec3 radii) {
    _part();
    final n = detail.sides + 4;
    final rings = n;
    List<int>? previous;
    for (var r = 0; r <= rings; r++) {
      final polar = math.pi * r / rings;
      final ring = <int>[];
      for (var i = 0; i < n; i++) {
        final az = 2 * math.pi * i / n;
        final ux = math.sin(polar) * math.cos(az);
        final up = math.cos(polar); // 1 at the crown
        final uz = math.sin(polar) * math.sin(az); // 1 at the face
        // Hairline: above the brow at the front, down to the nape behind.
        final hairline = 0.5 - 0.6 * (1 - uz);
        final hair = ((up - hairline) / 0.18).clamp(0.0, 1.0);
        final grow = 1 + 0.06 * hair;
        // Egg shape: narrower towards the chin.
        final jaw = up < 0 ? 1 - 0.22 * up * up : 1.0;
        final p =
            c +
            Vec3(ux * radii.x * jaw, -up * radii.y, uz * radii.z * jaw) * grow;
        final normal = Vec3(
          ux / radii.x,
          -up / radii.y,
          uz / radii.z,
        ).normalized();
        ring.add(
          _vertex(
            p,
            normal,
            hair > 0.5 ? AvatarMaterial.hair : AvatarMaterial.skin,
          ),
        );
      }
      if (previous != null) _stitch(previous, ring);
      previous = ring;
    }
  }

  /// Rounded box (superellipsoid) with half sizes [a] along [u], [b] along
  /// [v] and [c] along [w]; [e] above 2 makes it boxier.
  void _slab(
    Vec3 centre,
    Vec3 u,
    Vec3 v,
    Vec3 w,
    double a,
    double b,
    double c,
    double e,
    AvatarMaterial m,
  ) {
    _part();
    // A collapsed hand (all points together) must still give a finite mesh.
    a = math.max(a, 1e-3);
    b = math.max(b, 1e-3);
    c = math.max(c, 1e-3);
    double f(double x) => x.sign * math.pow(x.abs(), 2 / e).toDouble();
    double g(double x) => x.sign * math.pow(x.abs(), e - 1).toDouble();
    final n = detail.handSides + 4;
    final rings = detail.handSides;
    List<int>? previous;
    for (var r = 0; r <= rings; r++) {
      final polar = math.pi * r / rings;
      final ring = <int>[];
      for (var i = 0; i < n; i++) {
        final az = 2 * math.pi * i / n;
        final x = f(math.sin(polar)) * f(math.cos(az));
        final y = f(math.sin(polar)) * f(math.sin(az));
        final z = f(math.cos(polar));
        final p = centre + u * (a * x) + v * (b * y) + w * (c * z);
        // Gradient of |x|^e + |y|^e + |z|^e in the slab's own scale.
        final normal = (u * (g(x) / a) + v * (g(y) / b) + w * (g(z) / c))
            .normalized(w);
        ring.add(_vertex(p, normal, m));
      }
      if (previous != null) _stitch(previous, ring);
      previous = ring;
    }
  }

  // --------------------------------------------------------------- hands

  void _hand(List<Vec3> p) {
    final size = math.max((p[9] - p[0]).length, 0.12);
    const skin = AvatarMaterial.skin;
    final sides = detail.handSides;
    final caps = detail.handCapRings;

    // Palm: a rounded slab from the heel of the hand to the knuckles.
    final knuckles = (p[5] + p[9] + p[13] + p[17]) * 0.25;
    final along = (knuckles - p[0]).normalized(const Vec3(0, -1, 0));
    final across0 = p[5] - p[17];
    final across = (across0 - along * across0.dot(along)).normalized(
      const Vec3(1, 0, 0),
    );
    final out = along.cross(across);
    final palmLength = (knuckles - p[0]).length;
    _slab(
      p[0] + (knuckles - p[0]) * 0.52,
      along,
      across,
      out,
      palmLength * 0.56,
      across0.length / 2 + size * 0.06,
      size * 0.11,
      3,
      skin,
    );
    // Knuckle ridge, thumb base and wrist.
    _capsule(
      p[5],
      p[17],
      size * 0.09,
      size * 0.085,
      skin,
      sides: sides,
      capRings: caps,
    );
    _capsule(
      p[0].lerp(p[9], 0.2),
      p[2],
      size * 0.13,
      size * 0.105,
      skin,
      sides: sides,
      capRings: caps,
    );
    _capsule(
      p[0] - along * (size * 0.12),
      p[0] + along * (size * 0.12),
      size * 0.13,
      size * 0.14,
      skin,
      sides: sides,
      capRings: caps,
    );

    for (var i = 0; i < _fingerBones.length; i++) {
      final (a, b, ra) = _fingerBones[i];
      _capsule(
        p[a],
        p[b],
        size * ra,
        size * _fingerTipRadius[i],
        skin,
        sides: sides,
        capRings: caps,
      );
    }
  }

  /// A relaxed hand hanging from the forearm, for frames where the
  /// recording lost a hand (usually the resting one, out of view below).
  /// [towardsCentre] is +1 for the arm on the viewer's left, -1 otherwise:
  /// the palm turns towards the body's middle.
  static List<Vec3> restHand(Vec3 elbow, Vec3 wrist, double towardsCentre) {
    final along = (wrist - elbow).normalized(const Vec3(0, 1, 0));
    // Thumb side forwards, palm towards the body.
    var thumbSide = const Vec3(0, 0, 1);
    thumbSide = (thumbSide - along * thumbSide.dot(along)).normalized(
      const Vec3(1, 0, 0),
    );
    var palm = along.cross(thumbSide);
    if (palm.x * towardsCentre < 0) palm = -palm;
    const size = 0.31; // PALM_LENGTH in make_sign_demos.py
    return [
      for (final (tx, ty, tz) in _restTemplate)
        wrist +
            thumbSide * (tx * size) +
            along * (ty * size) +
            palm * (tz * size),
    ];
  }

  /// Relaxed hand in hand units (wrist to middle knuckle = 1): x towards the
  /// thumb, y along the fingers, z out of the palm (fingers curl that way).
  static const List<(double, double, double)> _restTemplate = [
    (0, 0, 0),
    (0.22, 0.12, 0.06),
    (0.36, 0.3, 0.12),
    (0.42, 0.48, 0.18),
    (0.44, 0.62, 0.24),
    (0.2, 0.94, 0),
    (0.22, 1.22, 0.08),
    (0.21, 1.38, 0.18),
    (0.19, 1.48, 0.28),
    (0, 1, 0),
    (0, 1.32, 0.08),
    (0, 1.5, 0.19),
    (0, 1.6, 0.3),
    (-0.18, 0.95, 0),
    (-0.19, 1.24, 0.09),
    (-0.19, 1.4, 0.19),
    (-0.19, 1.5, 0.29),
    (-0.33, 0.86, 0),
    (-0.36, 1.07, 0.08),
    (-0.37, 1.2, 0.16),
    (-0.37, 1.29, 0.24),
  ];

  // ---------------------------------------------------------- primitives

  int _vertex(Vec3 p, Vec3 n, AvatarMaterial m) {
    _positions
      ..add(p.x)
      ..add(p.y)
      ..add(p.z);
    _normals
      ..add(n.x)
      ..add(n.y)
      ..add(n.z);
    _materials.add(m);
    return _materials.length - 1;
  }

  /// Connects ring i to ring i + 1 (each ring has the same vertex count).
  void _stitch(List<int> a, List<int> b) {
    final n = a.length;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      _indices.addAll([a[i], b[i], b[j], a[i], b[j], a[j]]);
    }
  }

  void _sphere(Vec3 c, double r, AvatarMaterial m) =>
      _ellipsoid(c, Vec3(r, r, r), m, sides: detail.handSides);

  /// Ellipsoid with axis-aligned [radii].
  void _ellipsoid(Vec3 c, Vec3 radii, AvatarMaterial m, {int? sides}) {
    _part();
    final n = sides ?? detail.sides;
    final rings = math.max(3, n);
    List<int>? previous;
    for (var r = 0; r <= rings; r++) {
      final polar = math.pi * r / rings;
      final ring = <int>[];
      for (var i = 0; i < n; i++) {
        final az = 2 * math.pi * i / n;
        // Unit sphere direction with the pole at -y (up).
        final ux = math.sin(polar) * math.cos(az);
        final uy = -math.cos(polar);
        final uz = math.sin(polar) * math.sin(az);
        final p = c + Vec3(ux * radii.x, uy * radii.y, uz * radii.z);
        final normal = Vec3(
          ux / radii.x,
          uy / radii.y,
          uz / radii.z,
        ).normalized();
        ring.add(_vertex(p, normal, m));
      }
      if (previous != null) _stitch(previous, ring);
      previous = ring;
    }
  }

  /// Tapered capsule from [a] (radius [ra]) to [b] (radius [rb]) with
  /// rounded ends.
  void _capsule(
    Vec3 a,
    Vec3 b,
    double ra,
    double rb,
    AvatarMaterial m, {
    int? sides,
    int? capRings,
    double bias = 0,
  }) {
    final n = sides ?? detail.sides;
    final caps = capRings ?? detail.capRings;
    final axis = b - a;
    final length = axis.length;
    if (length < 1e-6) {
      _ellipsoid(a, Vec3(ra, ra, ra), m, sides: n);
      return;
    }
    _part(bias);
    final d = axis * (1 / length);
    final helper = d.x.abs() < 0.9 ? const Vec3(1, 0, 0) : const Vec3(0, 1, 0);
    final u = d.cross(helper).normalized();
    final v = d.cross(u);

    // Rings from the pole behind a to the pole beyond b.
    final profile = <(Vec3 centre, double radius, double along)>[];
    for (var k = 0; k <= caps; k++) {
      final phi = -math.pi / 2 + (math.pi / 2) * k / caps;
      profile.add((a + d * (ra * math.sin(phi)), ra * math.cos(phi), phi));
    }
    for (var k = 0; k <= caps; k++) {
      final phi = (math.pi / 2) * k / caps;
      profile.add((b + d * (rb * math.sin(phi)), rb * math.cos(phi), phi));
    }

    List<int>? previous;
    for (final (centre, radius, phi) in profile) {
      final ring = <int>[];
      final cosPhi = math.cos(phi);
      final sinPhi = math.sin(phi);
      for (var i = 0; i < n; i++) {
        final az = 2 * math.pi * i / n;
        final radial = u * math.cos(az) + v * math.sin(az);
        final normal = radial * cosPhi + d * sinPhi;
        ring.add(_vertex(centre + radial * radius, normal, m));
      }
      if (previous != null) _stitch(previous, ring);
      previous = ring;
    }
  }

  /// Surface through closed rings of equal size, normals from neighbours.
  void _loft(
    List<List<Vec3>> rings,
    AvatarMaterial m, {
    bool closeTop = false,
  }) {
    _part();
    final n = rings.first.length;
    List<int>? previous;
    for (var r = 0; r < rings.length; r++) {
      final ring = <int>[];
      final up = rings[math.max(0, r - 1)];
      final down = rings[math.min(rings.length - 1, r + 1)];
      for (var i = 0; i < n; i++) {
        final tangent = rings[r][(i + 1) % n] - rings[r][(i - 1 + n) % n];
        final vertical = down[i] - up[i];
        var normal = tangent.cross(vertical).normalized();
        // Point outwards: away from the ring's centre.
        final centre = _centroid(rings[r]);
        if (normal.dot(rings[r][i] - centre) < 0) normal = -normal;
        ring.add(_vertex(rings[r][i], normal, m));
      }
      if (previous != null) _stitch(previous, ring);
      previous = ring;
    }
    if (closeTop) {
      final top = rings.first;
      final centre = _centroid(top) + const Vec3(0, -0.02, 0);
      final apex = _vertex(centre, const Vec3(0, -1, 0), m);
      final ring = [
        for (final p in top) _vertex(p, const Vec3(0, -1, 0.3).normalized(), m),
      ];
      for (var i = 0; i < n; i++) {
        _indices.addAll([apex, ring[i], ring[(i + 1) % n]]);
      }
    }
  }

  static Vec3 _centroid(List<Vec3> points) {
    var sum = Vec3.zero;
    for (final p in points) {
      sum = sum + p;
    }
    return sum * (1 / points.length);
  }

  static double _superCos(double a, double exponent) {
    final c = math.cos(a);
    return c.sign * math.pow(c.abs(), 2 / exponent);
  }

  static double _superSin(double a, double exponent) {
    final s = math.sin(a);
    return s.sign * math.pow(s.abs(), 2 / exponent);
  }
}
