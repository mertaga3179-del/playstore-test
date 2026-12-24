import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../checkin/checkin_screen.dart';
import '../moderation/report_dialog.dart';
import '../verification/verification_screen.dart';
import 'group_detail_screen.dart';
import 'group_join_screen.dart';
import 'group_rules_sheet.dart';

enum _GroupsTab { available, mine }

/// Sekme 2 — Prototip tasarımına uygun Gruplar (14 Günlük Kapalı Beta · 6/10 Ekonomi).
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  _GroupsTab _tab = _GroupsTab.available;

  void _setTab(_GroupsTab next) {
    if (_tab == next) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = next);
  }

  Future<void> _openGroupDetail(BetaGroup group) async {
    final goMine = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => GroupDetailScreen(
          group: group,
          onOpenDailyTasks: () {
            if (mounted) setState(() => _tab = _GroupsTab.mine);
          },
        ),
      ),
    );
    if (goMine == true && mounted) {
      setState(() => _tab = _GroupsTab.mine);
    }
  }

  Future<void> _openJoinFlow(BetaGroup group) async {
    final joined = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => GroupJoinScreen(group: group),
      ),
    );
    if (joined == true && mounted) {
      setState(() => _tab = _GroupsTab.mine);
    }
  }

  Future<void> _openMemberCheck(GroupMemberApp member) async {
    final app = context.app;
    ActiveTest? test = app.testFor(member.listingId);
    if (test == null) {
      Listing? match;
      for (final l in app.pool) {
        if (l.id == member.listingId) {
          match = l;
          break;
        }
      }
      match ??= Listing(
        id: member.listingId,
        name: member.appName,
        developer: context.t('dev.me'),
        description: {'tr': member.appName, 'en': member.appName},
        categoryKey: member.categoryKey,
        reward: AppEconomy.groupRefundableDeposit,
        verificationMode: VerificationMode.screenshotOcr,
        filledSlots: 1,
        totalSlots: AppEconomy.groupTotalSeats,
        sizeMb: 12.0,
        groupUrl: 'https://groups.google.com',
        playUrl: 'https://play.google.com/apps/testing/${member.listingId}',
        iconIndex: member.iconIndex,
        colorIndex: member.colorIndex,
      );
      await app.joinTest(match);
      test = app.testFor(match.id);
    }
    if (test == null || !mounted) return;
    final next = test.nextCheckpoint ?? kCheckpoints.first;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => next == kCheckpoints.first
            ? VerificationScreen(test: test!)
            : CheckinScreen(test: test!, checkpoint: next),
      ),
    );
  }

  Future<void> _reportInaccessible(
    BetaGroup group,
    GroupMemberApp member,
  ) async {
    final app = context.app;
    final messenger = ScaffoldMessenger.of(context);
    if (app.hasReportedInaccessible(group.id, member.listingId)) {
      messenger.showSnackBar(
        SnackBar(content: Text(context.t('groups.inaccessibleAlready'))),
      );
      return;
    }
    final outcome = await app.reportGroupAppInaccessible(
      group: group,
      member: member,
    );
    if (!mounted) return;
    await HapticFeedback.lightImpact();
    if (!mounted) return;
    final count = app.inaccessibleCountFor(group.id, member.listingId);
    final msg = outcome.removedFromGroup
        ? context.t('groups.inaccessibleRemoved')
        : context.t('groups.inaccessibleSent', {'n': '$count'});
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final allGroups = app.groups;
    final myGroups = allGroups.where((g) => g.hasMyApp).toList();
    final terms = app.groupEntryTerms;
    final hasEnoughPoints =
        terms.canJoin && app.wallet.available >= terms.entryPoints;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 112),
      children: [
        // 1) Alt başlık + Kurallar kapsülü
        Row(
          children: [
            Expanded(
              child: Text(
                context.t(
                  _tab == _GroupsTab.available
                      ? 'groups.subtitleAvailable'
                      : 'groups.subtitleMine',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: c.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: c.surfaceCard,
              shape: StadiumBorder(
                side: BorderSide(color: c.borderStrong, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => showGroupRulesSheet(context),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 15,
                        color: c.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        context.t('groups.rulesBtn'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 2) Prototipteki kayan 2'li segment kontrolü (`.segmented`)
        _SlidingSegmentedControl(
          selectedIndex: _tab == _GroupsTab.available ? 0 : 1,
          leftLabel: context.t('groups.tabAvailable'),
          rightLabel: myGroups.isEmpty
              ? context.t('groups.tabMine')
              : '${context.t('groups.tabMine')} (${myGroups.length})',
          onChanged: (idx) =>
              _setTab(idx == 0 ? _GroupsTab.available : _GroupsTab.mine),
        ),
        const SizedBox(height: 12),

        // 3) Güven Seviyesi özet kartı (Gruplar ve Profil aynı `app.reputation` kaynağını okur)
        _ReputationSummaryCard(
          reputation: app.reputation,
          terms: terms,
          onTap: () => showGroupRulesSheet(context),
        ),
        const SizedBox(height: 14),

        if (_tab == _GroupsTab.mine) ...[
          if (myGroups.isEmpty)
            EmptyStateView(
              message: context.t('groups.mineEmpty'),
              actionLabel: context.t('groups.seeAvailable'),
              onAction: () => _setTab(_GroupsTab.available),
            )
          else
            for (var i = 0; i < myGroups.length; i++) ...[
              _MyGroupSection(
                group: myGroups[i],
                terms: terms,
                onOpenDetail: () => _openGroupDetail(myGroups[i]),
                onVerifyMember: _openMemberCheck,
                onReportInaccessible: (m) =>
                    _reportInaccessible(myGroups[i], m),
              ),
              if (i < myGroups.length - 1) const SizedBox(height: 14),
            ],
        ] else ...[
          for (var i = 0; i < allGroups.length; i++) ...[
            StaggeredEntrance(
              index: i,
              child: allGroups[i].isOpen
                  ? _OpenGroupCard(
                      group: allGroups[i],
                      terms: terms,
                      hasEnoughPoints: hasEnoughPoints,
                      onOpenDetail: () => _openGroupDetail(allGroups[i]),
                      onJoin: () => _openJoinFlow(allGroups[i]),
                      onGoDiscover: () => app.goTab(0),
                      onViewMine: () => _setTab(_GroupsTab.mine),
                    )
                  : _ActiveFullGroupCard(
                      group: allGroups[i],
                      terms: terms,
                      onOpenDetail: () => _openGroupDetail(allGroups[i]),
                    ),
            ),
            const SizedBox(height: 12),
          ],

          // 4) Grup Kuralları 4 satır kompakt kart
          SectionHeader(
            context.t('groups.rulesTitle'),
            trailing: TextButton(
              onPressed: () => showGroupRulesSheet(context),
              child: Text(context.t('groups.rulesBtn')),
            ),
          ),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _RuleLine(
                  dotColor: c.accent,
                  text: context.t('groups.rule1', {
                    'entry':
                        '${terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints}',
                  }),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _RuleLine(
                  dotColor: c.statusSuccess,
                  text: context.t('groups.rule2', {
                    'refund':
                        '${terms.canJoin ? terms.refundPoints : AppEconomy.groupRefundableDeposit}',
                    'gp': '${AppEconomy.reputationFinishBonus}',
                  }),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _RuleLine(
                  dotColor: c.statusWarn,
                  text: context.t('groups.rule3'),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _RuleLine(
                  dotColor: c.statusError,
                  text: context.t('groups.rule4'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SlidingSegmentedControl extends StatelessWidget {
  const _SlidingSegmentedControl({
    required this.selectedIndex,
    required this.leftLabel,
    required this.rightLabel,
    required this.onChanged,
  });

  final int selectedIndex;
  final String leftLabel;
  final String rightLabel;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: selectedIndex == 0 ? 0 : halfWidth,
                top: 0,
                bottom: 0,
                width: halfWidth,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: c.surfaceCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: c.borderStrong, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: c.isDark
                              ? const Color(0x4D000000)
                              : const Color(0x140F172A),
                          blurRadius: 12,
                          spreadRadius: -4,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  _SegBtn(
                    label: leftLabel,
                    selected: selectedIndex == 0,
                    onTap: () => onChanged(0),
                  ),
                  _SegBtn(
                    label: rightLabel,
                    selected: selectedIndex == 1,
                    onTap: () => onChanged(1),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SegBtn extends StatelessWidget {
  const _SegBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? c.textPrimary : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReputationSummaryCard extends StatelessWidget {
  const _ReputationSummaryCard({
    required this.reputation,
    required this.terms,
    required this.onTap,
  });

  final int reputation;
  final GroupEntryTerms terms;
  final VoidCallback onTap;

  ({int target, String tierKey, int entry})? _nextTier() {
    if (reputation >= 200) return null;
    if (reputation >= 150) {
      final t = AppEconomy.entryTermsForReputation(200);
      return (target: 200, tierKey: t.tier.labelKey, entry: t.entryPoints);
    }
    if (reputation >= 80) {
      final t = AppEconomy.entryTermsForReputation(150);
      return (target: 150, tierKey: t.tier.labelKey, entry: t.entryPoints);
    }
    if (reputation >= 60) {
      final t = AppEconomy.entryTermsForReputation(80);
      return (target: 80, tierKey: t.tier.labelKey, entry: t.entryPoints);
    }
    if (reputation >= 20) {
      final t = AppEconomy.entryTermsForReputation(60);
      return (target: 60, tierKey: t.tier.labelKey, entry: t.entryPoints);
    }
    final t = AppEconomy.entryTermsForReputation(20);
    return (target: 20, tierKey: t.tier.labelKey, entry: t.entryPoints);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tierLabel = context.t(terms.tier.labelKey);
    final unit = context.t('rep.unit');
    final next = _nextTier();
    final ratio =
        next == null ? 1.0 : (reputation / next.target).clamp(0.0, 1.0);
    final radius = BorderRadius.circular(AppTheme.cardRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.accentSoft, c.surfaceCard],
        ),
        border: Border.all(color: c.accentBorder, width: 1),
        boxShadow: c.cardShadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.t('groups.repCardLabel'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: c.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$tierLabel · $reputation $unit',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: kMono.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: terms.canJoin
                                  ? c.textPrimary
                                  : c.statusError,
                            ),
                          ),
                        ],
                      ),
                      if (terms.canJoin)
                        RewardChip.indigo(
                          context,
                          context.t('groups.repEntryChip', {
                            'entry': '${terms.entryPoints}',
                          }),
                          mono: true,
                        )
                      else
                        RewardChip(
                          label: context.t('rules.restrictedCell'),
                          fg: c.statusError,
                          bg: c.errorSoft,
                          border: c.errorBorder,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _ThinBar(
                  value: ratio,
                  colors: [const Color(0xFF818CF8), c.accent],
                ),
                if (next != null) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        context.t('groups.repNextLeft', {
                          'tier': context.t(next.tierKey),
                          'need': '${(next.target - reputation).clamp(0, 999)}',
                        }),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: c.textSecondary,
                        ),
                      ),
                      Text(
                        context.t('groups.repNextArrow', {
                          'target': '${next.target}',
                          'entry': '${next.entry}',
                        }),
                        style: kMono.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: c.textBody,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenGroupCard extends StatelessWidget {
  const _OpenGroupCard({
    required this.group,
    required this.terms,
    required this.hasEnoughPoints,
    required this.onOpenDetail,
    required this.onJoin,
    required this.onGoDiscover,
    required this.onViewMine,
  });

  final BetaGroup group;
  final GroupEntryTerms terms;
  final bool hasEnoughPoints;
  final VoidCallback onOpenDetail;
  final VoidCallback onJoin;
  final VoidCallback onGoDiscover;
  final VoidCallback onViewMine;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final ratio = group.targetSlots > 0
        ? (group.filledCount / group.targetSlots).clamp(0.0, 1.0)
        : 0.0;
    final entry =
        terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints;
    final refund = terms.canJoin
        ? terms.refundPoints
        : AppEconomy.groupRefundableDeposit;

    return AppCard(
      onTap: onOpenDetail,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.t('groups.targetLine', {
                        'a': '${AppEconomy.groupActiveSeats}',
                        'b': '${AppEconomy.groupBackupSeats}',
                      }),
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RewardChip.emerald(context, context.t('groups.statusOpenShort')),
            ],
          ),
          const SizedBox(height: 12),

          // Katılımcı Doluluğu + zümrüt ilerleme çubuğu
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t('groups.fillLabel'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
              ),
              Text(
                '${group.filledCount} / ${group.targetSlots}',
                style: kMono.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: c.statusSuccess,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _ThinBar(
            value: ratio,
            colors: [const Color(0xFF34D399), c.statusSuccess],
          ),
          const SizedBox(height: 12),

          // Prototipteki üst üste binen kompakt uygulama ikon yığını (16'lı kare ızgara YOK)
          OverlappingMemberIcons(
            members: group.members,
            emptySeats: group.emptyCount,
          ),
          const SizedBox(height: 12),

          // 3'lü kural özeti (Giriş · İade · GP Ödül)
          Row(
            children: [
              Expanded(
                child: _MiniStatBox(
                  value: '$entry',
                  label: context.t('groups.statEntry'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStatBox(
                  value: '$refund',
                  label: context.t('groups.statRefund'),
                  valueColor: c.statusSuccess,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStatBox(
                  value: '+${AppEconomy.reputationFinishBonus}',
                  label: context.t('groups.statGpBonus'),
                  valueColor: c.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4 aşamalı yol haritası şeridi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                Text(
                  context.t('groups.step1Short'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: c.accent,
                  ),
                ),
                Text('→', style: TextStyle(fontSize: 10.5, color: c.textMuted)),
                Text(
                  context.t('groups.step2Short'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
                Text('→', style: TextStyle(fontSize: 10.5, color: c.textMuted)),
                Text(
                  context.t('groups.step3Short'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
                Text('→', style: TextStyle(fontSize: 10.5, color: c.textMuted)),
                Text(
                  context.t('groups.step4Short'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (group.hasMyApp)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: onViewMine,
              child: Text(context.t('groups.viewDetail')),
            )
          else if (!terms.canJoin)
            Text(
              context.t('groups.restrictedReason'),
              style: TextStyle(fontSize: 12.5, color: c.statusError),
            )
          else if (!hasEnoughPoints)
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.t('groups.insufficientBalance'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: c.statusWarn,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onGoDiscover,
                  child: Text(context.t('groups.goDiscover')),
                ),
              ],
            )
          else
            ActionButton(
              label: context.t('groups.joinCtaDynamic', {'entry': '$entry'}),
              onPressed: onJoin,
            ),
        ],
      ),
    );
  }
}

class _ActiveFullGroupCard extends StatelessWidget {
  const _ActiveFullGroupCard({
    required this.group,
    required this.terms,
    required this.onOpenDetail,
  });

  final BetaGroup group;
  final GroupEntryTerms terms;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final dayRatio = group.totalDays > 0
        ? (group.currentDay / group.totalDays).clamp(0.0, 1.0)
        : 0.0;
    final refund = terms.canJoin
        ? terms.refundPoints
        : AppEconomy.groupRefundableDeposit;

    return AppCard(
      onTap: onOpenDetail,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t('groups.headerLine', {
                    'code': group.codeLabel(app.lang),
                    'f': '${group.filledCount}',
                    't': '${group.targetSlots}',
                  }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kMono.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              RewardChip.indigo(
                context,
                context.t('groups.activeDayChip', {
                  'd': '${group.currentDay}',
                  'td': '${group.totalDays}',
                }),
                mono: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.t('groups.activeFullSub'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: c.textBody,
            ),
          ),
          const SizedBox(height: 10),
          _ThinBar(
            value: dayRatio,
            colors: [const Color(0xFF818CF8), c.accent],
          ),
          const SizedBox(height: 10),
          Text(
            context.t('groups.costSummary', {
              'refund': '$refund',
              'gp': '${AppEconomy.reputationFinishBonus}',
            }),
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MyGroupSection extends StatelessWidget {
  const _MyGroupSection({
    required this.group,
    required this.terms,
    required this.onOpenDetail,
    required this.onVerifyMember,
    required this.onReportInaccessible,
  });

  final BetaGroup group;
  final GroupEntryTerms terms;
  final VoidCallback onOpenDetail;
  final Future<void> Function(GroupMemberApp member) onVerifyMember;
  final Future<void> Function(GroupMemberApp member) onReportInaccessible;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final neededActive =
        (group.minActiveTarget - group.filledCount).clamp(0, group.targetSlots);
    final others = group.members.where((m) => !m.joinedByMe).toList();
    final refund = terms.refundPoints > 0
        ? terms.refundPoints
        : AppEconomy.groupRefundableDeposit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          onTap: onOpenDetail,
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.codeLabel(app.lang),
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          group.status == BetaGroupStatus.open
                              ? context.t('groups.statusOpenShort')
                              : context.t('groups.activeDay', {
                                  'd': '${group.currentDay}',
                                  'td': '${group.totalDays}',
                                }),
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RewardChip.emerald(
                    context,
                    context.t('groups.thresholdChip', {'p': '70'}),
                    mono: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MiniStatBox(
                      value: '$refund',
                      label: context.t('profile.locked'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniStatBox(
                      value: '0 / ${AppEconomy.maxStrikesBeforeKick}',
                      label: context.t('groups.strikesLabel'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniStatBox(
                      value: '0 / ${others.length}',
                      label: context.t('groups.todayLabel'),
                    ),
                  ),
                ],
              ),
              if (group.status == BetaGroupStatus.open) ...[
                const SizedBox(height: 12),
                Text(
                  context.t('groups.waitingDetail', {
                    'f': '${group.filledCount}',
                    't': '${group.targetSlots}',
                    'need': '$neededActive',
                  }),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (group.status != BetaGroupStatus.open && others.isNotEmpty) ...[
          SectionHeader(context.t('groups.dailyChecklistTitle')),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < others.length; i++) ...[
                  ListRow(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    leading: AppIconBadge.fromGroupMember(
                      others[i],
                      size: 38,
                      radius: 10,
                    ),
                    title: others[i].appName,
                    subtitle: context.t(others[i].categoryKey),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => onVerifyMember(others[i]),
                          child: Text(context.t('groups.checkAction')),
                        ),
                        PopupMenuButton<String>(
                          tooltip: context.t('moderation.action'),
                          onSelected: (value) {
                            if (value == 'inaccessible') {
                              onReportInaccessible(others[i]);
                            } else if (value == 'report') {
                              showContentReportDialog(
                                context,
                                targetType: ReportTargetType.listing,
                                targetId: others[i].listingId,
                                targetLabel: others[i].appName,
                              );
                            }
                          },
                          itemBuilder: (ctx) => [
                            PopupMenuItem(
                              value: 'inaccessible',
                              child: Text(ctx.t('groups.inaccessibleAction')),
                            ),
                            PopupMenuItem(
                              value: 'report',
                              child: Text(ctx.t('moderation.action')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (i < others.length - 1)
                    const HairlineDivider(indent: 14, endIndent: 14),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(14),
          backgroundColor: c.surfaceElevated,
          child: Text(
            context.t('groups.completionOutcome', {
              'refund': '$refund',
              'gp': '${AppEconomy.reputationFinishBonus}',
            }),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: c.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Prototipteki üst üste binen kompakt uygulama ikon yığını (`.avatar-stack`, max 5 ikon + "+N boş yer").
class OverlappingMemberIcons extends StatelessWidget {
  const OverlappingMemberIcons({
    super.key,
    required this.members,
    required this.emptySeats,
  });

  final List<GroupMemberApp> members;
  final int emptySeats;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final shown = members.take(5).toList();
    final extraMembers = (members.length - shown.length).clamp(0, 99);
    const double iconSize = 34;
    const double step = 25;
    final stackWidth = shown.isEmpty ? 0.0 : iconSize + (shown.length - 1) * step;

    return Row(
      children: [
        if (shown.isNotEmpty)
          SizedBox(
            width: stackWidth,
            height: iconSize + 4,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < shown.length; i++)
                  Positioned(
                    left: i * step,
                    top: 2,
                    child: Tooltip(
                      message: shown[i].appName,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: c.surfaceCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AppIconBadge.fromGroupMember(
                          shown[i],
                          size: iconSize - 4,
                          radius: 9,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (shown.isNotEmpty) const SizedBox(width: 10),
        Expanded(
          child: Text(
            emptySeats > 0
                ? context.t('groups.openSeatsMore', {'n': '$emptySeats'})
                : extraMembers > 0
                    ? '+$extraMembers'
                    : '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: kMono.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  const _MiniStatBox({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: kMono.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: valueColor ?? c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ThinBar extends StatelessWidget {
  const _ThinBar({required this.value, required this.colors});

  final double value;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      height: 7,
      decoration: BoxDecoration(
        color: c.surfaceTrack,
        borderRadius: BorderRadius.circular(999),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              width: constraints.maxWidth * value.clamp(0.0, 1.0),
              height: 7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(colors: colors),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RuleLine extends StatelessWidget {
  const _RuleLine({required this.dotColor, required this.text});

  final Color dotColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
