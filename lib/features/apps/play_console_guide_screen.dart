import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';

/// Etkileşimli 4 adımlı Google Play Console kapalı test kurulum rehberi.
class PlayConsoleGuideScreen extends StatelessWidget {
  const PlayConsoleGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final done = app.playConsoleCompletedCount;
    final ratio = (done / 4).clamp(0.0, 1.0);

    final steps = [
      (context.t('guide.s1Title'), context.t('guide.s1Desc')),
      (context.t('guide.s2Title'), context.t('guide.s2Desc')),
      (context.t('guide.s3Title'), context.t('guide.s3Desc')),
      (context.t('guide.s4Title'), context.t('guide.s4Desc')),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.t('guide.title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            AppCard(
              borderColor: done >= 4 ? c.successBorder : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.t('guide.progress', {
                            'a': '$done',
                            'b': '4',
                          }),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: done >= 4 ? c.statusSuccess : c.textPrimary,
                          ),
                        ),
                      ),
                      done >= 4
                          ? RewardChip.emerald(context, '$done / 4', mono: true)
                          : RewardChip.amber(context, '$done / 4', mono: true),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      backgroundColor: c.surfaceTrack,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        done >= 4 ? c.statusSuccess : c.statusWarn,
                      ),
                    ),
                  ),
                  if (done >= 4) ...[
                    const SizedBox(height: 10),
                    Text(
                      context.t('guide.doneHint'),
                      style: TextStyle(
                        fontSize: 13,
                        color: c.statusSuccess,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _GuideStepCard(
                  title: steps[i].$1,
                  description: steps[i].$2,
                  checked: app.playConsoleSteps.contains(i),
                  onToggle: () {
                    HapticFeedback.selectionClick();
                    app.togglePlayConsoleStep(i);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GuideStepCard extends StatelessWidget {
  const _GuideStepCard({
    required this.title,
    required this.description,
    required this.checked,
    required this.onToggle,
  });

  final String title;
  final String description;
  final bool checked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      onTap: onToggle,
      padding: const EdgeInsets.all(14),
      backgroundColor: checked ? c.successSoft : c.surfaceCard,
      borderColor: checked ? c.successBorder : c.borderSubtle,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 24,
              height: 24,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(
                color: checked ? c.statusSuccess : c.surfaceElevated,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: checked ? c.statusSuccess : c.borderStrong,
                  width: 1.5,
                ),
              ),
              child: checked
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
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
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: c.textSecondary,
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
