import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';

/// Tek bakışta iki sistemi (Keşfet + Gruplar) ve 6/10 ekonomiyi açıklayan Nasıl Çalışır ekranı.
/// Eski V1/V2 kademeli takvim artıkları tamamen temizlenmiştir.
class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final standardTerms =
        AppEconomy.entryTermsForReputation(AppEconomy.startingReputation);
    final myTier = app.groupEntryTerms.tier;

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
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
          children: [
            // Üst özet kartı
            AppCard(
              padding: const EdgeInsets.all(16),
              borderColor: c.accentBorder,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('how.heroFormula'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.t('how.heroSub'),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.48,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // 2 Sistem Karşılaştırması
            SectionHeader(context.t('how.compareTitle')),
            AppCard(
              padding: const EdgeInsets.all(15),
              backgroundColor: c.surfaceElevated,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('how.discoverBlockTitle'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: c.statusSuccess,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.t('how.discoverBlockBody', {
                      'reward': '${AppEconomy.discoverRewardPoints}',
                      'limit': '${AppEconomy.discoverDailyLimit}',
                      'max': '${AppEconomy.discoverDailyMaxPoints}',
                      'slotCost': '${AppEconomy.discoverSlotCost}',
                    }),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.48,
                      color: c.textBody,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.all(15),
              backgroundColor: c.surfaceElevated,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('how.groupBlockTitle'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: c.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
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
                      fontSize: 13,
                      height: 1.48,
                      color: c.textBody,
                    ),
                  ),
                ],
              ),
            ),

            // 4 Aşama + %70 / 3 İhtar Günlük Kuralı (6/10 Model)
            SectionHeader(context.t('rules.phasesTitle')),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PhaseLine(
                    title: context.t('rules.p1Title'),
                    body: context.t('rules.p1Body'),
                  ),
                  const SizedBox(height: 10),
                  const HairlineDivider(),
                  const SizedBox(height: 10),
                  _PhaseLine(
                    title: context.t('rules.p2Title'),
                    body: context.t('rules.p2Body'),
                  ),
                  const SizedBox(height: 10),
                  const HairlineDivider(),
                  const SizedBox(height: 10),
                  _PhaseLine(
                    title: context.t('rules.p3Title'),
                    body: context.t('rules.p3Body'),
                  ),
                  const SizedBox(height: 10),
                  const HairlineDivider(),
                  const SizedBox(height: 10),
                  _PhaseLine(
                    title: context.t('rules.p4Title'),
                    body: context.t('rules.p4Body'),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.warnSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.warnBorder),
                    ),
                    child: Text(
                      context.t('rules.dailyBody'),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 6 Kademeli Güven Puanı Tablosu
            SectionHeader(context.t('rules.repTableTitle')),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    color: c.surfaceElevated,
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
                    _RepTierRow(
                      terms: terms,
                      isMine: terms.tier == myTier,
                    ),
                  ],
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
                    leading: Icon(
                      Icons.gavel_outlined,
                      size: 20,
                      color: c.accent,
                    ),
                    title: context.t('how.g1Title'),
                    subtitle: context.t('how.g1Body'),
                  ),
                  const HairlineDivider(indent: 16, endIndent: 16),
                  ListRow(
                    leading: Icon(
                      Icons.hide_image_outlined,
                      size: 20,
                      color: c.statusSuccess,
                    ),
                    title: context.t('how.g2Title'),
                    subtitle: context.t('how.g2Body'),
                  ),
                  const HairlineDivider(indent: 16, endIndent: 16),
                  ListRow(
                    leading: Icon(
                      Icons.security_outlined,
                      size: 20,
                      color: c.accent,
                    ),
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
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              faqs[i].$2,
                              style: TextStyle(
                                fontSize: 13,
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

class _PhaseLine extends StatelessWidget {
  const _PhaseLine({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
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
    );
  }
}

class _RepTierRow extends StatelessWidget {
  const _RepTierRow({required this.terms, required this.isMine});

  final GroupEntryTerms terms;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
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
                Text(
                  isMine
                      ? '${context.t(terms.tier.labelKey)} · ${context.t('rep.youTag')}'
                      : context.t(terms.tier.labelKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isMine ? FontWeight.w800 : FontWeight.w600,
                    color: !terms.canJoin
                        ? c.statusError
                        : isMine
                            ? c.accent
                            : c.textPrimary,
                  ),
                ),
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
