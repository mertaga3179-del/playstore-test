import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/services/escrow_engine.dart';
import '../../core/theme/app_theme.dart';

/// Canlı infografikli, kademeli puan takvimli ve SSS akordeonlu Nasıl Çalışır ekranı.
class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    final processSteps = [
      (
        c.accentPurple,
        Icons.lock_clock_rounded,
        context.t('how.p1Title'),
        context.t('how.p1Body'),
      ),
      (
        c.accentBlue,
        Icons.event_available_rounded,
        context.t('how.p2Title'),
        context.t('how.p2Body'),
      ),
      (
        c.accentGreen,
        Icons.verified_user_rounded,
        context.t('how.p3Title'),
        context.t('how.p3Body'),
      ),
      (
        c.accentAmber,
        Icons.assessment_rounded,
        context.t('how.p4Title'),
        context.t('how.p4Body'),
      ),
    ];

    final dayColors = <int, Color>{
      1: c.accentPurple,
      4: c.accentBlue,
      7: c.accentGreen,
      11: c.accentOrange,
      14: c.accentAmber,
    };

    final guards = [
      (
        c.accentBlueLight,
        Icons.gavel_rounded,
        context.t('how.g1Title'),
        context.t('how.g1Body'),
      ),
      (
        c.accentGreen,
        Icons.hide_image_outlined,
        context.t('how.g2Title'),
        context.t('how.g2Body'),
      ),
      (
        c.accentPurple,
        Icons.security_rounded,
        context.t('how.g3Title'),
        context.t('how.g3Body'),
      ),
    ];

    final faqs = [
      (context.t('how.q1'), context.t('how.a1')),
      (context.t('how.q2'), context.t('how.a2')),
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
            // Üst kahraman denklem kartı
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1B2B4B),
                    Color(0xFF281D46),
                  ],
                ),
                border: Border.all(
                  color: c.accentBlue.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.rocket_launch_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.t('how.heroFormula'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.t('how.heroSub'),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: Color(0xFFD5DFF0),
                    ),
                  ),
                ],
              ),
            ),

            SectionHeader(context.t('how.processTitle')),
            for (var i = 0; i < processSteps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProcessCard(
                  accent: processSteps[i].$1,
                  icon: processSteps[i].$2,
                  title: processSteps[i].$3,
                  body: processSteps[i].$4,
                ),
              ),

            // Kademeli Puan / Kontrol Takvimi (EscrowEngine sabitlerinden okunur)
            SectionHeader(context.t('how.scheduleTitle')),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final cp in kCheckpoints) ...[
                    _ScheduleRow(
                      dayLabel: context.t('how.scheduleDay', {'d': '$cp'}),
                      percent: kCheckpointPercent[cp]!,
                      color: dayColors[cp] ?? c.accentBlue,
                    ),
                    if (cp != kCheckpoints.last) const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 12),
                  Divider(color: c.borderSubtle),
                  const SizedBox(height: 8),
                  Text(
                    context.t('how.scheduleNote', {
                      'w': '${EscrowRules.checkpointWindow.inHours}',
                      'g': '${EscrowRules.graceWindow.inHours}',
                      'b': '${EscrowRules.completionTrustBonus}',
                    }),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            SectionHeader(context.t('how.guardTitle')),
            for (final g in guards)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProcessCard(
                  accent: g.$1,
                  icon: g.$2,
                  title: g.$3,
                  body: g.$4,
                ),
              ),

            SectionHeader(context.t('how.faqTitle')),
            for (final (q, a) in faqs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 2),
                      childrenPadding:
                          const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      title: Text(
                        q,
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
                            a,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProcessCard extends StatelessWidget {
  const _ProcessCard({
    required this.accent,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: accent.withValues(alpha: 0.35),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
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
          ),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.dayLabel,
    required this.percent,
    required this.color,
  });

  final String dayLabel;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      children: [
        SizedBox(
          width: 66,
          child: Text(
            dayLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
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
              minHeight: 8,
              backgroundColor: c.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(color),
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
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
