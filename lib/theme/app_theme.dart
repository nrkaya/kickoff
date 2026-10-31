import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Uygulamanın teması: yazı tipleri, köşe yuvarlaklıkları ve bileşen
/// görünümleri tek yerden yönetilir.
class AppTheme {
  static const double cardRadius = 20;
  static const double buttonRadius = 16;
  static const double inputRadius = 14;
  static const double buttonHeight = 56;

  /// Sayılar değişirken yazı titremesin: her rakam aynı genişlikte.
  static const tabularFigures = [FontFeature.tabularFigures()];

  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData light() => _build(AppColors.light, Brightness.light);

  /// Başlık, skor, sayı ve buton yazıları için Barlow Condensed.
  static TextStyle condensed({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.barlowCondensed(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabularFigures,
    );
  }

  static ThemeData _build(AppColors c, Brightness brightness) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: c.accent,
          brightness: brightness,
        ).copyWith(
          primary: c.accent,
          onPrimary: c.onAccent,
          secondaryContainer: c.surfaceHigh,
          onSecondaryContainer: c.textPrimary,
          tertiary: c.gold,
          onTertiary: c.onGold,
          error: c.red,
          onError: c.onTeam,
          surface: c.surface,
          onSurface: c.textPrimary,
          onSurfaceVariant: c.textMuted,
          surfaceContainerLowest: c.background,
          surfaceContainerLow: c.surface,
          surfaceContainer: c.surface,
          surfaceContainerHigh: c.surfaceHigh,
          surfaceContainerHighest: c.surfaceHigh,
          outline: c.outline,
          outlineVariant: c.outline,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
    );

    // Gövde Inter, başlıklar ve sayılar Barlow Condensed.
    // (google_fonts'un hazır TextTheme fonksiyonları bu Flutter sürümündeki
    // TextTheme türüyle uyuşmuyor; stiller tek tek dönüştürülür.)
    final t = base.textTheme.apply(
      bodyColor: c.textPrimary,
      displayColor: c.textPrimary,
    );
    TextStyle inter(TextStyle? style) => GoogleFonts.inter(textStyle: style);
    TextStyle heading(TextStyle? style, FontWeight weight) {
      return GoogleFonts.barlowCondensed(
        textStyle: style,
        fontWeight: weight,
        fontFeatures: tabularFigures,
      );
    }

    final textTheme = t.copyWith(
      displayLarge: heading(t.displayLarge, FontWeight.w800),
      displayMedium: heading(t.displayMedium, FontWeight.w800),
      displaySmall: heading(t.displaySmall, FontWeight.w800),
      headlineLarge: heading(t.headlineLarge, FontWeight.w700),
      headlineMedium: heading(t.headlineMedium, FontWeight.w700),
      headlineSmall: heading(t.headlineSmall, FontWeight.w700),
      titleLarge: heading(t.titleLarge, FontWeight.w700),
      titleMedium: inter(t.titleMedium),
      titleSmall: inter(t.titleSmall),
      bodyLarge: inter(t.bodyLarge),
      bodyMedium: inter(t.bodyMedium),
      bodySmall: inter(t.bodySmall),
      labelLarge: inter(t.labelLarge),
      labelMedium: inter(t.labelMedium),
      labelSmall: inter(t.labelSmall),
    );

    final buttonText = condensed(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(buttonRadius),
    );
    OutlineInputBorder inputBorder([BorderSide side = BorderSide.none]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(inputRadius),
        borderSide: side,
      );
    }

    return base.copyWith(
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      textTheme: textTheme,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: condensed(fontSize: 28, color: c.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: c.outline),
        ),
      ),
      // Ana buton
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          minimumSize: const Size(64, buttonHeight),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      // İkincil buton
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surfaceHigh,
          foregroundColor: c.textPrimary,
          minimumSize: const Size(64, buttonHeight),
          side: BorderSide.none,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        extendedTextStyle: buttonText,
        shape: buttonShape,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.accent,
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? c.onAccent
                : c.textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => GoogleFonts.inter(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? c.accent
                : c.textMuted,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: c.accent,
        labelColor: c.accent,
        unselectedLabelColor: c.textMuted,
        dividerColor: c.outline,
        labelStyle: condensed(fontSize: 18),
        unselectedLabelStyle: condensed(fontSize: 18),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceHigh,
        border: inputBorder(),
        enabledBorder: inputBorder(),
        // Odaklanınca ince vurgu kenarlığı.
        focusedBorder: inputBorder(BorderSide(color: c.accent, width: 1.5)),
        errorBorder: inputBorder(BorderSide(color: c.red, width: 1.5)),
        focusedErrorBorder: inputBorder(BorderSide(color: c.red, width: 1.5)),
        labelStyle: TextStyle(color: c.textMuted),
        hintStyle: TextStyle(color: c.textMuted),
        prefixIconColor: c.textMuted,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceHigh,
        selectedColor: c.accent,
        checkmarkColor: c.onAccent,
        side: BorderSide(color: c.outline),
        shape: const StadiumBorder(),
        labelStyle: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
        ),
        secondaryLabelStyle: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
          color: c.onAccent,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: c.surfaceHigh,
          foregroundColor: c.textPrimary,
          selectedBackgroundColor: c.accent,
          selectedForegroundColor: c.onAccent,
          side: BorderSide(color: c.outline),
          shape: const StadiumBorder(),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? c.accent : null,
        ),
        checkColor: WidgetStatePropertyAll(c.onAccent),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceHigh,
        contentTextStyle: GoogleFonts.inter(color: c.textPrimary),
        actionTextColor: c.accent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(inputRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: c.textMuted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.outline, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
      // Sayfa geçişleri yatay eksende kayarak.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: _MotionAwareTransitions(
              SharedAxisPageTransitionsBuilder(
                transitionType: SharedAxisTransitionType.horizontal,
                fillColor: c.background,
              ),
            ),
        },
      ),
    );
  }
}

/// Telefonda animasyonlar kapatıldıysa sayfa geçişini atlar.
class _MotionAwareTransitions extends PageTransitionsBuilder {
  final PageTransitionsBuilder transitions;

  const _MotionAwareTransitions(this.transitions);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return transitions.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}
