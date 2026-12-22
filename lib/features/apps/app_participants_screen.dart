import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../moderation/report_dialog.dart';

/// Sistem doğrulamalı anonim katılımcı listesi (Onayla / İtiraz Et ve ham kodlar içermez).
class AppParticipantsScreen extends StatelessWidget {
  const AppParticipantsScreen({super.key, required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final testers = app.testers[listing.id] ?? const <Tester>[];

    return Scaffold(
      appBar: AppBar(title: Text(context.t('participants.title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  AppIconBadge.fromListing(listing, size: 46, radius: 12),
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
                          context.t('apps.testersProgress', {
                            'a': '${listing.filledSlots}',
                            'b': '${listing.totalSlots}',
                          }),
                          style: kMono.copyWith(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Otomatik sistem doğrulama bilgi şeridi
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.accentBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.inputRadius),
                border: Border.all(color: c.accentBlue.withValues(alpha: 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_outlined,
                      size: 19, color: c.accentBlueLight),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.t('participants.infoStrip'),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (testers.isEmpty)
              EmptyStateView(
                message: context.t('participants.empty'),
              )
            else
              for (var i = 0; i < testers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ParticipantCard(
                    index: i + 1,
                    listingId: listing.id,
                    tester: testers[i],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _ParticipantCard extends StatelessWidget {
  const _ParticipantCard({
    required this.index,
    required this.listingId,
    required this.tester,
  });

  final int index;
  final String listingId;
  final Tester tester;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final days = tester.completedDays.clamp(1, 14);
    final progress = (days / 14).clamp(0.05, 1.0);

    final (String statusLabel, Color statusColor) = switch (tester) {
      _ when tester.completedDays >= 14 => (
          context.t('participants.statusCompleted'),
          c.accentBlueLight,
        ),
      _ when tester.verificationDecision == VerificationDecision.suspicious => (
          context.t('participants.statusReview'),
          c.accentOrange,
        ),
      _
          when tester.status == TesterStatus.delayed ||
              tester.status == TesterStatus.eliminated =>
        (
          context.t('participants.statusDelayed'),
          c.accentRed,
        ),
      _ => (
          context.t('participants.statusVerified'),
          c.accentGreen,
        ),
    };

    final feedback = tester.feedbackNote?.trim();

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.t('participants.rowTitle', {'n': '$index'}),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    StatusPill(statusLabel, color: statusColor),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.t('participants.reportBtn'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(Icons.flag_outlined, size: 19, color: c.textMuted),
                onPressed: () => showContentReportDialog(
                  context,
                  targetType: ReportTargetType.feedback,
                  targetId: '$listingId:${tester.id}',
                  targetLabel:
                      context.t('participants.rowTitle', {'n': '$index'}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: c.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                context.t('participants.dayProgress', {
                  'a': '$days',
                  'b': '14',
                }),
                style: kMono.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          if (tester.crashNote != CrashReport.none ||
              (feedback != null && feedback.isNotEmpty)) ...[
            const SizedBox(height: 10),
            if (tester.crashNote != CrashReport.none)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: StatusPill(
                  tester.crashNote == CrashReport.crash
                      ? context.t('participants.crashNote')
                      : context.t('participants.freezeNote'),
                  color: c.accentOrange,
                ),
              ),
            if (feedback != null && feedback.isNotEmpty)
              Text(
                feedback,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: c.textSecondary,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
