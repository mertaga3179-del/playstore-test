import 'package:material_ui/material_ui.dart';

/// Sade, tek vurgulu, düz yüzeyli tema. Gradyan ve gölge yok.
class AppTheme {
  AppTheme._();

  static const _radius = 4.0;

  static ThemeData light() => _build(
        const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF15181C),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF3C4650),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFB3261E),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF15181C),
          outline: Color(0xFFD5D8DB),
          surfaceContainerHighest: Color(0xFFEFF1F2),
        ),
        const Color(0xFFF6F7F8),
      );

  static ThemeData dark() => _build(
        const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFFE8EAEB),
          onPrimary: Color(0xFF111315),
          secondary: Color(0xFFB4BBC1),
          onSecondary: Color(0xFF111315),
          error: Color(0xFFFF8A80),
          onError: Color(0xFF111315),
          surface: Color(0xFF1A1D20),
          onSurface: Color(0xFFE8EAEB),
          outline: Color(0xFF353A3F),
          surfaceContainerHighest: Color(0xFF262A2E),
        ),
        const Color(0xFF111315),
      );

  static ThemeData _build(ColorScheme cs, Color bg) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_radius),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_radius),
      borderSide: BorderSide(color: cs.outline),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: bg,
      dividerColor: cs.outline,
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: cs.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surface,
        elevation: 0,
        indicatorColor: cs.surfaceContainerHighest,
        indicatorShape: shape,
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: shape,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: shape,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: cs.outline),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: cs.primary, width: 1.5),
        ),
        isDense: true,
      ),
      chipTheme: ChipThemeData(
        shape: shape,
        side: BorderSide(color: cs.outline),
      ),
    );
  }
}

/// Anlamsal durum renkleri (tema parlaklığına göre).
class StatusColors {
  StatusColors._();

  static Color ok(BuildContext c) => Theme.of(c).brightness == Brightness.dark
      ? const Color(0xFF5FCB9B)
      : const Color(0xFF1B7F5B);

  static Color warn(BuildContext c) => Theme.of(c).brightness == Brightness.dark
      ? const Color(0xFFF0B45A)
      : const Color(0xFF9A5B00);
}

const TextStyle kMono = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: ['Consolas', 'Roboto Mono', 'Courier New'],
  fontFeatures: [FontFeature.tabularFigures()],
);
