import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../moderation/report_dialog.dart';

/// Sistem doğrulamalı katılımcı listesi — doğal Türkçe isimler, tutarlı sıralama;
/// geliştirici Onayla/İtiraz Et butonları ve teknik kodlar içermez.
class AppParticipantsScreen extends StatelessWidget {
  const AppParticipantsScreen({super.key, required this.listing});

  final Listing listing;

  static const List<String> _naturalNames = [
    'Selin Aydın',
    'Emre Demir',
    'Kaan Yılmaz',
    'Zeynep Koç',
    'Burak Şahin',
    'Elif Arslan',
    'Mert Çelik',
    'Ayşe Kaya',
    'Ozan Yıldız',
    'Buse Öztürk',
    'Kerem Aksoy',
    'Derya Güneş',
    'Arda Polat',
    'Nazlı Erdem',
    'Caner Özkan',
    'İrem Karaca',
  ];

  static String displayNameForIndex(int index) =>
      _naturalNames[index % _naturalNames.length];

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final testers = app.testers[listing.id] ?? const <Tester>[];

    return Scaffold(
      appBar: AppBar(title: Text(context.t('participants.title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  AppIconBadge.fromListing(listing, size: 46, radius: 13),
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
                            fontWeight: FontWeight.w800,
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
                        if (!AppConfig.isSupabaseConfigured) ...[
                          const SizedBox(height: 6),
                          RewardChip.amber(
                            context,
                            context.t('common.sampleDemoData'),
                          ),
                        ],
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
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(AppTheme.inputRadius),
                border: Border.all(color: c.accentBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 19,
                    color: c.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.t('participants.infoStrip'),
                      style: TextStyle(
                        fontSize: 12.5,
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
                    displayName: displayNameForIndex(i),
                    avatarColorIndex: i,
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
    required this.displayName,
    required this.avatarColorIndex,
    required this.listingId,
    required this.tester,
  });

  final String displayName;
  final int avatarColorIndex;
  final String listingId;
  final Tester tester;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final days = tester.completedDays.clamp(1, 14);
    final progress = (days / 14).clamp(0.05, 1.0);
    final (gStart, gEnd) = AppIconBadge
        .colorChoices[avatarColorIndex % AppIconBadge.colorChoices.length];

    final (String statusLabel, Color statusColor) = switch (tester) {
      _ when tester.completedDays >= 14 => (
          context.t('participants.statusCompleted'),
          c.accent,
        ),
      _ when tester.verificationDecision == VerificationDecision.suspicious => (
          context.t('participants.statusReview'),
          c.statusWarn,
        ),
      _
          when tester.status == TesterStatus.delayed ||
              tester.status == TesterStatus.eliminated =>
        (
          context.t('participants.statusDelayed'),
          c.statusError,
        ),
      _ => (
          context.t('participants.statusVerified'),
          c.statusSuccess,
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
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [gStart, gEnd],
                  ),
                ),
                child: Text(
                  _initials(displayName),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: 14.5,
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
                  targetLabel: displayName,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: c.surfaceTrack,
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
                  fontSize: 11.5,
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
                  color: c.statusWarn,
                ),
              ),
            if (feedback != null && feedback.isNotEmpty)
              Text(
                feedback,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: c.textSecondary,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
