import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/constants/app_info.dart';

void main() {
  test('AppInfo.version matches the version in pubspec.yaml (plan D15)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([0-9.]+)',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull, reason: 'pubspec.yaml has no version line');
    expect(AppInfo.version, match!.group(1));
  });
}
