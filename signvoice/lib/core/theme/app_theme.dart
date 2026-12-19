import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/app_palette.dart';
import 'package:signvoice/core/theme/app_text_styles.dart';

/// Global Material 3 themes for SignVoice: the folder design, light and
/// dark (plan 14.14).
///
/// Both are built once and cached, so a settings change never builds a new
/// [ThemeData].
abstract final class AppTheme {
  static const String fontFamily = 'Plus Jakarta Sans';

  /// The light theme: teal and ink on cream.
  static final ThemeData light = _build(_lightScheme, AppPalette.light);

  /// The dark theme: yellow on forest green, raised surfaces are lighter.
  static final ThemeData dark = _build(_darkScheme, AppPalette.dark);

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.teal,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.lime,
    onPrimaryContainer: AppColors.folderInk,
    secondary: AppColors.secondaryLight,
    onSecondary: AppColors.white,
    secondaryContainer: AppColors.mint,
    onSecondaryContainer: AppColors.folderInk,
    tertiary: AppColors.indigo,
    onTertiary: AppColors.white,
    tertiaryContainer: AppColors.lime,
    onTertiaryContainer: AppColors.folderInk,
    error: AppColors.lightError,
    onError: AppColors.white,
    errorContainer: AppColors.errorTintLight,
    onErrorContainer: AppColors.onErrorTintLight,
    surface: AppColors.lightSurface,
    onSurface: AppColors.lightTextPrimary,
    onSurfaceVariant: AppColors.lightTextSecondary,
    surfaceContainerLowest: AppColors.lightSurface,
    surfaceContainerLow: AppColors.lightContainerLow,
    surfaceContainer: AppColors.lightContainer,
    surfaceContainerHigh: AppColors.lightContainerHigh,
    surfaceContainerHighest: AppColors.lightContainerHighest,
    outline: AppColors.lightOutline,
    outlineVariant: AppColors.lightOutlineVariant,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.darkTextPrimary,
    inversePrimary: AppColors.yellow,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.yellow,
    onPrimary: AppColors.ink,
    primaryContainer: AppColors.lime,
    onPrimaryContainer: AppColors.folderInk,
    secondary: AppColors.mint,
    onSecondary: AppColors.folderInk,
    secondaryContainer: AppColors.mint,
    onSecondaryContainer: AppColors.folderInk,
    tertiary: AppColors.lime,
    onTertiary: AppColors.folderInk,
    tertiaryContainer: AppColors.lime,
    onTertiaryContainer: AppColors.folderInk,
    error: AppColors.darkError,
    onError: AppColors.ink,
    errorContainer: AppColors.errorTintDark,
    onErrorContainer: AppColors.onErrorTintDark,
    surface: AppColors.darkSurface,
    onSurface: AppColors.darkTextPrimary,
    onSurfaceVariant: AppColors.darkTextSecondary,
    surfaceContainerLowest: AppColors.darkBackground,
    surfaceContainerLow: AppColors.darkContainerLow,
    surfaceContainer: AppColors.darkContainer,
    surfaceContainerHigh: AppColors.darkContainerHigh,
    surfaceContainerHighest: AppColors.darkContainerHighest,
    outline: AppColors.darkOutline,
    outlineVariant: AppColors.darkOutlineVariant,
    inverseSurface: AppColors.darkTextPrimary,
    onInverseSurface: AppColors.lightTextPrimary,
    inversePrimary: AppColors.teal,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static ThemeData _build(ColorScheme scheme, AppPalette palette) {
    final isDark = scheme.brightness == Brightness.dark;
    final background = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final textTheme = _textTheme(scheme, palette);

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      fontFamily: fontFamily,
      colorScheme: scheme,
      primaryColor: scheme.primary,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      textTheme: textTheme,
      extensions: [palette],

      // App bars sit on the scaffold colour: no dark band on top.
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
        actionsIconTheme: IconThemeData(color: scheme.onSurface, size: 24),
        systemOverlayStyle:
            (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent),
        titleTextStyle: textTheme.titleLarge,
      ),

      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 24 / 18,
            letterSpacing: 0,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size.fromHeight(60),
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 24 / 18,
            letterSpacing: 0,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            height: 24 / 18,
            letterSpacing: 0,
          ),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: scheme.surface,
        selectedColor: scheme.secondaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelStyle: textTheme.labelLarge,
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onSecondaryContainer,
        ),
        checkmarkColor: scheme.onSecondaryContainer,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),

      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        minVerticalPadding: AppSpacing.md,
        iconColor: scheme.onSurface,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodyMedium,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        actionTextColor: scheme.inversePrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),

      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 24),

      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
      ),

      // The selected tab is a solid pill in the primary colour (teal on
      // light, yellow on dark) with the icon in onPrimary.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary,
        elevation: 0,
        height: 80,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            height: 20 / 16,
            letterSpacing: 0,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: scheme.onSurface,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.onPrimary : scheme.onSurface,
          );
        }),
      ),
    );
  }

  // Plain and bold (plan 14.14): nothing under 16 and nothing lighter than
  // semi-bold. Every style sets height and letterSpacing explicitly, so
  // Material 3's default tracking never leaks in.
  static TextTheme _textTheme(ColorScheme scheme, AppPalette palette) {
    final primary = scheme.onSurface;
    final secondary = scheme.onSurfaceVariant;
    final muted = palette.textMuted;
    final theme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 46 / 40,
        letterSpacing: 0,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 39 / 32,
        letterSpacing: 0,
        color: primary,
      ),
      headlineSmall: AppTextStyles.heading.copyWith(color: primary),
      titleLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 30 / 24,
        letterSpacing: 0,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 26 / 20,
        letterSpacing: 0,
        color: primary,
      ),
      titleSmall: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 25 / 19,
        letterSpacing: 0,
        color: primary,
      ),
      bodyLarge: AppTextStyles.paragraph.copyWith(color: secondary),
      bodyMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 23 / 16,
        letterSpacing: 0,
        color: secondary,
      ),
      bodySmall: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 22 / 16,
        letterSpacing: 0,
        color: muted,
      ),
      labelLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 22 / 17,
        letterSpacing: 0,
        color: primary,
      ),
      labelMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 20 / 16,
        letterSpacing: 0,
        color: muted,
      ),
      labelSmall: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 20 / 16,
        letterSpacing: 0,
        color: muted,
      ),
    );
    return theme.apply(fontFamily: fontFamily);
  }
}
