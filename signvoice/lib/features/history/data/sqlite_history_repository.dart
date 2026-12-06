import 'dart:async';

import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/history/domain/translation_record.dart';
import 'package:sqflite/sqflite.dart';

/// [HistoryRepository] on sqflite (plan 14.11).
///
/// The database opens on first use, not before `runApp` (plan 14.1), so a
/// failure shows as an error state on History instead of a crash on the
/// splash screen. A failed open is retried on the next call; it never
/// deletes the database (history is user data).
class SqliteHistoryRepository extends HistoryRepository {
  SqliteHistoryRepository({required this.factory, required this.path});

  final DatabaseFactory factory;
  final String path;

  /// Database version. The version 1 statements below are never edited
  /// once a team phone has installed them; changes go into [_upgrade].
  static const int schemaVersion = 1;

  static const List<String> _version1 = [
    '''
CREATE TABLE translations(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sign_id TEXT NOT NULL,
  phrase TEXT NOT NULL,
  confidence REAL NOT NULL,
  created_at INTEGER NOT NULL
)''',
    'CREATE INDEX idx_translations_created ON translations(created_at)',
    '''
CREATE TABLE practice_attempts(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sign_id TEXT NOT NULL,
  success INTEGER NOT NULL,
  duration_ms INTEGER NOT NULL,
  created_at INTEGER NOT NULL
)''',
  ];

  Future<Database>? _db;

  Future<Database> get _database => _db ??= _open().catchError((Object error) {
    _db = null;
    throw error;
  });

  Future<Database> _open() {
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: (db, version) async {
          final batch = db.batch();
          _version1.forEach(batch.execute);
          await batch.commit(noResult: true);
        },
        onUpgrade: _upgrade,
      ),
    );
  }

  /// Ordered steps from each old version (none yet). sqflite runs this
  /// inside its migration transaction, so a failure rolls back.
  static Future<void> _upgrade(Database db, int from, int to) async {}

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

  /// Closes the database (tests).
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null) await (await db).close();
  }
}
