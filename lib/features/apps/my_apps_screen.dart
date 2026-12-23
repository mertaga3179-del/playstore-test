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

/// Sekme 3 — Uygulamalarım (Sade Play Console satırı, 2 modlu ekleme, temiz uygulama listesi).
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
    final ready = app.isPlayConsoleReady;

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 32),
      children: [
        // En üstte tek satır sade Play Console kurulum satırı
        ListRow(
          onTap: _openGuide,
          leading: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: ready ? c.statusSuccess : c.statusWarn,
              shape: BoxShape.circle,
            ),
          ),
          title: ready
              ? context.t('apps.guideLineReady')
              : context.t('apps.guideLinePending', {
                  'a': '${app.playConsoleCompletedCount}',
                }),
          subtitle: ready ? null : context.t('apps.guideActionShort'),
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: c.textMuted,
          ),
        ),
        const HairlineDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: ActionButton(
            icon: Icons.add_rounded,
            label: context.t('apps.addBtn'),
            onPressed: _openAddApp,
          ),
        ),
        if (app.listingPaused)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: NoticeStrip(
              error: true,
              title: context.t('dev.pausedTitle'),
              text: context.t('dev.pausedText'),
            ),
          ),
        const HairlineDivider(),
        if (mine.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: EmptyStateView(
              message: context.t('apps.empty'),
              actionLabel: context.t('apps.addBtn'),
              onAction: _openAddApp,
            ),
          )
        else
          for (var i = 0; i < mine.length; i++) ...[
            _MyAppRow(
              listing: mine[i],
              onParticipants: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AppParticipantsScreen(listing: mine[i]),
                ),
              ),
              onReport: () => _openAppReport(mine[i]),
              onTogglePause: () async {
                final messenger = ScaffoldMessenger.of(context);
                final willPause = !mine[i].isPaused;
                final msg = context.t(
                  willPause ? 'apps.pausedToast' : 'apps.resumedToast',
                );
                await app.toggleMyListingPaused(mine[i]);
                messenger.showSnackBar(SnackBar(content: Text(msg)));
              },
            ),
            if (i < mine.length - 1) const HairlineDivider(),
          ],
      ],
    );
  }
}

class _MyAppRow extends StatelessWidget {
  const _MyAppRow({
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

    final modeLabel = listing.publishMode == ListingPublishMode.discover
        ? context.t('apps.modeDiscover')
        : context.t('apps.modeGroupDay', {'d': '${listing.groupDay}'});

    final (String statusText, Color statusColor) = listing.isPaused
        ? (context.t('apps.statusPaused'), c.statusWarn)
        : listing.filledSlots >= listing.totalSlots
            ? (context.t('apps.statusCompleted'), c.accent)
            : (context.t('apps.statusActive'), c.statusSuccess);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          modeLabel,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ),
                        ),
                        StatusDot(label: statusText, color: statusColor),
                      ],
                    ),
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
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 5,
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
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: onParticipants,
                    child: Text(
                      context.t('apps.participantsBtn'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: onReport,
                    child: Text(
                      context.t('apps.reportBtn'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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
