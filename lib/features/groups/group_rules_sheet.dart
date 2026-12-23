import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';

/// Opak Grup Kuralları alt sayfasını açar (`surfaceOpaque` + `Colors.black54` perde).
Future<void> showGroupRulesSheet(BuildContext context) {
  final c = AppColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black54,
    backgroundColor: c.surfaceOpaque,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.sheetRadius),
      ),
    ),
    builder: (_) => const FractionallySizedBox(
      heightFactor: 0.9,
      child: GroupRulesSheet(),
    ),
  );
}

/// 4 aşama, günlük %70 / 3 ihtar kuralı, 6 kademeli Güven Puanı tablosu
/// ve ayrılma/erişim kurallarını gösteren opak rehber alt sayfası.
class GroupRulesSheet extends StatelessWidget {
  const GroupRulesSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final myTier = app.groupEntryTerms.tier;

    return Material(
      color: c.surfaceOpaque,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.sheetRadius),
        ),
        side: BorderSide(color: c.borderStrong, width: 1),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.borderStrong,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('rules.title'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.t('common.close'),
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: Icon(Icons.close_rounded, color: c.textSecondary),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
            const HairlineDivider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
                children: [
                  // 1) 4 Aşama
                  SectionHeader(context.t('rules.phasesTitle')),
                  AppCard(
                    padding: EdgeInsets.zero,
                    backgroundColor: c.surfaceElevated,
                    child: Column(
                      children: [
                        _PhaseRow(
                          title: context.t('rules.p1Title'),
                          body: context.t('rules.p1Body'),
                        ),
                        const HairlineDivider(indent: 14, endIndent: 14),
                        _PhaseRow(
                          title: context.t('rules.p2Title'),
                          body: context.t('rules.p2Body'),
                        ),
                        const HairlineDivider(indent: 14, endIndent: 14),
                        _PhaseRow(
                          title: context.t('rules.p3Title'),
                          body: context.t('rules.p3Body'),
                        ),
                        const HairlineDivider(indent: 14, endIndent: 14),
                        _PhaseRow(
                          title: context.t('rules.p4Title'),
                          body: context.t('rules.p4Body'),
                        ),
                      ],
                    ),
                  ),

                  // 2) Günlük Kurallar (%70 / 3 ihtar)
                  SectionHeader(context.t('rules.dailyTitle')),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    backgroundColor: c.surfaceElevated,
                    child: Text(
                      context.t('rules.dailyBody'),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.48,
                        color: c.textBody,
                      ),
                    ),
                  ),

                  // 3) Güven Puanı Tablosu (6 Kademe)
                  SectionHeader(context.t('rules.repTableTitle')),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        Container(
                          color: c.surfaceElevated,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: Text(
                                  context.t('rules.colTier'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  context.t('rules.colEntry'),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  context.t('rules.colRefund'),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  context.t('rules.colFee'),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final terms in AppEconomy.reputationTiers) ...[
                          const HairlineDivider(),
                          _TierRow(
                            terms: terms,
                            isMine: terms.tier == myTier,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // 4) Ayrılma ve Erişim Kuralları
                  SectionHeader(context.t('rules.leaveTitle')),
                  AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    backgroundColor: c.surfaceElevated,
                    child: Column(
                      children: [
                        _BulletLine(
                          dotColor: c.statusWarn,
                          text: context.t('rules.leave1'),
                        ),
                        const HairlineDivider(indent: 14, endIndent: 14),
                        _BulletLine(
                          dotColor: c.statusError,
                          text: context.t('rules.leave2'),
                        ),
                        const HairlineDivider(indent: 14, endIndent: 14),
                        _BulletLine(
                          dotColor: c.statusWarn,
                          text: context.t('rules.leave3'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhaseRow extends StatelessWidget {
  const _PhaseRow({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TierRow extends StatelessWidget {
  const _TierRow({required this.terms, required this.isMine});

  final GroupEntryTerms terms;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tierLabel = context.t(terms.tier.labelKey);
    return Container(
      color: isMine ? c.accentSoft : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        tierLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isMine ? FontWeight.w800 : FontWeight.w600,
                          color: !terms.canJoin
                              ? c.statusError
                              : isMine
                                  ? c.accent
                                  : c.textPrimary,
                        ),
                      ),
                    ),
                    if (isMine) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: c.accentSoft,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: c.accentBorder),
                        ),
                        child: Text(
                          context.t('rep.youTag'),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  '${terms.rangeLabel} ${context.t('rep.unit')}',
                  style: kMono.copyWith(fontSize: 11, color: c.textMuted),
                ),
              ],
            ),
          ),
          if (!terms.canJoin)
            Expanded(
              flex: 6,
              child: Text(
                context.t('rules.restrictedCell'),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: c.statusError,
                ),
              ),
            )
          else ...[
            Expanded(
              flex: 2,
              child: Text(
                '${terms.entryPoints}',
                textAlign: TextAlign.right,
                style: kMono.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${terms.refundPoints}',
                textAlign: TextAlign.right,
                style: kMono.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: c.statusSuccess,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${terms.feePoints}',
                textAlign: TextAlign.right,
                style: kMono.copyWith(
                  fontSize: 12.5,
                  color: c.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.dotColor, required this.text});

  final Color dotColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                fontSize: 12.5,
                height: 1.45,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
