import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/economy/app_economy.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';
import '../moderation/report_dialog.dart';

/// Sadeleştirilmiş Keşfet uygulama detayı — tek bakışta bilgi + "Test Ediliyor" alt sayfası.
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
      backgroundColor: c.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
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
    final remainingSec =
        (AppEconomy.discoverExploreSeconds - p.exploredSeconds).clamp(0, 999);

    final String primaryLabel = p.completed
        ? context.t('discover.completedBtn')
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
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIconBadge.fromDiscoverItem(item, size: 56, radius: 14),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${item.developer} · ${context.t(item.categoryKey)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    item.descriptionFor(app.lang),
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const HairlineDivider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: StatusDot(
                            label: p.completed
                                ? context.t('discover.completedBtn')
                                : context.t('discover.points', {'n': '$reward'}),
                            color: c.accent,
                            mono: !p.completed,
                          ),
                        ),
                        Text(
                          context.t('discover.todayStatus', {
                            'a': '${app.discoverCompletedTodayCount}',
                            'b': '${AppEconomy.discoverDailyLimit}',
                          }),
                          style: kMono.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color:
                                limitReached ? c.statusWarn : c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const HairlineDivider(),
                  if (isInProgress && !limitReached) ...[
                    const SizedBox(height: 14),
                    StatusDot(
                      label: p.exploreDone
                          ? context.t('discover.step2Done', {
                              's': '${p.exploredSeconds}',
                            })
                          : p.exploredSeconds > 0
                              ? context.t('discover.step2Partial', {
                                  'a': '${p.exploredSeconds}',
                                  'b': '$remainingSec',
                                })
                              : context.t('discover.step1Done'),
                      color: p.exploreDone ? c.accent : c.statusWarn,
                      mono: true,
                    ),
                  ],
                  if (limitReached) ...[
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: c.statusWarn,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.t('discover.dailyLimitWarn', {
                              'b': '${AppEconomy.discoverDailyLimit}',
                            }),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.statusWarn,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const HairlineDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: ActionButton(
                label: primaryLabel,
                onPressed: (p.completed || limitReached)
                    ? null
                    : () => _openTestingSheet(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3 sıralı adımlı kompakt "Test Ediliyor" alt sayfası.
/// Sayaç uygulama içinde kendi kendine akmaz; gerçek `paused -> resumed` süresini ölçer.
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
    setState(() => _infoBanner = null);
    final started = app.startDiscoverExplore(widget.item.id);
    if (!started) return;
    if (widget.item.hasExternalLink) {
      await app.openExternalUrl(widget.item.playStoreUrl);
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
    final remainingSec =
        (AppEconomy.discoverExploreSeconds - p.exploredSeconds).clamp(0, 999);
    final hasEarlyReturn =
        !p.exploreDone && (p.exploredSeconds > 0 || p.earlyReturnCount > 0);
    final guidanceHint = hasEarlyReturn
        ? context.t(
            _hintKeys[(p.earlyReturnCount > 0 ? p.earlyReturnCount - 1 : 0) %
                _hintKeys.length],
          )
        : null;

    final step2StatusText = p.exploreDone
        ? context.t('discover.step2Done', {'s': '${p.exploredSeconds}'})
        : p.openedAtUtc != null
            ? context.t('discover.step2Waiting')
            : hasEarlyReturn
                ? context.t('discover.step2Partial', {
                    'a': '${p.exploredSeconds}',
                    'b': '$remainingSec',
                  })
                : null;

    final canSubmitStep3 = !p.completed &&
        !limitReached &&
        p.installDone &&
        p.exploreDone &&
        _rating >= 1 &&
        !_submitting;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return ConstrainedBox(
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
              // Sürükleme tutamacı
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 6),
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
                              fontWeight: FontWeight.w600,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${item.name} · +${item.rewardPoints} ${context.t('common.pts')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: kMono.copyWith(
                              fontSize: 12.5,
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
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_infoBanner != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _infoBanner!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ),
                        ),
                      ],

                      // Adım 1: Uygulamayı yükle
                      _SheetStep(
                        number: 1,
                        title: context.t('discover.step1Title'),
                        description: context.t('discover.step1Desc'),
                        done: p.installDone,
                        enabled: !limitReached,
                        statusLine: p.installDone
                            ? context.t('discover.step1Done')
                            : null,
                        statusColor: c.statusSuccess,
                        action: p.installDone
                            ? null
                            : OutlinedButton(
                                onPressed:
                                    limitReached ? null : _handleStep1Install,
                                child: Text(context.t('discover.step1Btn')),
                              ),
                      ),
                      const HairlineDivider(),

                      // Adım 2: En az 30 saniye kullan
                      _SheetStep(
                        number: 2,
                        title: context.t('discover.step2Title'),
                        description: context.t('discover.step2Desc'),
                        done: p.exploreDone,
                        enabled: p.installDone && !limitReached,
                        statusLine: step2StatusText,
                        statusColor:
                            p.exploreDone ? c.statusSuccess : c.statusWarn,
                        guidanceHint: guidanceHint,
                        action: p.exploreDone
                            ? null
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  OutlinedButton(
                                    onPressed: (p.installDone && !limitReached)
                                        ? _handleStep2OpenApp
                                        : null,
                                    child: Text(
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
                              ),
                      ),
                      const HairlineDivider(),

                      // Adım 3: Değerlendir ve puanı al
                      _SheetStep(
                        number: 3,
                        title: context.t('discover.step3Title'),
                        description: context.t('discover.step3Desc'),
                        done: p.completed,
                        enabled: p.installDone && p.exploreDone && !limitReached,
                        statusLine: p.completed
                            ? context.t('discover.step3Claimed', {
                                'n': '${item.rewardPoints}',
                              })
                            : null,
                        statusColor: c.statusSuccess,
                        action: p.completed
                            ? null
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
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
                                                ? c.accent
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
                                        context.t('discover.step3PlayOptional'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12.5,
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
    );
  }
}

class _SheetStep extends StatelessWidget {
  const _SheetStep({
    required this.number,
    required this.title,
    required this.description,
    required this.done,
    required this.enabled,
    this.statusLine,
    required this.statusColor,
    this.guidanceHint,
    this.action,
  });

  final int number;
  final String title;
  final String description;
  final bool done;
  final bool enabled;
  final String? statusLine;
  final Color statusColor;
  final String? guidanceHint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final titleColor = (enabled || done) ? c.textPrimary : c.textMuted;
    final descColor = (enabled || done) ? c.textSecondary : c.textMuted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? c.accent
                  : enabled
                      ? c.surfaceElevated
                      : Colors.transparent,
              border: Border.all(
                color: done
                    ? c.accent
                    : enabled
                        ? c.borderSubtle
                        : c.borderSubtle.withValues(alpha: 0.6),
              ),
            ),
            child: done
                ? Icon(Icons.check_rounded, size: 16, color: c.onAccent)
                : Text(
                    '$number',
                    style: kMono.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: enabled ? c.textPrimary : c.textMuted,
                    ),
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
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: descColor,
                  ),
                ),
                if (statusLine != null) ...[
                  const SizedBox(height: 7),
                  StatusDot(label: statusLine!, color: statusColor, mono: true),
                ],
                if (guidanceHint != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    guidanceHint!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: c.textSecondary,
                    ),
                  ),
                ],
                if (action != null) ...[
                  const SizedBox(height: 10),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
