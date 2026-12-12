import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/app_palette.dart';
import 'package:signvoice/core/theme/app_text_styles.dart';

/// Global Material 3 themes for SignVoice: pastel bento, light and dark
/// (plan 14.13).
///
/// Both are built once and cached, so a settings change never builds a new
/// [ThemeData].
abstract final class AppTheme {
  static const String fontFamily = 'Plus Jakarta Sans';

  /// The light theme: ink on warm off-white.
  static final ThemeData light = _build(_lightScheme, AppPalette.light);

  /// The dark theme: soft near-black, raised surfaces are lighter.
  static final ThemeData dark = _build(_darkScheme, AppPalette.dark);

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.ink,
    onPrimary: AppColors.onDark,
    primaryContainer: AppColors.lilacLight,
    onPrimaryContainer: AppColors.onLilacLight,
    secondary: AppColors.skyAccentLight,
    onSecondary: AppColors.onDark,
    secondaryContainer: AppColors.skyLight,
    onSecondaryContainer: AppColors.onSkyLight,
    tertiary: AppColors.roseAccentLight,
    onTertiary: AppColors.onDark,
    tertiaryContainer: AppColors.roseLight,
    onTertiaryContainer: AppColors.onRoseLight,
    error: AppColors.lightError,
    onError: AppColors.onDark,
    errorContainer: AppColors.roseLight,
    onErrorContainer: AppColors.onRoseLight,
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
    inverseSurface: AppColors.inkRaised,
    onInverseSurface: AppColors.darkTextPrimary,
    inversePrimary: AppColors.lilacLight,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.darkTextPrimary,
    onPrimary: AppColors.darkBackground,
    primaryContainer: AppColors.lilacDark,
    onPrimaryContainer: AppColors.onLilacDark,
    secondary: AppColors.skyAccentDark,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.skyDark,
    onSecondaryContainer: AppColors.onSkyDark,
    tertiary: AppColors.roseAccentDark,
    onTertiary: AppColors.ink,
    tertiaryContainer: AppColors.roseDark,
    onTertiaryContainer: AppColors.onRoseDark,
    error: AppColors.darkError,
    onError: AppColors.ink,
    errorContainer: AppColors.roseDark,
    onErrorContainer: AppColors.onRoseDark,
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
    onInverseSurface: AppColors.darkBackground,
    // The dark theme's snack bar is light, so its action is the deep lilac.
    inversePrimary: AppColors.lilacAccentLight,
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
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 20 / 15,
            letterSpacing: 0,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 20 / 15,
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
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 20 / 15,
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
        labelStyle: textTheme.labelLarge?.copyWith(fontSize: 14),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          fontSize: 14,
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
          fontSize: 15,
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

      // The selected tab is a solid pill in the primary colour (black on
      // light, white on dark) with the icon in onPrimary.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary,
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            height: 16 / 12,
            letterSpacing: 0,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : palette.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.onPrimary : palette.textMuted,
          );
        }),
      ),
    );
  }

  // Every style sets height and letterSpacing explicitly. Without them,
  // Material 3's default tracking (+0.25 to +0.5) leaks in and makes the
  // font look loose. Scale: plan 14.13, typography table.
  static TextTheme _textTheme(ColorScheme scheme, AppPalette palette) {
    final primary = scheme.onSurface;
    final secondary = scheme.onSurfaceVariant;
    final muted = palette.textMuted;
    final theme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 40 / 32,
        letterSpacing: -1.1,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 36 / 28,
        letterSpacing: -0.8,
        color: primary,
      ),
      headlineSmall: AppTextStyles.heading.copyWith(color: primary),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 28 / 20,
        letterSpacing: -0.4,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 24 / 18,
        letterSpacing: -0.3,
        color: primary,
      ),
      titleSmall: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 24 / 16,
        letterSpacing: -0.1,
        color: primary,
      ),
      bodyLarge: AppTextStyles.paragraph.copyWith(color: secondary),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 20 / 14,
        letterSpacing: 0,
        color: secondary,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 20 / 13,
        letterSpacing: 0,
        color: muted,
      ),
      labelLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 20 / 15,
        letterSpacing: 0,
        color: primary,
      ),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 16 / 13,
        letterSpacing: 0,
        color: muted,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        letterSpacing: 0,
        color: muted,
      ),
    );
    return theme.apply(fontFamily: fontFamily);
  }
}
