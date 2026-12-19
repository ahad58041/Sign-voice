import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/classic/theme/classic_colors.dart';
import 'package:signvoice/classic/theme/classic_palette.dart';
import 'package:signvoice/classic/theme/classic_text_styles.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_palette.dart';

/// The classic Material 3 themes for SignVoice (the Style setting): pastel bento, light and dark
/// (plan 14.13).
///
/// Both are built once and cached, so a settings change never builds a new
/// [ThemeData].
abstract final class ClassicTheme {
  static const String fontFamily = 'Plus Jakarta Sans';

  /// The light theme: ink on warm off-white.
  static final ThemeData light = _build(_lightScheme, ClassicPalette.light);

  /// The dark theme: soft near-black, raised surfaces are lighter.
  static final ThemeData dark = _build(_darkScheme, ClassicPalette.dark);

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: ClassicColors.ink,
    onPrimary: ClassicColors.onDark,
    primaryContainer: ClassicColors.lilacLight,
    onPrimaryContainer: ClassicColors.onLilacLight,
    secondary: ClassicColors.skyAccentLight,
    onSecondary: ClassicColors.onDark,
    secondaryContainer: ClassicColors.skyLight,
    onSecondaryContainer: ClassicColors.onSkyLight,
    tertiary: ClassicColors.roseAccentLight,
    onTertiary: ClassicColors.onDark,
    tertiaryContainer: ClassicColors.roseLight,
    onTertiaryContainer: ClassicColors.onRoseLight,
    error: ClassicColors.lightError,
    onError: ClassicColors.onDark,
    errorContainer: ClassicColors.roseLight,
    onErrorContainer: ClassicColors.onRoseLight,
    surface: ClassicColors.lightSurface,
    onSurface: ClassicColors.lightTextPrimary,
    onSurfaceVariant: ClassicColors.lightTextSecondary,
    surfaceContainerLowest: ClassicColors.lightSurface,
    surfaceContainerLow: ClassicColors.lightContainerLow,
    surfaceContainer: ClassicColors.lightContainer,
    surfaceContainerHigh: ClassicColors.lightContainerHigh,
    surfaceContainerHighest: ClassicColors.lightContainerHighest,
    outline: ClassicColors.lightOutline,
    outlineVariant: ClassicColors.lightOutlineVariant,
    inverseSurface: ClassicColors.inkRaised,
    onInverseSurface: ClassicColors.darkTextPrimary,
    inversePrimary: ClassicColors.lilacLight,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: ClassicColors.darkTextPrimary,
    onPrimary: ClassicColors.darkBackground,
    primaryContainer: ClassicColors.lilacDark,
    onPrimaryContainer: ClassicColors.onLilacDark,
    secondary: ClassicColors.skyAccentDark,
    onSecondary: ClassicColors.ink,
    secondaryContainer: ClassicColors.skyDark,
    onSecondaryContainer: ClassicColors.onSkyDark,
    tertiary: ClassicColors.roseAccentDark,
    onTertiary: ClassicColors.ink,
    tertiaryContainer: ClassicColors.roseDark,
    onTertiaryContainer: ClassicColors.onRoseDark,
    error: ClassicColors.darkError,
    onError: ClassicColors.ink,
    errorContainer: ClassicColors.roseDark,
    onErrorContainer: ClassicColors.onRoseDark,
    surface: ClassicColors.darkSurface,
    onSurface: ClassicColors.darkTextPrimary,
    onSurfaceVariant: ClassicColors.darkTextSecondary,
    surfaceContainerLowest: ClassicColors.darkBackground,
    surfaceContainerLow: ClassicColors.darkContainerLow,
    surfaceContainer: ClassicColors.darkContainer,
    surfaceContainerHigh: ClassicColors.darkContainerHigh,
    surfaceContainerHighest: ClassicColors.darkContainerHighest,
    outline: ClassicColors.darkOutline,
    outlineVariant: ClassicColors.darkOutlineVariant,
    inverseSurface: ClassicColors.darkTextPrimary,
    onInverseSurface: ClassicColors.darkBackground,
    // The dark theme's snack bar is light, so its action is the deep lilac.
    inversePrimary: ClassicColors.lilacAccentLight,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static ThemeData _build(ColorScheme scheme, ClassicPalette palette) {
    final isDark = scheme.brightness == Brightness.dark;
    final background = isDark
        ? ClassicColors.darkBackground
        : ClassicColors.lightBackground;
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
      // The shared screens (live, practice, History, Settings) read
      // AppPalette, so the classic theme gives it the pastel values too.
      extensions: [
        palette,
        AppPalette(
          brand: scheme.onSurface,
          ring: scheme.outlineVariant,
          textMuted: palette.textMuted,
        ),
      ],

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
  static TextTheme _textTheme(ColorScheme scheme, ClassicPalette palette) {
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
      headlineSmall: ClassicTextStyles.heading.copyWith(color: primary),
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
      bodyLarge: ClassicTextStyles.paragraph.copyWith(color: secondary),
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
