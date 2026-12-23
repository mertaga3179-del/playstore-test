import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';
import 'group_join_screen.dart';
import 'group_rules_sheet.dart';
import 'groups_screen.dart';

/// Grup Detay ekranı — ilerleme, üst üste binen katılımcı şeridi, dinamik GP giriş bilgisi ve Kurallar rehberi.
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

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final current = _resolveLatest(context);
    final terms = app.groupEntryTerms;
    final tierLabel = context.t(terms.tier.labelKey);
    final ratio = current.targetSlots > 0
        ? (current.filledCount / current.targetSlots).clamp(0.0, 1.0)
        : 0.0;

    final Widget statusChip = switch (current.status) {
      BetaGroupStatus.open =>
        RewardChip.emerald(context, context.t('groups.statusOpenShort')),
      BetaGroupStatus.setup =>
        RewardChip.amber(context, context.t('groups.statusSetup')),
      BetaGroupStatus.active => RewardChip.indigo(
          context,
          context.t('groups.activeDayChip', {
            'd': '${current.currentDay}',
            'td': '${current.totalDays}',
          }),
          mono: true,
        ),
      BetaGroupStatus.completed =>
        RewardChip.emerald(context, context.t('groups.statusCompleted')),
    };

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
                // Kullanıcının güncel Güven Puanı ve dinamik giriş kartı
                AppCard(
                  onTap: () => showGroupRulesSheet(context),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  borderColor: terms.canJoin ? c.accentBorder : c.errorBorder,
                  child: Row(
                    children: [
                      Icon(
                        terms.canJoin
                            ? Icons.verified_user_outlined
                            : Icons.block_rounded,
                        size: 18,
                        color: terms.canJoin ? c.accent : c.statusError,
                      ),
                      const SizedBox(width: 10),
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
                            fontWeight: FontWeight.w700,
                            color:
                                terms.canJoin ? c.textPrimary : c.statusError,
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
                const SizedBox(height: 12),

                // İlerleme ve üst üste binen katılımcı ikon yığını (16'lı kare ızgara YOK)
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${current.filledCount}/${current.targetSlots} ${context.t('qa.statParticipants')}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kMono.copyWith(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          statusChip,
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.t('groups.targetLine', {
                          'a': '${AppEconomy.groupActiveSeats}',
                          'b': '${AppEconomy.groupBackupSeats}',
                        }),
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: c.surfaceTrack,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(c.statusSuccess),
                        ),
                      ),
                      if (current.members.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        OverlappingMemberIcons(
                          members: current.members,
                          emptySeats: current.emptyCount,
                        ),
                      ],
                    ],
                  ),
                ),

                // Neden bu grup?
                SectionHeader(context.t('groups.whyTitle')),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      _WhyLine(context.t('groups.why1')),
                      _WhyLine(context.t('groups.why2')),
                      _WhyLine(context.t('groups.why3')),
                    ],
                  ),
                ),

                // Katılımcı Uygulamalar listesi
                SectionHeader(context.t('groups.membersListTitle')),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < current.members.length; i++) ...[
                        ListRow(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          leading: AppIconBadge.fromGroupMember(
                            current.members[i],
                            size: 38,
                            radius: 10,
                          ),
                          title: current.members[i].appName,
                          subtitle: context.t(current.members[i].categoryKey),
                          trailing: current.members[i].joinedByMe
                              ? RewardChip.indigo(
                                  context,
                                  context.t('groups.myAppBadge'),
                                )
                              : null,
                        ),
                        if (i < current.members.length - 1)
                          const HairlineDivider(indent: 14, endIndent: 14),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Opak sabit alt bar
          Container(
            decoration: BoxDecoration(
              color: c.surfaceOpaque,
              border: Border(top: BorderSide(color: c.borderSubtle, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!current.hasMyApp && !terms.canJoin) ...[
                      Text(
                        context.t('groups.restrictedReason'),
                        style: TextStyle(fontSize: 12.5, color: c.statusError),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (current.hasMyApp)
                      ActionButton(
                        label: context.t('groups.goDailyTasks'),
                        onPressed: () {
                          Navigator.of(context).pop(true);
                          onOpenDailyTasks?.call();
                        },
                      )
                    else if (!terms.canJoin)
                      ActionButton(
                        label: context.t('rules.restrictedCell'),
                        onPressed: null,
                      )
                    else if (!current.isOpen)
                      ActionButton(
                        label: context.t('groups.fullInProgress'),
                        onPressed: null,
                      )
                    else
                      ActionButton(
                        label: context.t('groups.joinCtaDynamic', {
                          'entry': '${terms.entryPoints}',
                        }),
                        onPressed: () async {
                          final joined =
                              await Navigator.of(context).push<bool>(
                            MaterialPageRoute<bool>(
                              builder: (_) => GroupJoinScreen(group: current),
                            ),
                          );
                          if (joined == true && context.mounted) {
                            Navigator.of(context).pop(true);
                            onOpenDailyTasks?.call();
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhyLine extends StatelessWidget {
  const _WhyLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: c.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: c.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
