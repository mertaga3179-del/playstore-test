import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/app_state.dart';
import '../../core/services/escrow_engine.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../models/models.dart';
import '../checkin/checkin_screen.dart';
import '../report/qa_reports_screen.dart';
import '../verification/verification_screen.dart';

String formatDuration(BuildContext context, Duration d) {
  if (d.isNegative) d = Duration.zero;
  final days = d.inDays;
  final h = d.inHours % 24;
  final m = d.inMinutes % 60;
  if (days > 0) return '$days${context.t('unit.d')} $h${context.t('unit.h')}';
  return '$h${context.t('unit.h')} $m${context.t('unit.m')}';
}

String _utcLabel(DateTime t) =>
    '${t.toIso8601String().substring(0, 16).replaceFirst('T', ' ')} UTC';

/// Sonraki kontrol için sayaç metni (motorun UTC saatine göre).
String countdownText(BuildContext context, ActiveTest test) {
  final n = test.nextCheckpoint;
  if (test.status != TestStatus.active || n == null) return '—';
  final s = test.session;
  final now = s.evaluatedAt;
  switch (test.stateOf(n)) {
    case CheckpointState.upcoming:
      return context.t('active.countUpcoming', {
        'd': '$n',
        't': formatDuration(context, s.opensAt(n).difference(now)),
      });
    case CheckpointState.open:
      return context.t(
          n == kCheckpoints.first ? 'active.countInstall' : 'active.countOpen', {
        'd': '$n',
        't': formatDuration(context, s.closesAt(n).difference(now)),
      });
    case CheckpointState.delayed:
      return context.t('active.countDelayed', {
        'd': '$n',
        't': formatDuration(context, s.graceEndsAt(n).difference(now)),
      });
    default:
      return '—';
  }
}

/// Geliştirme simülasyonu: sahte UTC saatini ileri sarar.
class DayAdvanceButton extends StatelessWidget {
  const DayAdvanceButton({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${context.t('clock.label')}: ${_utcLabel(app.now)}',
          style: kMono.copyWith(
              fontSize: 12, color: Theme.of(context).colorScheme.secondary),
        ),
        Wrap(
          children: [
            TextButton.icon(
              onPressed: () => app.advanceClock(const Duration(hours: 6)),
              icon: const Icon(Icons.fast_forward, size: 16),
              label: Text(context.t('active.advance6')),
            ),
            TextButton.icon(
              onPressed: () => app.advanceClock(const Duration(hours: 24)),
              icon: const Icon(Icons.fast_forward, size: 16),
              label: Text(context.t('active.advance')),
            ),
          ],
        ),
      ],
    );
  }
}

class ActiveTestsScreen extends StatelessWidget {
  const ActiveTestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final tests = app.tests;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const WalletBar(),
        const SizedBox(height: 12),
        if (app.listingPaused)
          NoticeStrip(
            error: true,
            title: context.t('active.pausedTitle'),
            text: context.t('active.pausedText'),
          ),
        for (final n in List.of(app.notices))
          NoticeStrip(
            ok: n.event.type == EscrowEventType.autoApproved ||
                n.event.type == EscrowEventType.approved,
            error: n.event.type != EscrowEventType.autoApproved &&
                n.event.type != EscrowEventType.approved,
            text: _noticeText(context, n),
            onDismiss: () => app.dismissNotice(n),
          ),
        if (app.hasDelayedTest)
          NoticeStrip(
            title: context.t('active.riskTitle'),
            text: context.t('active.riskText'),
          ),
        if (app.isLoading)
          const LoadingView()
        else if (app.loadErrorKey != null)
          ErrorRetryView(
            message: context.t(app.loadErrorKey!),
            onRetry: app.refreshData,
          )
        else if (tests.isEmpty)
          EmptyStateView(
            message: context.t('active.empty'),
            actionLabel: context.t('active.goDiscover'),
            onAction: () => app.goTab(0),
          )
        else
          for (final t in tests)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TestCard(test: t),
            ),
      ],
    );
  }

  String _noticeText(BuildContext context, AppNotice n) {
    final e = n.event;
    final args = {
      'app': n.listingName,
      'p': '${e.points}',
      'd': '${e.checkpoint ?? ''}',
    };
    switch (e.type) {
      case EscrowEventType.autoApproved:
        return context.t('notice.autoApproved', args);
      case EscrowEventType.approved:
        return context.t('notice.approved', args);
      case EscrowEventType.objected:
        return context.t('notice.objected', args);
      default:
        return context.t('notice.forfeit.${e.reason?.name ?? 'missedWindow'}', args);
    }
  }
}

class _TestCard extends StatelessWidget {
  const _TestCard({required this.test});
  final ActiveTest test;

  Future<void> _confirmLeave(BuildContext context) async {
    final app = context.app;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('active.leaveTitle')),
        content: Text(ctx.t('detail.earlyLeaveText')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.t('common.cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.t('active.leaveConfirm')),
          ),
        ],
      ),
    );
    if (ok == true) app.leaveTest(test);
  }

  void _verifyNow(BuildContext context) {
    final cp = test.nextCheckpoint;
    if (cp == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => cp == kCheckpoints.first
            ? VerificationScreen(test: test)
            : CheckinScreen(test: test, checkpoint: cp),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final active = test.status == TestStatus.active;
    final next = test.nextCheckpoint;
    final canVerify = active &&
        next != null &&
        (test.stateOf(next) == CheckpointState.open ||
            test.stateOf(next) == CheckpointState.delayed);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(test.listing.name,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              Tag(
                context.t('status.${test.status.name}'),
                color: switch (test.status) {
                  TestStatus.completed => StatusColors.ok(context),
                  TestStatus.active => null,
                  _ => cs.error,
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          StepBar(test: test),
          const SizedBox(height: 14),
          if (active) ...[
            KeyValueRow(context.t('active.next'), countdownText(context, test)),
            KeyValueRow(context.t('active.simDay'), '${test.day}', mono: true),
          ],
          KeyValueRow(context.t('active.earned'),
              '${test.earned} ${context.t('common.pts')}',
              mono: true),
          KeyValueRow(context.t('wallet.locked'),
              '${test.lockedLeft} ${context.t('common.pts')}',
              mono: true),
          if (test.pendingReview > 0)
            KeyValueRow(context.t('active.pendingReview'),
                '${test.pendingReview} ${context.t('common.pts')}',
                mono: true),
          const SizedBox(height: 10),
          if (active)
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: canVerify ? () => _verifyNow(context) : null,
                    child: Text(context.t('active.verifyNow')),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _confirmLeave(context),
                  child: Text(context.t('active.leave')),
                ),
              ],
            ),
          if (test.status == TestStatus.completed)
            OutlinedButton(
              onPressed: () {
                context.app.openReport(test.id);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => QaReportsScreen(initialListingId: test.id),
                  ),
                );
              },
              child: Text(context.t('active.openReport')),
            ),
        ],
      ),
    );
  }
}

/// Yatay adım çubuğu: 1 - 4 - 7 - 11 - 14.
class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.test});
  final ActiveTest test;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final children = <Widget>[];
    for (var i = 0; i < kCheckpoints.length; i++) {
      final cp = kCheckpoints[i];
      final st = test.stateOf(cp);
      final dead = test.status == TestStatus.eliminated ||
          test.status == TestStatus.left;
      children.add(_node(context, cp, st, dead));
      if (i < kCheckpoints.length - 1) {
        final nextDone = test.done.containsKey(kCheckpoints[i + 1]);
        children.add(Expanded(
          child: SizedBox(
            height: 28,
            child: Center(
              child: Container(
                height: 2,
                color: nextDone ? StatusColors.ok(context) : cs.outline,
              ),
            ),
          ),
        ));
      }
    }
    return Row(children: children);
  }

  Widget _node(
      BuildContext context, int cp, CheckpointState st, bool dead) {
    final cs = Theme.of(context).colorScheme;
    Color border = cs.outline;
    Color? fill;
    Color text = cs.secondary;
    Widget? icon;
    switch (st) {
      case CheckpointState.done:
        fill = StatusColors.ok(context);
        border = fill;
        icon = const Icon(Icons.check, size: 15, color: Colors.white);
      case CheckpointState.open:
        border = cs.primary;
        text = cs.primary;
      case CheckpointState.delayed:
        border = StatusColors.warn(context);
        text = border;
      case CheckpointState.missed:
        border = cs.error;
        text = cs.error;
      case CheckpointState.upcoming:
        break;
    }
    if (dead && st != CheckpointState.done) border = cs.outline;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(
          color: border,
          width: (st == CheckpointState.open || st == CheckpointState.delayed)
              ? 2.5
              : 1.5,
        ),
      ),
      child: icon ??
          Text('$cp',
              style: kMono.copyWith(
                  fontSize: 11, fontWeight: FontWeight.w800, color: text)),
    );
  }
}
