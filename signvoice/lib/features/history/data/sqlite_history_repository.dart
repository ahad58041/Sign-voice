import 'package:signvoice/core/services/app_database.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/history/domain/translation_record.dart';
import 'package:sqflite/sqflite.dart';

/// [HistoryRepository] on the app's SQLite database (plan 14.11).
class SqliteHistoryRepository extends HistoryRepository {
  SqliteHistoryRepository(this.db);

  final AppDatabase db;

  Future<Database> get _database => db.database;

  @override
  Future<List<TranslationRecord>> recent({int? limit}) async {
    final rows = await (await _database).query(
      'translations',
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(TranslationRecord.fromRow).toList();
  }

  @override
  Future<int> count() async {
    final rows = await (await _database).rawQuery(
      'SELECT COUNT(*) AS n FROM translations',
    );
    return rows.first['n']! as int;
  }

  @override
  Future<TranslationRecord> add({
    required String signId,
    required String phrase,
    required double confidence,
    DateTime? at,
  }) async {
    final createdAt = at ?? DateTime.now();
    final id = await (await _database).insert('translations', {
      'sign_id': signId,
      'phrase': phrase,
      'confidence': confidence,
      'created_at': createdAt.millisecondsSinceEpoch,
    });
    notifyListeners();
    return TranslationRecord(
      id: id,
      signId: signId,
      phrase: phrase,
      confidence: confidence,
      createdAt: createdAt,
    );
  }

  @override
  Future<void> delete(int id) async {
    await (await _database).delete(
      'translations',
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  @override
  Future<void> restore(TranslationRecord record) async {
    await (await _database).insert(
      'translations',
      record.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    notifyListeners();
  }

  @override
  Future<void> clear() async {
    await (await _database).delete('translations');
    notifyListeners();
  }
}
