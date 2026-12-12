import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/core/services/app_database.dart';
import 'package:signvoice/features/history/data/sqlite_history_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Runs the repository against a real SQLite database on the laptop
/// (CLAUDE.md section 6: repository tests use a real database, not mocks).
void main() {
  sqfliteFfiInit();

  late AppDatabase db;
  late SqliteHistoryRepository repo;

  setUp(() {
    db = AppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    repo = SqliteHistoryRepository(db);
  });

  tearDown(() => db.close());

  test('creates version 1 with both tables and the index', () async {
    final folder = await Directory.systemTemp.createTemp('signvoice_db');
    addTearDown(() => folder.delete(recursive: true));
    final path = '${folder.path}/history.db';
    final fileDb = AppDatabase(factory: databaseFactoryFfi, path: path);
    expect(await SqliteHistoryRepository(fileDb).count(), 0);
    await fileDb.close();

    final db = await databaseFactoryFfi.openDatabase(path);
    final names = (await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type IN ('table', 'index')",
    )).map((r) => r['name']).toSet();
    expect(await db.getVersion(), 1);
    await db.close();
    expect(
      names,
      containsAll([
        'translations',
        'practice_attempts',
        'idx_translations_created',
      ]),
    );
  });

  test('adds, lists newest first, and counts', () async {
    await repo.add(
      signId: 'hello',
      phrase: 'Hello',
      confidence: 0.91,
      at: DateTime(2026, 12, 6, 10),
    );
    await repo.add(
      signId: 'water',
      phrase: 'Water',
      confidence: 0.88,
      at: DateTime(2026, 12, 6, 11),
    );
    final all = await repo.recent();
    expect(all.map((r) => r.signId), ['water', 'hello']);
    expect(all.first.confidence, closeTo(0.88, 1e-9));
    expect(all.first.createdAt, DateTime(2026, 12, 6, 11));
    expect(await repo.count(), 2);
    expect((await repo.recent(limit: 1)).single.signId, 'water');
  });

  test('delete, undo and clear notify listeners', () async {
    var changes = 0;
    repo.addListener(() => changes++);
    final record = await repo.add(
      signId: 'yes',
      phrase: 'Yes',
      confidence: 0.9,
    );
    await repo.delete(record.id);
    expect(await repo.count(), 0);
    await repo.restore(record);
    final back = (await repo.recent()).single;
    expect(back.id, record.id);
    expect(back.createdAt, record.createdAt.copyWith(microsecond: 0));
    await repo.clear();
    expect(await repo.count(), 0);
    expect(changes, 4);
  });

  test('schema version 1 is the current version', () async {
    expect(AppDatabase.schemaVersion, 1);
  });
}
