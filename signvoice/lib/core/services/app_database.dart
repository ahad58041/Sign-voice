import 'dart:async';

import 'package:sqflite/sqflite.dart';

/// The app's one SQLite database (plan 14.11): history and practice
/// attempts.
///
/// It opens on first use, not before `runApp` (plan 14.1), so a failure
/// shows as an error state instead of a crash on the splash screen. A
/// failed open is retried on the next use; the database is never deleted
/// to recover (history is user data).
class AppDatabase {
  AppDatabase({required this.factory, required this.path});

  final DatabaseFactory factory;

  /// File path; sqflite puts a relative path in the app's databases folder.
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

  /// The open database, opening it on first use.
  Future<Database> get database => _db ??= _open().catchError((Object error) {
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

  /// Closes the database (tests).
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null) await (await db).close();
  }
}
