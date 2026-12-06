import 'package:flutter/foundation.dart';

/// Practice attempts (plan 14.11, `practice_attempts`). Practice never
/// writes to history (plan 14.8).
abstract class PracticeRepository extends ChangeNotifier {
  /// Saves one attempt.
  Future<void> add({
    required String signId,
    required bool success,
    required Duration duration,
    DateTime? at,
  });

  /// Successful attempts per sign id; signs never done well are absent.
  Future<Map<String, int>> successCounts();
}

/// A [PracticeRepository] in memory: the browser preview and tests.
class InMemoryPracticeRepository extends PracticeRepository {
  final List<({String signId, bool success, Duration duration})> attempts = [];

  @override
  Future<void> add({
    required String signId,
    required bool success,
    required Duration duration,
    DateTime? at,
  }) async {
    attempts.add((signId: signId, success: success, duration: duration));
    notifyListeners();
  }

  @override
  Future<Map<String, int>> successCounts() async {
    final counts = <String, int>{};
    for (final a in attempts) {
      if (a.success) counts[a.signId] = (counts[a.signId] ?? 0) + 1;
    }
    return counts;
  }
}
