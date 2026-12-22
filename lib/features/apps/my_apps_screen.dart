import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../report/qa_reports_screen.dart';
import 'add_app_screen.dart';
import 'app_participants_screen.dart';
import 'play_console_guide_screen.dart';

/// Sekme 3 — Uygulamalarım (Play Console rehberi, uygulama ekleme ve sistem doğrulamalı katılımcılar).
class MyAppsScreen extends StatefulWidget {
  const MyAppsScreen({super.key});

  @override
  State<MyAppsScreen> createState() => _MyAppsScreenState();
}

class _MyAppsScreenState extends State<MyAppsScreen> {
  int _lastSignal = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final signal = context.app.addListingSignal;
    if (signal != _lastSignal) {
      _lastSignal = signal;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openAddApp();
      });
    }
  }

  Future<void> _openAddApp() async {
    await Navigator.of(context).push<Listing>(
      MaterialPageRoute<Listing>(builder: (_) => const AddAppScreen()),
    );
  }

  void _openGuide() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlayConsoleGuideScreen()),
    );
  }

  void _openAppReport(Listing listing) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QaReportsScreen(initialListingId: listing.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final mine = app.myListings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          context.t('apps.subtitle'),
          style: TextStyle(fontSize: 13, color: c.textSecondary),
        ),
        const SizedBox(height: 12),
        // En üstte belirgin + Yeni Uygulama Ekle butonu
        PrimaryActionButton(
          icon: Icons.add_rounded,
          label: context.t('apps.addBtn'),
          onPressed: _openAddApp,
        ),
        const SizedBox(height: 14),
        // Play Console Kurulum Uyarı / Tamamlandı Bandı
        _PlayConsoleBanner(
          completedSteps: app.playConsoleCompletedCount,
          onTapGuide: _openGuide,
        ),
        if (app.listingPaused) ...[
          const SizedBox(height: 12),
          NoticeStrip(
            error: true,
            title: context.t('dev.pausedTitle'),
            text: context.t('dev.pausedText'),
          ),
        ],
        const SizedBox(height: 16),
        if (mine.isEmpty)
          EmptyStateView(
            message: context.t('apps.empty'),
            actionLabel: context.t('apps.addBtn'),
            onAction: _openAddApp,
          )
        else
          for (final l in mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _MyAppCard(
                listing: l,
                onParticipants: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AppParticipantsScreen(listing: l),
                  ),
                ),
                onReport: () => _openAppReport(l),
                onTogglePause: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final willPause = !l.isPaused;
                  final msg = context.t(
                    willPause ? 'apps.pausedToast' : 'apps.resumedToast',
                  );
                  await app.toggleMyListingPaused(l);
                  messenger.showSnackBar(SnackBar(content: Text(msg)));
                },
              ),
            ),
      ],
    );
  }
}

class _PlayConsoleBanner extends StatelessWidget {
  const _PlayConsoleBanner({
    required this.completedSteps,
    required this.onTapGuide,
  });

  final int completedSteps;
  final VoidCallback onTapGuide;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ready = completedSteps >= 4;

    if (ready) {
      return AppCard(
        onTap: onTapGuide,
        padding: const EdgeInsets.all(14),
        backgroundColor: c.accentGreen.withValues(alpha: 0.10),
        borderColor: c.accentGreen.withValues(alpha: 0.45),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.accentGreen.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.verified_rounded, color: c.accentGreen),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('apps.bannerReadyTitle'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.accentGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t('apps.bannerReadySub'),
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.accentGreen),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(14),
      backgroundColor: c.accentOrange.withValues(alpha: 0.10),
      borderColor: c.accentOrange.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.accentOrange.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.tune_rounded, color: c.accentOrange),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('apps.bannerPendingTitle'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.t('apps.bannerProgress', {
                        'a': '$completedSteps',
                        'b': '4',
                      }),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.accentOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              label: Text(context.t('apps.bannerGuideBtn')),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: c.accentOrange,
                side: BorderSide(color: c.accentOrange.withValues(alpha: 0.5)),
              ),
              onPressed: onTapGuide,
            ),
          ),
        ],
      ),
    );
  }
}

class _MyAppCard extends StatelessWidget {
  const _MyAppCard({
    required this.listing,
    required this.onParticipants,
    required this.onReport,
    required this.onTogglePause,
  });

  final Listing listing;
  final VoidCallback onParticipants;
  final VoidCallback onReport;
  final VoidCallback onTogglePause;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ratio = listing.totalSlots > 0
        ? (listing.filledSlots / listing.totalSlots).clamp(0.0, 1.0)
        : 0.0;

    final (String statusText, Color statusColor) = listing.isPaused
        ? (context.t('apps.statusPaused'), c.accentOrange)
        : listing.filledSlots >= listing.totalSlots
            ? (context.t('apps.statusCompleted'), c.accentBlueLight)
            : (context.t('apps.statusActive'), c.accentGreen);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconBadge.fromListing(listing, size: 52, radius: 14),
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
                    const SizedBox(height: 5),
                    StatusPill(statusText, color: statusColor),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: context.t(
                  listing.isPaused ? 'apps.resumeAction' : 'apps.pauseAction',
                ),
                onSelected: (_) => onTogglePause(),
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(
                      ctx.t(
                        listing.isPaused
                            ? 'apps.resumeAction'
                            : 'apps.pauseAction',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: c.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                context.t('apps.testersProgress', {
                  'a': '${listing.filledSlots}',
                  'b': '${listing.totalSlots}',
                }),
                style: kMono.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.groups_outlined, size: 17),
                  label: Text(
                    context.t('apps.participantsBtn'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: onParticipants,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.assignment_outlined, size: 17),
                  label: Text(
                    context.t('apps.reportBtn'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: onReport,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
