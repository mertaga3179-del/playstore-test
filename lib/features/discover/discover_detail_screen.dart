import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/services/external_link_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';
import '../moderation/report_dialog.dart';

/// Prototip tasarımına uygun Keşfet uygulama detayı + opak "Test Ediliyor" 3 adımlı alt sayfası.
class DiscoverDetailScreen extends StatelessWidget {
  const DiscoverDetailScreen({super.key, required this.item});

  final DiscoverItem item;

  Future<void> _openTestingSheet(BuildContext context) async {
    final c = AppColors.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final claimedMsg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: Colors.black54,
      backgroundColor: c.surfaceOpaque,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.sheetRadius),
        ),
      ),
      builder: (_) => _DiscoverTestingSheet(item: item),
    );
    if (claimedMsg != null && context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(claimedMsg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final p = app.progressForDiscover(item.id);
    final limitReached = !p.completed && app.isDiscoverDailyLimitReached;
    final isInProgress = p.status == DiscoverProgressStatus.inProgress;
    final reward = item.rewardPoints;
    final stepsDone = p.completedStepsCount;

    // 3 adımın tamamı bitmeden kesinlikle "Tamamlandı" gösterilmez;
    // Adım 1 veya Adım 2 tamamlandıysa "Devam Ediyor (1/3)" / "(2/3)" gösterilir.
    final Widget statusChip = p.completed
        ? RewardChip.emerald(
            context,
            '✓ ${context.t('discover.statusCompleted')}',
          )
        : isInProgress
            ? RewardChip.amber(
                context,
                '• ${context.t('discover.statusInProgressStep', {'a': '$stepsDone'})}',
                mono: true,
              )
            : RewardChip.indigo(
                context,
                context.t('discover.statusNew'),
              );

    final String primaryLabel = p.completed
        ? context.t('discover.completedBtnWithPts', {'n': '$reward'})
        : isInProgress
            ? context.t('discover.continueTestBtn')
            : context.t('discover.testNowBtn');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: context.t('moderation.action'),
            onSelected: (value) {
              if (value == 'report') {
                showContentReportDialog(
                  context,
                  targetType: ReportTargetType.listing,
                  targetId: item.id,
                  targetLabel: item.name,
                );
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'report',
                child: Text(ctx.t('moderation.action')),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              children: [
                // 1) Merkezli uygulama başlık kartı (`.card` + `Hero` 64x64 squircle)
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Hero(
                        tag: 'discover-icon-${item.id}',
                        child: AppIconBadge.fromDiscoverItem(
                          item,
                          size: 64,
                          radius: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.developer} · ${context.t(item.categoryKey)}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      statusChip,
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 2) 3'lü istatistik kartı (`+15` Ödül Puan · `~30 sn` Süre · `Kalan Hak`)
                Row(
                  children: [
                    Expanded(
                      child: _DetailStatTile(
                        value: '+$reward',
                        label: context.t('discover.statReward'),
                        valueColor: c.statusSuccess,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _DetailStatTile(
                        value: context.t('discover.statDurationVal', {
                          's': '${AppEconomy.discoverExploreSeconds}',
                        }),
                        label: context.t('discover.statDuration'),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _DetailStatTile(
                        value: '${item.remainingSlots}',
                        label: context.t('discover.statSlots'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3) Günlük limit durumu satırı (`Bugün X/6` — tekrar eden +15 Puan kaldırıldı)
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 11,
                  ),
                  borderColor: limitReached ? c.warnBorder : null,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          limitReached
                              ? context.t('discover.dailyLimitWarn', {
                                  'b': '${AppEconomy.discoverDailyLimit}',
                                })
                              : context.t('discover.heroLabel'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: limitReached ? c.statusWarn : c.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.t('discover.todayStatus', {
                          'a': '${app.discoverCompletedTodayCount}',
                          'b': '${AppEconomy.discoverDailyLimit}',
                        }),
                        style: kMono.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: limitReached ? c.statusWarn : c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 4) Uygulama Hakkında kartı
                AppCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('discover.aboutTitle'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.descriptionFor(app.lang),
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: c.textBody,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 5) Nasıl Tamamlanır? kartı
                AppCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('discover.howTitle'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${context.t('discover.howStep1')}\n'
                        '${context.t('discover.howStep2', {'s': '${AppEconomy.discoverExploreSeconds}'})}\n'
                        '${context.t('discover.howStep3', {'n': '$reward'})}',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.65,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 6) Opak sabit alt bar (`.detail-footer`)
          Container(
            decoration: BoxDecoration(
              color: c.surfaceOpaque,
              border: Border(top: BorderSide(color: c.borderSubtle, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: ActionButton(
                  label: primaryLabel,
                  onPressed: (p.completed || limitReached)
                      ? null
                      : () => _openTestingSheet(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailStatTile extends StatelessWidget {
  const _DetailStatTile({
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
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: kMono.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: valueColor ?? c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Opak, 3 adımlı dikey zaman çizelgeli "Test Ediliyor" alt sayfası.
/// Sayaç uygulama içinde kendi kendine akmaz; gerçek `paused -> resumed` yaşam döngüsüyle ölçülür.
class _DiscoverTestingSheet extends StatefulWidget {
  const _DiscoverTestingSheet({required this.item});

  final DiscoverItem item;

  @override
  State<_DiscoverTestingSheet> createState() => _DiscoverTestingSheetState();
}

class _DiscoverTestingSheetState extends State<_DiscoverTestingSheet>
    with WidgetsBindingObserver {
  final _feedbackCtrl = TextEditingController();
  int _rating = 0;
  String? _errorText;
  String? _infoBanner;
  bool _submitting = false;

  static const List<String> _hintKeys = [
    'discover.step2Hint0',
    'discover.step2Hint1',
    'discover.step2Hint2',
    'discover.step2Hint3',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _feedbackCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final app = context.app;
    if (state == AppLifecycleState.paused) {
      app.pauseDiscoverExplore(widget.item.id);
    } else if (state == AppLifecycleState.resumed) {
      final wasDone = app.progressForDiscover(widget.item.id).exploreDone;
      app.resumeDiscoverExplore(widget.item.id);
      final nowDone = app.progressForDiscover(widget.item.id).exploreDone;
      if (!wasDone && nowDone) {
        HapticFeedback.lightImpact();
      }
    }
  }

  Future<void> _handleStep1Install() async {
    final app = context.app;
    final demoMsg = context.t('discover.step1DemoInfo');
    if (widget.item.hasExternalLink) {
      app.markDiscoverInstallPending(widget.item.id);
      final opened = await app.openExternalUrl(widget.item.playStoreUrl);
      if (!opened && mounted) {
        app.markDiscoverInstallDone(widget.item.id);
        setState(() => _infoBanner = demoMsg);
      }
      return;
    }
    app.markDiscoverInstallDone(widget.item.id);
    if (mounted) {
      setState(() => _infoBanner = demoMsg);
    }
  }

  Future<void> _handleStep2OpenApp() async {
    final app = context.app;
    final fallbackMsg = context.t('discover.step2LaunchFallback');
    setState(() => _infoBanner = null);
    final started = app.startDiscoverExplore(widget.item.id);
    if (!started) return;
    if (widget.item.hasExternalLink || widget.item.packageId != null) {
      final status = await app.openDiscoverApp(widget.item);
      if (status != AppLaunchStatus.opened && mounted) {
        setState(() => _infoBanner = fallbackMsg);
      }
    }
  }

  Future<void> _handleStep3Submit() async {
    final app = context.app;
    setState(() {
      _errorText = null;
      _submitting = true;
    });

    final result = await app.completeDiscoverItem(
      item: widget.item,
      rating: _rating,
      feedback: _feedbackCtrl.text,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    switch (result) {
      case DiscoverClaimResult.claimed:
        HapticFeedback.lightImpact();
        final msg = context.t('discover.step3Claimed', {
          'n': '${widget.item.rewardPoints}',
        });
        Navigator.of(context).pop(msg);
      case DiscoverClaimResult.alreadyCompleted:
        setState(() => _errorText = context.t('discover.errAlready'));
      case DiscoverClaimResult.dailyLimitReached:
        setState(
          () => _errorText = context.t('discover.dailyLimitWarn', {
            'b': '${AppEconomy.discoverDailyLimit}',
          }),
        );
      case DiscoverClaimResult.stepsIncomplete:
        setState(() => _errorText = context.t('discover.errSteps'));
      case DiscoverClaimResult.invalidRating:
        setState(() => _errorText = context.t('discover.errRating'));
      case DiscoverClaimResult.feedbackTooShort:
        setState(
          () => _errorText = context.t('discover.errFeedbackShort', {
            'n': '${AppEconomy.discoverMinFeedbackChars}',
          }),
        );
    }
  }

  Future<void> _handleOptionalPlayReview() async {
    final app = context.app;
    final note = context.t('discover.step3PlayOptionalNote');
    if (widget.item.hasExternalLink) {
      final opened = await app.openExternalUrl(widget.item.playStoreUrl);
      if (opened) return;
    }
    if (mounted) {
      setState(() => _infoBanner = note);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final item = widget.item;
    final p = app.progressForDiscover(item.id);
    final limitReached = !p.completed && app.isDiscoverDailyLimitReached;
    final requiredSec = AppEconomy.discoverExploreSeconds;
    final remainingSec = (requiredSec - p.exploredSeconds).clamp(0, 999);
    final hasEarlyReturn =
        !p.exploreDone && (p.exploredSeconds > 0 || p.earlyReturnCount > 0);
    final guidanceHint = hasEarlyReturn
        ? context.t(
            _hintKeys[(p.earlyReturnCount > 0 ? p.earlyReturnCount - 1 : 0) %
                _hintKeys.length],
          )
        : null;

    final step2Progress =
        requiredSec > 0 ? (p.exploredSeconds / requiredSec).clamp(0.0, 1.0) : 0.0;

    final canSubmitStep3 = !p.completed &&
        !limitReached &&
        p.installDone &&
        p.exploreDone &&
        _rating >= 1 &&
        !_submitting;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Material(
      color: c.surfaceOpaque,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.sheetRadius),
        ),
        side: BorderSide(color: c.borderStrong, width: 1),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                // Sürükleme tutamacı (`.sheet-handle`)
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('discover.testingSheetTitle'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.name} · +${item.rewardPoints} ${context.t('common.pts')}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kMono.copyWith(
                                fontSize: 12,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: context.t('common.close'),
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        icon: Icon(Icons.close_rounded, color: c.textSecondary),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const HairlineDivider(),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_infoBanner != null) ...[
                          Container(
                            padding: const EdgeInsets.all(11),
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: c.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: c.borderSubtle),
                            ),
                            child: Text(
                              _infoBanner!,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: c.textBody,
                              ),
                            ),
                          ),
                        ],

                        // Adım 1: Uygulamayı yükle
                        _TimelineStep(
                          number: 1,
                          done: p.installDone,
                          active: !p.installDone && !limitReached,
                          locked: false,
                          isLast: false,
                          title: context.t('discover.step1Title'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.installDone
                                    ? context.t('discover.step1DoneDesc')
                                    : context.t('discover.step1Desc'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: p.installDone
                                      ? c.statusSuccess
                                      : c.textSecondary,
                                ),
                              ),
                              if (!p.installDone) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ActionButton(
                                    label: context.t('discover.step1Btn'),
                                    icon: Icons.open_in_new_rounded,
                                    onPressed: limitReached
                                        ? null
                                        : _handleStep1Install,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        // Adım 2: En az 30 saniye kullan (44x44 dairesel halka + gerçek paused->resumed)
                        _TimelineStep(
                          number: 2,
                          done: p.exploreDone,
                          active: p.installDone && !p.exploreDone && !limitReached,
                          locked: !p.installDone,
                          isLast: false,
                          title: context.t('discover.step2Title'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Açıklama metni asla tek satırda kesilmez (softWrap: true, no ellipsis)
                              Text(
                                context.t('discover.step2Desc'),
                                softWrap: true,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _ProgressRing44(
                                    progress: step2Progress,
                                    seconds: p.exploredSeconds,
                                    done: p.exploreDone,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (p.exploreDone)
                                          Text(
                                            context.t('discover.step2Done', {
                                              's': '${p.exploredSeconds}',
                                            }),
                                            softWrap: true,
                                            style: kMono.copyWith(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: c.statusSuccess,
                                            ),
                                          )
                                        else if (p.openedAtUtc != null)
                                          Text(
                                            context.t('discover.step2Waiting'),
                                            softWrap: true,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              height: 1.4,
                                              fontWeight: FontWeight.w600,
                                              color: c.statusWarn,
                                            ),
                                          )
                                        else if (hasEarlyReturn) ...[
                                          Text(
                                            context.t('discover.step2Partial', {
                                              'a': '${p.exploredSeconds}',
                                              'b': '$remainingSec',
                                            }),
                                            softWrap: true,
                                            style: kMono.copyWith(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: c.statusWarn,
                                            ),
                                          ),
                                          if (guidanceHint != null) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              guidanceHint,
                                              softWrap: true,
                                              style: TextStyle(
                                                fontSize: 12,
                                                height: 1.4,
                                                color: c.textBody,
                                              ),
                                            ),
                                          ],
                                        ] else
                                          Text(
                                            context.t('discover.step2Waiting'),
                                            softWrap: true,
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
                              if (!p.exploreDone) ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: (p.installDone && !limitReached)
                                      ? _handleStep2OpenApp
                                      : null,
                                  icon: Icon(
                                    hasEarlyReturn
                                        ? Icons.replay_rounded
                                        : Icons.launch_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    context.t(
                                      hasEarlyReturn
                                          ? 'discover.step2ReturnBtn'
                                          : 'discover.step2Btn',
                                    ),
                                  ),
                                ),
                                if (kDebugMode &&
                                    p.installDone &&
                                    !limitReached)
                                  Theme(
                                    data: Theme.of(context).copyWith(
                                      dividerColor: Colors.transparent,
                                    ),
                                    child: ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      childrenPadding:
                                          const EdgeInsets.only(bottom: 4),
                                      initiallyExpanded: false,
                                      title: Text(
                                        context.t('debug.toolsTitle'),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: c.textMuted,
                                        ),
                                      ),
                                      children: [
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: TextButton(
                                            onPressed: () {
                                              app.debugCompleteDiscoverExplore(
                                                item.id,
                                              );
                                              HapticFeedback.lightImpact();
                                            },
                                            child: Text(
                                              context.t(
                                                'discover.step2DebugBtn',
                                              ),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: c.textMuted,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),

                        // Adım 3: Değerlendir ve puanı al
                        _TimelineStep(
                          number: 3,
                          done: p.completed,
                          active: p.installDone &&
                              p.exploreDone &&
                              !p.completed &&
                              !limitReached,
                          locked: !(p.installDone && p.exploreDone),
                          isLast: true,
                          title: context.t('discover.step3Title'),
                          child: p.completed
                              ? Text(
                                  context.t('discover.step3Claimed', {
                                    'n': '${item.rewardPoints}',
                                  }),
                                  style: kMono.copyWith(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.statusSuccess,
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      context.t('discover.step3Desc'),
                                      softWrap: true,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        height: 1.45,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 2,
                                      children: [
                                        for (var star = 1; star <= 5; star++)
                                          IconButton(
                                            tooltip: '$star',
                                            constraints: const BoxConstraints(
                                              minWidth: 48,
                                              minHeight: 48,
                                            ),
                                            onPressed: (p.installDone &&
                                                    p.exploreDone &&
                                                    !limitReached)
                                                ? () {
                                                    HapticFeedback
                                                        .selectionClick();
                                                    setState(() {
                                                      _rating = star;
                                                      _errorText = null;
                                                    });
                                                  }
                                                : null,
                                            icon: Icon(
                                              star <= _rating
                                                  ? Icons.star_rounded
                                                  : Icons.star_border_rounded,
                                              size: 28,
                                              color: star <= _rating
                                                  ? c.statusWarn
                                                  : c.textMuted,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _feedbackCtrl,
                                      enabled: p.installDone &&
                                          p.exploreDone &&
                                          !limitReached,
                                      minLines: 2,
                                      maxLines: 3,
                                      textInputAction: TextInputAction.done,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      onChanged: (_) =>
                                          setState(() => _errorText = null),
                                      decoration: InputDecoration(
                                        filled: true,
                                        fillColor: c.surfaceElevated,
                                        labelText: context.t(
                                          'discover.step3FeedbackLabel',
                                        ),
                                        hintText: context.t(
                                          'discover.step3FeedbackHint',
                                          {
                                            'n':
                                                '${AppEconomy.discoverMinFeedbackChars}',
                                          },
                                        ),
                                        alignLabelWithHint: true,
                                      ),
                                    ),
                                    if (_errorText != null) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        _errorText!,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: c.statusError,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    ActionButton(
                                      label: context.t('discover.step3Btn', {
                                        'n': '${item.rewardPoints}',
                                      }),
                                      emerald: true,
                                      busy: _submitting,
                                      onPressed: canSubmitStep3
                                          ? _handleStep3Submit
                                          : null,
                                    ),
                                    const SizedBox(height: 4),
                                    Align(
                                      alignment: Alignment.center,
                                      child: TextButton(
                                        onPressed: _handleOptionalPlayReview,
                                        child: Text(
                                          context.t(
                                            'discover.step3PlayOptional',
                                          ),
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: c.textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Prototipteki bağlı dikey zaman çizelgesi adımı (`.timeline-step` + `32x32` `.step-node`).
class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.number,
    required this.done,
    required this.active,
    required this.locked,
    required this.isLast,
    required this.title,
    required this.child,
  });

  final int number;
  final bool done;
  final bool active;
  final bool locked;
  final bool isLast;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final nodeBg = done
        ? c.statusSuccess
        : active
            ? c.accentSoft
            : c.surfaceElevated;
    final nodeBorder = done
        ? c.statusSuccess
        : active
            ? c.accent
            : c.borderStrong;
    final nodeFg = done
        ? Colors.white
        : active
            ? c.accent
            : c.textMuted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeBg,
                    border: Border.all(color: nodeBorder, width: 1.5),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: c.accentSoft,
                              spreadRadius: 4,
                            ),
                          ]
                        : null,
                  ),
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : Text(
                          '$number',
                          style: kMono.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: nodeFg,
                          ),
                        ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: done ? c.statusSuccess : c.borderStrong,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Opacity(
              opacity: locked ? 0.5 : 1.0,
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 4 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 4),
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Adım 2 için prototipteki 44x44 dairesel ilerleme halkası.
class _ProgressRing44 extends StatelessWidget {
  const _ProgressRing44({
    required this.progress,
    required this.seconds,
    required this.done,
  });

  final double progress;
  final int seconds;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(44, 44),
            painter: _RingPainter(
              progress: progress,
              trackColor: c.surfaceTrack,
              fillColor: done ? c.statusSuccess : c.accent,
            ),
          ),
          Text(
            '${seconds}s',
            style: kMono.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: done ? c.statusSuccess : c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
  });

  final double progress;
  final Color trackColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 4.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.fillColor != fillColor;
}
