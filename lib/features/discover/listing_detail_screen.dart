import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/app_icon_badge.dart';
import '../../models/models.dart';
import '../checkin/checkin_screen.dart';
import '../moderation/report_dialog.dart';
import '../report/qa_reports_screen.dart';
import '../verification/verification_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({super.key, required this.listing});
  final Listing listing;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  bool _agreed = false;

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.t('common.copied'))),
    );
  }

  Future<void> _join() async {
    final app = context.app;
    final msg = context.t('detail.joinedMsg');
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await app.joinTest(widget.listing);
    if (!ok) return;
    final joinedTest = app.testFor(widget.listing.id);
    if (joinedTest != null) {
      await navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => VerificationScreen(test: joinedTest),
        ),
      );
    } else {
      app.goTab(1);
      navigator.pop();
    }
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  void _goToCheck(ActiveTest activeTest) {
    final next = activeTest.nextCheckpoint;
    if (next == null || activeTest.status == TestStatus.completed) {
      context.app.openReport(activeTest.id);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => QaReportsScreen(initialListingId: activeTest.id),
        ),
      );
      return;
    }
    final state = activeTest.stateOf(next);
    if (state == CheckpointState.open || state == CheckpointState.delayed) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => next == kCheckpoints.first
              ? VerificationScreen(test: activeTest)
              : CheckinScreen(test: activeTest, checkpoint: next),
        ),
      );
      return;
    }
    context.app.goTab(1);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = AppColors.of(context);
    final l = widget.listing;
    final activeTest = app.testFor(l.id);
    final joined = activeTest != null;
    final spotsLeft = (l.totalSlots - l.filledSlots).clamp(0, l.totalSlots);
    final fillRatio =
        l.totalSlots > 0 ? (l.filledSlots / l.totalSlots).clamp(0.0, 1.0) : 1.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.name),
        actions: [
          IconButton(
            tooltip: context.t('moderation.action'),
            icon: const Icon(Icons.flag_outlined, size: 20),
            onPressed: () => showContentReportDialog(
              context,
              targetType: ReportTargetType.listing,
              targetId: l.id,
              targetLabel: l.name,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppIconBadge.fromListing(l, size: 64, radius: 16),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.name,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${l.developer} · ${context.t(l.categoryKey)}',
                                    style: TextStyle(
                                        fontSize: 13, color: c.textSecondary),
                                  ),
                                  const SizedBox(height: 8),
                                  PointsPillBadge(points: l.reward),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.t('detail.slots'),
                                style: TextStyle(
                                    fontSize: 12, color: c.textSecondary),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                l.hasFreeSlot
                                    ? context.t('discover.spotsOf', {
                                        'a': '$spotsLeft',
                                        'b': '${l.totalSlots}',
                                      })
                                    : context.t('discover.spotFull'),
                                textAlign: TextAlign.right,
                                style: kMono.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: l.hasFreeSlot
                                      ? c.accentGreen
                                      : c.accentRed,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: fillRatio,
                            minHeight: 6,
                            backgroundColor: c.surfaceElevated,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              l.hasFreeSlot ? c.accentBlue : c.accentRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SectionHeader(context.t('detail.about')),
                  AppCard(
                    child: Text(
                      l.descriptionFor(app.lang),
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  SectionHeader(context.t('detail.schedule')),
                  AppCard(
                    child: Column(
                      children: [
                        KeyValueRow(
                          context.t('detail.qaRow1'),
                          context.t('detail.qaRow1Val'),
                        ),
                        KeyValueRow(
                          context.t('detail.qaRow2'),
                          context.t('detail.qaRow2Val'),
                        ),
                        KeyValueRow(
                          context.t('detail.qaRow3'),
                          context.t('detail.qaRow3Val'),
                        ),
                      ],
                    ),
                  ),
                  SectionHeader(context.t('detail.links')),
                  _linkRow(context.t('detail.groupLink'), l.groupUrl),
                  const SizedBox(height: 8),
                  _linkRow(context.t('detail.playLink'), l.playUrl),
                  SectionHeader(context.t('detail.rules')),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bullet(context.t('detail.rule.window')),
                        _bullet(context.t('detail.rule.qa')),
                        _bullet(context.t('detail.rule.purpose')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  NoticeStrip(
                    title: context.t('detail.earlyLeaveTitle'),
                    text: context.t('detail.earlyLeaveText'),
                  ),
                  if (!joined && app.joinCheck(l) == JoinCheck.trustTooLow)
                    NoticeStrip(
                      error: true,
                      title: context.t('detail.trustTitle'),
                      text: context.t('detail.trustBlock'),
                    ),
                  if (!joined && l.hasFreeSlot)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _agreed,
                      onChanged: (v) => setState(() => _agreed = v ?? false),
                      title: Text(context.t('detail.commit')),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: c.scaffold,
                border: Border(top: BorderSide(color: c.borderSubtle)),
              ),
              child: joined
                  ? PrimaryActionButton(
                      label: context.t('detail.goCheck'),
                      onPressed: () => _goToCheck(activeTest),
                    )
                  : PrimaryActionButton(
                      label: l.hasFreeSlot
                          ? context.t('detail.join')
                          : context.t('detail.full'),
                      onPressed:
                          (_agreed && app.joinCheck(l) == JoinCheck.ok)
                              ? _join
                              : null,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bullet(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('—  '),
            Expanded(child: Text(text)),
          ],
        ),
      );

  Widget _linkRow(String label, String url) {
    final c = AppColors.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kMono.copyWith(fontSize: 12, color: c.textPrimary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.t('common.copy'),
            icon: const Icon(Icons.copy_rounded, size: 18),
            onPressed: () => _copy(url),
          ),
        ],
      ),
    );
  }
}
