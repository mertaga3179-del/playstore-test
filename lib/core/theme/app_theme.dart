import 'package:material_ui/material_ui.dart';

/// Sayı hizalaması için `tabularFigures` içeren monospace stil.
const TextStyle kMono = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: ['Consolas', 'Roboto Mono', 'Courier New'],
  fontFeatures: [FontFeature.tabularFigures()],
);

/// BetaKilit doğal Android tasarım sistemi renk tokenları (`DESIGN.md`).
/// Koyu tema varsayılanı: nötr `#121212` zemin, `#1A1A1A` yüzey, `#2A2A2A` ayırıcı
/// ve tek ana vurgu `#22C55E` (açık temada `#15803D`).
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.scaffold,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.borderSubtle,
    required this.accent,
    required this.onAccent,
    required this.statusSuccess,
    required this.statusWarn,
    required this.statusError,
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

  /// Uygulamanın tek birincil vurgu rengi (koyu: `#22C55E`, açık: `#15803D`).
  final Color accent;
  final Color onAccent;

  /// Yalnızca küçük nokta, ince ikon veya kısa durum yazısında kullanılan anlamsal renkler.
  final Color statusSuccess;
  final Color statusWarn;
  final Color statusError;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color navBg;
  final Color navBorder;

  // Mevcut ekranların renkleri tek sakin palete yönlendirmesi için uyumlu takma adlar.
  Color get accentBlue => accent;
  Color get accentBlueLight => accent;
  Color get accentGreen => statusSuccess;
  Color get accentPurple => accent;
  Color get accentAmber => statusWarn;
  Color get accentOrange => statusWarn;
  Color get accentRed => statusError;
  Color get amberFill => surfaceElevated;

  static const darkTokens = AppColors(
    scaffold: Color(0xFF121212),
    surfaceCard: Color(0xFF1A1A1A),
    surfaceElevated: Color(0xFF222222),
    borderSubtle: Color(0xFF2A2A2A),
    accent: Color(0xFF22C55E),
    onAccent: Color(0xFF071D0F),
    statusSuccess: Color(0xFF22C55E),
    statusWarn: Color(0xFFEAB308),
    statusError: Color(0xFFF87171),
    textPrimary: Color(0xFFEDEDED),
    textSecondary: Color(0xFF9E9E9E),
    textMuted: Color(0xFF6E6E6E),
    navBg: Color(0xFF141414),
    navBorder: Color(0xFF262626),
  );

  static const lightTokens = AppColors(
    scaffold: Color(0xFFF7F7F5),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEFEFEA),
    borderSubtle: Color(0xFFE6E6E2),
    accent: Color(0xFF15803D),
    onAccent: Color(0xFFFFFFFF),
    statusSuccess: Color(0xFF15803D),
    statusWarn: Color(0xFFB45309),
    statusError: Color(0xFFDC2626),
    textPrimary: Color(0xFF161614),
    textSecondary: Color(0xFF5F5F5B),
    textMuted: Color(0xFF8A8A84),
    navBg: Color(0xFFFFFFFF),
    navBorder: Color(0xFFE6E6E2),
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
    Color? accent,
    Color? onAccent,
    Color? statusSuccess,
    Color? statusWarn,
    Color? statusError,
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
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      statusSuccess: statusSuccess ?? this.statusSuccess,
      statusWarn: statusWarn ?? this.statusWarn,
      statusError: statusError ?? this.statusError,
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
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      statusSuccess: Color.lerp(statusSuccess, other.statusSuccess, t)!,
      statusWarn: Color.lerp(statusWarn, other.statusWarn, t)!,
      statusError: Color.lerp(statusError, other.statusError, t)!,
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

  static const double cardRadius = 14.0;
  static const double controlRadius = 12.0;
  static const double inputRadius = 12.0;

  static ThemeData dark() => _build(
        AppColors.darkTokens,
        const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF22C55E),
          onPrimary: Color(0xFF071D0F),
          secondary: Color(0xFF9E9E9E),
          onSecondary: Color(0xFF121212),
          error: Color(0xFFF87171),
          onError: Color(0xFF2B0B0B),
          surface: Color(0xFF1A1A1A),
          onSurface: Color(0xFFEDEDED),
          outline: Color(0xFF2A2A2A),
          surfaceContainerHighest: Color(0xFF222222),
        ),
      );

  static ThemeData light() => _build(
        AppColors.lightTokens,
        const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF15803D),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFF5F5F5B),
          onSecondary: Color(0xFFFFFFFF),
          error: Color(0xFFDC2626),
          onError: Color(0xFFFFFFFF),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF161614),
          outline: Color(0xFFE6E6E2),
          surfaceContainerHighest: Color(0xFFEFEFEA),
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
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          height: 1.25,
        ),
        titleMedium: TextStyle(
          color: c.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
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
          fontSize: 13,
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
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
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
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.surfaceElevated,
          disabledForegroundColor: c.textMuted,
          elevation: 0,
          shape: controlShape,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: Colors.transparent,
          elevation: 0,
          shape: controlShape,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: c.borderSubtle),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          minimumSize: const Size(48, 48),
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
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: c.statusError),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return c.accent.withValues(alpha: 0.14);
            }
            return c.surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return c.accent;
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
        backgroundColor: c.surfaceElevated,
        selectedColor: c.accent.withValues(alpha: 0.16),
        labelStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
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
        trackOutlineColor: WidgetStatePropertyAll(c.borderSubtle),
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

/// 1px yatay ince ayırıcı (kutu-içinde-kutu yerine temiz satır ayrımı).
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

/// Çerçevesiz, ferah, en az `48dp` dokunma alanlı doğal Android liste satırı.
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
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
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
                        fontSize: 13,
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

/// Küçük anlamsal nokta ve kısa durum metni (tüm kartı boyamak yerine sakin gösterge).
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
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Sakin birincil aksiyon butonu (en az 50dp, yüksek kontrastlı tek vurgu).
class ActionButton extends StatelessWidget {
  const ActionButton({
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
    final c = AppColors.of(context);
    final style = FilledButton.styleFrom(
      backgroundColor: c.accent,
      foregroundColor: c.onAccent,
      minimumSize: const Size(double.infinity, 50),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      ),
    );
    if (busy) {
      return FilledButton(
        onPressed: null,
        style: style,
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent),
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

/// Sakin nötr yüzey konteyneri (ağır kenarlık yığını olmadan temiz gruplama).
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
        side: borderColor != null
            ? BorderSide(color: borderColor!, width: 1)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(onTap: onTap, borderRadius: borderRadius, child: content),
    );
  }
}

/// Üst çubukta sade tek noktalı bakiye göstergesi (`0 Puan` / `45 Puan`).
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
    final radius = BorderRadius.circular(10);
    final pill = Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: c.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: kMono.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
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

/// Sakin durum etiketi (`StatusDot` tabanlı: neon arka plan boyaması yok).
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
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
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
                fontWeight: FontWeight.w600,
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
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.15,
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
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return ActionButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      busy: busy,
    );
  }
}
