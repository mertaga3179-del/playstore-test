import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';

/// Grup kuralları rehberini alt sayfa (modal sheet) olarak açar.
Future<void> showGroupRulesSheet(BuildContext context) {
  final c = AppColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.surfaceCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => const FractionallySizedBox(
      heightFactor: 0.9,
      child: GroupRulesSheet(),
    ),
  );
}

/// 4 aşama, günlük %70 / 3 ihtar kuralı, 6 kademeli Güven Puanı tablosu
/// ve ayrılma/erişim kurallarını gösteren temiz rehber.
class GroupRulesSheet extends StatelessWidget {
  const GroupRulesSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final myTier = app.groupEntryTerms.tier;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.t('rules.title'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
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
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                // 1) 4 Aşama
                _RulesHeading(context.t('rules.phasesTitle')),
                _PhaseRow(
                  title: context.t('rules.p1Title'),
                  body: context.t('rules.p1Body'),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _PhaseRow(
                  title: context.t('rules.p2Title'),
                  body: context.t('rules.p2Body'),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _PhaseRow(
                  title: context.t('rules.p3Title'),
                  body: context.t('rules.p3Body'),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _PhaseRow(
                  title: context.t('rules.p4Title'),
                  body: context.t('rules.p4Body'),
                ),
                const HairlineDivider(),

                // 2) Günlük Kurallar (%70 / 3 ihtar)
                _RulesHeading(context.t('rules.dailyTitle')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  child: Text(
                    context.t('rules.dailyBody'),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                const HairlineDivider(),

                // 3) Güven Puanı Tablosu (6 Kademe)
                _RulesHeading(context.t('rules.repTableTitle')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          context.t('rules.colTier'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          context.t('rules.colEntry'),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          context.t('rules.colRefund'),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          context.t('rules.colFee'),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                for (var i = 0;
                    i < AppEconomy.reputationTiers.length;
                    i++) ...[
                  _TierRow(
                    terms: AppEconomy.reputationTiers[i],
                    isMine: AppEconomy.reputationTiers[i].tier == myTier,
                  ),
                  if (i < AppEconomy.reputationTiers.length - 1)
                    const HairlineDivider(indent: 16, endIndent: 16),
                ],
                const HairlineDivider(),

                // 4) Ayrılma ve Erişim Kuralları
                _RulesHeading(context.t('rules.leaveTitle')),
                _BulletLine(
                  dotColor: c.statusWarn,
                  text: context.t('rules.leave1'),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _BulletLine(
                  dotColor: c.statusError,
                  text: context.t('rules.leave2'),
                ),
                const HairlineDivider(indent: 16, endIndent: 16),
                _BulletLine(
                  dotColor: c.statusWarn,
                  text: context.t('rules.leave3'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RulesHeading extends StatelessWidget {
  const _RulesHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: c.textSecondary,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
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
      color: isMine ? c.accent.withValues(alpha: 0.08) : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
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
                          fontSize: 13.5,
                          fontWeight: isMine ? FontWeight.w700 : FontWeight.w600,
                          color: terms.canJoin ? c.textPrimary : c.statusError,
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
                          color: c.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          context.t('rep.youTag'),
                          style: TextStyle(
                            fontSize: 11,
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
                  style: kMono.copyWith(fontSize: 11.5, color: c.textMuted),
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
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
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
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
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
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.accent,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${terms.feePoints}',
                textAlign: TextAlign.right,
                style: kMono.copyWith(
                  fontSize: 13,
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
