import 'package:material_ui/material_ui.dart';

/// Sayı hizalaması için `tabularFigures` içeren monospace stil.
const TextStyle kMono = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: ['Consolas', 'Roboto Mono', 'Courier New'],
  fontFeatures: [FontFeature.tabularFigures()],
);

/// BetaKilit tasarım sistemi renk tokenları.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.scaffold,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.borderSubtle,
    required this.accentBlue,
    required this.accentBlueLight,
    required this.accentAmber,
    required this.amberFill,
    required this.accentGreen,
    required this.accentOrange,
    required this.accentPurple,
    required this.accentRed,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.navBg,
    required this.navBorder,
  });

  final Color scaffold;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color borderSubtle;
  final Color accentBlue;
  final Color accentBlueLight;
  final Color accentAmber;
  final Color amberFill;
  final Color accentGreen;
  final Color accentOrange;
  final Color accentPurple;
  final Color accentRed;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color navBg;
  final Color navBorder;

  static const darkTokens = AppColors(
    scaffold: Color(0xFF0D1117),
    surfaceCard: Color(0xFF161B22),
    surfaceElevated: Color(0xFF1E2530),
    borderSubtle: Color(0xFF283141),
    accentBlue: Color(0xFF3B82F6),
    accentBlueLight: Color(0xFF60A5FA),
    accentAmber: Color(0xFFF59E0B),
    amberFill: Color(0xFF2A2111),
    accentGreen: Color(0xFF10B981),
    accentOrange: Color(0xFFF97316),
    accentPurple: Color(0xFF8B5CF6),
    accentRed: Color(0xFFEF4444),
    textPrimary: Color(0xFFF3F6FA),
    textSecondary: Color(0xFF9AA4B2),
    textMuted: Color(0xFF6B7685),
    navBg: Color(0xFF11161F),
    navBorder: Color(0xFF232B38),
  );

  static const lightTokens = AppColors(
    scaffold: Color(0xFFF4F6FA),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEEF2F7),
    borderSubtle: Color(0xFFE2E8F0),
    accentBlue: Color(0xFF3B82F6),
    accentBlueLight: Color(0xFF2563EB),
    accentAmber: Color(0xFFD97706),
    amberFill: Color(0xFFFEF3C7),
    accentGreen: Color(0xFF10B981),
    accentOrange: Color(0xFFF97316),
    accentPurple: Color(0xFF8B5CF6),
    accentRed: Color(0xFFEF4444),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    navBg: Color(0xFFFFFFFF),
    navBorder: Color(0xFFE2E8F0),
  );

  static AppColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark
        ? darkTokens
        : lightTokens;
  }

  @override
  AppColors copyWith({
    Color? scaffold,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? borderSubtle,
    Color? accentBlue,
    Color? accentBlueLight,
    Color? accentAmber,
    Color? amberFill,
    Color? accentGreen,
    Color? accentOrange,
    Color? accentPurple,
    Color? accentRed,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? navBg,
    Color? navBorder,
  }) {
    return AppColors(
      scaffold: scaffold ?? this.scaffold,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      accentBlue: accentBlue ?? this.accentBlue,
      accentBlueLight: accentBlueLight ?? this.accentBlueLight,
      accentAmber: accentAmber ?? this.accentAmber,
      amberFill: amberFill ?? this.amberFill,
      accentGreen: accentGreen ?? this.accentGreen,
      accentOrange: accentOrange ?? this.accentOrange,
      accentPurple: accentPurple ?? this.accentPurple,
      accentRed: accentRed ?? this.accentRed,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      navBg: navBg ?? this.navBg,
      navBorder: navBorder ?? this.navBorder,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      accentBlueLight: Color.lerp(accentBlueLight, other.accentBlueLight, t)!,
      accentAmber: Color.lerp(accentAmber, other.accentAmber, t)!,
      amberFill: Color.lerp(amberFill, other.amberFill, t)!,
      accentGreen: Color.lerp(accentGreen, other.accentGreen, t)!,
      accentOrange: Color.lerp(accentOrange, other.accentOrange, t)!,
      accentPurple: Color.lerp(accentPurple, other.accentPurple, t)!,
      accentRed: Color.lerp(accentRed, other.accentRed, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navBorder: Color.lerp(navBorder, other.navBorder, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const double cardRadius = 16.0;
  static const double controlRadius = 14.0;
  static const double inputRadius = 12.0;

  static ThemeData dark() => _build(
        AppColors.darkTokens,
        const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF3B82F6),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF9AA4B2),
          onSecondary: Color(0xFF0D1117),
          error: Color(0xFFEF4444),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFF161B22),
          onSurface: Color(0xFFF3F6FA),
          outline: Color(0xFF283141),
          surfaceContainerHighest: Color(0xFF1E2530),
        ),
      );

  static ThemeData light() => _build(
        AppColors.lightTokens,
        const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF3B82F6),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF475569),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFEF4444),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF0F172A),
          outline: Color(0xFFE2E8F0),
          surfaceContainerHighest: Color(0xFFEEF2F7),
        ),
      );

  static ThemeData _build(AppColors c, ColorScheme cs) {
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(controlRadius),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(inputRadius),
      borderSide: BorderSide(color: c.borderSubtle),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: c.scaffold,
      dividerColor: c.borderSubtle,
      extensions: [c],
      textTheme: TextTheme(
        titleLarge: TextStyle(
          color: c.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: c.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
        bodyMedium: TextStyle(
          color: c.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: TextStyle(
          color: c.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.scaffold,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: c.borderSubtle),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surfaceElevated,
        contentTextStyle: TextStyle(color: c.textPrimary, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          side: BorderSide(color: c.borderSubtle),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accentBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: c.surfaceElevated,
          disabledForegroundColor: c.textMuted,
          elevation: 0,
          shape: controlShape,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: c.surfaceCard,
          elevation: 0,
          shape: controlShape,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: c.borderSubtle),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accentBlueLight,
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceElevated,
        hintStyle: TextStyle(color: c.textMuted, fontSize: 14),
        labelStyle: TextStyle(color: c.textSecondary, fontSize: 14),
        prefixIconColor: c.textSecondary,
        suffixIconColor: c.textSecondary,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: c.accentBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: c.accentRed),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return c.accentBlue.withValues(alpha: 0.18);
            }
            return c.surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return c.accentBlueLight;
            }
            return c.textSecondary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: c.borderSubtle)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(inputRadius),
            ),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceCard,
        selectedColor: c.accentBlue.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        side: BorderSide(color: c.borderSubtle),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return c.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accentBlue;
          return c.surfaceElevated;
        }),
        trackOutlineColor: WidgetStatePropertyAll(c.borderSubtle),
      ),
    );
  }
}

/// Anlamsal durum renkleri (tema tokenları üzerinden).
class StatusColors {
  StatusColors._();

  static Color ok(BuildContext c) => AppColors.of(c).accentGreen;
  static Color warn(BuildContext c) => AppColors.of(c).accentAmber;
}

/// Yumuşak kenarlıklı, gölgesiz modern kart (`16dp` köşe).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.backgroundColor,
    this.radius = AppTheme.cardRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final borderRadius = BorderRadius.circular(radius);
    final content = Padding(padding: padding, child: child);
    return Material(
      color: backgroundColor ?? c.surfaceCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(color: borderColor ?? c.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(onTap: onTap, borderRadius: borderRadius, child: content),
    );
  }
}

/// Tıklanabilir altın puan rozeti pill.
class PointsPillBadge extends StatelessWidget {
  const PointsPillBadge({
    super.key,
    required this.points,
    this.onTap,
    this.tooltip,
  });

  final int points;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(999);
    final pill = Material(
      color: c.amberFill,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: c.accentAmber.withValues(alpha: 0.65)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.stars_rounded, size: 17, color: c.accentAmber),
              const SizedBox(width: 6),
              Text(
                '$points',
                style: kMono.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: c.accentAmber,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (tooltip == null) return pill;
    return Tooltip(message: tooltip!, child: pill);
  }
}

/// Yumuşak dolgulu durum / bilgi rozeti.
class StatusPill extends StatelessWidget {
  const StatusPill(
    this.text, {
    super.key,
    this.color,
    this.mono = false,
  });

  final String text;
  final Color? color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tint = color ?? c.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        border: Border.all(color: tint.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: (mono ? kMono : const TextStyle()).copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tint,
        ),
      ),
    );
  }
}

/// Bölüm başlığı (opsiyonel sağ aksiyon ile).
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.text, {
    super.key,
    this.trailing,
  });

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: c.textSecondary,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Ana aksiyon butonu (`#3B82F6`, `52dp` yükseklik, `14dp` köşe).
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(double.infinity, 52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      ),
    );
    if (busy) {
      return FilledButton(
        onPressed: null,
        style: style,
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        ),
      );
    }
    if (icon != null) {
      return FilledButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: style,
      child: Text(label),
    );
  }
}
