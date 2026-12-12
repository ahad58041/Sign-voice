import 'package:flutter/foundation.dart';

import 'package:signvoice/features/history/domain/translation_record.dart';

/// Saved translations, newest first (plan 14.8).
///
/// A [ChangeNotifier]: History and the dashboard reload when it notifies,
/// so the count is never cached in a second place.
abstract class HistoryRepository extends ChangeNotifier {
  /// The newest [limit] records, or all of them.
  Future<List<TranslationRecord>> recent({int? limit});

  /// How many records exist.
  Future<int> count();

  /// Saves one phrase and returns its record.
  Future<TranslationRecord> add({
    required String signId,
    required String phrase,
    required double confidence,
    DateTime? at,
  });

  /// Deletes one record.
  Future<void> delete(int id);

  /// Puts a deleted record back with its id and time (undo).
  Future<void> restore(TranslationRecord record);

  /// Deletes every record.
  Future<void> clear();
}

/// A [HistoryRepository] in memory: the browser preview and widget tests.
class InMemoryHistoryRepository extends HistoryRepository {
  InMemoryHistoryRepository([Iterable<TranslationRecord> records = const []]) {
    for (final r in records) {
      _records[r.id] = r;
      if (r.id >= _nextId) _nextId = r.id + 1;
    }
  }

  final Map<int, TranslationRecord> _records = {};
  int _nextId = 1;

  /// Makes every call fail, to show the error state in tests.
  Object? failWith;

  void _check() {
    final error = failWith;
    if (error != null) throw error;
  }

  @override
  Future<List<TranslationRecord>> recent({int? limit}) async {
    _check();
    final list = _records.values.toList()
      ..sort((a, b) {
        final byTime = b.createdAt.compareTo(a.createdAt);
        return byTime != 0 ? byTime : b.id.compareTo(a.id);
      });
    return limit == null ? list : list.take(limit).toList();
  }

  @override
  Future<int> count() async {
    _check();
    return _records.length;
  }

  @override
  Future<TranslationRecord> add({
    required String signId,
    required String phrase,
    required double confidence,
    DateTime? at,
  }) async {
    _check();
    final record = TranslationRecord(
      id: _nextId++,
      signId: signId,
      phrase: phrase,
      confidence: confidence,
      createdAt: at ?? DateTime.now(),
    );
    _records[record.id] = record;
    notifyListeners();
    return record;
  }

  @override
  Future<void> delete(int id) async {
    _check();
    if (_records.remove(id) != null) notifyListeners();
  }

  @override
  Future<void> restore(TranslationRecord record) async {
    _check();
    _records[record.id] = record;
    notifyListeners();
  }

  @override
  Future<void> clear() async {
    _check();
    _records.clear();
    notifyListeners();
  }
}
