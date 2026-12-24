import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../models/models.dart';

/// Tam 16 slotlu (`8×2`) ikonlu grup ızgarası.
/// Dolu slotlarda gerçek uygulama ikonu (`AppIconBadge`), boş slotlarda sade `1px` hayalet çerçeve.
class GroupSlotGrid extends StatelessWidget {
  const GroupSlotGrid({
    super.key,
    required this.group,
    this.spacing = 6,
    this.onTapMember,
  });

  final BetaGroup group;
  final double spacing;
  final ValueChanged<GroupMemberApp>? onTapMember;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final total = group.targetSlots > 0
        ? group.targetSlots
        : AppEconomy.groupTotalSeats;
    final ghostBorder =
        c.isDark ? const Color(0xFF29292F) : const Color(0xFFE2E2E7);
    final ghostFill = c.surfaceElevated.withValues(alpha: c.isDark ? 0.35 : 0.5);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: total,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
        childAspectRatio: 1,
        mainAxisSpacing: spacing,
        crossAxisSpacing: spacing,
      ),
      itemBuilder: (context, index) {
        final hasMember = index < group.members.length;
        if (!hasMember) {
          return Container(
            key: ValueKey('group-slot-${group.id}-$index'),
            decoration: BoxDecoration(
              color: ghostFill,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ghostBorder, width: 1),
            ),
          );
        }

        final member = group.members[index];
        final tile = LayoutBuilder(
          builder: (ctx, box) {
            final side = box.maxWidth;
            return Container(
              key: ValueKey('group-slot-${group.id}-$index'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.borderSubtle, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: AppIconBadge.fromGroupMember(
                member,
                size: side,
                radius: 7,
              ),
            );
          },
        );

        if (onTapMember == null) return tile;
        return Tooltip(
          message: member.appName,
          child: PressableScale(
            scaleDown: 0.94,
            onTap: () => onTapMember!(member),
            child: tile,
          ),
        );
      },
    );
  }
}

/// `Gruplar` ekranında kullanılan yeniden kullanılabilir `8×2` (16 slot) grup kartı.
/// Her bakiyede `"Grubu İncele →"` ile detay ekranını açar.
class GroupSlotCard extends StatelessWidget {
  const GroupSlotCard({
    super.key,
    required this.group,
    required this.terms,
    required this.onInspect,
  });

  final BetaGroup group;
  final GroupEntryTerms terms;
  final VoidCallback onInspect;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final total = group.targetSlots > 0
        ? group.targetSlots
        : AppEconomy.groupTotalSeats;
    final ratio = total > 0 ? (group.filledCount / total).clamp(0.0, 1.0) : 0.0;
    final entryCost =
        terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints;

    final String statusText = switch (group.status) {
      BetaGroupStatus.open => context.t('groups.cardStatusOpen', {
          'days': '${group.totalDays}',
        }),
      BetaGroupStatus.setup => context.t('groups.cardStatusSetup', {
          'days': '${group.totalDays}',
        }),
      BetaGroupStatus.active => context.t('groups.cardStatusFull', {
          'd': '${group.currentDay}',
          'td': '${group.totalDays}',
        }),
      BetaGroupStatus.completed => context.t('groups.statusCompleted'),
    };

    final radius = BorderRadius.circular(AppTheme.cardRadius);
    final decoration = BoxDecoration(
      borderRadius: radius,
      gradient: c.isDark
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF18181C), Color(0xFF121215)],
            )
          : null,
      color: c.isDark ? null : c.surfaceCard,
      border: Border.all(color: c.borderSubtle, width: 1),
      boxShadow: c.cardShadows,
    );

    return PressableScale(
      onTap: onInspect,
      child: DecoratedBox(
        decoration: decoration,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Üst satır: Grup adı + sade durum etiketi | sağda büyük tabular X/16
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.codeLabel(app.lang),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: group.isOpen ? c.statusSuccess : c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${group.filledCount}/$total',
                    style: kMono.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SmoothProgressBar(
                progress: ratio,
                activeColor: group.isOpen ? c.accent : c.textSecondary,
                trackColor: c.surfaceTrack,
                height: 5,
              ),
              const SizedBox(height: 12),

              // 8×2 (16 slot) ikonlu slot ızgarası
              GroupSlotGrid(group: group),
              const SizedBox(height: 12),
              const HairlineDivider(),
              const SizedBox(height: 10),

              // Alt satır: canlı giriş tutarı + her bakiyede tıklanabilir "Grubu İncele →"
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('groups.cardEntryCost', {
                        'entry': '$entryCost',
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kMono.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.t('groups.inspectBtn'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: c.textPrimary,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
