import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../apps/add_app_screen.dart';

enum _GroupsTab { available, mine }

/// Sekme 2 — Gruplar (4x4 slot ızgarası, 4 aşamalı zaman çizelgesi ve 2x2 kural kartları).
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  _GroupsTab _tab = _GroupsTab.available;

  Future<void> _onJoinGroup(BetaGroup group) async {
    final app = context.app;
    final c = AppColors.of(context);
    final myApps = app.myListings;

    if (myApps.isEmpty) {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: c.surfaceCard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ctx.t('groups.needApp'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ctx.t('groups.needAppDesc'),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryActionButton(
                  icon: Icons.add_rounded,
                  label: ctx.t('groups.needApp'),
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    final created = await Navigator.of(context).push<Listing>(
                      MaterialPageRoute<Listing>(
                        builder: (_) => const AddAppScreen(),
                      ),
                    );
                    if (created != null && mounted) {
                      await _joinWithSelected(group, created);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ctx.t('groups.selectAppTitle'),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              for (final listing in myApps)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _joinWithSelected(group, listing);
                    },
                    padding: const EdgeInsets.all(12),
                    backgroundColor: c.surfaceElevated,
                    child: Row(
                      children: [
                        AppIconBadge.fromListing(listing, size: 42, radius: 11),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            listing.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.textMuted),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _joinWithSelected(BetaGroup group, Listing listing) async {
    final messenger = ScaffoldMessenger.of(context);
    final msg = context.t('groups.joinedToast');
    final ok = await context.app.joinGroupWithApp(group, listing);
    if (ok && mounted) {
      setState(() => _tab = _GroupsTab.mine);
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  void _openGroupDetail(BetaGroup group) {
    final app = context.app;
    final c = AppColors.of(context);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      group.codeLabel(app.lang),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  StatusPill(
                    '${group.filledCount}/${group.targetSlots}',
                    color: c.accentBlueLight,
                    mono: true,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                ctx.t('groups.membersTitle'),
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: group.members.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final m = group.members[i];
                    return AppCard(
                      padding: const EdgeInsets.all(10),
                      backgroundColor: c.surfaceElevated,
                      child: Row(
                        children: [
                          AppIconBadge.fromGroupMember(m, size: 38, radius: 10),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              m.appName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          if (m.joinedByMe)
                            StatusPill(
                              ctx.t('groups.myAppBadge'),
                              color: c.accentGreen,
                            ),
                        ],
                      ),
                    );
                  },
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
    final allGroups = app.groups;
    final myGroups = allGroups.where((g) => g.hasMyApp).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          context.t('groups.subtitle'),
          style: TextStyle(fontSize: 13, color: c.textSecondary),
        ),
        const SizedBox(height: 12),
        // Modern koyu pill geçişi: Mevcut / Gruplarım
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: c.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Row(
            children: [
              _SegmentPill(
                label: context.t('groups.tabAvailable'),
                selected: _tab == _GroupsTab.available,
                onTap: () => setState(() => _tab = _GroupsTab.available),
              ),
              _SegmentPill(
                label: context.t('groups.tabMine'),
                count: myGroups.length,
                selected: _tab == _GroupsTab.mine,
                onTap: () => setState(() => _tab = _GroupsTab.mine),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_tab == _GroupsTab.mine) ...[
          if (myGroups.isEmpty)
            EmptyStateView(
              message: context.t('groups.mineEmpty'),
              actionLabel: context.t('groups.seeAvailable'),
              onAction: () => setState(() => _tab = _GroupsTab.available),
            )
          else
            for (final g in myGroups)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _GroupCard(
                  group: g,
                  onJoin: () => _onJoinGroup(g),
                  onDetail: () => _openGroupDetail(g),
                ),
              ),
        ] else ...[
          for (final g in allGroups)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _GroupCard(
                group: g,
                onJoin: () => _onJoinGroup(g),
                onDetail: () => _openGroupDetail(g),
              ),
            ),
          SectionHeader(context.t('groups.timelineTitle')),
          const _GroupTimelineCard(),
          SectionHeader(context.t('groups.rulesTitle')),
          const _GroupRulesGrid(),
        ],
      ],
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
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
        color: selected ? c.accentBlue : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 42),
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
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : c.textSecondary,
                    ),
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.22)
                          : c.accentBlue.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: kMono.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : c.accentBlueLight,
                      ),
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

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.onJoin,
    required this.onDetail,
  });

  final BetaGroup group;
  final VoidCallback onJoin;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final isOpen = group.isOpen;
    final accent = isOpen ? c.accentPurple : c.accentBlue;
    final ratio = group.targetSlots > 0
        ? (group.filledCount / group.targetSlots).clamp(0.0, 1.0)
        : 0.0;

    final (String statusLabel, Color statusColor) = switch (group.status) {
      BetaGroupStatus.open => (
          context.t('groups.statusOpen'),
          c.accentGreen,
        ),
      BetaGroupStatus.active => (
          context.t('groups.statusActive'),
          c.accentBlueLight,
        ),
      BetaGroupStatus.completed => (
          context.t('groups.statusCompleted'),
          c.accentAmber,
        ),
    };

    final progressText = isOpen
        ? context.t('groups.progressOpen', {
            'f': '${group.filledCount}',
            't': '${group.targetSlots}',
            'm': '${group.minActiveTarget}',
          })
        : context.t('groups.progressActive', {
            'f': '${group.filledCount}',
            't': '${group.targetSlots}',
            'd': '${group.currentDay}',
            'td': '${group.totalDays}',
          });

    return AppCard(
      padding: EdgeInsets.zero,
      borderColor: accent.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [c.accentPurple, c.accentBlue],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        group.codeLabel(app.lang),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    StatusPill(statusLabel, color: statusColor),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  progressText,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: c.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
                const SizedBox(height: 14),
                // 4x4 slot ızgarası
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: group.targetSlots,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1,
                  ),
                  itemBuilder: (ctx, i) {
                    if (i < group.members.length) {
                      final member = group.members[i];
                      return Tooltip(
                        message: member.appName,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 1),
                                content: Text(member.appName),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: c.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: member.joinedByMe
                                    ? c.accentGreen
                                    : c.borderSubtle,
                                width: member.joinedByMe ? 1.8 : 1,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: AppIconBadge.fromGroupMember(
                              member,
                              size: 40,
                              radius: 10,
                            ),
                          ),
                        ),
                      );
                    }
                    return Tooltip(
                      message: ctx.t('groups.emptySlotTooltip'),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: isOpen ? onJoin : null,
                        child: Container(
                          decoration: BoxDecoration(
                            color: c.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: c.borderSubtle),
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            color: c.textMuted,
                            size: 20,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                if (group.hasMyApp)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: onDetail,
                      child: Text(context.t('groups.viewDetail')),
                    ),
                  )
                else if (isOpen)
                  PrimaryActionButton(
                    label: context.t('groups.joinGroup'),
                    onPressed: onJoin,
                  )
                else
                  PrimaryActionButton(
                    label: context.t('groups.fullInProgress'),
                    onPressed: null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupTimelineCard extends StatelessWidget {
  const _GroupTimelineCard();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final steps = [
      (
        c.accentPurple,
        Icons.groups_rounded,
        context.t('groups.t1Title'),
        context.t('groups.t1Body'),
      ),
      (
        c.accentBlue,
        Icons.download_rounded,
        context.t('groups.t2Title'),
        context.t('groups.t2Body'),
      ),
      (
        c.accentGreen,
        Icons.verified_user_rounded,
        context.t('groups.t3Title'),
        context.t('groups.t3Body'),
      ),
      (
        c.accentAmber,
        Icons.fact_check_rounded,
        context.t('groups.t4Title'),
        context.t('groups.t4Body'),
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: steps[i].$1.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: steps[i].$1.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Icon(steps[i].$2, size: 17, color: steps[i].$1),
                    ),
                    if (i < steps.length - 1)
                      Container(
                        width: 2,
                        height: 22,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: c.borderSubtle,
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].$3,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          steps[i].$4,
                          style: TextStyle(
                            fontSize: 12,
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
          ],
        ],
      ),
    );
  }
}

class _GroupRulesGrid extends StatelessWidget {
  const _GroupRulesGrid();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _RuleTile(
                color: c.accentPurple,
                icon: Icons.lock_outline_rounded,
                title: context.t('groups.r1Title'),
                body: context.t('groups.r1Body'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RuleTile(
                color: c.accentGreen,
                icon: Icons.workspace_premium_outlined,
                title: context.t('groups.r2Title'),
                body: context.t('groups.r2Body'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _RuleTile(
                color: c.accentOrange,
                icon: Icons.schedule_rounded,
                title: context.t('groups.r3Title'),
                body: context.t('groups.r3Body'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RuleTile(
                color: c.accentRed,
                icon: Icons.warning_amber_rounded,
                title: context.t('groups.r4Title'),
                body: context.t('groups.r4Body'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      padding: const EdgeInsets.all(12),
      borderColor: color.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.38,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
