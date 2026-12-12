import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/core/services/app_database.dart';
import 'package:signvoice/features/practice/data/sqlite_practice_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('counts successful attempts per sign', () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final repo = SqlitePracticeRepository(db);
    var changes = 0;
    repo.addListener(() => changes++);

    await repo.add(signId: 'yes', success: true, duration: Duration.zero);
    await repo.add(signId: 'yes', success: true, duration: Duration.zero);
    await repo.add(signId: 'yes', success: false, duration: Duration.zero);
    await repo.add(signId: 'no', success: false, duration: Duration.zero);

    expect(await repo.successCounts(), {'yes': 2});
    expect(changes, 4);
  });
}
