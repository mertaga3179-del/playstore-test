import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../models/models.dart';
import 'google_group_setup_sheet.dart';
import 'group_join_screen.dart';
import 'group_rules_sheet.dart';
import 'group_slot_card.dart';

/// Grubu İncele (GroupDetailScreen):
/// - Üst özet: X/16, SmoothProgressBar ve tıklanabilir 8×2 (16 slot) ızgara
/// - 4 Aşamalı Dikey Yol Haritası (StaggeredEntrance)
/// - 2×2 Büyük Sayılı Kural Özeti (tek yüzeyde 1px artı çizgisi + 3 düz madde)
/// - Sabit SafeArea alt aksiyon alanı (yetersiz bakiyede pasif buton + X Puan eksik + Keşfet linki)
class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({
    super.key,
    required this.group,
    this.onOpenDailyTasks,
  });

  final BetaGroup group;
  final VoidCallback? onOpenDailyTasks;

  BetaGroup _resolveLatest(BuildContext context) {
    for (final g in context.app.groups) {
      if (g.id == group.id) return g;
    }
    return group;
  }

  void _showMemberSheet(BuildContext context, GroupMemberApp member) {
    final c = AppColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      barrierColor: Colors.black54,
      backgroundColor: c.surfaceOpaque,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.sheetRadius),
        ),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  AppIconBadge.fromGroupMember(member, size: 52, radius: 14),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ctx.t(member.categoryKey),
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const HairlineDivider(),
              const SizedBox(height: 12),
              if (member.testInstructions != null &&
                  member.testInstructions!.trim().isNotEmpty) ...[
                Text(
                  ctx.t('discover.instructionsTitle'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  member.testInstructions!.trim(),
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: c.textBody,
                  ),
                ),
                const SizedBox(height: 12),
                const HairlineDivider(),
                const SizedBox(height: 12),
              ],
              Text(
                ctx.t('groups.slotDetailHint'),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: c.textBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final current = _resolveLatest(context);
    final terms = app.groupEntryTerms;
    final tierLabel = context.t(terms.tier.labelKey);
    final total = current.targetSlots > 0
        ? current.targetSlots
        : AppEconomy.groupTotalSeats;
    final ratio = total > 0 ? (current.filledCount / total).clamp(0.0, 1.0) : 0.0;
    final entryCost =
        terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints;
    final hasEnough = terms.canJoin && app.wallet.available >= entryCost;
    final missingPoints = (entryCost - app.wallet.available).clamp(0, 999999);

    final statusLabel = switch (current.status) {
      BetaGroupStatus.open => context.t('groups.cardStatusOpen', {
          'days': '${current.totalDays}',
        }),
      BetaGroupStatus.setup => context.t('groups.cardStatusSetup', {
          'days': '${current.totalDays}',
        }),
      BetaGroupStatus.active => context.t('groups.cardStatusFull', {
          'd': '${current.currentDay}',
          'td': '${current.totalDays}',
        }),
      BetaGroupStatus.completed => context.t('groups.statusCompleted'),
    };

    final stages = <(IconData, String, String)>[
      (
        Icons.group_add_outlined,
        context.t('groups.stage1Title'),
        context.t('groups.stage1Desc'),
      ),
      (
        Icons.download_outlined,
        context.t('groups.stage2Title'),
        context.t('groups.stage2Desc'),
      ),
      (
        Icons.calendar_today_outlined,
        context.t('groups.stage3Title'),
        context.t('groups.stage3Desc'),
      ),
      (
        Icons.assignment_turned_in_outlined,
        context.t('groups.stage4Title'),
        context.t('groups.stage4Desc'),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(current.codeLabel(app.lang)),
        actions: [
          TextButton.icon(
            onPressed: () => showGroupRulesSheet(context),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: Text(context.t('groups.rulesBtn')),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              children: [
                // 1) Üst özet + tıklanabilir 8×2 (16 slot) ızgara
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  current.codeLabel(app.lang),
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: c.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  statusLabel,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: current.isOpen
                                        ? c.statusSuccess
                                        : c.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${current.filledCount}/$total',
                            style: kMono.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SmoothProgressBar(
                        progress: ratio,
                        activeColor: current.isOpen ? c.accent : c.textSecondary,
                        trackColor: c.surfaceTrack,
                        height: 6,
                      ),
                      const SizedBox(height: 14),
                      GroupSlotGrid(
                        group: current,
                        spacing: 7,
                        onTapMember: (m) => _showMemberSheet(context, m),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        terms.canJoin
                            ? context.t('rep.bannerEntry', {
                                'tier': tierLabel,
                                'rep': '${app.reputation}',
                                'entry': '$entryCost',
                              })
                            : context.t('rep.bannerRestricted', {
                                'tier': tierLabel,
                                'rep': '${app.reputation}',
                              }),
                        style: kMono.copyWith(
                          fontSize: 12,
                          color: terms.canJoin ? c.textSecondary : c.statusError,
                        ),
                      ),
                    ],
                  ),
                ),

                // 2) 4 Aşamalı Dikey Yol Haritası
                SectionHeader(context.t('groups.roadmapTitle')),
                AppCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    children: [
                      for (var i = 0; i < stages.length; i++)
                        StaggeredEntrance(
                          index: i,
                          child: _RoadmapRow(
                            icon: stages[i].$1,
                            title: stages[i].$2,
                            description: stages[i].$3,
                            isLast: i == stages.length - 1,
                          ),
                        ),
                    ],
                  ),
                ),

                // 3) 2×2 Büyük Sayılı Kural Özeti (tek yüzeyde 1px artı çizgisi)
                SectionHeader(context.t('groups.summaryTitle')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _RuleGridCell(
                                label: context.t('groups.sumEntryLabel'),
                                value: '$entryCost ${context.t('common.pts')}',
                                sub: context.t('groups.sumEntrySub'),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: c.borderSubtle,
                            ),
                            Expanded(
                              child: _RuleGridCell(
                                label: context.t('groups.sumDoneLabel'),
                                value: '+${AppEconomy.reputationFinishBonus} ${context.t('rep.unit')}',
                                sub: context.t('groups.sumDoneSub'),
                                valueColor: c.statusSuccess,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const HairlineDivider(),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _RuleGridCell(
                                label: context.t('groups.sumMissLabel'),
                                value: context.t('groups.sumMissVal'),
                                sub: context.t('groups.sumMissSub'),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: c.borderSubtle,
                            ),
                            Expanded(
                              child: _RuleGridCell(
                                label: context.t('groups.sumQuitLabel'),
                                value: '-${AppEconomy.reputationQuitOrKickPenalty} ${context.t('rep.unit')}',
                                sub: context.t('groups.sumQuitSub'),
                                valueColor: c.statusError,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 3 kısa düz madde (iç kutusuz)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PlainBullet(context.t('groups.bulletNoExtra')),
                      const SizedBox(height: 6),
                      _PlainBullet(context.t('groups.bulletCommitments')),
                      const SizedBox(height: 6),
                      _PlainBullet(context.t('groups.bulletReport')),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => showGoogleGroupSetupSheet(context),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          app.googleGroupSetupDone
                              ? Icons.check_circle_outline_rounded
                              : Icons.help_outline_rounded,
                          size: 16,
                          color: app.googleGroupSetupDone
                              ? c.statusSuccess
                              : c.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.t('ggSetup.linkLabel'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: c.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Alt sabit SafeArea aksiyon alanı
          Container(
            decoration: BoxDecoration(
              color: c.surfaceOpaque,
              border: Border(top: BorderSide(color: c.borderSubtle, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: _buildBottomAction(
                  context,
                  current: current,
                  terms: terms,
                  entryCost: entryCost,
                  hasEnough: hasEnough,
                  missingPoints: missingPoints,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction(
    BuildContext context, {
    required BetaGroup current,
    required GroupEntryTerms terms,
    required int entryCost,
    required bool hasEnough,
    required int missingPoints,
  }) {
    final c = AppColors.of(context);

    if (current.hasMyApp) {
      return ActionButton(
        label: context.t('groups.goMyGroup'),
        onPressed: () {
          Navigator.of(context).pop(true);
          onOpenDailyTasks?.call();
        },
      );
    }

    if (!current.isOpen) {
      return ActionButton(
        label: context.t('groups.fullDisabled'),
        onPressed: null,
      );
    }

    if (!terms.canJoin) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.t('groups.restrictedReason'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: c.statusError),
          ),
          const SizedBox(height: 8),
          ActionButton(
            label: context.t('groups.joinCtaDynamic', {'entry': '$entryCost'}),
            onPressed: null,
          ),
        ],
      );
    }

    if (!hasEnough) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 2,
            children: [
              Text(
                context.t('groups.missingPoints', {'n': '$missingPoints'}),
                style: kMono.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: c.statusWarn,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  context.app.goTab(0);
                },
                child: Text(
                  context.t('groups.earnFromDiscover'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ActionButton(
            label: context.t('groups.joinCtaDynamic', {'entry': '$entryCost'}),
            onPressed: null,
          ),
        ],
      );
    }

    return ActionButton(
      label: context.t('groups.joinCtaDynamic', {'entry': '$entryCost'}),
      onPressed: () async {
        final joined = await Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => GroupJoinScreen(group: current),
          ),
        );
        if (joined == true && context.mounted) {
          Navigator.of(context).pop(true);
        }
      },
    );
  }
}

class _RoadmapRow extends StatelessWidget {
  const _RoadmapRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.isLast,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.borderSubtle, width: 1),
                  ),
                  child: Icon(icon, size: 15, color: c.textPrimary),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: c.borderSubtle,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleGridCell extends StatelessWidget {
  const _RuleGridCell({
    required this.label,
    required this.value,
    required this.sub,
    this.valueColor,
  });

  final String label;
  final String value;
  final String sub;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: kMono.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: valueColor ?? c.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: c.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlainBullet extends StatelessWidget {
  const _PlainBullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: c.textMuted,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: c.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
