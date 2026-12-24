import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../report/qa_reports_screen.dart';
import 'add_app_screen.dart';
import 'app_participants_screen.dart';
import 'play_console_guide_screen.dart';

/// Sekme 3 — Prototip tasarımına uygun Uygulamalarım (Play Console halkası, KPI kartları, sparkline).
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
    final doneSteps = app.playConsoleCompletedCount;
    final ready = app.isPlayConsoleReady;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 112),
      children: [
        // 1) Play Console Kurulum şeridi (44x44 dairesel halka + rehber aç)
        AppCard(
          onTap: _openGuide,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          borderColor: ready ? c.successBorder : null,
          child: Row(
            children: [
              _ConsoleRing44(done: doneSteps, total: 4),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ready
                          ? context.t('apps.guideLineReady')
                          : context.t('apps.guideLinePending', {
                              'a': '$doneSteps',
                            }),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ready
                          ? context.t('apps.bannerReadySub')
                          : context.t('apps.guideActionShort'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: ready ? c.statusSuccess : c.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: c.textMuted,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (app.listingPaused) ...[
          NoticeStrip(
            error: true,
            title: context.t('dev.pausedTitle'),
            text: context.t('dev.pausedText'),
          ),
          const SizedBox(height: 12),
        ],

        if (mine.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: EmptyStateView(
              message: context.t('apps.empty'),
              actionLabel: context.t('apps.addBtn'),
              onAction: _openAddApp,
            ),
          )
        else
          for (var i = 0; i < mine.length; i++) ...[
            _MyAppCard(
              listing: mine[i],
              testers: app.testers[mine[i].id] ?? const <Tester>[],
              developerName: app.developerDisplayFor(mine[i]),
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
            const SizedBox(height: 12),
          ],

        // Prototipteki alt "+ Yeni Uygulama Ekle" CTA kartı
        Material(
          color: c.accentSoft,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              _openAddApp();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: c.accentBorder, width: 1.3),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_rounded, size: 19, color: c.accent),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          context.t('apps.addBtn'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: c.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.t('apps.addCtaSub', {
                      'slotCost': '${AppEconomy.discoverSlotCost}',
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MyAppCard extends StatelessWidget {
  const _MyAppCard({
    required this.listing,
    required this.testers,
    required this.developerName,
    required this.onParticipants,
    required this.onReport,
    required this.onTogglePause,
  });

  final Listing listing;
  final List<Tester> testers;
  final String developerName;
  final VoidCallback onParticipants;
  final VoidCallback onReport;
  final VoidCallback onTogglePause;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final activeCount =
        testers.isNotEmpty ? testers.length : listing.filledSlots;
    final nonEliminated =
        testers.where((t) => t.status != TesterStatus.eliminated).length;
    final attendancePct = testers.isEmpty
        ? (listing.totalSlots > 0
            ? ((listing.filledSlots / listing.totalSlots) * 100).round()
            : 0)
        : ((nonEliminated / testers.length) * 100).round();
    final crashCount =
        testers.where((t) => t.crashNote == CrashReport.crash).length;
    final freezeCount =
        testers.where((t) => t.crashNote == CrashReport.freeze).length;
    final showFreezesOnly = crashCount == 0 && freezeCount > 0;
    final issueKpiValue = showFreezesOnly ? freezeCount : crashCount;
    final issueKpiLabel = context.t(
      showFreezesOnly ? 'apps.kpiFreezes' : 'apps.kpiCrashes',
    );

    final modeLabel = listing.publishMode == ListingPublishMode.discover
        ? context.t('apps.modeDiscover')
        : context.t('apps.modeGroupDay', {'d': '${listing.groupDay}'});

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIconBadge.fromListing(listing, size: 48, radius: 14),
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
                      '${context.t(listing.categoryKey)} · $developerName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              listing.isPaused
                  ? RewardChip.amber(context, context.t('apps.statusPaused'))
                  : RewardChip.emerald(context, modeLabel, mono: true),
              if (!AppConfig.isSupabaseConfigured)
                RewardChip.amber(context, context.t('common.sampleDemoData')),
            ],
          ),
          const SizedBox(height: 12),

          // 3 KPI kutusu (Aktif · Katılım · Çökme)
          Row(
            children: [
              Expanded(
                child: _AppKpiTile(
                  value: '$activeCount',
                  label: context.t('apps.kpiActive'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _AppKpiTile(
                  value: '%$attendancePct',
                  label: context.t('apps.kpiAttendance'),
                  valueColor: c.statusSuccess,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _AppKpiTile(
                  value: '$issueKpiValue',
                  label: issueKpiLabel,
                  valueColor: issueKpiValue > 0 ? c.statusWarn : c.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Prototipteki günlük katılım sparkline kutusu
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.borderSubtle, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        context.t('apps.sparklineTitle'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: c.textSecondary),
                      ),
                      Text(
                        context.t('apps.sparklineStable'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: c.statusSuccess,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: CustomPaint(
                    painter: _SparklinePainter(lineColor: c.statusSuccess),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Katılımcılar | QA Raporu
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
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
                child: ActionButton(
                  label: context.t('apps.reportBtn'),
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

class _AppKpiTile extends StatelessWidget {
  const _AppKpiTile({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderSubtle, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: kMono.copyWith(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: valueColor ?? c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ConsoleRing44 extends StatelessWidget {
  const _ConsoleRing44({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ratio = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    final ready = done >= total;
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(44, 44),
            painter: _ConsoleRingPainter(
              progress: ratio,
              trackColor: c.surfaceTrack,
              fillColor: ready ? c.statusSuccess : c.statusWarn,
            ),
          ),
          Text(
            '$done/$total',
            style: kMono.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: ready ? c.statusSuccess : c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsoleRingPainter extends CustomPainter {
  _ConsoleRingPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
  });

  final double progress;
  final Color trackColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = fillColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ConsoleRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.fillColor != fillColor;
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.lineColor});

  final Color lineColor;

  static const List<double> _points = [0.28, 0.48, 0.42, 0.68, 0.60, 0.80, 0.76];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final linePath = Path();
    final fillPath = Path();
    final stepX = size.width / (_points.length - 1);

    for (var i = 0; i < _points.length; i++) {
      final x = i * stepX;
      final y = size.height * (1.0 - _points[i]);
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.30),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}
