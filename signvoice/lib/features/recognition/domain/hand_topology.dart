/// MediaPipe's hand landmark layout, shared by the landmark overlay and the
/// home screen illustration.
abstract final class HandTopology {
  /// MediaPipe HAND_CONNECTIONS: pairs of landmark indices joined by a bone.
  static const List<(int, int)> connections = [
    (0, 1),
    (1, 2),
    (2, 3),
    (3, 4),
    (0, 5),
    (5, 6),
    (6, 7),
    (7, 8),
    (5, 9),
    (9, 10),
    (10, 11),
    (11, 12),
    (9, 13),
    (13, 14),
    (14, 15),
    (15, 16),
    (13, 17),
    (0, 17),
    (17, 18),
    (18, 19),
    (19, 20),
  ];

  /// Landmark indices of the five fingertips.
  static const List<int> fingertips = [4, 8, 12, 16, 20];
}
