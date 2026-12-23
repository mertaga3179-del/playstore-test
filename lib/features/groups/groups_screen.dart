import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../checkin/checkin_screen.dart';
import '../moderation/report_dialog.dart';
import '../verification/verification_screen.dart';
import 'group_detail_screen.dart';
import 'group_join_screen.dart';
import 'group_rules_sheet.dart';

enum _GroupsTab { available, mine }

/// Sekme 2 — Gruplar (14 Günlük Kapalı Beta · Dinamik Güven Puanı Girişi · Puan Kasma Yok).
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  _GroupsTab _tab = _GroupsTab.available;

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
    final tierLabel = context.t(terms.tier.labelKey);
    final hasEnoughPoints =
        terms.canJoin && app.wallet.available >= terms.entryPoints;

    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 32),
      children: [
        // Her sekmenin kendi doğru alt başlığı + Kurallar kısayolu
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.t(_tab == _GroupsTab.available
                      ? 'groups.subtitleAvailable'
                      : 'groups.subtitleMine'),
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                ),
              ),
              TextButton(
                onPressed: () => showGroupRulesSheet(context),
                child: Text(context.t('groups.rulesBtn')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Sakin 2'li segment: Açık Gruplar / Grubum
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _SegmentTab(
                  label: context.t('groups.tabAvailable'),
                  selected: _tab == _GroupsTab.available,
                  onTap: () => setState(() => _tab = _GroupsTab.available),
                ),
                _SegmentTab(
                  label: context.t('groups.tabMine'),
                  count: myGroups.length,
                  selected: _tab == _GroupsTab.mine,
                  onTap: () => setState(() => _tab = _GroupsTab.mine),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const HairlineDivider(),
        // İnce dinamik Güven Puanı satırı
        InkWell(
          onTap: () => showGroupRulesSheet(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                Icon(
                  terms.canJoin
                      ? Icons.verified_user_outlined
                      : Icons.block_rounded,
                  size: 17,
                  color: terms.canJoin ? c.accent : c.statusError,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    terms.canJoin
                        ? context.t('rep.bannerEntry', {
                            'tier': tierLabel,
                            'rep': '${app.reputation}',
                            'entry': '${terms.entryPoints}',
                          })
                        : context.t('rep.bannerRestricted', {
                            'tier': tierLabel,
                            'rep': '${app.reputation}',
                          }),
                    style: kMono.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: terms.canJoin ? c.textPrimary : c.statusError,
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
        const HairlineDivider(),

        if (_tab == _GroupsTab.mine) ...[
          if (myGroups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyStateView(
                message: context.t('groups.mineEmpty'),
                actionLabel: context.t('groups.seeAvailable'),
                onAction: () => setState(() => _tab = _GroupsTab.available),
              ),
            )
          else
            for (var i = 0; i < myGroups.length; i++) ...[
              _MyGroupSection(
                group: myGroups[i],
                terms: terms,
                onOpenDetail: () => _openGroupDetail(myGroups[i]),
                onVerifyMember: _openMemberCheck,
                onReportInaccessible: (m) => _reportInaccessible(myGroups[i], m),
              ),
              if (i < myGroups.length - 1) const HairlineDivider(),
            ],
        ] else ...[
          for (var i = 0; i < allGroups.length; i++) ...[
            _OpenGroupRow(
              group: allGroups[i],
              terms: terms,
              hasEnoughPoints: hasEnoughPoints,
              onOpenDetail: () => _openGroupDetail(allGroups[i]),
              onJoin: () => _openJoinFlow(allGroups[i]),
              onGoDiscover: () => app.goTab(0),
              onViewMine: () => setState(() => _tab = _GroupsTab.mine),
            ),
            const HairlineDivider(),
          ],
          // Grup Kuralları — 4 satır ince ayırıcılı özet + rehber linki
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.t('groups.rulesTitle'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => showGroupRulesSheet(context),
                  child: Text(context.t('groups.rulesBtn')),
                ),
              ],
            ),
          ),
          _RuleLine(
            dotColor: c.accent,
            text: context.t('groups.rule1', {
              'entry': '${terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints}',
            }),
          ),
          const HairlineDivider(indent: 16, endIndent: 16),
          _RuleLine(
            dotColor: c.statusSuccess,
            text: context.t('groups.rule2', {
              'refund': '${terms.canJoin ? terms.refundPoints : AppEconomy.groupRefundableDeposit}',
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
      ],
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Expanded(
      child: Material(
        color: selected ? c.surfaceCard : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? c.textPrimary : c.textSecondary,
                    ),
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    '($count)',
                    style: kMono.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.accent,
                    ),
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

class _OpenGroupRow extends StatelessWidget {
  const _OpenGroupRow({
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
    final isOpen = group.isOpen;

    return InkWell(
      onTap: onOpenDetail,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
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
                      fontSize: 16.5,
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusDot(
                  label: context.t(
                    isOpen ? 'groups.statusOpenShort' : 'groups.statusActive',
                  ),
                  color: isOpen ? c.accent : c.textSecondary,
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.t('groups.targetLine', {
                'a': '${AppEconomy.groupActiveSeats}',
                'b': '${AppEconomy.groupBackupSeats}',
              }),
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                backgroundColor: c.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOpen ? c.accent : c.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isOpen
                  ? context.t('groups.waitStart')
                  : context.t('groups.activeDay', {
                      'd': '${group.currentDay}',
                      'td': '${group.totalDays}',
                    }),
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              context.t('groups.costSummary', {
                'entry': '${terms.canJoin ? terms.entryPoints : AppEconomy.groupEntryTotalPoints}',
                'refund': '${terms.canJoin ? terms.refundPoints : AppEconomy.groupRefundableDeposit}',
                'fee': '${terms.canJoin ? terms.feePoints : AppEconomy.groupPlatformBurnFee}',
              }),
              style: kMono.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: c.textPrimary,
              ),
            ),
            if (group.members.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in group.members)
                    Tooltip(
                      message: m.appName,
                      child: AppIconBadge.fromGroupMember(
                        m,
                        size: 36,
                        radius: 9,
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (group.hasMyApp)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: onViewMine,
                child: Text(context.t('groups.viewDetail')),
              )
            else if (!isOpen)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: onOpenDetail,
                child: Text(context.t('groups.fullInProgress')),
              )
            else if (!terms.canJoin)
              Text(
                context.t('groups.restrictedReason'),
                style: TextStyle(fontSize: 13, color: c.statusError),
              )
            else if (!hasEnoughPoints) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('groups.insufficientBalance'),
                      style: TextStyle(fontSize: 13, color: c.statusWarn),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onGoDiscover,
                    child: Text(context.t('groups.goDiscover')),
                  ),
                ],
              ),
            ] else
              ActionButton(
                label: context.t('groups.joinCtaDynamic', {
                  'entry': '${terms.entryPoints}',
                }),
                onPressed: onJoin,
              ),
          ],
        ),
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onOpenDetail,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    group.codeLabel(app.lang),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                Text(
                  context.t('groups.depositBadge', {
                    'n': '${terms.refundPoints}',
                  }),
                  style: kMono.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.accent,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (group.status == BetaGroupStatus.open)
            Text(
              context.t('groups.waitingDetail', {
                'f': '${group.filledCount}',
                't': '${group.targetSlots}',
                'need': '$neededActive',
              }),
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: c.textSecondary,
              ),
            )
          else ...[
            Text(
              context.t('groups.activeDay', {
                'd': '${group.currentDay}',
                'td': '${group.totalDays}',
              }),
              style: kMono.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.t('groups.dailyChecklistTitle'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            const HairlineDivider(),
            for (var i = 0; i < others.length; i++) ...[
              ListRow(
                padding: const EdgeInsets.symmetric(vertical: 10),
                leading: AppIconBadge.fromGroupMember(
                  others[i],
                  size: 40,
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
              if (i < others.length - 1) const HairlineDivider(),
            ],
          ],
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              context.t('groups.completionOutcome', {
                'refund': '${terms.refundPoints > 0 ? terms.refundPoints : AppEconomy.groupRefundableDeposit}',
                'gp': '${AppEconomy.reputationFinishBonus}',
              }),
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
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
