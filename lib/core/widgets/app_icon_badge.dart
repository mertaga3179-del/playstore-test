import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';

class _BadgeSpec {
  const _BadgeSpec(this.bg, this.fg, this.icon);
  final Color bg;
  final Color fg;
  final IconData icon;
}

/// Yumuşak düz tonlu, neon gradyan içermeyen sade uygulama ikon rozeti.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.seedId,
    required this.categoryKey,
    this.iconIndex,
    this.colorIndex,
    this.size = 48,
    this.radius = 12,
  });

  factory AppIconBadge.fromListing(
    Listing listing, {
    double size = 48,
    double radius = 12,
  }) =>
      AppIconBadge(
        seedId: listing.id,
        categoryKey: listing.categoryKey,
        iconIndex: listing.iconIndex,
        colorIndex: listing.colorIndex,
        size: size,
        radius: radius,
      );

  factory AppIconBadge.fromDiscoverItem(
    DiscoverItem item, {
    double size = 48,
    double radius = 12,
  }) =>
      AppIconBadge(
        seedId: item.id,
        categoryKey: item.categoryKey,
        iconIndex: item.iconIndex,
        colorIndex: item.colorIndex,
        size: size,
        radius: radius,
      );

  factory AppIconBadge.fromGroupMember(
    GroupMemberApp member, {
    double size = 44,
    double radius = 12,
  }) =>
      AppIconBadge(
        seedId: member.listingId,
        categoryKey: member.categoryKey,
        iconIndex: member.iconIndex,
        colorIndex: member.colorIndex,
        size: size,
        radius: radius,
      );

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

  /// Uygulama ekleme seçicisi için sakin, dengeli düz ton paleti.
  static const List<(Color, Color)> colorChoices = [
    (Color(0xFF1E3A2F), Color(0xFF4ADE80)),
    (Color(0xFF1F2D3D), Color(0xFF60A5FA)),
    (Color(0xFF3A2720), Color(0xFFFB923C)),
    (Color(0xFF2E243B), Color(0xFFA78BFA)),
    (Color(0xFF1C353B), Color(0xFF22D3EE)),
    (Color(0xFF382F1D), Color(0xFFFBBF24)),
    (Color(0xFF3A222D), Color(0xFFF472B6)),
    (Color(0xFF262B3D), Color(0xFF818CF8)),
  ];

  final String seedId;
  final String categoryKey;
  final int? iconIndex;
  final int? colorIndex;
  final double size;
  final double radius;

  static const Map<String, _BadgeSpec> _byId = {
    'l1': _BadgeSpec(
      Color(0xFF1E3A2F),
      Color(0xFF4ADE80),
      Icons.account_balance_wallet_rounded,
    ),
    'd1': _BadgeSpec(
      Color(0xFF1E3A2F),
      Color(0xFF4ADE80),
      Icons.account_balance_wallet_rounded,
    ),
    'l2': _BadgeSpec(
      Color(0xFF3A2720),
      Color(0xFFFB923C),
      Icons.directions_run_rounded,
    ),
    'd2': _BadgeSpec(
      Color(0xFF3A2720),
      Color(0xFFFB923C),
      Icons.directions_run_rounded,
    ),
    'l3': _BadgeSpec(
      Color(0xFF2E243B),
      Color(0xFFA78BFA),
      Icons.extension_rounded,
    ),
    'd3': _BadgeSpec(
      Color(0xFF2E243B),
      Color(0xFFA78BFA),
      Icons.extension_rounded,
    ),
    'l4': _BadgeSpec(
      Color(0xFF1C353B),
      Color(0xFF22D3EE),
      Icons.map_rounded,
    ),
    'd4': _BadgeSpec(
      Color(0xFF1C353B),
      Color(0xFF22D3EE),
      Icons.map_rounded,
    ),
    'l5': _BadgeSpec(
      Color(0xFF3B2424),
      Color(0xFFF87171),
      Icons.picture_as_pdf_rounded,
    ),
    'l6': _BadgeSpec(
      Color(0xFF1F2D3D),
      Color(0xFF60A5FA),
      Icons.cloud_rounded,
    ),
    'l7': _BadgeSpec(
      Color(0xFF262B3D),
      Color(0xFF818CF8),
      Icons.timer_rounded,
    ),
    'd5': _BadgeSpec(
      Color(0xFF262B3D),
      Color(0xFF818CF8),
      Icons.timer_rounded,
    ),
    'l8': _BadgeSpec(
      Color(0xFF382F1D),
      Color(0xFFFBBF24),
      Icons.receipt_long_rounded,
    ),
    'd6': _BadgeSpec(
      Color(0xFF382F1D),
      Color(0xFFFBBF24),
      Icons.receipt_long_rounded,
    ),
    'own-1': _BadgeSpec(
      Color(0xFF1E3A2F),
      Color(0xFF4ADE80),
      Icons.edit_note_rounded,
    ),
  };

  _BadgeSpec _resolve() {
    if (iconIndex != null || colorIndex != null) {
      final (bg, fg) =
          colorChoices[(colorIndex ?? 0).clamp(0, colorChoices.length - 1)];
      final icon =
          iconChoices[(iconIndex ?? 0).clamp(0, iconChoices.length - 1)];
      return _BadgeSpec(bg, fg, icon);
    }
    final direct = _byId[seedId];
    if (direct != null) return direct;
    switch (categoryKey) {
      case 'cat.finance':
        return _byId['d1']!;
      case 'cat.health':
        return _byId['d2']!;
      case 'cat.games':
        return _byId['d3']!;
      case 'cat.travel':
        return _byId['d4']!;
      case 'cat.productivity':
        return _byId['d5']!;
      case 'cat.education':
        return const _BadgeSpec(
          Color(0xFF262B3D),
          Color(0xFF818CF8),
          Icons.school_rounded,
        );
      default:
        final idx =
            seedId.codeUnits.fold<int>(0, (a, b) => a + b) % colorChoices.length;
        final (bg, fg) = colorChoices[idx];
        return _BadgeSpec(bg, fg, Icons.apps_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = _resolve();
    final isLight = Theme.of(context).brightness == Brightness.light;
    final bgColor = isLight ? spec.fg.withValues(alpha: 0.14) : spec.bg;
    final iconColor = isLight ? spec.bg : spec.fg;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        spec.icon,
        color: iconColor,
        size: size * 0.48,
      ),
    );
  }
}
