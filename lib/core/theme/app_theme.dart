import 'package:material_ui/material_ui.dart';

/// Sayı hizalaması için `tabularFigures` içeren stil.
const TextStyle kMono = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: ['Consolas', 'Roboto Mono', 'Courier New'],
  fontFeatures: [FontFeature.tabularFigures()],
);

/// BetaKilit tasarım sistemi renk tokenları (`design_ref/betakilit_prototype.html` · `DESIGN.md`).
/// Koyu tema: **Koyu Arduvaz** (`#090C14` zemin, `#121723` kart, `#6366F1` indigo vurgu, `#10B981` zümrüt).
/// Açık tema: **Açık Seramik** (`#F2F5FA` zemin, `#FFFFFF` kart, `#4F46E5` indigo vurgu, `#059669` zümrüt).
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.scaffold,
    required this.splashBg,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.surfaceTrack,
    required this.surfaceOpaque,
    required this.borderSubtle,
    required this.borderStrong,
    required this.specular,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentBorder,
    required this.accentGlow,
    required this.statusSuccess,
    required this.successSoft,
    required this.successBorder,
    required this.statusWarn,
    required this.warnSoft,
    required this.warnBorder,
    required this.statusError,
    required this.errorSoft,
    required this.errorBorder,
    required this.textPrimary,
    required this.textBody,
    required this.textSecondary,
    required this.textMuted,
    required this.navBg,
    required this.navBorder,
    required this.heroGradStart,
    required this.heroGradMid,
    required this.heroGradEnd,
    required this.cardShadowColor,
    required this.isDark,
  });

  final Color scaffold;
  final Color splashBg;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color surfaceTrack;
  final Color surfaceOpaque;
  final Color borderSubtle;
  final Color borderStrong;
  final Color specular;

  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color accentBorder;
  final Color accentGlow;

  final Color statusSuccess;
  final Color successSoft;
  final Color successBorder;
  final Color statusWarn;
  final Color warnSoft;
  final Color warnBorder;
  final Color statusError;
  final Color errorSoft;
  final Color errorBorder;

  final Color textPrimary;
  final Color textBody;
  final Color textSecondary;
  final Color textMuted;
  final Color navBg;
  final Color navBorder;

  final Color heroGradStart;
  final Color heroGradMid;
  final Color heroGradEnd;
  final Color cardShadowColor;
  final bool isDark;

  // Mevcut ekranlarla tam uyumlu semantik takma adlar.
  Color get accentBlue => accent;
  Color get accentBlueLight => accent;
  Color get accentGreen => statusSuccess;
  Color get accentPurple => accent;
  Color get accentAmber => statusWarn;
  Color get accentOrange => statusWarn;
  Color get accentRed => statusError;
  Color get amberFill => warnSoft;

  List<BoxShadow> get cardShadows => isDark
      ? [
          BoxShadow(
            color: cardShadowColor,
            blurRadius: 30,
            spreadRadius: -12,
            offset: const Offset(0, 10),
          ),
        ]
      : [
          BoxShadow(
            color: cardShadowColor,
            blurRadius: 24,
            spreadRadius: -10,
            offset: const Offset(0, 8),
          ),
          const BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ];

  /// Koyu Arduvaz — `betakilit_prototype.html` `:root` değişkenlerinden birebir.
  static const darkTokens = AppColors(
    scaffold: Color(0xFF090C14),
    splashBg: Color(0xFF070A12),
    surfaceCard: Color(0xFF121723),
    surfaceElevated: Color(0xFF1B2233),
    surfaceTrack: Color(0xFF222B40),
    surfaceOpaque: Color(0xFF141A28),
    borderSubtle: Color(0x14FFFFFF), // rgba(255,255,255,0.08)
    borderStrong: Color(0x24FFFFFF), // rgba(255,255,255,0.14)
    specular: Color(0x1FFFFFFF), // rgba(255,255,255,0.12)
    accent: Color(0xFF6366F1),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0x266366F1), // rgba(99,102,241,0.15)
    accentBorder: Color(0x596366F1), // rgba(99,102,241,0.35)
    accentGlow: Color(0x526366F1), // rgba(99,102,241,0.32)
    statusSuccess: Color(0xFF10B981),
    successSoft: Color(0x2610B981), // rgba(16,185,129,0.15)
    successBorder: Color(0x5210B981), // rgba(16,185,129,0.32)
    statusWarn: Color(0xFFF59E0B),
    warnSoft: Color(0x24F59E0B), // rgba(245,158,11,0.14)
    warnBorder: Color(0x52F59E0B), // rgba(245,158,11,0.32)
    statusError: Color(0xFFF43F5E),
    errorSoft: Color(0x24F43F5E), // rgba(244,63,94,0.14)
    errorBorder: Color(0x4DF43F5E), // rgba(244,63,94,0.30)
    textPrimary: Color(0xFFF8FAFC),
    textBody: Color(0xFFCBD5E1),
    textSecondary: Color(0xFF8B97AD),
    textMuted: Color(0xFF64748B),
    navBg: Color(0xD10F1420), // rgba(15,20,32,0.82)
    navBorder: Color(0x24FFFFFF),
    heroGradStart: Color(0xFF1E1B4B),
    heroGradMid: Color(0xFF151C32),
    heroGradEnd: Color(0xFF0F172A),
    cardShadowColor: Color(0x8C000000),
    isDark: true,
  );

  /// Açık Seramik — `betakilit_prototype.html` `[data-theme="light"]` değişkenlerinden birebir.
  static const lightTokens = AppColors(
    scaffold: Color(0xFFF2F5FA),
    splashBg: Color(0xFF070A12),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF1F5F9),
    surfaceTrack: Color(0xFFE2E8F0),
    surfaceOpaque: Color(0xFFFFFFFF),
    borderSubtle: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    specular: Color(0xE6FFFFFF),
    accent: Color(0xFF4F46E5),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0x1A4F46E5), // rgba(79,70,229,0.10)
    accentBorder: Color(0x404F46E5), // rgba(79,70,229,0.25)
    accentGlow: Color(0x3D4F46E5), // rgba(79,70,229,0.24)
    statusSuccess: Color(0xFF059669),
    successSoft: Color(0x1A059669), // rgba(5,150,105,0.10)
    successBorder: Color(0x3D059669), // rgba(5,150,105,0.24)
    statusWarn: Color(0xFFD97706),
    warnSoft: Color(0x1AD97706), // rgba(217,119,6,0.10)
    warnBorder: Color(0x3DD97706), // rgba(217,119,6,0.24)
    statusError: Color(0xFFE11D48),
    errorSoft: Color(0x17E11D48), // rgba(225,29,72,0.09)
    errorBorder: Color(0x38E11D48), // rgba(225,29,72,0.22)
    textPrimary: Color(0xFF0F172A),
    textBody: Color(0xFF334155),
    textSecondary: Color(0xFF64748B),
    textMuted: Color(0xFF94A3B8),
    navBg: Color(0xDBFFFFFF), // rgba(255,255,255,0.86)
    navBorder: Color(0xFFCBD5E1),
    heroGradStart: Color(0xFF4338CA),
    heroGradMid: Color(0xFF3730A3),
    heroGradEnd: Color(0xFF1E1B4B),
    cardShadowColor: Color(0x140F172A),
    isDark: false,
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
    Color? splashBg,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? surfaceTrack,
    Color? surfaceOpaque,
    Color? borderSubtle,
    Color? borderStrong,
    Color? specular,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? accentBorder,
    Color? accentGlow,
    Color? statusSuccess,
    Color? successSoft,
    Color? successBorder,
    Color? statusWarn,
    Color? warnSoft,
    Color? warnBorder,
    Color? statusError,
    Color? errorSoft,
    Color? errorBorder,
    Color? textPrimary,
    Color? textBody,
    Color? textSecondary,
    Color? textMuted,
    Color? navBg,
    Color? navBorder,
    Color? heroGradStart,
    Color? heroGradMid,
    Color? heroGradEnd,
    Color? cardShadowColor,
    bool? isDark,
  }) {
    return AppColors(
      scaffold: scaffold ?? this.scaffold,
      splashBg: splashBg ?? this.splashBg,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceTrack: surfaceTrack ?? this.surfaceTrack,
      surfaceOpaque: surfaceOpaque ?? this.surfaceOpaque,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      specular: specular ?? this.specular,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentBorder: accentBorder ?? this.accentBorder,
      accentGlow: accentGlow ?? this.accentGlow,
      statusSuccess: statusSuccess ?? this.statusSuccess,
      successSoft: successSoft ?? this.successSoft,
      successBorder: successBorder ?? this.successBorder,
      statusWarn: statusWarn ?? this.statusWarn,
      warnSoft: warnSoft ?? this.warnSoft,
      warnBorder: warnBorder ?? this.warnBorder,
      statusError: statusError ?? this.statusError,
      errorSoft: errorSoft ?? this.errorSoft,
      errorBorder: errorBorder ?? this.errorBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textBody: textBody ?? this.textBody,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      navBg: navBg ?? this.navBg,
      navBorder: navBorder ?? this.navBorder,
      heroGradStart: heroGradStart ?? this.heroGradStart,
      heroGradMid: heroGradMid ?? this.heroGradMid,
      heroGradEnd: heroGradEnd ?? this.heroGradEnd,
      cardShadowColor: cardShadowColor ?? this.cardShadowColor,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      splashBg: Color.lerp(splashBg, other.splashBg, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceTrack: Color.lerp(surfaceTrack, other.surfaceTrack, t)!,
      surfaceOpaque: Color.lerp(surfaceOpaque, other.surfaceOpaque, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      specular: Color.lerp(specular, other.specular, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentBorder: Color.lerp(accentBorder, other.accentBorder, t)!,
      accentGlow: Color.lerp(accentGlow, other.accentGlow, t)!,
      statusSuccess: Color.lerp(statusSuccess, other.statusSuccess, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      successBorder: Color.lerp(successBorder, other.successBorder, t)!,
      statusWarn: Color.lerp(statusWarn, other.statusWarn, t)!,
      warnSoft: Color.lerp(warnSoft, other.warnSoft, t)!,
      warnBorder: Color.lerp(warnBorder, other.warnBorder, t)!,
      statusError: Color.lerp(statusError, other.statusError, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      errorBorder: Color.lerp(errorBorder, other.errorBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textBody: Color.lerp(textBody, other.textBody, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navBorder: Color.lerp(navBorder, other.navBorder, t)!,
      heroGradStart: Color.lerp(heroGradStart, other.heroGradStart, t)!,
      heroGradMid: Color.lerp(heroGradMid, other.heroGradMid, t)!,
      heroGradEnd: Color.lerp(heroGradEnd, other.heroGradEnd, t)!,
      cardShadowColor: Color.lerp(cardShadowColor, other.cardShadowColor, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const double cardRadius = 20.0;
  static const double heroCardRadius = 22.0;
  static const double appCardRadius = 18.0;
  static const double controlRadius = 14.0;
  static const double inputRadius = 15.0;
  static const double sheetRadius = 28.0;
  static const double navRadius = 22.0;
  static const double navIndicatorRadius = 16.0;

  static ThemeData dark() => _build(
        AppColors.darkTokens,
        const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF6366F1),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF10B981),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFF43F5E),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFF121723),
          onSurface: Color(0xFFF8FAFC),
          outline: Color(0x24FFFFFF),
          surfaceContainerHighest: Color(0xFF1B2233),
        ),
      );

  static ThemeData light() => _build(
        AppColors.lightTokens,
        const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF4F46E5),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF059669),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFE11D48),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF0F172A),
          outline: Color(0xFFE2E8F0),
          surfaceContainerHighest: Color(0xFFF1F5F9),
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
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        titleMedium: TextStyle(
          color: c.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          height: 1.35,
        ),
        bodyMedium: TextStyle(
          color: c.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: c.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
          height: 1.4,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.scaffold,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceOpaque,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: c.borderStrong),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF8FAFC),
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          side: BorderSide(color: c.statusSuccess.withValues(alpha: 0.45)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.surfaceElevated,
          disabledForegroundColor: c.textMuted,
          elevation: 0,
          shape: controlShape,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: c.surfaceElevated,
          elevation: 0,
          shape: controlShape,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: c.borderStrong),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceCard,
        hintStyle: TextStyle(color: c.textSecondary, fontSize: 13.5),
        labelStyle: TextStyle(color: c.textSecondary, fontSize: 13.5),
        prefixIconColor: c.textSecondary,
        suffixIconColor: c.textSecondary,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: c.statusError),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceCard,
        selectedColor: c.accent,
        labelStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        shape: const StadiumBorder(),
        side: BorderSide(color: c.borderSubtle),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.onAccent;
          return c.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accent;
          return c.surfaceElevated;
        }),
        trackOutlineColor: WidgetStatePropertyAll(c.borderStrong),
      ),
    );
  }
}

/// Anlamsal durum renkleri (tema tokenları üzerinden).
class StatusColors {
  StatusColors._();

  static Color ok(BuildContext c) => AppColors.of(c).statusSuccess;
  static Color warn(BuildContext c) => AppColors.of(c).statusWarn;
}

/// 1px yatay ince ayırıcı.
class HairlineDivider extends StatelessWidget {
  const HairlineDivider({super.key, this.indent = 0, this.endIndent = 0});

  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: indent,
      endIndent: endIndent,
      color: AppColors.of(context).borderSubtle,
    );
  }
}

/// En az `48dp` dokunma alanlı temiz liste satırı.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return body;
    return InkWell(onTap: onTap, child: body);
  }
}

/// Küçük anlamsal nokta ve kısa durum metni.
class StatusDot extends StatelessWidget {
  const StatusDot({
    super.key,
    required this.label,
    required this.color,
    this.mono = false,
  });

  final String label;
  final Color color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (mono ? kMono : const TextStyle()).copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Prototipteki renkli yumuşak ödül/durum rozeti (`.reward-chip`).
class RewardChip extends StatelessWidget {
  const RewardChip({
    super.key,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    this.mono = false,
  });

  factory RewardChip.emerald(BuildContext context, String label,
      {bool mono = false}) {
    final c = AppColors.of(context);
    return RewardChip(
      label: label,
      fg: c.statusSuccess,
      bg: c.successSoft,
      border: c.successBorder,
      mono: mono,
    );
  }

  factory RewardChip.indigo(BuildContext context, String label,
      {bool mono = false}) {
    final c = AppColors.of(context);
    return RewardChip(
      label: label,
      fg: c.accent,
      bg: c.accentSoft,
      border: c.accentBorder,
      mono: mono,
    );
  }

  factory RewardChip.amber(BuildContext context, String label,
      {bool mono = false}) {
    final c = AppColors.of(context);
    return RewardChip(
      label: label,
      fg: c.statusWarn,
      bg: c.warnSoft,
      border: c.warnBorder,
      mono: mono,
    );
  }

  factory RewardChip.muted(BuildContext context, String label,
      {bool mono = false}) {
    final c = AppColors.of(context);
    return RewardChip(
      label: label,
      fg: c.textSecondary,
      bg: c.surfaceElevated,
      border: c.borderSubtle,
      mono: mono,
    );
  }

  final String label;
  final Color fg;
  final Color bg;
  final Color border;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: (mono ? kMono : const TextStyle()).copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// Birincil gradyanlı aksiyon butonu (`.btn-primary` / `.btn-emerald`, min 48dp).
class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.emerald = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool emerald;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final enabled = !busy && onPressed != null;
    final colors = emerald
        ? const [Color(0xFF10B981), Color(0xFF059669)]
        : const [Color(0xFF6366F1), Color(0xFF4F46E5)];
    final glowColor =
        emerald ? const Color(0x6610B981) : c.accentGlow;

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          gradient: enabled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                )
              : null,
          color: enabled ? null : c.surfaceElevated,
          border: enabled
              ? Border.all(color: const Color(0x38FFFFFF), width: 0.75)
              : Border.all(color: c.borderSubtle),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: glowColor,
                    blurRadius: 24,
                    spreadRadius: -8,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: double.infinity,
                minHeight: 48,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Center(
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[
                              Icon(
                                icon,
                                size: 18,
                                color: enabled ? Colors.white : c.textMuted,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: enabled ? Colors.white : c.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Prototip derinliğine sahip yükseltilmiş kart (`.card`, `20dp`, ince kenarlık + gölge).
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor ?? c.surfaceCard,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? c.borderSubtle, width: 1),
        boxShadow: c.cardShadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(onTap: onTap, borderRadius: borderRadius, child: content),
      ),
    );
  }
}

/// Prototipteki üst çubuk bakiye kapsülü (`.balance-pill`, zümrüt parlayan nokta + `tabularFigures`).
class PointsPillBadge extends StatelessWidget {
  const PointsPillBadge({
    super.key,
    required this.points,
    this.unitLabel,
    this.onTap,
    this.tooltip,
  });

  final int points;
  final String? unitLabel;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final label = unitLabel == null ? '$points' : '$points $unitLabel';
    final radius = BorderRadius.circular(999);
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: radius,
        border: Border.all(color: c.borderStrong, width: 1),
        boxShadow: c.cardShadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c.statusSuccess,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: c.statusSuccess.withValues(alpha: 0.65),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: kMono.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return pill;
    return Tooltip(message: tooltip!, child: pill);
  }
}

/// Durum etiketi (yumuşak renkli kapsül).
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: c.isDark ? 0.15 : 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tint.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (mono ? kMono : const TextStyle()).copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tint,
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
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

/// Ana aksiyon butonu (`ActionButton` sarmalayıcısı).
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.emerald = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool emerald;

  @override
  Widget build(BuildContext context) {
    return ActionButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      busy: busy,
      emerald: emerald,
    );
  }
}
