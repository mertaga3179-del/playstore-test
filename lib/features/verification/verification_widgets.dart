import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/verification/verification_decision_engine.dart';
import '../../core/verification/verification_service.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';

/// Doğrulama ve Ara Kontrol ekranlarının üstündeki kompakt uygulama + gün ilerleme kartı.
class CheckpointAppHeader extends StatelessWidget {
  const CheckpointAppHeader({
    super.key,
    required this.listing,
    required this.day,
    this.subtitle,
  });

  final Listing listing;
  final int day;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final clamped = day.clamp(1, 14);
    final progress = (clamped / 14).clamp(0.07, 1.0);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              AppIconBadge.fromListing(listing, size: 48, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle ?? listing.developer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                context.t('discover.dayProgress', {
                  'a': '$clamped',
                  'b': '14',
                }),
                color: c.accentBlueLight,
                mono: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: c.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(c.accentBlue),
            ),
          ),
        ],
      ),
    );
  }
}

/// 3 adımlı görsel rehber + "Ekran Görüntüsü Seç ve Doğrula" + 3 sonuçlu sade kart +
/// (yalnızca `kDebugMode` içinde kapalı duran Demo Simülasyon alanı).
class ScreenshotVerificationSection extends StatelessWidget {
  const ScreenshotVerificationSection({
    super.key,
    required this.checkpointDay,
    required this.outcome,
    required this.busy,
    required this.onPickImage,
    required this.onRunScenario,
    this.pointsForCheckpoint,
  });

  final int checkpointDay;
  final VerificationOutcome? outcome;
  final bool busy;
  final VoidCallback onPickImage;
  final ValueChanged<VerificationScenario> onRunScenario;
  final int? pointsForCheckpoint;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final promptKey =
        VerificationDecisionEngine.screenPromptKeyForDay(checkpointDay);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(context.t('verify.stepsTitle')),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.screenshot_outlined,
                      size: 18, color: c.accentBlueLight),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.t(promptKey),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _GuideLine(text: context.t('verify.step1')),
              const SizedBox(height: 6),
              _GuideLine(text: context.t('verify.step2')),
              const SizedBox(height: 6),
              _GuideLine(text: context.t('verify.step3')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 14, color: c.accentGreen),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.t('verify.privacyNote'),
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PrimaryActionButton(
          label: context.t('verify.pickAndVerify'),
          icon: Icons.photo_library_outlined,
          busy: busy,
          onPressed: busy ? null : onPickImage,
        ),
        if (outcome != null) ...[
          const SizedBox(height: 14),
          VerificationOutcomeCard(
            outcome: outcome!,
            pointsEarned: pointsForCheckpoint,
          ),
        ],
        if (kDebugMode) ...[
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: false,
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                title: Text(
                  context.t('verify.demoSimulation'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.textSecondary,
                  ),
                ),
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in VerificationScenario.values)
                          OutlinedButton(
                            onPressed: busy ? null : () => onRunScenario(s),
                            child: Text(context.t('verify.scenario.${s.name}')),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _GuideLine extends StatelessWidget {
  const _GuideLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Text(
      text,
      style: TextStyle(fontSize: 13, height: 1.4, color: c.textSecondary),
    );
  }
}

/// 3 sonuçlu sade doğrulama kartı (Doğrulandı / Sistem İncelemesinde / Geçersiz).
/// Teknik hash/Hamming/OCR iç detayları gösterilmez.
class VerificationOutcomeCard extends StatelessWidget {
  const VerificationOutcomeCard({
    super.key,
    required this.outcome,
    this.pointsEarned,
  });

  final VerificationOutcome outcome;
  final int? pointsEarned;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (Color color, IconData icon, String titleKey, String subtitleKey) =
        switch (outcome.decision) {
      VerificationDecision.passed => (
          c.accentGreen,
          Icons.check_circle_rounded,
          'verify.decision.passed',
          'verify.decision.passedDesc',
        ),
      VerificationDecision.suspicious => (
          c.accentOrange,
          Icons.schedule_rounded,
          'verify.decision.suspicious',
          'verify.decision.suspiciousDesc',
        ),
      VerificationDecision.rejected => (
          c.accentRed,
          Icons.error_rounded,
          'verify.decision.rejected',
          'verify.decision.rejectedDesc',
        ),
    };

    return AppCard(
      borderColor: color.withValues(alpha: 0.65),
      backgroundColor: color.withValues(alpha: 0.08),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.t(titleKey),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ),
                    if (outcome.decision == VerificationDecision.passed &&
                        pointsEarned != null)
                      StatusPill(
                        context.t('discover.points', {'n': '$pointsEarned'}),
                        color: c.accentGreen,
                        mono: true,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  context.t(outcome.reasonCode.l10nKey),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.t(subtitleKey),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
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
