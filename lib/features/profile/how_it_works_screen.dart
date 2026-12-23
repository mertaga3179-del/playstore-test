import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/services/escrow_engine.dart';
import '../../core/theme/app_theme.dart';

/// Tek bakışta iki sistemi (Keşfet + Gruplar) ve 6/10 ekonomiyi açıklayan Nasıl Çalışır ekranı.
class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final standardTerms =
        AppEconomy.entryTermsForReputation(AppEconomy.startingReputation);

    final faqs = [
      (
        context.t('how.q1'),
        context.t('how.a1', {
          'limit': '${AppEconomy.discoverDailyLimit}',
          'max': '${AppEconomy.discoverDailyMaxPoints}',
        }),
      ),
      (
        context.t('how.q2'),
        context.t('how.a2', {
          'entry': '${standardTerms.entryPoints}',
          'refund': '${standardTerms.refundPoints}',
          'gp': '${AppEconomy.reputationFinishBonus}',
        }),
      ),
      (context.t('how.q3'), context.t('how.a3')),
      (context.t('how.q4'), context.t('how.a4')),
      (context.t('how.q5'), context.t('how.a5')),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.t('how.title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Üst özet
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('how.heroFormula'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.t('how.heroSub'),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // 2 Sistem Karşılaştırması
            SectionHeader(context.t('how.compareTitle')),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusDot(
                    label: context.t('how.discoverBlockTitle'),
                    color: c.accent,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.t('how.discoverBlockBody', {
                      'reward': '${AppEconomy.discoverRewardPoints}',
                      'limit': '${AppEconomy.discoverDailyLimit}',
                      'max': '${AppEconomy.discoverDailyMaxPoints}',
                      'slotCost': '${AppEconomy.discoverSlotCost}',
                    }),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const HairlineDivider(),
                  const SizedBox(height: 14),
                  StatusDot(
                    label: context.t('how.groupBlockTitle'),
                    color: c.textPrimary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.t('how.groupBlockBody', {
                      'active': '${AppEconomy.groupActiveSeats}',
                      'backup': '${AppEconomy.groupBackupSeats}',
                      'total': '${AppEconomy.groupTotalSeats}',
                      'entry': '${standardTerms.entryPoints}',
                      'refund': '${standardTerms.refundPoints}',
                      'fee': '${standardTerms.feePoints}',
                      'gp': '${AppEconomy.reputationFinishBonus}',
                    }),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Kademeli Kontrol Takvimi (EscrowEngine sabitlerinden okunur)
            SectionHeader(context.t('how.scheduleTitle')),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final cp in kCheckpoints) ...[
                    _ScheduleRow(
                      dayLabel: context.t('how.scheduleDay', {'d': '$cp'}),
                      percent: kCheckpointPercent[cp]!,
                    ),
                    if (cp != kCheckpoints.last) const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 12),
                  const HairlineDivider(),
                  const SizedBox(height: 10),
                  Text(
                    context.t('how.scheduleNote', {
                      'w': '${EscrowRules.checkpointWindow.inHours}',
                      'g': '${EscrowRules.graceWindow.inHours}',
                      'b': '${EscrowRules.completionTrustBonus}',
                    }),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Adalet ve Gizlilik Güvenceleri
            SectionHeader(context.t('how.guardTitle')),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListRow(
                    leading: Icon(Icons.gavel_outlined,
                        size: 20, color: c.accent),
                    title: context.t('how.g1Title'),
                    subtitle: context.t('how.g1Body'),
                  ),
                  const HairlineDivider(indent: 16, endIndent: 16),
                  ListRow(
                    leading: Icon(Icons.hide_image_outlined,
                        size: 20, color: c.accent),
                    title: context.t('how.g2Title'),
                    subtitle: context.t('how.g2Body'),
                  ),
                  const HairlineDivider(indent: 16, endIndent: 16),
                  ListRow(
                    leading: Icon(Icons.security_outlined,
                        size: 20, color: c.accent),
                    title: context.t('how.g3Title'),
                    subtitle: context.t('how.g3Body'),
                  ),
                ],
              ),
            ),

            // 5 Açılır SSS Akordeon
            SectionHeader(context.t('how.faqTitle')),
            AppCard(
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: Column(
                  children: [
                    for (var i = 0; i < faqs.length; i++) ...[
                      ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 2,
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        title: Text(
                          faqs[i].$1,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              faqs[i].$2,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (i < faqs.length - 1)
                        const HairlineDivider(indent: 16, endIndent: 16),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.dayLabel,
    required this.percent,
  });

  final String dayLabel;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(
            dayLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (percent / 35).clamp(0.1, 1.0),
              minHeight: 6,
              backgroundColor: c.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(c.accent),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 44,
          child: Text(
            '%$percent',
            textAlign: TextAlign.right,
            style: kMono.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
