import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/app_palette.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/core/theme/sign_tints.dart';

/// WCAG 2 contrast ratio of two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

/// Every text and icon pair of plan 14.14 meets WCAG AA in both themes:
/// 4.5:1 for text, 3:1 for icons and control borders, 7:1 for the phrase
/// bar (CLAUDE.md section 7).
void main() {
  void expectAtLeast(Color fg, Color bg, double ratio, String what) {
    final measured = contrast(fg, bg);
    expect(
      measured,
      greaterThanOrEqualTo(ratio),
      reason: '$what: ${measured.toStringAsFixed(2)}:1, needs $ratio:1',
    );
  }

  for (final (name, theme, palette) in [
    ('light', AppTheme.light, AppPalette.light),
    ('dark', AppTheme.dark, AppPalette.dark),
  ]) {
    group('$name theme', () {
      final scheme = theme.colorScheme;
      final background = theme.scaffoldBackgroundColor;

      test('text on the background and on cards', () {
        for (final (bg, where) in [
          (background, 'background'),
          (scheme.surface, 'surface'),
          (scheme.surfaceContainerHigh, 'dialog'),
        ]) {
          expectAtLeast(scheme.onSurface, bg, 4.5, 'primary text on $where');
          expectAtLeast(
            scheme.onSurfaceVariant,
            bg,
            4.5,
            'body text on $where',
          );
          expectAtLeast(palette.textMuted, bg, 4.5, 'captions on $where');
          expectAtLeast(scheme.error, bg, 4.5, 'errors on $where');
        }
      });

      test('the text theme uses the scheme colours', () {
        final text = theme.textTheme;
        for (final style in [
          text.displaySmall,
          text.headlineMedium,
          text.headlineSmall,
          text.titleLarge,
          text.titleMedium,
          text.titleSmall,
          text.bodyLarge,
          text.bodyMedium,
          text.bodySmall,
          text.labelLarge,
          text.labelMedium,
          text.labelSmall,
        ]) {
          expectAtLeast(style!.color!, background, 4.5, 'text theme style');
          expect(style.fontFamily, AppTheme.fontFamily);
          // Plain and bold, never small (plan 14.14).
          expect(style.fontSize, greaterThanOrEqualTo(16));
          expect(
            style.fontWeight!.value,
            greaterThanOrEqualTo(FontWeight.w600.value),
          );
        }
      });

      test('buttons, chips, navigation and snack bars', () {
        expectAtLeast(scheme.onPrimary, scheme.primary, 4.5, 'filled button');
        expectAtLeast(
          scheme.onPrimaryContainer,
          scheme.primaryContainer,
          4.5,
          'primary container',
        );
        expectAtLeast(
          scheme.onSecondaryContainer,
          scheme.secondaryContainer,
          4.5,
          'selected segment',
        );
        expectAtLeast(scheme.onSecondary, scheme.secondary, 4.5, 'secondary');
        expectAtLeast(
          scheme.onErrorContainer,
          scheme.errorContainer,
          4.5,
          'error container',
        );
        expectAtLeast(
          scheme.onInverseSurface,
          scheme.inverseSurface,
          4.5,
          'snack bar',
        );
        expectAtLeast(
          scheme.inversePrimary,
          scheme.inverseSurface,
          4.5,
          'snack bar action',
        );
        expectAtLeast(palette.textMuted, scheme.surface, 4.5, 'unselected tab');
      });

      test('control borders reach 3:1', () {
        expectAtLeast(scheme.outline, scheme.surface, 3, 'outline on cards');
        expectAtLeast(scheme.outline, background, 3, 'outline on background');
      });

      test('the logo on the background', () {
        expectAtLeast(palette.brand, background, 4.5, 'app name');
      });
    });
  }

  test('text on every folder colour', () {
    for (final tint in SignTints.all) {
      expectAtLeast(tint.onContainer, tint.container, 7, 'folder label');
      expectAtLeast(tint.accent, tint.container, 4.5, 'folder caption');
    }
  });

  test('the splash', () {
    expectAtLeast(AppColors.yellow, AppColors.ink, 7, 'logo and name');
  });

  test('camera chrome, the same in both themes', () {
    for (final bg in [AppColors.ink, AppColors.inkRaised]) {
      expectAtLeast(AppColors.onDark, bg, 4.5, 'text on the camera view');
      expectAtLeast(AppColors.onDarkMuted, bg, 4.5, 'muted camera text');
      expectAtLeast(AppColors.accentOnDark, bg, 4.5, 'accent on camera');
    }
    expectAtLeast(AppColors.onDark, AppColors.live, 3, 'live badge text');
  });

  test('the phrase bar keeps 7:1 (CLAUDE.md section 7)', () {
    for (final bg in [AppColors.inkRaised, AppColors.phraseHighlight]) {
      expectAtLeast(AppColors.onDark, bg, 7, 'phrase');
      expectAtLeast(AppColors.onDarkMuted, bg, 7, 'phrase caption');
    }
  });

  test('sign tints are fixed per sign and stable for unknown ids', () {
    expect(SignTints.forSign('hello'), same(SignTints.blue));
    expect(SignTints.forSign('thank_you'), same(SignTints.sage));
    final first = SignTints.forSign('goodbye_v0');
    expect(SignTints.forSign('goodbye_v0'), same(first));
    expect(SignTints.all, contains(first));
  });
}
