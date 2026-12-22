import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../moderation/report_dialog.dart';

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
    app.goTab(1);
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final l = widget.listing;
    final joined = app.testFor(l.id) != null;
    final cs = Theme.of(context).colorScheme;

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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const WalletBar(),
            const SizedBox(height: 16),
            Text(l.descriptionFor(app.lang)),
            const SizedBox(height: 4),
            Text(
              '${l.developer} · ${context.t(l.categoryKey)}',
              style: TextStyle(color: cs.secondary),
            ),
            SectionTitle(context.t('detail.summary')),
            Panel(
              child: Column(
                children: [
                  KeyValueRow(context.t('detail.reward'),
                      context.t('discover.points', {'n': '${l.reward}'}),
                      mono: true),
                  KeyValueRow(context.t('detail.verification'),
                      context.modeLabel(l.verificationMode)),
                  KeyValueRow(
                      context.t('detail.slots'),
                      context.t('discover.slots', {
                        'a': '${l.filledSlots}',
                        'b': '${l.totalSlots}',
                      }),
                      mono: true),
                  KeyValueRow(context.t('detail.size'),
                      '${l.sizeMb.toStringAsFixed(1)} MB',
                      mono: true),
                ],
              ),
            ),
            SectionTitle(context.t('detail.links')),
            _linkRow(context.t('detail.groupLink'), l.groupUrl),
            const SizedBox(height: 8),
            _linkRow(context.t('detail.playLink'), l.playUrl),
            SectionTitle(context.t('detail.schedule')),
            Panel(
              child: Column(
                children: [
                  for (final cp in kCheckpoints)
                    KeyValueRow(
                      context.t('common.day', {'n': '$cp'}),
                      '%${kCheckpointPercent[cp]}  ·  '
                      '${pointsFor(l.reward, cp)} ${context.t('common.pts')}',
                      mono: true,
                    ),
                ],
              ),
            ),
            SectionTitle(context.t('detail.rules')),
            Panel(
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
            const SizedBox(height: 4),
            if (joined)
              Panel(
                borderColor: StatusColors.ok(context),
                child: Text(context.t('detail.alreadyJoined')),
              )
            else ...[
              if (app.joinCheck(l) == JoinCheck.trustTooLow)
                NoticeStrip(
                  error: true,
                  title: context.t('detail.trustTitle'),
                  text: context.t('detail.trustBlock'),
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _agreed,
                onChanged: (v) => setState(() => _agreed = v ?? false),
                title: Text(context.t('detail.commit')),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: (_agreed && app.joinCheck(l) == JoinCheck.ok)
                    ? _join
                    : null,
                child: Text(l.hasFreeSlot
                    ? context.t('detail.join')
                    : context.t('detail.full')),
              ),
            ],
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
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.secondary)),
                const SizedBox(height: 2),
                Text(url, style: kMono.copyWith(fontSize: 13)),
              ],
            ),
          ),
          IconButton(
            tooltip: context.t('common.copy'),
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () => _copy(url),
          ),
        ],
      ),
    );
  }
}
