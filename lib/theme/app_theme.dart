import 'package:material_ui/material_ui.dart';

/// Semantic color tokens extracted directly from the cozy library photograph:
/// - Deep walnut/mahogany bookshelves & window mullions
/// - Tufted cognac leather sofa
/// - Warm glowing brass wall sconces
/// - Persian rug in deep navy, terracotta/burnt sienna, antique gold, and cream
/// - Botanical foliage inside the library and beyond the arched window
class LibraryColors {
  const LibraryColors._();

  // Woods & shadows (surfaces)
  static const Color espressoDeep = Color(0xFF140D08);
  static const Color mahoganyDark = Color(0xFF1E140D);
  static const Color walnutSurface = Color(0xFF2B1D13);
  static const Color walnutElevated = Color(0xFF382619);
  static const Color woodBorder = Color(0xFF5A3F2B);

  // Leather & rug warm accents
  static const Color cognacLeather = Color(0xFF8C532D);
  static const Color saddleBrown = Color(0xFF6B3D20);
  static const Color terracotta = Color(0xFFB55333);
  static const Color terracottaLight = Color(0xFFE08B6C);

  // Brass wall sconces & gilded spines (primary highlights)
  static const Color brassGold = Color(0xFFD9A65C);
  static const Color sconceGlow = Color(0xFFF2CB85);
  static const Color antiqueGold = Color(0xFFA67835);

  // Persian rug navy (secondary accent)
  static const Color rugNavy = Color(0xFF1F3449);
  static const Color rugNavyLight = Color(0xFF3D5E7E);

  // Botanical library green (success & progress)
  static const Color foliageDark = Color(0xFF284730);
  static const Color foliageGreen = Color(0xFF4F8259);
  static const Color foliageBright = Color(0xFF84BE8E);

  // Typography & aged parchment paper (high-contrast reading surfaces)
  static const Color creamLight = Color(0xFFF8F0E1);
  static const Color parchment = Color(0xFFF2E6CE);
  static const Color parchmentSoft = Color(0xFFD9C9AC);
  static const Color inkDark = Color(0xFF23170F);
  static const Color inkMuted = Color(0xFF594433);
}

/// Centralized spacing & radius constants (8dp grid system).
class LibraryMetrics {
  const LibraryMetrics._();

  static const double maxContentWidth = 640;
  static const double pagePadding = 20;
  static const double cardRadius = 18;
  static const double buttonRadius = 14;
  static const double chipRadius = 999;
  static const double minTouchTarget = 48;
}

/// Application theme implementing the warm private-library aesthetic with
/// WCAG 2.1 AA+ contrast ratios across dark walnut and aged parchment surfaces.
class AppTheme {
  const AppTheme._();

  static ThemeData library() {
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: LibraryColors.brassGold,
      onPrimary: LibraryColors.espressoDeep,
      primaryContainer: LibraryColors.saddleBrown,
      onPrimaryContainer: LibraryColors.creamLight,
      secondary: LibraryColors.foliageBright,
      onSecondary: LibraryColors.espressoDeep,
      secondaryContainer: LibraryColors.foliageDark,
      onSecondaryContainer: LibraryColors.creamLight,
      tertiary: LibraryColors.rugNavyLight,
      onTertiary: LibraryColors.creamLight,
      tertiaryContainer: LibraryColors.rugNavy,
      onTertiaryContainer: LibraryColors.creamLight,
      error: LibraryColors.terracottaLight,
      onError: LibraryColors.espressoDeep,
      errorContainer: const Color(0xFF4D2114),
      onErrorContainer: LibraryColors.creamLight,
      surface: LibraryColors.mahoganyDark,
      onSurface: LibraryColors.creamLight,
      onSurfaceVariant: LibraryColors.parchmentSoft,
      outline: LibraryColors.woodBorder,
      outlineVariant: LibraryColors.brassGold.withValues(alpha: 0.22),
      surfaceContainerLowest: LibraryColors.espressoDeep,
      surfaceContainerLow: LibraryColors.mahoganyDark,
      surfaceContainer: LibraryColors.walnutSurface,
      surfaceContainerHigh: LibraryColors.walnutElevated,
      surfaceContainerHighest: const Color(0xFF453020),
    );

    final baseText = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
    ).textTheme.apply(
          bodyColor: LibraryColors.creamLight,
          displayColor: LibraryColors.creamLight,
        );

    final textTheme = baseText.copyWith(
      displaySmall: baseText.displaySmall?.copyWith(
        fontFamily: 'Lora',
        letterSpacing: 0.3,
        color: LibraryColors.creamLight,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontFamily: 'Lora',
        letterSpacing: 0.2,
        color: LibraryColors.creamLight,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontFamily: 'Lora',
        letterSpacing: 0.15,
        color: LibraryColors.creamLight,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontFamily: 'Lora',
        letterSpacing: 0.15,
        color: LibraryColors.creamLight,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        letterSpacing: 0.1,
        color: LibraryColors.creamLight,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        height: 1.4,
        color: LibraryColors.creamLight,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        height: 1.35,
        color: LibraryColors.parchmentSoft,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: LibraryColors.espressoDeep,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: LibraryColors.creamLight,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Lora',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: LibraryColors.creamLight,
          letterSpacing: 0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: LibraryColors.walnutSurface.withValues(alpha: 0.88),
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LibraryMetrics.cardRadius),
          side: BorderSide(
            color: LibraryColors.brassGold.withValues(alpha: 0.26),
            width: 1,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: LibraryColors.walnutSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: LibraryColors.brassGold.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: 'Lora',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: LibraryColors.creamLight,
        ),
        contentTextStyle: const TextStyle(
          fontSize: 15,
          height: 1.45,
          color: LibraryColors.parchmentSoft,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LibraryColors.brassGold,
          foregroundColor: LibraryColors.espressoDeep,
          minimumSize: const Size(0, LibraryMetrics.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LibraryMetrics.buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LibraryColors.creamLight,
          backgroundColor: LibraryColors.walnutSurface.withValues(alpha: 0.72),
          minimumSize: const Size(0, LibraryMetrics.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          side: BorderSide(
            color: LibraryColors.brassGold.withValues(alpha: 0.38),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LibraryMetrics.buttonRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: LibraryColors.sconceGlow,
          minimumSize: const Size(0, 44),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: LibraryColors.brassGold.withValues(alpha: 0.22),
        thickness: 1,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            LibraryMetrics.minTouchTarget,
            LibraryMetrics.minTouchTarget,
          ),
        ),
      ),
    );
  }
}
