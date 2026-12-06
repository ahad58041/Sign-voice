import 'package:signvoice/core/services/app_database.dart';
import 'package:signvoice/features/practice/domain/practice_repository.dart';

/// [PracticeRepository] on the app's SQLite database (plan 14.11).
class SqlitePracticeRepository extends PracticeRepository {
  SqlitePracticeRepository(this.db);

  final AppDatabase db;

  @override
  Future<void> add({
    required String signId,
    required bool success,
    required Duration duration,
    DateTime? at,
  }) async {
    await (await db.database).insert('practice_attempts', {
      'sign_id': signId,
      'success': success ? 1 : 0,
      'duration_ms': duration.inMilliseconds,
      'created_at': (at ?? DateTime.now()).millisecondsSinceEpoch,
    });
    notifyListeners();
  }

  @override
  Future<Map<String, int>> successCounts() async {
    final rows = await (await db.database).rawQuery(
      'SELECT sign_id, COUNT(*) AS n FROM practice_attempts '
      'WHERE success = 1 GROUP BY sign_id',
    );
    return {for (final r in rows) r['sign_id']! as String: r['n']! as int};
  }
}
