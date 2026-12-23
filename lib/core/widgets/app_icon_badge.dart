import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../theme/app_theme.dart';

class _BadgeSpec {
  const _BadgeSpec(this.gradStart, this.gradEnd, this.icon);
  final Color gradStart;
  final Color gradEnd;
  final IconData icon;
}

/// Referans prototipteki (`betakilit_prototype.html`) squircle uygulama ikon rozeti.
/// İkon çözümleme önceliği:
/// 1. `iconBytes` (cihazdan Photo Picker ile seçilen kare görsel)
/// 2. `iconAssetPath` (`Image.asset`)
/// 3. Geçerli `https://` `iconUrl` (`Image.network`, `cacheWidth/Height: 192`, yükleme yüzeyi + hata yedeği)
/// 4. Yumuşak gradyanlı renkli baş harf / ikon rozeti yedeği
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.seedId,
    required this.categoryKey,
    this.iconIndex,
    this.colorIndex,
    this.iconUrl,
    this.iconAssetPath,
    this.iconBytes,
    this.size = 48,
    this.radius = 14,
  });

  factory AppIconBadge.fromListing(
    Listing listing, {
    double size = 48,
    double radius = 14,
  }) =>
      AppIconBadge(
        seedId: listing.id,
        categoryKey: listing.categoryKey,
        iconIndex: listing.iconIndex,
        colorIndex: listing.colorIndex,
        iconUrl: listing.iconUrl,
        iconAssetPath: listing.iconAssetPath,
        iconBytes: listing.iconBytes,
        size: size,
        radius: radius,
      );

  factory AppIconBadge.fromDiscoverItem(
    DiscoverItem item, {
    double size = 48,
    double radius = 14,
  }) =>
      AppIconBadge(
        seedId: item.id,
        categoryKey: item.categoryKey,
        iconIndex: item.iconIndex,
        colorIndex: item.colorIndex,
        iconUrl: item.iconUrl,
        iconAssetPath: item.iconAssetPath,
        iconBytes: item.iconBytes,
        size: size,
        radius: radius,
      );

  factory AppIconBadge.fromGroupMember(
    GroupMemberApp member, {
    double size = 34,
    double radius = 10,
  }) =>
      AppIconBadge(
        seedId: member.listingId,
        categoryKey: member.categoryKey,
        iconIndex: member.iconIndex,
        colorIndex: member.colorIndex,
        iconUrl: member.iconUrl,
        iconAssetPath: member.iconAssetPath,
        iconBytes: member.iconBytes,
        size: size,
        radius: radius,
      );

  /// Yalnızca geçerli `https://` ikon URL'lerini kabul eder.
  static bool isValidHttpsIconUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        !uri.host.contains(' ');
  }

  static const List<IconData> iconChoices = [
    Icons.apps_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.directions_run_rounded,
    Icons.extension_rounded,
    Icons.map_rounded,
    Icons.edit_note_rounded,
    Icons.timer_rounded,
    Icons.school_rounded,
  ];

  /// Uygulama ekleme seçicisi için prototip gradyan paleti.
  static const List<(Color, Color)> colorChoices = [
    (Color(0xFF3B82F6), Color(0xFF1D4ED8)),
    (Color(0xFF10B981), Color(0xFF047857)),
    (Color(0xFFF59E0B), Color(0xFFD97706)),
    (Color(0xFF6366F1), Color(0xFF4338CA)),
    (Color(0xFFF97316), Color(0xFFC2410C)),
    (Color(0xFF475569), Color(0xFF1E293B)),
    (Color(0xFFEC4899), Color(0xFFBE185D)),
    (Color(0xFF06B6D4), Color(0xFF0E7490)),
  ];

  final String seedId;
  final String categoryKey;
  final int? iconIndex;
  final int? colorIndex;
  final String? iconUrl;
  final String? iconAssetPath;
  final Uint8List? iconBytes;
  final double size;
  final double radius;

  static const Map<String, _BadgeSpec> _byId = {
    'd1': _BadgeSpec(
      Color(0xFF3B82F6),
      Color(0xFF1D4ED8),
      Icons.task_alt_rounded,
    ),
    'd2': _BadgeSpec(
      Color(0xFFF59E0B),
      Color(0xFFD97706),
      Icons.lightbulb_outline_rounded,
    ),
    'd3': _BadgeSpec(
      Color(0xFF10B981),
      Color(0xFF047857),
      Icons.calculate_rounded,
    ),
    'd4': _BadgeSpec(
      Color(0xFF6366F1),
      Color(0xFF4338CA),
      Icons.folder_rounded,
    ),
    'd5': _BadgeSpec(
      Color(0xFF475569),
      Color(0xFF1E293B),
      Icons.menu_book_rounded,
    ),
    'd6': _BadgeSpec(
      Color(0xFFF97316),
      Color(0xFFC2410C),
      Icons.play_circle_fill_rounded,
    ),
    'l1': _BadgeSpec(
      Color(0xFF10B981),
      Color(0xFF047857),
      Icons.account_balance_wallet_rounded,
    ),
    'l2': _BadgeSpec(
      Color(0xFFF97316),
      Color(0xFFC2410C),
      Icons.directions_run_rounded,
    ),
    'l3': _BadgeSpec(
      Color(0xFF8B5CF6),
      Color(0xFF6D28D9),
      Icons.extension_rounded,
    ),
    'l4': _BadgeSpec(
      Color(0xFF06B6D4),
      Color(0xFF0E7490),
      Icons.map_rounded,
    ),
    'l5': _BadgeSpec(
      Color(0xFFF43F5E),
      Color(0xFFBE123C),
      Icons.picture_as_pdf_rounded,
    ),
    'l6': _BadgeSpec(
      Color(0xFF3B82F6),
      Color(0xFF1D4ED8),
      Icons.cloud_rounded,
    ),
    'l7': _BadgeSpec(
      Color(0xFF6366F1),
      Color(0xFF4338CA),
      Icons.timer_rounded,
    ),
    'l8': _BadgeSpec(
      Color(0xFFF59E0B),
      Color(0xFFD97706),
      Icons.receipt_long_rounded,
    ),
    'own-1': _BadgeSpec(
      Color(0xFF10B981),
      Color(0xFF059669),
      Icons.edit_note_rounded,
    ),
  };

  _BadgeSpec _resolve() {
    if (iconIndex != null || colorIndex != null) {
      final (s, e) =
          colorChoices[(colorIndex ?? 0).clamp(0, colorChoices.length - 1)];
      final icon =
          iconChoices[(iconIndex ?? 0).clamp(0, iconChoices.length - 1)];
      return _BadgeSpec(s, e, icon);
    }
    final direct = _byId[seedId];
    if (direct != null) return direct;
    switch (categoryKey) {
      case 'cat.finance':
        return _byId['l1']!;
      case 'cat.health':
        return _byId['l2']!;
      case 'cat.games':
        return _byId['l3']!;
      case 'cat.travel':
        return _byId['l4']!;
      case 'cat.productivity':
        return _byId['d1']!;
      case 'cat.education':
        return _byId['d5']!;
      default:
        final idx =
            seedId.codeUnits.fold<int>(0, (a, b) => a + b) % colorChoices.length;
        final (s, e) = colorChoices[idx];
        return _BadgeSpec(s, e, Icons.apps_rounded);
    }
  }

  Widget _buildFallback(_BadgeSpec spec) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.gradStart, spec.gradEnd],
        ),
      ),
      child: Center(
        child: Icon(
          spec.icon,
          color: Colors.white,
          size: size * 0.48,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _resolve();
    final c = AppColors.of(context);
    final isCompact = size <= 36;
    final borderRadius = BorderRadius.circular(radius);
    final fallback = _buildFallback(spec);

    Widget content;
    final cleanAsset = iconAssetPath?.trim() ?? '';
    final cleanUrl = iconUrl?.trim() ?? '';

    if (iconBytes != null && iconBytes!.isNotEmpty) {
      content = Image.memory(
        iconBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: 192,
        cacheHeight: 192,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
    } else if (cleanAsset.isNotEmpty) {
      content = Image.asset(
        cleanAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: 192,
        cacheHeight: 192,
        errorBuilder: (_, _, _) => fallback,
      );
    } else if (isValidHttpsIconUrl(cleanUrl)) {
      content = Image.network(
        cleanUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: 192,
        cacheHeight: 192,
        loadingBuilder: (_, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return ColoredBox(
            color: c.surfaceElevated,
            child: Center(
              child: Icon(
                spec.icon,
                color: c.textMuted.withValues(alpha: 0.45),
                size: size * 0.42,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      content = fallback;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: const Color(0x66000000),
            blurRadius: isCompact ? 10 : 18,
            spreadRadius: isCompact ? -4 : -8,
            offset: Offset(0, isCompact ? 4 : 8),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(
          color: const Color(0x42FFFFFF),
          width: 0.75,
        ),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: content,
      ),
    );
  }
}
