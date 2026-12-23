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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            AppCard(
              borderColor:
                  done >= 4 ? c.accentGreen.withValues(alpha: 0.55) : null,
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
                            color: done >= 4 ? c.accentGreen : c.textPrimary,
                          ),
                        ),
                      ),
                      StatusPill(
                        '$done / 4',
                        color: done >= 4 ? c.accentGreen : c.accentOrange,
                        mono: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      backgroundColor: c.surfaceElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        done >= 4 ? c.accentGreen : c.accentOrange,
                      ),
                    ),
                  ),
                  if (done >= 4) ...[
                    const SizedBox(height: 10),
                    Text(
                      context.t('guide.doneHint'),
                      style: TextStyle(
                        fontSize: 13,
                        color: c.accentGreen,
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
      borderColor: checked ? c.accentGreen.withValues(alpha: 0.5) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: checked ? c.accentGreen : c.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: checked ? c.accentGreen : c.borderSubtle,
                ),
              ),
              child: Icon(
                checked ? Icons.check_rounded : Icons.circle_outlined,
                size: 17,
                color: checked ? Colors.white : c.textMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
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
      ),
    );
  }
}
