import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme.dart';
import '../../core/verification/verification_decision_engine.dart';
import '../../core/verification/verification_service.dart';
import '../../core/widgets.dart';

/// Gün bazlı ekran yönlendirmesi + gerçek ekran görüntüsü seçici +
/// (yalnızca debug modda) katlanabilir Demo Simülasyon + 3 sonuçlu karar kartı.
class ScreenshotVerificationSection extends StatelessWidget {
  const ScreenshotVerificationSection({
    super.key,
    required this.checkpointDay,
    required this.outcome,
    required this.busy,
    required this.onPickImage,
    required this.onRunScenario,
  });

  final int checkpointDay;
  final VerificationOutcome? outcome;
  final bool busy;
  final VoidCallback onPickImage;
  final ValueChanged<VerificationScenario> onRunScenario;

  @override
  Widget build(BuildContext context) {
    final promptKey =
        VerificationDecisionEngine.screenPromptKeyForDay(checkpointDay);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(context.t('verify.screenGuide')),
        Panel(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.screenshot_outlined, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(context.t(promptKey))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: busy ? null : onPickImage,
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: Text(context.t('verify.pickAndVerify')),
          ),
        ),
        if (kDebugMode) ...[
          const SizedBox(height: 10),
          Panel(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                title: Text(
                  context.t('verify.demoSimulation'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.secondary,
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
        if (outcome != null) ...[
          const SizedBox(height: 12),
          VerificationOutcomeCard(outcome: outcome!),
        ],
      ],
    );
  }
}

class VerificationOutcomeCard extends StatelessWidget {
  const VerificationOutcomeCard({super.key, required this.outcome});

  final VerificationOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (Color color, String titleKey, String subtitleKey) =
        switch (outcome.decision) {
      VerificationDecision.passed => (
          StatusColors.ok(context),
          'verify.decision.passed',
          'verify.decision.passedDesc',
        ),
      VerificationDecision.suspicious => (
          StatusColors.warn(context),
          'verify.decision.suspicious',
          'verify.decision.suspiciousDesc',
        ),
      VerificationDecision.rejected => (
          cs.error,
          'verify.decision.rejected',
          'verify.decision.rejectedDesc',
        ),
    };

    return Panel(
      borderColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tag(context.t(titleKey), color: color),
              const Spacer(),
              Text(
                'dHash ${outcome.dHash.substring(0, 8)}…',
                style: kMono.copyWith(fontSize: 11, color: cs.secondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.t(outcome.reasonCode.l10nKey),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            context.t(subtitleKey),
            style: TextStyle(fontSize: 13, color: cs.secondary),
          ),
          const SizedBox(height: 8),
          KeyValueRow(context.t('verify.dhashLabel'), outcome.dHash, mono: true),
          if (outcome.minHammingDistance != null)
            KeyValueRow(
              context.t('verify.hammingLabel'),
              '${outcome.minHammingDistance} / 64',
              mono: true,
            ),
          KeyValueRow(
            context.t('verify.ocrCharsLabel'),
            '${outcome.ocrCharCount}',
            mono: true,
          ),
        ],
      ),
    );
  }
}
