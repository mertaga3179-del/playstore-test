import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';

class _BadgeSpec {
  const _BadgeSpec(this.start, this.end, this.icon);
  final Color start;
  final Color end;
  final IconData icon;
}

/// Uygulama kimliği veya kategorisine göre deterministik, modern gradyanlı ikon rozeti.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.seedId,
    required this.categoryKey,
    this.iconIndex,
    this.colorIndex,
    this.size = 52,
    this.radius = 14,
  });

  factory AppIconBadge.fromListing(
    Listing listing, {
    double size = 52,
    double radius = 14,
  }) =>
      AppIconBadge(
        seedId: listing.id,
        categoryKey: listing.categoryKey,
        iconIndex: listing.iconIndex,
        colorIndex: listing.colorIndex,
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

  static const List<(Color, Color)> colorChoices = [
    (Color(0xFF3B82F6), Color(0xFF1D4ED8)),
    (Color(0xFF10B981), Color(0xFF047857)),
    (Color(0xFFF97316), Color(0xFFDC2626)),
    (Color(0xFF8B5CF6), Color(0xFF6D28D9)),
    (Color(0xFF06B6D4), Color(0xFF0369A1)),
    (Color(0xFFF59E0B), Color(0xFFB45309)),
    (Color(0xFFEC4899), Color(0xFFBE185D)),
    (Color(0xFF6366F1), Color(0xFF4338CA)),
  ];

  final String seedId;
  final String categoryKey;
  final int? iconIndex;
  final int? colorIndex;
  final double size;
  final double radius;

  static const Map<String, _BadgeSpec> _byListing = {
    'l1': _BadgeSpec(
      Color(0xFF10B981),
      Color(0xFF047857),
      Icons.account_balance_wallet_rounded,
    ),
    'l2': _BadgeSpec(
      Color(0xFFF97316),
      Color(0xFFDC2626),
      Icons.directions_run_rounded,
    ),
    'l3': _BadgeSpec(
      Color(0xFF8B5CF6),
      Color(0xFF6D28D9),
      Icons.extension_rounded,
    ),
    'l4': _BadgeSpec(
      Color(0xFF06B6D4),
      Color(0xFF0369A1),
      Icons.map_rounded,
    ),
    'l5': _BadgeSpec(
      Color(0xFFEF4444),
      Color(0xFF991B1B),
      Icons.picture_as_pdf_rounded,
    ),
    'l6': _BadgeSpec(
      Color(0xFF38BDF8),
      Color(0xFF2563EB),
      Icons.cloud_rounded,
    ),
    'l7': _BadgeSpec(
      Color(0xFF6366F1),
      Color(0xFF4338CA),
      Icons.timer_rounded,
    ),
    'l8': _BadgeSpec(
      Color(0xFFF59E0B),
      Color(0xFFB45309),
      Icons.receipt_long_rounded,
    ),
    'own-1': _BadgeSpec(
      Color(0xFF3B82F6),
      Color(0xFF1D4ED8),
      Icons.edit_note_rounded,
    ),
  };

  static const List<_BadgeSpec> _byCategoryPalette = [
    _BadgeSpec(Color(0xFF3B82F6), Color(0xFF1D4ED8), Icons.apps_rounded),
    _BadgeSpec(Color(0xFF10B981), Color(0xFF047857), Icons.savings_rounded),
    _BadgeSpec(Color(0xFFF97316), Color(0xFFDC2626), Icons.favorite_rounded),
    _BadgeSpec(Color(0xFF8B5CF6), Color(0xFF6D28D9), Icons.sports_esports_rounded),
    _BadgeSpec(Color(0xFF06B6D4), Color(0xFF0369A1), Icons.explore_rounded),
    _BadgeSpec(Color(0xFFF59E0B), Color(0xFFB45309), Icons.bolt_rounded),
  ];

  _BadgeSpec _resolve() {
    if (iconIndex != null || colorIndex != null) {
      final (start, end) = colorChoices[
          (colorIndex ?? 0).clamp(0, colorChoices.length - 1)];
      final icon = iconChoices[
          (iconIndex ?? 0).clamp(0, iconChoices.length - 1)];
      return _BadgeSpec(start, end, icon);
    }
    final direct = _byListing[seedId];
    if (direct != null) return direct;
    switch (categoryKey) {
      case 'cat.finance':
        return _byListing['l1']!;
      case 'cat.health':
        return _byListing['l2']!;
      case 'cat.games':
        return _byListing['l3']!;
      case 'cat.travel':
        return _byListing['l4']!;
      case 'cat.productivity':
        return _byListing['own-1']!;
      case 'cat.education':
        return const _BadgeSpec(
          Color(0xFF6366F1),
          Color(0xFF4338CA),
          Icons.school_rounded,
        );
      default:
        final idx = seedId.codeUnits.fold<int>(0, (a, b) => a + b) %
            _byCategoryPalette.length;
        return _byCategoryPalette[idx];
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = _resolve();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.start, spec.end],
        ),
      ),
      child: Icon(
        spec.icon,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}
