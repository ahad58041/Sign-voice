/// One recognised phrase saved in history (plan 14.11, `translations`).
class TranslationRecord {
  const TranslationRecord({
    required this.id,
    required this.signId,
    required this.phrase,
    required this.confidence,
    required this.createdAt,
  });

  /// Database row id.
  final int id;

  /// Catalogue id, as in `labels.txt`.
  final String signId;

  /// The display text at the time, kept if the catalogue changes later.
  final String phrase;

  /// Model probability of the sign when it fired, 0 to 1.
  final double confidence;

  final DateTime createdAt;

  /// A database row.
  Map<String, Object?> toRow() => {
    'id': id,
    'sign_id': signId,
    'phrase': phrase,
    'confidence': confidence,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  /// Reads a database row; throws [FormatException] on a malformed row.
  factory TranslationRecord.fromRow(Map<String, Object?> row) {
    return switch (row) {
      {
        'id': final int id,
        'sign_id': final String signId,
        'phrase': final String phrase,
        'confidence': final num confidence,
        'created_at': final int createdAt,
      } =>
        TranslationRecord(
          id: id,
          signId: signId,
          phrase: phrase,
          confidence: confidence.toDouble(),
          createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
        ),
      _ => throw FormatException('Not a translation row: $row'),
    };
  }
}
