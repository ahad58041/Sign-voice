import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/core/widgets/folder_card.dart';

void main() {
  const rect = Rect.fromLTWH(0, 0, 400, 200);
  const h = FolderCard.tabHeight;

  test('a tab at the left edge rises from the side, with no notch', () {
    final path = const FolderBorder(
      tabStart: 4,
      tabWidth: 132,
    ).getOuterPath(rect);

    // Just under the tab, beside the old rounded body corner.
    expect(path.contains(const Offset(2, h + 2)), isTrue);
    expect(path.contains(const Offset(8, h - 2)), isTrue);
    // The far side still has its sloped shoulder and rounded corner.
    expect(path.contains(const Offset(398, h - 2)), isFalse);
    expect(path.contains(const Offset(398, h + 30)), isTrue);
  });

  test('a tab at the right edge rises from the side, with no notch', () {
    final path = const FolderBorder(
      tabStart: 400 - 132 - 4,
      tabWidth: 132,
    ).getOuterPath(rect);

    expect(path.contains(const Offset(398, h + 2)), isTrue);
    expect(path.contains(const Offset(392, h - 2)), isTrue);
    expect(path.contains(const Offset(2, h - 2)), isFalse);
  });

  test('a tab in the middle keeps both shoulders', () {
    final path = const FolderBorder(
      tabStart: 134,
      tabWidth: 132,
    ).getOuterPath(rect);

    expect(path.contains(const Offset(200, 4)), isTrue);
    expect(path.contains(const Offset(20, 4)), isFalse);
    expect(path.contains(const Offset(380, 4)), isFalse);
    expect(path.getBounds(), rect);
  });
}
